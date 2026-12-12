"""Protect bounded iOS build diagnostics and build-before-boot ordering."""
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import call, patch

spec = importlib.util.spec_from_file_location(
    'ios_qa', Path(__file__).with_name('ios_simulator_integration.py'))
qa = importlib.util.module_from_spec(spec)
spec.loader.exec_module(qa)


class IosBuildReadinessChecks(unittest.TestCase):
    def test_install_requires_responsive_service_before_mutation(self):
        with patch.object(qa, 'run', side_effect=['{"system.apps": {}}', None]) as run:
            qa.install_app('owned-device', Path('/app/Runner.app'))
        self.assertEqual(run.call_args_list, [
            call('installation service readiness',
                 ['xcrun', 'simctl', 'listapps', 'owned-device'], 30, True),
            call('install', ['xcrun', 'simctl', 'install', 'owned-device',
                             '/app/Runner.app'], 90),
        ])

    def test_unresponsive_installer_does_not_attempt_install_or_retry(self):
        error = subprocess.TimeoutExpired(['xcrun', 'simctl', 'listapps'], 30)
        with patch.object(qa, 'run', side_effect=error) as run:
            with self.assertRaises(subprocess.TimeoutExpired):
                qa.install_app('owned-device', Path('/app/Runner.app'))
        self.assertEqual(run.call_count, 1)

    def test_empty_service_reply_cannot_approve_installation_readiness(self):
        with patch.object(qa, 'run', return_value=' \n') as run:
            with self.assertRaisesRegex(RuntimeError, 'empty app inventory'):
                qa.install_app('owned-device', Path('/app/Runner.app'))
        self.assertEqual(run.call_count, 1)

    def test_failure_evidence_uses_owned_device_and_requested_port_only(self):
        device = '11111111-1111-4111-8111-111111111111'
        result = subprocess.CompletedProcess([], 0, 'process evidence', '')
        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa.subprocess, 'run', return_value=result) as run:
                qa.capture_launch_failure(device, 43210, TimeoutError('No VM service'))
                commands = [call.args[0] for call in run.call_args_list]
                self.assertEqual(len(commands), 4)
                self.assertEqual(commands[0][3], device)
                self.assertEqual(commands[1][3], device)
                self.assertEqual(commands[2][3], device)
                self.assertIn('installd', commands[2][-1])
                self.assertIn('-iTCP:43210', commands[3])
                self.assertTrue(all(call.kwargs['timeout'] == 10 for call in run.call_args_list))
                metadata = json.loads((Path(folder) / 'launch-failure.json').read_text())
                self.assertEqual(metadata['errorType'], 'TimeoutError')
                self.assertEqual(metadata['requestedVmPort'], 43210)

    def test_diagnostic_timeouts_never_replace_original_failure(self):
        device = '11111111-1111-4111-8111-111111111111'
        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa.subprocess, 'run', side_effect=subprocess.TimeoutExpired('diagnostic', 10)):
                with self.assertRaisesRegex(ValueError, 'original failure'):
                    try:
                        raise ValueError('original failure')
                    except ValueError as error:
                        qa.capture_launch_failure(device, 43210, error)
                        raise
                metadata = json.loads((Path(folder) / 'launch-failure.json').read_text())
                self.assertEqual(len(metadata['commands']), 4)
                self.assertTrue(all('error' in command for command in metadata['commands']))

    def test_no_device_never_collects_from_other_booted_simulators(self):
        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa.subprocess, 'run') as run:
                qa.capture_launch_failure(None, None, RuntimeError('build failed'))
                qa.capture_launch_failure('booted', 43210, RuntimeError('invalid owner'))
                run.assert_not_called()

    def test_timeout_retains_failed_stage_and_original_deadline(self):
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(qa, 'DIAGNOSTICS', Path(directory)), \
                    patch.object(qa.subprocess, 'run', side_effect=
                                 subprocess.TimeoutExpired(['flutter'], 300)):
                with self.assertRaises(subprocess.TimeoutExpired):
                    qa.run('build integration app', ['flutter'], 300)
                stage = json.loads((Path(directory) / 'stages.jsonl').read_text())
                self.assertEqual(stage['stage'], 'build integration app')
                self.assertEqual(stage['outcome'], 'failure')
                self.assertEqual(stage['deadlineSeconds'], 300)
                self.assertGreaterEqual(stage['elapsedSeconds'], 0)

    def test_failed_build_does_not_create_or_boot_a_simulator(self):
        stages = []

        def run(stage, args, seconds, capture=False, env=None):
            stages.append(stage)
            self.assertEqual(seconds, 300)
            self.assertIn('--target=integration_test/app_navigation_test.dart', args)
            raise subprocess.TimeoutExpired(args, seconds)

        with tempfile.TemporaryDirectory() as directory:
            with patch.object(qa, 'DIAGNOSTICS', Path(directory)), \
                    patch.object(qa, 'run', side_effect=run):
                with self.assertRaises(subprocess.TimeoutExpired):
                    qa.main()
        self.assertEqual(stages, ['build integration app'])


