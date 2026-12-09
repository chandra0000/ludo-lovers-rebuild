#!/usr/bin/env python3
"""Bound archive visibility checks; never print tokens or signed redirect URLs."""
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
        print(f'Artifact archive readiness HTTP {status}', flush=True)
        if status == 302:
            return
        if status != 404:
            raise RuntimeError(f'Artifact archive access rejected: HTTP {status}')
        remaining = deadline - clock()
        if remaining <= 0:
            raise TimeoutError('Uploaded artifact archive remained unavailable within 15 seconds')
        sleep(min(1, remaining))


def main():
    repository = os.environ['GITHUB_REPOSITORY']
    artifact = os.environ['ARTIFACT_ID']
    if not re.fullmatch(r'[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+', repository):
        raise ValueError('Invalid current repository')
    if not re.fullmatch(r'[1-9][0-9]*', artifact):
        raise ValueError('Missing or invalid finalized artifact ID')
    token = os.environ['GH_TOKEN']
    if not token:
        raise ValueError('Missing scoped Actions token')
    request = urllib.request.Request(
        f'https://api.github.com/repos/{repository}/actions/artifacts/{artifact}/zip',
        headers={'Authorization': 'Bearer ' + token, 'Accept': 'application/vnd.github+json',
                 'X-GitHub-Api-Version': '2022-11-28'})
    opener = urllib.request.build_opener(NoRedirect())

    def probe(timeout):
        try:
            with opener.open(request, timeout=timeout) as response:
                return response.status
        except urllib.error.HTTPError as error:
            with error:
                if error.code == 302 and not error.headers.get('Location', '').startswith('https://'):
                    raise RuntimeError('Artifact service returned an invalid redirect') from None
                return error.code

    wait_for_archive(probe)


if __name__ == '__main__':
    main()
