# Lobby navigation and architecture hardening

Baseline main: `227f20d353da1a729fb91a747a736d8e84bf69a7`.
Branch: `refactor/navigation-boundaries`.

## Problems reproduced before production edits

- Five widget scenarios demonstrated duplicate lobby routes: setup twice, mode
  selection twice, Help twice, setup followed by onboarding, and onboarding
  followed by mode selection. Each expected the lobby plus one child, but
  observed three pushed routes. Independent per-action flags did not coordinate
  different destinations, and several actions had no guard at all.
- A parsed production dependency graph identified exactly one import cycle:
  Home → onboarding → Home. Onboarding's fallback constructed another lobby;
  actual startup already goes directly to Home and the live guide entry already
  supplies a return callback.
- The old engine check used a regular expression and allowed every `dart:`
  library. It could miss conditional branches and did not reject `dart:ui`.

## Implemented

`HomeRouteCoordinator` owns one pending lobby destination. Setup, mode selection,
resume, discard, onboarding and Help share it. The guard releases on completion
or exception and rejects late actions after disposal. Home retains Navigator
ownership and checks `mounted` before reloading storage on return. Existing
storage readiness, retry behavior and mode gates are retained.

Onboarding now requires an explicit completion callback. It presents its steps
and reports completion; it cannot construct Home or reset the parent lobby.
Startup, saved matches, names, persistence keys, optional onboarding and the
existing failure/exit UI are unchanged. The app-level completion test now enters
the guide through the real lobby rather than depending on the deleted fallback.

Architecture tests parse Dart directives with development-only analyzer 7.7.1,
compatible with the pinned toolchain. No existing locked dependency version was
changed. Checks cover canonical domain/application boundaries and cycles across
production imports/exports, including conditional branches and self-package
URIs. Negative fixtures cover Flutter/Flame conditional dependencies, `dart:ui`,
parts and path escapes. Comments/string contents do not create dependencies;
part ownership does not create a false reverse import cycle.

This is a directive graph, not a resolved gameplay-command authority audit.
It does not prove that presentation cannot invoke an otherwise permitted API,
nor does it finish the separate presenter relocation/controller extraction work.

## Verification

- Sixteen current Flutter screenshot pairs: lobby plus three guide steps at
  320×640, 360×800, 393×873 and 430×932. Real bundled Cinzel/Nunito and SDK icons
  loaded. **Zero differing RGBA pixels across all pairs.** Representative saved
  lobby and compact guide PNGs were opened and inspected. These are widget
  captures, not installed/physical-device screenshots or a fresh design approval.
- Baseline capture source `f984d3676644cb00dd8e7267a133cea77d09e29f` has exactly
  the same complete tree as baseline main. See the machine-readable
  [comparison receipt](evidence/navigation-parity-2026-12-14.json).
- Focused architecture/navigation/onboarding/app suite: 60 tests passed before
  adding two further competing discard-action cases. All seven reentrancy cases
  and four capture cases then passed together (11 tests).
- Strict format: 246 files unchanged. Fatal-info analysis: no issues.
- Complete-suite and current CI outcomes belong in the PR's revision-specific
  validation ledger; an unfinished or failed job is never a pass.

Reproduce from `apps/mobile` with Flutter 3.35.7:

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test tool integration_test test_driver
flutter analyze --fatal-infos
flutter test test/home_navigation_reentrancy_test.dart test/home_route_coordinator_test.dart test/engine_architecture_boundary_test.dart test/navigation_onboarding_test.dart
flutter test --reporter expanded
flutter test --dart-define=UX_CAPTURE_LABEL=after test/navigation_ux_capture_test.dart
```

## Remaining work toward 9.0

These changes close specific navigation/architecture gaps, not the commercial
release gate or a measured 9.0 score. Continue with resolved command-authority
guards and presenter boundaries, small parity-tested MatchScreen extractions,
reviewed localization/settings, native accessibility and usability checks, and
physical profile/release measurements. Preserve the approved screen composition
until actual user evidence justifies a design change. Existing iOS simulator
installation-service failure, physical-device/default-GPU acceptance, signing,
privacy and owner visual acceptance remain separate release gates.

No gameplay rules, MatchSession behavior, RNG, board coordinates, artwork,
fonts, released modes or saved-match schema were modified by this increment.
