# Installed navigation polling — 2026-12-11

## Evidence and scope

Base: `899fcaabb7586a4976a50ec8b6fa77c66bfdd3cc`.
PR #132 Android checkpoint
[48776370301](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48776370301)
exceeded the combined mode fixture's unchanged 180-second deadline. Stage traces
show progress through Team-Up resume at 179.466 seconds, not a proven permanent
application lock. Teardown assertions followed the timeout. The wrapper correctly
rejected failed test output despite Flutter driver exiting zero.

A focused regression reproduces excessive rendering in the test-only readiness
helper: a 500 ms route generates 33 transition builds when readiness polls every
16 ms. Poll active routes/scrolling at 100 ms, the standard pumpAndSettle cadence,
then require the same two stable 16 ms frames before returning. A completed route
must now need at most 12 transition builds in the deterministic regression.

Keep the actual route/scroll completion checks, the 10-second readiness deadline,
180-second combined test bound, screenshot acknowledgements and every mode,
roll, restart, saved-resume and remembered-difficulty assertion. Do not disable
production animations or change their duration. This is test orchestration,
not a production frame-rate optimization or proof of a runtime root cause.

## Validation and limits

- The new build-count regression fails before the change (33 exceeds 12).
- Existing forward/reverse route, continuing decoration, scroll geometry and
  stuck-route deadline checks remain in the suite.
- Five focused readiness/diagnostic tests and all four viewport mode-navigation
  tests pass locally. Strict Dart formatting (228 files), fatal-info analysis and
  all 61 host orchestration tests pass. Fresh hosted installed acceptance is
  required before calling the Android timeout resolved.
- A local test command initially referenced nonexistent
  `test/modes/mode_navigation_test.dart`; the actual matrix is
  `test/modes/local_mode_navigation_test.dart`. Preserve that failed invocation
  as an invocation error, not a passing suite.
- No artwork, engine, persistence, availability or owner/device gates change.
