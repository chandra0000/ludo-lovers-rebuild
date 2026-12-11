# iOS shared startup deadline correction — 2026-12-11

## Problem and correction

Source: `899fcaabb7586a4976a50ec8b6fa77c66bfdd3cc`.
PR #134 introduced an unnecessary 30-second partition within the existing
60-second native-launch plus VM-readiness deadline. PR #132 run
[48775525376](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48775525376)
installed the app, then failed at that new native-launch partition.
That log proves the partition was reached; it does not prove the real launch
would have completed within the combined deadline.

Native launch now receives the remaining shared deadline. VM readiness receives
only what remains after the validated positive bundle-specific PID receipt.
The overall 60-second limit, install deadline, integration-test deadlines, PID
validation, diagnostic preservation, and cleanup are unchanged. No app code,
artwork, rules, runner configuration, or release gate changes.

## Verification

- New deterministic regression fails on the previous implementation: simulated
  native launch needs 40 seconds but receives only 30.
- Corrected regression succeeds at 41 seconds total (40 native plus 1 VM).
- Existing regression still rejects 25-second launch followed by absent VM
  precisely at the shared 60-second deadline.
- All 62 Python host tests pass; `git diff --check` passes.
- Native simulator verification is pending the fresh PR workflow. Mocked time
  proves budget accounting, not installed-app startup acceptance.

## Separate outstanding failures

Main run 48775024975 failed during simulator installation, before launch.
PR #132 Android checkpoint 48776370301 exceeded the combined local-mode test
180-second limit, followed by teardown assertions. Neither is corrected or
reclassified by this change. Storage recovery remains unmerged pending fresh
acceptance. Physical-device, production GPU/performance and owner visual gates
remain open.
