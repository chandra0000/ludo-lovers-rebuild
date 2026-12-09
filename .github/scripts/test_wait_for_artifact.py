import unittest
import io
import json
import urllib.error
from unittest.mock import Mock

from wait_for_artifact import wait_for_archive, artifact_is_listed, probe_artifact


class ArtifactReadinessTest(unittest.TestCase):
    def test_missing_index_entry_is_polled_without_a_false_http_status(self):
        probe = Mock(side_effect=[None, 302])
        sleep = Mock()
        wait_for_archive(probe, clock=Mock(side_effect=[0, 0, 0, 1]), sleep=sleep)
        sleep.assert_called_once_with(1)

    def test_index_must_contain_the_exact_nonexpired_upload_id(self):
        self.assertFalse(artifact_is_listed({'artifacts': []}, 42))
        self.assertFalse(artifact_is_listed({'artifacts': [{'id': 7}]}, 42))
        self.assertTrue(artifact_is_listed({'artifacts': [{'id': 42}]}, 42))
        with self.assertRaises(RuntimeError):
            artifact_is_listed({'artifacts': [{'id': 42, 'expired': True}]}, 42)
        for invalid in [{}, {'artifacts': None}, {'artifacts': [True]},
                        {'artifacts': [{'id': '42'}]}]:
            with self.subTest(invalid=invalid), self.assertRaises(ValueError):
                artifact_is_listed(invalid, 42)

    def response(self, artifacts):
        response = io.StringIO(json.dumps({'artifacts': artifacts}))
        response.status = 200
        return response

    def test_archive_access_alone_never_skips_missing_index(self):
        opener = Mock()
        opener.open.return_value = self.response([])
        self.assertIsNone(probe_artifact(opener, 'index', 'archive', 42, 5))
        opener.open.assert_called_once()
        self.assertEqual(opener.open.call_args.args, ('index',))

    def test_two_requests_share_one_probe_budget(self):
        opener = Mock()
        opener.open.side_effect = [self.response([{'id': 42}]),
            urllib.error.HTTPError('archive', 302, 'Found',
                                   {'Location': 'https://example.invalid/archive'}, None)]
        result = probe_artifact(opener, 'index', 'archive', 42, 5,
                                clock=Mock(side_effect=[0, 0, 2]))
        self.assertEqual(result, 302)
        self.assertEqual(opener.open.call_args_list[0].kwargs['timeout'], 5)
        self.assertEqual(opener.open.call_args_list[1].kwargs['timeout'], 3)

    def test_index_access_errors_do_not_become_visibility_retries(self):
        for code in [302, 401, 403, 429, 500]:
            opener = Mock()
            opener.open.side_effect = urllib.error.HTTPError('index', code, 'failed', {}, None)
            if code == 302:
                with self.assertRaises(RuntimeError):
                    probe_artifact(opener, 'index', 'archive', 42, 5)
            else:
                self.assertEqual(probe_artifact(opener, 'index', 'archive', 42, 5), code)
            opener.open.assert_called_once()

    def test_archive_must_be_downloadable_not_merely_listed(self):
        probe = Mock(side_effect=[404, 302])
        sleep = Mock()
        wait_for_archive(probe, clock=Mock(side_effect=[0, 0, 0, 1]), sleep=sleep)
        self.assertEqual(probe.call_count, 2)
        sleep.assert_called_once_with(1)

    def test_auth_and_service_errors_are_not_retried(self):
        for code in [401, 403, 429, 500, 200]:
            probe = Mock(return_value=code)
            sleep = Mock()
            with self.subTest(code=code), self.assertRaises(RuntimeError):
                wait_for_archive(probe, sleep=sleep)
            probe.assert_called_once()
            sleep.assert_not_called()

    def test_missing_archive_keeps_original_deadline(self):
        probe = Mock(return_value=404)
        sleep = Mock()
        with self.assertRaises(TimeoutError):
            wait_for_archive(probe, clock=Mock(side_effect=[0, 0, 14, 15]), sleep=sleep)
        probe.assert_called_once_with(5)
        sleep.assert_called_once_with(1)

    def test_network_errors_remain_failures(self):
        probe = Mock(side_effect=OSError('network unavailable'))
        with self.assertRaises(OSError):
            wait_for_archive(probe)


if __name__ == '__main__':
    unittest.main()
