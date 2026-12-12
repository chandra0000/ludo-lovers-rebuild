#!/usr/bin/env python3
"""Bound build/install/launch/attach separately; never silently wait after Xcode."""
import json
import os
import re
from pathlib import Path
import plistlib
import socket
import subprocess
import time
import urllib.error
import urllib.request

DIAGNOSTICS = Path('../../simulator-diagnostics')


def run(stage, args, seconds, capture=False, env=None, capture_stderr=False):
    print(f'IOS STAGE: {stage}', flush=True)
    started = time.monotonic()
    outcome = 'success'
    try:
        return subprocess.run(args, check=True, timeout=seconds, text=True, env=env,
                              stdout=subprocess.PIPE if capture else None,
                              stderr=subprocess.STDOUT if capture_stderr else None).stdout
    except (subprocess.SubprocessError, OSError):
        outcome = 'failure'
        raise
    finally:
        DIAGNOSTICS.mkdir(parents=True, exist_ok=True)
        with (DIAGNOSTICS / 'stages.jsonl').open('a') as stream:
            stream.write(json.dumps(dict(stage=stage, outcome=outcome,
                elapsedSeconds=round(time.monotonic() - started, 3),
                deadlineSeconds=seconds)) + '\n')


def vm_ready(uri, timeout=1):
    try:
        with urllib.request.urlopen(uri + 'getVM', timeout=timeout) as response:
            return json.load(response).get('result', {}).get('type') == 'VM'
    except (OSError, ValueError, urllib.error.URLError):
        return False


def install_app(device_id, app):
    # A booted SpringBoard does not prove the installation service responds.
    # Require one successful service query; never retry or extend installation.
    inventory = run('installation service readiness',
                    ['xcrun', 'simctl', 'listapps', device_id], 30, True)
    if not inventory or not inventory.strip():
        raise RuntimeError('Installation service returned an empty app inventory')
    run('install', ['xcrun', 'simctl', 'install', device_id, str(app)], 90)


def parse_launch_pid(output, bundle_id):
    receipts = [re.fullmatch(re.escape(bundle_id) + r':\s*([0-9]+)', line.strip())
                for line in output.splitlines()]
    pids = [int(match.group(1)) for match in receipts if match]
    if len(pids) != 1 or not 0 < pids[0] <= 2147483647:
        raise RuntimeError('No unique positive app PID receipt; see integration-console.txt')
    return pids[0]


def launch_and_wait_for_vm(device_id, bundle_id, port):
    """One native launch; its receipt and VM must fit the original combined60s."""
    started = time.monotonic()
    deadline = started + 60
    DIAGNOSTICS.mkdir(parents=True, exist_ok=True)
    console_path = DIAGNOSTICS / 'integration-console.txt'
    args = ['xcrun', 'simctl', 'launch', '--terminate-running-process',
            device_id, bundle_id, '--enable-dart-profiling', '--enable-checked-mode',
            '--verify-entry-points', f'--vm-service-port={port}',
            '--disable-service-auth-codes', '--disable-vm-service-publication']
    try:
        native_budget = deadline - time.monotonic()
        if native_budget <= 0:
            raise TimeoutError('Combined60s launch budget expired before native launch')
        output = run('native launch command', args, native_budget,
                     capture=True, capture_stderr=True)
    except (OSError, subprocess.SubprocessError) as error:
        output = getattr(error, 'output', None) or ''
        if isinstance(output, bytes):
            output = output.decode(errors='replace')
        try:
            console_path.write_text(output[:65536])
        except OSError as diagnostic_error:
            print(f'Launch diagnostic write failed: {diagnostic_error}', flush=True)
        raise
    console_path.write_text(output[:65536])
    pid = parse_launch_pid(output, bundle_id)
    (DIAGNOSTICS / 'launch-receipt.json').write_text(json.dumps({
        'simulator': device_id, 'bundleId': bundle_id, 'processId': pid,
        'elapsedSeconds': round(time.monotonic() - started, 3),
        'combinedDeadlineSeconds': 60,
    }, indent=2))
    uri = f'http://127.0.0.1:{port}/'
    vm_started = time.monotonic()
    remaining = max(0, deadline - vm_started)
    outcome = 'failure'
    print('IOS STAGE: VM readiness after native launch receipt', flush=True)
    try:
        while time.monotonic() < deadline:
            budget = deadline - time.monotonic()
            if budget <= 0:
                break
            if vm_ready(uri, timeout=min(1, budget)):
                outcome = 'success'
                return uri
            time.sleep(min(.1, max(0, deadline - time.monotonic())))
        raise TimeoutError('No VM service within combined60s launch budget; '
                           'see launch-receipt.json and integration-unified.txt')
    finally:
        with (DIAGNOSTICS / 'stages.jsonl').open('a') as stream:
            stream.write(json.dumps(dict(stage='VM readiness', outcome=outcome,
                elapsedSeconds=round(time.monotonic() - vm_started, 3),
                deadlineSeconds=remaining, combinedLaunchDeadlineSeconds=60)) + '\n')


