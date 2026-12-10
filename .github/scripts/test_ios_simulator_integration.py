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


if __name__ == '__main__':
    unittest.main()
