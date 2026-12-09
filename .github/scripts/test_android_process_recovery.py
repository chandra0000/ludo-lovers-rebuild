import copy
import json
import unittest
from unittest.mock import Mock, patch
import subprocess
import tempfile
from pathlib import Path

from android_process_recovery import (decode_preferences, require_disposable_emulator,
    unchanged_match, ready_nodes, find_action, validate_launch_receipt, launch, startup_log)


def snapshot(count=2, dice=6):
    roster = ['orange', 'magenta'] if count == 2 else ['orange', 'green', 'magenta']
    config = dict(id='local-current', version=2, activePlayers=roster)
    return dict(schemaVersion=4, configuration=config, aiPlayers=[], profiles=['stable identity'],
                game=dict(configuration=config, winner=None, activePlayer='orange',
                          players=[dict(pawnProgress=[-1] * 4) for _ in range(4)],
                          stateVersion=1, appliedCommandIds=['match-0-roll'], diceValue=dice))


class RecoveryContractTest(unittest.TestCase):
    def test_activity_receipt_must_prove_the_intended_app_launched(self):
        for activity in ['com.ludolovers.ludo_lovers/.MainActivity',
                         'com.ludolovers.ludo_lovers/com.ludolovers.ludo_lovers.MainActivity']:
            validate_launch_receipt('Status: ok\nActivity: ' + activity + '\nComplete\n')
        for receipt in ['Error type 3\nActivity class does not exist',
                        'Status: timeout\nActivity: com.ludolovers.ludo_lovers/.MainActivity',
                        'Status: ok\nActivity: com.android.launcher/.Home',
                        'prefix Status: ok\nActivity: com.ludolovers.ludo_lovers/.MainActivity']:
            with self.subTest(receipt=receipt), self.assertRaises(RuntimeError):
                validate_launch_receipt(receipt)

    def test_rejected_launch_receipt_is_retained_before_failure(self):
        with tempfile.TemporaryDirectory() as folder:
            with patch('android_process_recovery.OUT', Path(folder)), \
                    patch('android_native_qa.adb', return_value='Error type 3') as adb:
                with self.assertRaises(RuntimeError):
                    launch()
                self.assertIn('Error type 3', (Path(folder) / 'launches.jsonl').read_text())
                self.assertIn('-W', adb.call_args.args)

    def test_startup_log_survives_test_failure_and_reaps_stuck_process(self):
        process = Mock()
        process.poll.return_value = None
        process.wait.side_effect = [subprocess.TimeoutExpired('adb', 3), 0]
        with tempfile.TemporaryDirectory() as folder:
            with patch('android_process_recovery.OUT', Path(folder)), \
                    patch('android_process_recovery.subprocess.Popen', return_value=process):
                with self.assertRaisesRegex(ValueError, 'original test failure'):
                    with startup_log():
                        raise ValueError('original test failure')
                process.terminate.assert_called_once()
                process.kill.assert_called_once()
                self.assertEqual(process.wait.call_count, 2)
                self.assertTrue((Path(folder) / 'startup-logcat.txt').exists())

    def test_match_readiness_does_not_open_an_overlay(self):
        import xml.etree.ElementTree as ET
        nodes = [ET.fromstring('<node text="Local Chat"/>')]
        with patch('android_process_recovery.ready_nodes', return_value=nodes):
            with patch('android_native_qa.tap_label') as tap:
                find_action('Local Chat', activate=False)
                tap.assert_not_called()

    def test_first_window_xml_unavailable_is_bounded_readiness_not_app_crash(self):
        nodes = ['ready window']
        with tempfile.TemporaryDirectory() as folder:
            with patch('android_process_recovery.OUT', Path(folder)):
                with patch('android_native_qa.ui_nodes', side_effect=[
                    subprocess.CalledProcessError(1, ['adb', 'cat', 'window.xml']), nodes,
                ]):
                    self.assertEqual([], ready_nodes())
                    self.assertEqual(nodes, ready_nodes())
                    self.assertIn('CalledProcessError', (Path(folder) / 'ui-readiness.jsonl').read_text())

    def test_destructive_actions_require_actual_emulator(self):
        require_disposable_emulator('emulator-5554', '1\n')
        for serial, qemu in [('physical-device', '1'), ('emulator-5554', '0')]:
            with self.assertRaises(RuntimeError):
                require_disposable_emulator(serial, qemu)

    def test_native_xml_is_required(self):
        value = snapshot()
        xml = '<map><string name="flutter.saved_local_match_v1">' + json.dumps(value) + '</string></map>'
        self.assertEqual(value, decode_preferences(xml))
        with self.assertRaises(ValueError):
            decode_preferences('<map/>')

    def test_exact_restoration_and_single_no_move_pass(self):
        for count in [2, 3]:
            before = snapshot(count)
            self.assertEqual('identical', unchanged_match(before, copy.deepcopy(before), count))
            before = snapshot(count, 3)
            after = copy.deepcopy(before)
            after['game'].update(stateVersion=2, diceValue=None,
                                 activePlayer=before['configuration']['activePlayers'][1],
                                 appliedCommandIds=['match-0-roll', 'match-1-pass'])
            self.assertEqual('one-authorized-no-move-pass', unchanged_match(before, after, count))

    def test_illegal_recovery_mutations_fail(self):
        before = snapshot()
        for mutation in [
            lambda s: s['game'].update(stateVersion=3),
            lambda s: s['game'].update(diceValue=4),
            lambda s: s['game'].update(activePlayer='magenta'),
            lambda s: s.update(profiles=['different identity']),
            lambda s: s.update(aiPlayers=['magenta']),
            lambda s: s['game']['players'][0].update(pawnProgress=[0, -1, -1, -1]),
            lambda s: s['game'].update(appliedCommandIds=['match-0-roll', 'match-0-roll']),
        ]:
            after = copy.deepcopy(before)
            mutation(after)
            with self.assertRaises(AssertionError):
                unchanged_match(before, after, 2)

    def test_identically_invalid_state_is_not_accepted(self):
        for mutation in [
            lambda s: s['game'].update(diceValue=0),
            lambda s: s['game'].update(activePlayer='magenta'),
            lambda s: s['game'].update(stateVersion=2, appliedCommandIds=['a-roll', 'b-roll']),
        ]:
            invalid = snapshot()
            mutation(invalid)
            with self.assertRaises(AssertionError):
                unchanged_match(invalid, copy.deepcopy(invalid), 2)


if __name__ == '__main__':
    unittest.main()
