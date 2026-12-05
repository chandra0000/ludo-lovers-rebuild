"""Protect bounded iOS build diagnostics and build-before-boot ordering."""
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location(
    'ios_qa', Path(__file__).with_name('ios_simulator_integration.py'))
qa = importlib.util.module_from_spec(spec)
spec.loader.exec_module(qa)


class IosBuildReadinessChecks(unittest.TestCase):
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
