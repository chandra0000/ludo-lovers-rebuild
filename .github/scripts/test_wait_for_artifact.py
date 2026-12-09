import unittest
from unittest.mock import Mock

from wait_for_artifact import wait_for_archive


class ArtifactReadinessTest(unittest.TestCase):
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
