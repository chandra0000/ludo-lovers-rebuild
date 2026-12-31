# Phase 3 — navigation and shared local settings

This is Phase 3 of the current eight-phase plan (navigation/settings), not the historical four-phase engine-verification document.

## Integrated baseline

At the owner's explicit request, PR #147 merged as d5be125ff2a047376bea955bad0e9e6ea2d0eab6. PR #148 was refreshed with a normal merge from that main, then merged as fbd8fb9381e673946cc242a36663217d06797382. The refreshed candidate passed all 883 Flutter tests, strict analysis, Android builds/normal-APK recovery and the 100,200-match campaign. Its complete tree equals integrated main: 212c050b3dbe229f26ee41dcdbc8c150acfc8838.

Installed iOS still failed before application installation at the simulator inventory/service-readiness stage. Merging at the owner's request did not waive this release gate. No stale branch, helper preparation branch or unrelated work was merged.

## Live application behavior

The lobby header exposes Settings with a 48dp target. The royal settings page reuses the existing device-local sound, haptic and reduced-motion preferences, rather than introducing new keys or a second settings implementation. Defaults remain sound off, haptics on and reduced motion off; system reduced motion takes priority.

Players & computer opens the existing setup for names and next-match AI difficulty. It respects the lobby's saved-data readiness gate. Rules & help, the optional quick-start guide, licenses and factual on-device storage information are available through real routes. The guide returns to its caller rather than constructing another lobby.

AppRouteCoordinator is the unchanged route-exclusion behavior moved from its lobby-only name/location. Home and Settings each own a coordinator so competing destinations cannot stack, return releases the guard, and disposed callbacks do nothing. Home retains its own storage reload on return.

The existing match feedback sheet wraps the same controls. Match preferences enqueue immediately at shared storage rather than deferring older writes in a screen-local queue. UI state, dice, AI, MatchSession and gameplay commands are unchanged.

## Confirmed storage regressions

Five cases failed on the combined baseline before production edits:
- false/throwing native save leaves optimistic cache ahead of durable storage (two cases);
- false/throwing corrupt-setting cleanup hides failure or leaves stale cache (two cases);
- slow older save overwrites a newer screen preference (one case).

FeedbackPreferencesStore and SavedMatchStore now share one extracted PreferencesOperationQueue: feedback reload cannot replace a match's optimistic cache while its native write is pending. The match writer-generation/clear protections are unchanged. The queue releases idle futures; feedback writes/cleanup check acknowledgements and reload cache after failures. Malformed cleanup removes only feedback data. Saved matches, names and unrelated settings remain intact. This is not a claim of filesystem fsync or power-loss transaction safety.

FeedbackSettingsController owns presentation state, retry/error outcomes and listener disposal. Changes cannot overwrite unread settings after load failure. Old completion/errors cannot replace a newer outcome. “Saved” appears only after a successful write, not merely because defaults loaded.

A sixth targeted reproduction on the initial Phase 3 checkpoint exposed that feedback reload could replace an acknowledged v1 match with stale v0 cache. The complete suite also caught stale mode/player-count reads. The shared queue corrects this without relaxing the existing match/mode assertions; its regression checks both the exact restored snapshot and absence of reload during a native write. These were caught before merging Phase 3.

## Responsive and visual acceptance

Real bundled Cinzel/Nunito and SDK icons are loaded for captures at 320x640, 360x800, 393x873 and 430x932, each with 100% and 200% system text scaling plus top/bottom safe-area padding. New captures use settings-top-* and settings-help-* in test-artifacts/acceptance; existing CI uploads these automatically.

Initial 200% inspection found an awkward heading break and excessive decorative spacing. At enlarged text the header uses its full width, decorative list icons/tagline are removed, and content scrolls intentionally. No system text cap or shrunken interaction targets is introduced. Main match composition and calibrated board overlays are unchanged.

## Verification and evidence ownership

The five baseline reproductions passed after correction. Initial focused checks passed 47 cases including architecture, controller, storage and render/navigation coverage; a later 29-case settings/feedback run also passed. Further shared installed-fixture and destination acceptance was then added; final complete-suite/CI counts belong to the revision-specific PR ledger, not these preliminary counts.

The existing installed Android/iOS navigation harness calls the same tested settings round-trip. It asserts preference persistence, returns through nested Help, restores preferences before gameplay, and preserves the lobby instance. Native captures are named native-app-settings and native-app-settings-help. This integration harness uses its existing mock preference fixture; normal APK process-death acceptance remains a separate native-preference gate.

Reproduce from apps/mobile with Flutter 3.35.7 / Dart 3.9.2:

```sh
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test tool integration_test test_driver
flutter analyze --fatal-infos
flutter test test/feedback_preferences_recovery_test.dart test/feedback_settings_controller_test.dart test/settings_navigation_test.dart test/match_feedback_settings_test.dart
flutter test --reporter expanded
```

Cloud root/workspace/tmp remains EROFS. A fresh Git checkout and copied pinned Flutter/Pub caches under writable RAM permit local execution. Existing workspace edits were preserved. GitHub Actions remains unchanged and runs the normal required checks.

## Remaining gates and next phase

Phase 3 code is implemented; final CI, installed captures and release/device acceptance must be reported individually. No board/logo asset, engine rule, random-stream algorithm, save schema, mode availability or release gate changed.

Language selection/localization belongs to Phase 4. No nonfunctional music, account, online chat or privacy-policy placeholder was added. Product-approved privacy disclosures, physical TalkBack/VoiceOver, hardware profile/release measurements, installed iOS readiness, production signing and owner visual acceptance remain open. This increment does not establish 9.5/10 or commercial release approval.
