# Local match recovery reliability

Source baseline: `f9dc4fe193edfa203af5cc1b947f9415da68d614`.
Branch: `fix/local-recovery-reliability`.

## Confirmed defects and corrections

1. Corrupt saved-match cleanup called the preferences removal API directly.
   That API updates its cache before native acknowledgement. A false result
   silently appeared successful; a thrown error left a misleading empty cache
   on retry. Loading now uses the existing acknowledgement-checked `clear()`
   operation, which reloads native state on failure. The existing home storage
   error/retry flow consequently remains active until cleanup succeeds.
2. A same-State rebuild could change `MatchScreen.widget` seed/difficulty while
   the existing turn coordinator retained its original configuration. Saving
   then recorded configuration different from the running match. The match
   now retains seed/difficulty alongside its already immutable AI seat roster,
   and consistently uses those values for coordination, randomness and saves.

No saved schema, storage key, rule profile, AI scoring, gameplay command,
geometry, artwork, player identity or mode availability changed.

## Regression evidence

Tests were added before production edits. All 16 defect reproductions failed
against the baseline production code for the expected assertions, then passed
after the corrections. The focused storage/configuration run passed 22 tests.

An additional 20 widget cases cover compatibility, Classic and Quick at
2/3/4 players, plus Team-Up at 4 players. Each restores an accepted AI roll
through the real saved-match codec/store, suspends before its move/pass,
verifies no state advancement while paused, resumes, and repeatedly cycles
pause/resume. Final state must match a production seeded-AI decision executed
through `MatchSession`: exactly one new accepted command, no human reroll,
correct next seat and retained AI configuration. These and the existing
persistence queue/coordinator checks passed together: 25 tests.

The storage tests model separate native durable state and plugin cache. They
cover wrong preference types, malformed JSON and invalid AI seats, both false
and thrown cleanup failures, successful retry, preservation of names/unrelated
settings, and subsequent valid save/load.

## Reproduce

From `apps/mobile`, using pinned Flutter 3.35.7 / Dart 3.9.2:

```sh
dart format --output=none --set-exit-if-changed lib test tool integration_test test_driver
flutter analyze --fatal-infos
flutter test --reporter expanded
flutter test test/corrupt_save_cleanup_recovery_test.dart test/local_match_configuration_recovery_test.dart test/local_mode_pending_ai_recovery_test.dart
```

The new tests use bounded pumps, real production presentation/coordinator code,
and test-only preference/roll injection. They do not shorten production timing
or use unrestricted `pumpAndSettle`.

## Acceptance limits and next increments

These fixes and widget checks do not prove physical-device durability, arbitrary
process-death safety, GPU performance or iOS runtime acceptance. Fresh CI,
normal-APK process recovery and platform build results must be checked for the
reviewed head. No visual or production release gate is cleared by this patch.

Next scoped investigations: fresh-match seed initialization; explicit RNG
continuation semantics after restore; durability across overlapping screen
lifetimes and slow writes; physical-device interruption/low-storage checks;
and supported-mode installed acceptance. Preserve existing randomness/rules
until any change has a compatibility decision and deterministic regression
coverage. The prior iOS simulator readiness blocker remains a separate gate.
