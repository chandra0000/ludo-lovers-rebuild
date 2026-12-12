#!/usr/bin/env python3
"""Fail closed unless every disjoint engine shard proves the complete campaign."""
import argparse
import json
import subprocess
from pathlib import Path

CONFIGURATIONS = {(mode, count, level)
                  for mode, counts in [('compatibility', (2, 3, 4)),
                                       ('classic', (2, 3, 4)),
                                       ('quick', (2, 3, 4)), ('teamUp', (4,))]
                  for count in counts for level in ('easy', 'medium', 'hard')}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify(reports, shards=10, samples=334, seed_base=20261212, minimum=100000, expected_identity=None):
    require(len(reports) == shards, 'Missing or extra shard reports')
    contexts = set()
    ranges = set()
    completed = replays = probes = restores = 0
    events = {}
    for report in reports:
        require(report.get('status') == 'passed' and report.get('schemaVersion') == 2,
                'Failed or unsupported shard report')
        context = tuple(report.get(key) for key in
                        ('sourceCommit', 'applicationLibTree', 'runnerBlob', 'runtime'))
        require(all(isinstance(v, str) and v for v in context), 'Missing source/runtime identity')
        require(all(len(v) == 40 and all(c in '0123456789abcdef' for c in v)
                    for v in context[:3]), 'Invalid source identity')
        if expected_identity is not None:
            require(context[:3] == expected_identity, 'Evidence does not match checked-out source')
        contexts.add(context)
        require(report.get('samplesPerConfiguration') == samples, 'Wrong sample count')
        require(report.get('maxRollsPerMatch') == 10000, 'Changed match cap')
        first = report.get('seedBase')
        require(type(first) is int and first in
                {seed_base + i * samples for i in range(shards)}, 'Unexpected seed range')
        require(first not in ranges, 'Overlapping or duplicate seed range')
        ranges.add(first)
        rows = report.get('results', [])
        require(len(rows) == len(CONFIGURATIONS), 'Incomplete configuration coverage')
        seen = set()
        for row in rows:
            key = (row.get('mode'), row.get('players'), row.get('difficulty'))
            require(key in CONFIGURATIONS and key not in seen, 'Wrong or repeated configuration')
            seen.add(key)
            require(row.get('seedFirst') == first and
                    row.get('seedLast') == first + samples - 1, 'Incorrect case seed range')
            require(row.get('completed') == samples, 'Unfinished configuration')
            require(type(row.get('snapshotRestorations')) is int and
                    row['snapshotRestorations'] > 0, 'Missing restoration probes')
            require(type(row.get('rejectedCommandProbes')) is int and
                    row['rejectedCommandProbes'] > 0, 'Missing rejection probes')
            restores += row['snapshotRestorations']
            probes += row['rejectedCommandProbes']
            counts = row.get('eventCounts', {})
            require(isinstance(counts, dict), 'Missing typed event counts')
            for event, count in counts.items():
                require(type(count) is int and count >= 0, 'Invalid event count')
                events[event] = events.get(event, 0) + count
            for event in ('DiceRolled', 'PawnMoved', 'PawnFinished', 'GameCompleted'):
                require(counts.get(event, 0) >= samples, f'Missing {event} coverage')
            require(counts.get('GameCompleted') == samples, 'Repeated victory events')
            if key[0] == 'teamUp':
                require(counts.get('TeamWon') == samples, 'Missing team victories')
        expected = samples * len(CONFIGURATIONS)
        require(report.get('completedMatches') == expected and
                report.get('replayedMatches') == len(CONFIGURATIONS) and
                report.get('totalExecutedMatches') == expected + len(CONFIGURATIONS),
                'Shard total disagrees with case evidence')
        completed += expected
        replays += report['replayedMatches']
    require(len(contexts) == 1, 'Mixed source commits, runner code or SDKs')
    require(completed >= minimum, 'Campaign below required match count')
    for event in ('PawnCaptured', 'TeamPawnCaptured', 'TeamStackPriorityChanged',
                  'TeamTurnTransferred', 'ExtraTurnGranted', 'ConsecutiveSixPenalty'):
        require(events.get(event, 0) > 0, f'No campaign coverage for {event}')
    source, lib, runner, runtime = contexts.pop()
    return dict(status='passed', sourceCommit=source, applicationLibTree=lib,
                runnerBlob=runner, runtime=runtime, shards=shards,
                configurations=len(CONFIGURATIONS), completedMatches=completed,
                replayedMatches=replays, totalExecutedMatches=completed + replays,
                seedFirst=seed_base, seedLast=seed_base + shards * samples - 1,
                snapshotRestorations=restores, rejectedCommandProbes=probes,
                eventCounts=events, physicalDevice=False)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--directory', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    try:
        reports = [json.loads(p.read_text()) for p in
                   sorted(args.directory.glob('engine-shard-*.json'))]
        root = Path(__file__).resolve().parents[2]
        def git(*arguments):
            return subprocess.check_output(['git', '-C', str(root), *arguments], text=True).strip()
        expected = (git('rev-parse', 'HEAD'),
                    git('rev-parse', 'HEAD:apps/mobile/lib'),
                    git('hash-object', 'apps/mobile/tool/production_gameplay_simulation.dart'))
        result = verify(reports, expected_identity=expected)
    except (ValueError, OSError, TypeError, subprocess.SubprocessError) as error:
        result = dict(status='failed', failure=str(error))
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps(result))
    return 0 if result['status'] == 'passed' else 1


if __name__ == '__main__':
    raise SystemExit(main())
