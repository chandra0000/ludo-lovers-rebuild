#!/usr/bin/env python3
"""Bound index and archive checks; never print tokens or signed redirect URLs."""
import json
import os
import re
import time
import urllib.error
import urllib.request


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, request, fp, code, message, headers, new_url):
        return None


def wait_for_archive(probe, *, seconds=15, clock=time.monotonic, sleep=time.sleep):
    deadline = clock() + seconds
    while True:
        remaining = deadline - clock()
        if remaining <= 0:
            raise TimeoutError('Uploaded artifact archive remained unavailable within 15 seconds')
        status = probe(min(5, remaining))
        print('Artifact not yet visible in current-run index' if status is None
              else f'Artifact archive readiness HTTP {status}', flush=True)
        if status == 302:
            return
        if status not in (404, None):
            raise RuntimeError(f'Artifact archive access rejected: HTTP {status}')
        remaining = deadline - clock()
        if remaining <= 0:
            raise TimeoutError('Uploaded artifact archive remained unavailable within 15 seconds')
        sleep(min(1, remaining))


def artifact_is_listed(payload, artifact):
    rows = payload.get('artifacts') if isinstance(payload, dict) else None
    if not isinstance(rows, list):
        raise ValueError('Invalid current-run artifact index')
    for row in rows:
        if not isinstance(row, dict) or type(row.get('id')) is not int:
            raise ValueError('Invalid artifact index entry')
        if row['id'] == artifact:
            if row.get('expired', False):
                raise RuntimeError('Finalized artifact is expired')
            return True
    return False


def probe_artifact(opener, index, archive, artifact, timeout, clock=time.monotonic):
    deadline = clock() + timeout

    def budget():
        remaining = deadline - clock()
        if remaining <= 0:
            raise TimeoutError('Artifact probe exhausted its remaining deadline')
        return remaining

    try:
        with opener.open(index, timeout=budget()) as response:
            if response.status != 200:
                raise RuntimeError('Unexpected artifact index status')
            if not artifact_is_listed(json.load(response), artifact):
                return None
    except urllib.error.HTTPError as error:
        with error:
            if 300 <= error.code < 400:
                raise RuntimeError('Unexpected artifact index redirect') from None
            return error.code
    try:
        with opener.open(archive, timeout=budget()) as response:
            return response.status
    except urllib.error.HTTPError as error:
        with error:
            if error.code == 302 and not error.headers.get('Location', '').startswith('https://'):
                raise RuntimeError('Artifact service returned an invalid redirect') from None
            return error.code


def main():
    repository = os.environ['GITHUB_REPOSITORY']
    artifact = os.environ['ARTIFACT_ID']
    run = os.environ['GITHUB_RUN_ID']
    if not re.fullmatch(r'[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+', repository):
        raise ValueError('Invalid current repository')
    if not re.fullmatch(r'[1-9][0-9]*', artifact):
        raise ValueError('Missing or invalid finalized artifact ID')
    if not re.fullmatch(r'[1-9][0-9]*', run):
        raise ValueError('Missing or invalid current run ID')
    token = os.environ['GH_TOKEN']
    if not token:
        raise ValueError('Missing scoped Actions token')
    request = urllib.request.Request(
        f'https://api.github.com/repos/{repository}/actions/artifacts/{artifact}/zip',
        headers={'Authorization': 'Bearer ' + token, 'Accept': 'application/vnd.github+json',
                 'X-GitHub-Api-Version': '2022-11-28'})
    opener = urllib.request.build_opener(NoRedirect())
    index = urllib.request.Request(
        f'https://api.github.com/repos/{repository}/actions/runs/{run}/artifacts?per_page=100',
        headers=dict(request.header_items()))

    def probe(timeout):
        return probe_artifact(opener, index, request, int(artifact), timeout)

    wait_for_archive(probe)


if __name__ == '__main__':
    main()
