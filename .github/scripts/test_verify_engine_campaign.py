import copy
import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location(
    'campaign', Path(__file__).with_name('verify_engine_campaign.py'))
campaign = importlib.util.module_from_spec(spec)
spec.loader.exec_module(campaign)


class CampaignEvidenceTests(unittest.TestCase):
    def reports(self):
        rows = [dict(mode=m, players=n, difficulty=d, seedFirst=20261212,
                     seedLast=20261545, completed=334, snapshotRestorations=1,
                     rejectedCommandProbes=1,
                     eventCounts=dict(DiceRolled=334, PawnMoved=334,
                                      PawnFinished=334, GameCompleted=334,
                                      TeamWon=334 if m == 'teamUp' else 0,
                                      PawnCaptured=1, TeamPawnCaptured=1,
                                      TeamStackPriorityChanged=1, TeamTurnTransferred=1,
                                      ExtraTurnGranted=1, ConsecutiveSixPenalty=1))
                for m, n, d in sorted(campaign.CONFIGURATIONS)]
        base = dict(status='passed', schemaVersion=2, sourceCommit='a' * 40,
                    applicationLibTree='b' * 40, runnerBlob='c' * 40,
                    runtime='pinned-dart', samplesPerConfiguration=334, maxRollsPerMatch=10000,
                    seedBase=20261212, results=rows, completedMatches=10020,
                    replayedMatches=30, totalExecutedMatches=10050)
        reports = []
        for i in range(10):
            report = copy.deepcopy(base)
            report['seedBase'] += i * 334
            for row in report['results']:
                row['seedFirst'] += i * 334
                row['seedLast'] += i * 334
            reports.append(report)
        return reports

    def test_complete_disjoint_campaign(self):
        result = campaign.verify(self.reports())
        self.assertEqual(result['completedMatches'], 100200)
        self.assertEqual(result['replayedMatches'], 300)
        self.assertEqual(result['totalExecutedMatches'], 100500)

    def test_missing_and_duplicate_shards_fail(self):
        reports = self.reports()
        with self.assertRaisesRegex(ValueError, 'Missing or extra'):
            campaign.verify(reports[:-1])
        reports[-1] = copy.deepcopy(reports[0])
        with self.assertRaisesRegex(ValueError, 'Overlapping'):
            campaign.verify(reports)

    def test_failed_shard_cannot_be_counted(self):
        reports = self.reports()
        reports[3]['status'] = 'failed'
        with self.assertRaisesRegex(ValueError, 'Failed or unsupported'):
            campaign.verify(reports)

    def test_missing_or_duplicate_configuration_fails(self):
        for missing in [True, False]:
            reports = self.reports()
            if missing:
                reports[0]['results'].pop()
            else:
                reports[0]['results'][-1] = reports[0]['results'][0]
            with self.assertRaises(ValueError):
                campaign.verify(reports)

    def test_counts_and_replay_totals_must_match(self):
        for field in ['completedMatches', 'replayedMatches', 'totalExecutedMatches']:
            reports = self.reports()
            reports[0][field] -= 1
            with self.assertRaisesRegex(ValueError, 'Shard total'):
                campaign.verify(reports)

    def test_source_sdk_and_runner_must_match(self):
        for field in ['sourceCommit', 'applicationLibTree', 'runnerBlob', 'runtime']:
            reports = self.reports()
            reports[-1][field] = 'd' * 40
            with self.assertRaisesRegex(ValueError, 'Mixed source'):
                campaign.verify(reports)

    def test_invalid_seeds_samples_and_case_counts_fail(self):
        for mutate in [
            lambda r: r.update(seedBase=0),
            lambda r: r.update(samplesPerConfiguration=100),
            lambda r: r['results'][0].update(seedLast=0),
            lambda r: r['results'][0].update(completed=333),
            lambda r: r['results'][0].update(snapshotRestorations=0),
            lambda r: r['results'][0].update(rejectedCommandProbes=0),
        ]:
            reports = self.reports()
            mutate(reports[0])
            with self.assertRaises(ValueError):
                campaign.verify(reports)

    def test_missing_typed_events_and_team_victory_fail(self):
        reports = self.reports()
        reports[0]['results'][0]['eventCounts']['GameCompleted'] = 0
        with self.assertRaisesRegex(ValueError, 'GameCompleted'):
            campaign.verify(reports)
        reports = self.reports()
        next(r for r in reports[0]['results'] if r['mode'] == 'teamUp')['eventCounts']['TeamWon'] = 333
        with self.assertRaisesRegex(ValueError, 'team victories'):
            campaign.verify(reports)

    def test_old_consistent_evidence_must_match_checkout(self):
        with self.assertRaisesRegex(ValueError, 'checked-out source'):
            campaign.verify(self.reports(), expected_identity=('d' * 40, 'b' * 40, 'c' * 40))

    def test_campaign_threshold_cannot_be_waived_by_success_status(self):
        with self.assertRaisesRegex(ValueError, 'below required'):
            campaign.verify(self.reports(), minimum=100201)


if __name__ == '__main__':
    unittest.main()