class IosLaunchReceiptChecks(unittest.TestCase):
    device = '11111111-1111-4111-8111-111111111111'
    bundle = 'com.ludolovers.ludoLovers'

    def test_receipt_matches_only_the_expected_bundle(self):
        self.assertEqual(qa.parse_launch_pid('warning\n' + self.bundle + ': 12345\n', self.bundle), 12345)
        for text in ['', 'other.app: 12345', self.bundle + ': 0',
                     self.bundle + ': -1', self.bundle + ': 2147483648',
                     self.bundle + ': 1\n' + self.bundle + ': 2']:
            with self.subTest(text=text), self.assertRaisesRegex(RuntimeError, 'PID receipt'):
                qa.parse_launch_pid(text, self.bundle)

    def test_noninteractive_launch_requires_receipt_then_vm(self):
        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa, 'run', return_value=self.bundle + ': 12345\n') as run, \
                    patch.object(qa, 'vm_ready', return_value=True) as probe:
                uri = qa.launch_and_wait_for_vm(self.device, self.bundle, 43210)
                args = run.call_args.args[1]
                self.assertNotIn('--console', args)
                self.assertIn(self.device, args)
                self.assertIn('--vm-service-port=43210', args)
                self.assertIn('--disable-service-auth-codes', args)
                self.assertLessEqual(run.call_args.args[2], 60)
                self.assertTrue(run.call_args.kwargs['capture_stderr'])
                self.assertEqual(uri, 'http://127.0.0.1:43210/')
                self.assertEqual(probe.call_count, 1)
                receipt = json.loads((Path(folder) / 'launch-receipt.json').read_text())
                self.assertEqual(receipt['processId'], 12345)
                self.assertEqual(receipt['combinedDeadlineSeconds'], 60)
                stage = json.loads((Path(folder) / 'stages.jsonl').read_text())
                self.assertEqual(stage['outcome'], 'success')

    def test_valid_slow_native_launch_can_use_the_existing_shared_budget(self):
        clock = [0.0]
        budgets = []

        def launch(stage, args, seconds, **kwargs):
            budgets.append(seconds)
            if seconds < 40:
                clock[0] += seconds
                raise subprocess.TimeoutExpired(args, seconds, output='native startup pending')
            clock[0] += 40
            return self.bundle + ': 12345\n'

        def ready(uri, timeout):
            clock[0] += min(1, timeout)
            return True

        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa, 'run', side_effect=launch), \
                    patch.object(qa.time, 'monotonic', side_effect=lambda: clock[0]), \
                    patch.object(qa, 'vm_ready', side_effect=ready):
                uri = qa.launch_and_wait_for_vm(self.device, self.bundle, 43210)
                self.assertEqual(uri, 'http://127.0.0.1:43210/')
                self.assertEqual(len(budgets), 1)
                self.assertGreaterEqual(budgets[0], 40)
                self.assertLessEqual(budgets[0], 60)
                self.assertEqual(clock[0], 41)
                stage = json.loads((Path(folder) / 'stages.jsonl').read_text())
                self.assertEqual(stage['deadlineSeconds'], 20)
                self.assertEqual(stage['combinedLaunchDeadlineSeconds'], 60)
                self.assertEqual(stage['outcome'], 'success')

    def test_native_launch_time_is_deducted_from_original_sixty_seconds(self):
        clock = [0.0]

        def launch(*args, **kwargs):
            clock[0] += 25
            return self.bundle + ': 12345\n'

        def sleep(seconds):
            clock[0] += seconds

        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa, 'run', side_effect=launch), \
                    patch.object(qa.time, 'monotonic', side_effect=lambda: clock[0]), \
                    patch.object(qa.time, 'sleep', side_effect=sleep), \
                    patch.object(qa, 'vm_ready', return_value=False) as probe:
                with self.assertRaisesRegex(TimeoutError, 'combined60s'):
                    qa.launch_and_wait_for_vm(self.device, self.bundle, 43210)
                self.assertAlmostEqual(clock[0], 60)
                self.assertTrue(all(0 < c.kwargs['timeout'] <= 1 for c in probe.call_args_list))
                stage = json.loads((Path(folder) / 'stages.jsonl').read_text())
                self.assertEqual(stage['deadlineSeconds'], 35)
                self.assertEqual(stage['outcome'], 'failure')

    def test_invalid_receipt_never_probes_or_certifies_vm(self):
        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa, 'run', return_value=''), \
                    patch.object(qa, 'vm_ready') as probe:
                with self.assertRaisesRegex(RuntimeError, 'PID receipt'):
                    qa.launch_and_wait_for_vm(self.device, self.bundle, 43210)
                probe.assert_not_called()
                self.assertFalse((Path(folder) / 'launch-receipt.json').exists())

    def test_native_timeout_retains_original_error_and_partial_output(self):
        error = subprocess.TimeoutExpired('simctl launch', 30, output=b'native launch pending')
        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa, 'run', side_effect=error) as run, \
                    patch.object(qa, 'vm_ready') as probe:
                with self.assertRaises(subprocess.TimeoutExpired) as caught:
                    qa.launch_and_wait_for_vm(self.device, self.bundle, 43210)
                self.assertIs(caught.exception, error)
                self.assertEqual(run.call_count, 1)
                probe.assert_not_called()
                self.assertEqual((Path(folder) / 'integration-console.txt').read_text(), 'native launch pending')

    def test_diagnostic_write_failure_does_not_replace_native_error(self):
        error = subprocess.CalledProcessError(1, 'simctl launch', output='launch rejected')
        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa, 'run', side_effect=error), \
                    patch.object(Path, 'write_text', side_effect=OSError('disk unavailable')):
                with self.assertRaises(subprocess.CalledProcessError) as caught:
                    qa.launch_and_wait_for_vm(self.device, self.bundle, 43210)
                self.assertIs(caught.exception, error)

    def test_native_command_captures_stderr_and_retains_stage_failure(self):
        error = subprocess.CalledProcessError(1, 'simctl', output='native denial')
        with tempfile.TemporaryDirectory() as folder:
            with patch.object(qa, 'DIAGNOSTICS', Path(folder)), \
                    patch.object(qa.subprocess, 'run', side_effect=error) as run:
                with self.assertRaises(subprocess.CalledProcessError):
                    qa.launch_and_wait_for_vm(self.device, self.bundle, 43210)
                self.assertEqual(run.call_args.kwargs['stderr'], subprocess.STDOUT)
                stage = json.loads((Path(folder) / 'stages.jsonl').read_text())
                self.assertEqual(stage['stage'], 'native launch command')
                self.assertEqual(stage['outcome'], 'failure')


if __name__ == '__main__':
    unittest.main()
