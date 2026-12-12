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
screenshot acknowledgements and every mode,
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

## Fresh native result and scenario isolation

Integrated revision `bc471ff50b89f43f236b2460a2399182ddd17756` still failed
[Android checkpoint48780917218](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48780917218)
at the aggregate180-second deadline while Team-Up was leaving after restart.
Polling reduction alone did not resolve native acceptance. Do not report it as
an application/runtime fix or ignore that failed run.

Register all six existing navigation cases as independent native tests, each
bounded to60seconds instead of sharing one180-second test. Each case starts
fresh preferences, runs the same production UI and retains its roll/restart/
resume or AI-difficulty assertions and mandatory screenshot. The shared helper
still runs all six for the four widget viewports. Six added regressions verify
that each isolated case actually executes, completes and requests its expected
capture. No case can be omitted from the native loop, which enumerates all cases.

This deliberately changes test granularity and gives independent scenarios their
own stricter bound. It does not retain the old aggregate180-second fixture gate.
The outer Android driver watchdog remains360seconds; the iOS driver remains
180seconds;
route10-second, screenshot acknowledgement10-second, capture15-second and
native startup/install deadlines are unchanged. No automatic retry, skipped
scenario, reduced-resolution capture or disabled production animation is added.
A genuinely slow individual case must fail60seconds; suite overrun still fails
at its existing driver limit. Fresh native evidence remains required.

Scenario isolation validation: all15 focused tests pass (six isolated cases,
four original combined viewport cases, four readiness checks and capture-failure
propagation), fatal-info analysis is clean and all62 host tests pass. Initial
analysis caught one required trailing comma; it was fixed and analysis rerun.
Native execution of this new registration is pending, not inherited from the
earlier revision's successful iOS or656-test receipts.
