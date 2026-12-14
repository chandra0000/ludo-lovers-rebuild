# Phase 1 architecture implementation

Baseline main: `72c797d6e43e2d66981f9b6bd3d7c21e42696ded`.
Branch: `refactor/match-authority-boundaries`.

## Changes

1. Relocate/rename the Riverpod presentation adapter from the misleading
   `features/game/domain/ludo_turn_engine.dart` to
   `src/features/match/match_turn_presenter.dart`. Preserve every transition and
   public phase value; persisted domain/save data does not contain these types.
2. Reuse the unused MatchController constructor helper as one pure
   `MatchCommandFactory`. Both human/controller builders and the seeded AI policy
   delegate metadata construction to it. IDs, actors, versions, RNG algorithms,
   roll values and rejection behavior remain unchanged. The factory never
   validates rules or executes a command.
3. Extract board/overlay rendering, dice dock rendering and status projection
   from MatchScreen. Its size falls from 970 to 812 lines, while route/lifecycle,
   animation ownership, feedback and persistence remain with their existing
   owners. Existing turn, animation, persistence and result components are reused.
4. Strengthen automated architecture guards: resolved authority calls/tear-offs,
   command constructors including tear-offs, aliases/dynamic receivers, canonical
   domain placement, part ownership, missing imports, storage backedges, read-only
   view dependencies, public authority type uniqueness and import cycles.

## Important behavior contracts

- MatchSession remains the only live local command authority. Pure AI candidate
  simulation stays allowed in its canonical domain policy; it does not consume
  live command IDs or mutate a session. Typed presentation callbacks are allowed.
- No rules, current@1 defaults, geometry, artwork, fonts, saved schemas, player
  roster, random-sequence behavior, dice/movement timing or released modes change.
- Board frame projection runs at every animation tick. Capture metadata changes
  during movement without a parent setState; snapshotting it only at parent build
  would freeze shake/landing feedback. A new regression specifically changes
  frame data and repaints without rebuilding the owner, asserting fresh game,
  landing sequence/plan, celebration and translation.
- Renderer widgets borrow existing animation controllers/UI key registry and
  dispatch typed callbacks. They do not create clocks, sessions or storage.
- Existing #144 immutable AI metadata and #145 lobby navigation fixes are retained.

## Verification evidence

The new production architecture acceptance checks failed before production edits:
seven duplicate command-construction locations, the old presenter's direct
dispatch outside the approved presentation path, and misplaced domain code.
Negative fixtures passed, including 11 forbidden alias/tear-off/dynamic/implicit
receiver/constructor references with legitimate typed callbacks retained.

The resolved-analysis harness explicitly locates the pinned Dart SDK from the
Flutter package configuration, because flutter_tester's executable directory is
not a Dart SDK. Temporary negative fixtures are cleaned up even if context
creation fails. Initial harness setup errors are not application defects.

- Authority/factory/controller/AI/snappy contracts: 41 tests passed.
- Render projection, responsive match/mode captures, accepted event plans,
  celebrations and protected home-lane landing regressions: 32 tests passed.
- Strict format: 253 files unchanged. Fatal-info analysis: no issues.
- Fresh real-font before/after captures: 17 pairs, zero differing RGBA pixels.
  Includes four required phone viewports, six extended safe-area/DPR layouts,
  FFA/1v1/computer/Team-Up and local chat/reactions. Representative source and
  candidate match/Team-Up PNGs were opened and inspected. See the
  [comparison receipt](evidence/phase1-render-parity-2026-12-14.json).

Full-suite, installed Android, deterministic campaign, platform build and CI
conclusions must be recorded for the reviewed PR head before integration. Pending
jobs are not passes. Widget captures do not establish physical-device acceptance.

## Reproduce

From `apps/mobile`, pinned Flutter 3.35.7 / Dart 3.9.2:

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test tool integration_test test_driver
flutter analyze --fatal-infos
flutter test test/command_authority_architecture_test.dart test/engine_architecture_boundary_test.dart test/match_command_factory_test.dart
flutter test test/match_render_projection_test.dart test/integrated_match_presentation_test.dart test/royal_mode_capture_test.dart
flutter test --reporter expanded
```

## Acceptance limits

Phase 1 is architecture hardening, not a 9.5 score or a release approval. Direct
member/dependency guards cannot certify all possible semantic duplication, future
code generation, online authorization or runtime security. No complete rewrite
or unused-code purge was performed: active rendering references and historical
benchmark/calibration surfaces must not be deleted merely because they are not
the live match screen.

Installed iOS service readiness remains a separately tracked blocker until a
fresh healthy runtime passes. Physical Android/iPhone, default-GPU performance,
native accessibility, signing/privacy and owner visual gates remain open.
No new gameplay recording or physical performance result is claimed here.
