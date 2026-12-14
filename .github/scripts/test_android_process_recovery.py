import copy
import json
import unittest
from unittest.mock import Mock, patch
import subprocess
import tempfile
from pathlib import Path

from android_process_recovery import decode_preferences, require_disposable_emulator, unchanged_match, ready_nodes, find_action
from android_process_recovery import clear_completion_seen, clear_app_data, launch, reach_home, PACKAGE, validate_launch_receipt, startup_log


def snapshot(count=2, dice=6):
    roster = ['orange', 'magenta'] if count == 2 else ['orange', 'green', 'magenta']
    config = dict(id='local-current', version=2, activePlayers=roster)
    return dict(schemaVersion=4, configuration=config, aiPlayers=[], profiles=['stable identity'],
                game=dict(configuration=config, winner=None, activePlayer='orange',
                          players=[dict(color=c, pawnProgress=[-1] * 4) for c in roster],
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

    def test_home_readiness_is_scoped_to_app_and_never_taps_launcher(self):
        import xml.etree.ElementTree as ET
        launcher = ET.fromstring('<node package="com.android.launcher3" text="SKIP PLAY NOW"/>')
        home = ET.fromstring(f'<node package="{PACKAGE}" text="PLAY NOW"/>')
        with patch('android_process_recovery.ready_nodes', side_effect=[[launcher], [home]]), \
                patch('android_process_recovery.time.sleep'), \
                patch('android_native_qa.tap_label') as tap:
            reach_home()
            tap.assert_not_called()

    def test_launch_output_is_retained_and_explicit_activity_error_rejected(self):
        with tempfile.TemporaryDirectory() as folder:
            with patch('android_process_recovery.OUT', Path(folder)), \
                    patch('android_native_qa.adb', side_effect=['Status: ok\nActivity: com.ludolovers.ludo_lovers/.MainActivity\n', 'Error type 3: Activity absent']):
                launch()
                with self.assertRaisesRegex(RuntimeError, 'acknowledge activity launch'):
                    launch()
            entries = (Path(folder) / 'launches.jsonl').read_text()
            self.assertIn('Status: ok', entries)
            self.assertIn('Activity absent', entries)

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

    def test_v5_continuation_rejects_absorbing_and_unknown_states(self):
        value = snapshot()
        value['schemaVersion'] = 5
        value['humanDiceState'] = dict(algorithm='dart-vm-mwc@1', low=1, high=1)
        def decode(data):
            import xml.etree.ElementTree as ET
            root = ET.Element('map')
            ET.SubElement(root, 'string', name='flutter.saved_local_match_v1').text = json.dumps(data)
            return decode_preferences(ET.tostring(root, encoding='unicode'))
        self.assertEqual(value, decode(value))
        for low, high in [(0, 0), (0xffffffff, 0xffffda60), (1, 0xffffffff)]:
            bad = copy.deepcopy(value)
            bad['humanDiceState'].update(low=low, high=high)
            with self.assertRaises(ValueError):
                decode(bad)
        bad = copy.deepcopy(value)
        bad['humanDiceState']['algorithm'] = 'unknown'
        with self.assertRaises(ValueError):
            decode(bad)
        bad = copy.deepcopy(value)
        bad['humanDiceState']['low'] = 2
        with self.assertRaises(AssertionError):
            unchanged_match(value, bad, 2)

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

    def test_pending_six_may_deploy_only_first_equivalent_pawn_once(self):
        for count in [2, 3]:
            before = snapshot(count, 6)
            after = copy.deepcopy(before)
            after['game'].update(stateVersion=2, diceValue=None,
                                 appliedCommandIds=['match-0-roll', 'match-1-move-0'])
            after['game']['players'][0]['pawnProgress'][0] = 0
            self.assertEqual('one-authorized-yard-release', unchanged_match(before, after, count))
            self.assertEqual('identical', unchanged_match(after, copy.deepcopy(after), count))
            for mutate in [
                lambda s: s['game']['players'][0].update(pawnProgress=[1, -1, -1, -1]),
                lambda s: s['game']['players'][1].update(pawnProgress=[0, -1, -1, -1]),
                lambda s: s['game'].update(activePlayer='magenta'),
                lambda s: s['game'].update(appliedCommandIds=['match-0-roll', 'match-1-move-1']),
            ]:
                invalid = copy.deepcopy(after)
                mutate(invalid)
                with self.assertRaises(AssertionError):
                    unchanged_match(before, invalid, count)
            wrong_roll = copy.deepcopy(before)
            wrong_roll['game']['diceValue'] = 3
            with self.assertRaises(AssertionError):
                unchanged_match(wrong_roll, after, count)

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


    def test_clear_acknowledgement_is_package_and_marker_scoped(self):
        initial = f'ActivityManager: Force stopping {PACKAGE} user=0: clear data'
        terminal = f'ActivityManager: Force stopping {PACKAGE} user=-1: clearApplicationUserData'
        self.assertFalse(clear_completion_seen(terminal + '\nmarker', 'marker'))
        self.assertFalse(clear_completion_seen('marker\n' + initial, 'marker'))
        self.assertFalse(clear_completion_seen('marker\n' + terminal.replace(PACKAGE, 'other.app'), 'marker'))
        self.assertTrue(clear_completion_seen('marker\n' + initial + '\n' + terminal, 'marker'))
        self.assertFalse(clear_completion_seen('marker\n' + terminal + '\nmarker', 'marker'))

    def test_clear_waits_for_terminal_acknowledgement_without_repeating_clear(self):
        marker = 'ludo-clear-fixed'
        terminal = f'ActivityManager: Force stopping {PACKAGE} user=-1: clearApplicationUserData'
        replies = ['', 'Success', marker + '\nclear data', marker + '\n' + terminal]
        with tempfile.TemporaryDirectory() as folder:
            with patch('android_process_recovery.OUT', Path(folder)), \
                    patch('android_process_recovery.uuid.uuid4') as uid, \
                    patch('android_native_qa.adb', side_effect=replies) as adb, \
                    patch('android_process_recovery.time.sleep'):
                uid.return_value.hex = 'fixed'
                clear_app_data()
                self.assertEqual(1, sum(c.args[:3] == ('shell', 'pm', 'clear') for c in adb.call_args_list))
                self.assertFalse(any('start' in c.args for c in adb.call_args_list))
                evidence = json.loads((Path(folder) / 'clear-data-readiness.jsonl').read_text())
                self.assertEqual('ready', evidence['outcome'])
                self.assertEqual(15, evidence['deadlineSeconds'])

    def test_clear_budget_expires_without_launching(self):
        with tempfile.TemporaryDirectory() as folder:
            with patch('android_process_recovery.OUT', Path(folder)), \
                    patch('android_process_recovery.time.monotonic', side_effect=[0, 0, 0, 16, 16]), \
                    patch('android_native_qa.adb', side_effect=['', 'Success']) as adb:
                with self.assertRaisesRegex(TimeoutError, 'not acknowledged'):
                    clear_app_data()
                self.assertEqual(2, adb.call_count)
                evidence = json.loads((Path(folder) / 'clear-data-readiness.jsonl').read_text())
                self.assertEqual('failed', evidence['outcome'])


if __name__ == '__main__':
    unittest.main()