def capture_launch_failure(device_id, port, error):
    """Best-effort diagnostics never replace the original failed acceptance."""
    record = {'errorType': type(error).__name__, 'error': str(error),
              'simulator': device_id, 'requestedVmPort': port, 'commands': []}
    commands = []
    if device_id and re.fullmatch(r'[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}', device_id):
        image = DIAGNOSTICS / ('failed-launch-' + device_id + '.png')
        commands.extend([
            ['xcrun', 'simctl', 'io', device_id, 'screenshot', str(image)],
            ['xcrun', 'simctl', 'spawn', device_id, 'launchctl', 'list'],
            ['xcrun', 'simctl', 'spawn', device_id, 'log', 'show',
             '--last', '3m', '--style', 'compact', '--predicate',
             'process == "installd" OR process == "installcoordinationd" '
             'OR process == "mobile_installation_proxy"'],
        ])
        if isinstance(port, int) and 0 < port <= 65535:
            commands.append(['lsof', '-nP', '-iTCP:' + str(port), '-sTCP:LISTEN'])
    for command in commands:
        try:
            result = subprocess.run(command, timeout=10, capture_output=True,
                                    text=True, errors='replace', check=False)
            record['commands'].append(dict(command=command, code=result.returncode,
                stdout=result.stdout[:65536], stderr=result.stderr[:65536],
                truncated=len(result.stdout) > 65536 or len(result.stderr) > 65536))
        except (OSError, subprocess.SubprocessError) as diagnostic_error:
            record['commands'].append(dict(command=command, error=str(diagnostic_error)))
    try:
        (DIAGNOSTICS / 'launch-failure.json').write_text(json.dumps(record, indent=2))
    except OSError as diagnostic_error:
        print(f'Failure diagnostic write failed: {diagnostic_error}', flush=True)


def main():
    DIAGNOSTICS.mkdir(parents=True, exist_ok=True)
    device_id = None
    unified = None
    unified_log = None
    port = None
    try:
        # Compile before booting an idle simulator competing with Xcode.
        # Keep the original build deadline; stage timings retain failures.
        run('build integration app', ['flutter', 'build', 'ios', '--simulator', '--debug', '--no-codesign', '--no-pub',
            '--target=integration_test/app_navigation_test.dart', '--dart-define=LUDO_ENABLE_UNRELEASED_MODES=true'], 300)
        devices = json.loads(run('discover runtimes', ['xcrun', 'simctl', 'list', 'devices', 'available', '-j'], 30, True))['devices']
        types = json.loads(run('discover device types', ['xcrun', 'simctl', 'list', 'devicetypes', '-j'], 30, True))['devicetypes']
        type_ids = {item['name']: item['identifier'] for item in types}
        choices = [(runtime, device) for runtime, rows in devices.items() if 'iOS' in runtime
                   for device in rows if device.get('isAvailable') and device['name'].startswith('iPhone')
                   and device['name'] in type_ids]
        if not choices:
            raise RuntimeError('No compatible available iPhone simulator runtime')
        runtime, template = choices[0]
        device_id = run('create isolated simulator', ['xcrun', 'simctl', 'create',
                        'Ludo CI ' + os.environ.get('GITHUB_RUN_ID', 'local'),
                        type_ids[template['name']], runtime], 30, True).strip()
        (DIAGNOSTICS / 'selected-simulator.json').write_text(json.dumps(
            dict(id=device_id, name=template['name'], runtime=runtime), indent=2))
        print(f'Selected {template["name"]}, {runtime}, {device_id}', flush=True)
        run('boot', ['xcrun', 'simctl', 'boot', device_id], 30)
        run('boot readiness', ['xcrun', 'simctl', 'bootstatus', device_id, '-b'], 180)
        app = Path('build/ios/iphonesimulator/Runner.app').resolve()
        with (app / 'Info.plist').open('rb') as stream:
            bundle_id = plistlib.load(stream)['CFBundleIdentifier']
        install_app(device_id, app)
        # Flutter's engine publishes the VM-service URI through Apple's unified
        # logging on modern iOS, not necessarily the simctl console stdout pipe.
        # Match the SDK log reader's channel and start it before launching Runner.
        unified_path = DIAGNOSTICS / 'integration-unified.txt'
        unified_log = unified_path.open('w')
        unified = subprocess.Popen(['xcrun', 'simctl', 'spawn', device_id,
            'log', 'stream', '--style', 'compact', '--level', 'debug',
            '--predicate', 'process == "Runner"'], stdout=unified_log,
            stderr=subprocess.STDOUT, text=True)
        # Avoid a race with the engine's one-shot startup log announcement.
        # This isolated CI simulator exposes its debug service on loopback only;
        # no auth relaxation is applied to production apps or device builds.
        with socket.socket() as reservation:
            reservation.bind(('127.0.0.1', 0))
            port = reservation.getsockname()[1]
        uri = launch_and_wait_for_vm(device_id, bundle_id, port)
        # VM readiness is already proven. Invoke the existing integration host
        # directly, avoiding redundant Flutter device discovery and DDS startup.
        # Keep the original deadline, screenshot checks and simulator cleanup.
        run('attach integration driver', ['dart',
            'test_driver/native_capture_driver.dart'], 180,
            env={**os.environ, 'VM_SERVICE_URL': uri})
        run('verify native PNGs', ['python3', 'tool/verify_responsive_screenshots.py',
            '--native-directory', 'test-artifacts/native'], 30)
    except Exception as error:
        capture_launch_failure(device_id, port, error)
        raise
    finally:
        if unified is not None and unified.poll() is None:
            unified.terminate()
            try:
                unified.wait(timeout=5)
            except subprocess.TimeoutExpired:
                unified.kill()
                unified.wait(timeout=5)
        if unified_log is not None:
            unified_log.close()
        if device_id:
            for action in ['shutdown', 'delete']:
                try:
                    run('cleanup ' + action, ['xcrun', 'simctl', action, device_id], 20)
                except (subprocess.SubprocessError, OSError) as error:
                    print(f'Cleanup diagnostic: {error}', flush=True)


if __name__ == '__main__':
    main()
