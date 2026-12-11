# Repository scorecard and accessible match confirmations

## Scope and verified source

Main reviewed: `784b0a365bbdc24eea762b46ee8f07ac22b3c675`. Main has not advanced.
PR130 is the latest optional-guide/royal-lobby work; PR132 adds lobby storage
recovery. They remain unmerged. This independent branch changes the match-dialog
file that is byte-identical on main,130 and132. It does not replace their UI,
retarget their branches, silently merge them or roll back their improvements.
Exact-main hosted checks are green: foundation48453990268, dependency security
48453989999, platform48453990013 and Android checkpoint48453990071. Current
branch132's later iOS install timeout is not attributed to main's application.
It remains a fresh-revision integration blocker with unproven underlying cause.
No AGENTS.md was found in the repository/workspace instruction locations.
Architecture, handbook, testing instructions and existing release reports were read.

## Individual provisional scores

Scores describe reviewed main and evidence quality, not unmerged intentions or
measured parity with Ludo King. Targets9.0–9.5 remain unachieved. Engineering7.0/10;
commercial readiness5.5/10. These summaries are judgments, not arithmetic averages.

| Category | /10 | Reason and next gate |
| --- | ---: | --- |
| Architecture | 8.0 | Pure boundaries/controllers; large orchestration files still need careful extraction |
| Deterministic engine | 8.5 | Commands, profiles/replay and seeded tests; longer physical lifecycle acceptance |
| Gameplay correctness | 8.0 | Strong automated rules; current installed matrix remains incomplete |
| Local modes/product | 7.5 | Opposite2/configured3/4 and AI; distinguish previews and public gates |
| UI/UX | 7.5 | Approved royal composition; confirmation inconsistency fixed only in this PR |
| Board fidelity | 9.0 | Preserved artwork/geometry tests; final owner/device acceptance open |
| Animation/game feel | 7.0 | Real motion exists; hardware GPU/jank evidence incomplete |
| Accessibility | 6.5 | Scaling/semantics coverage; physical screen-reader audit and complete contrast review |
| Navigation/onboarding | 6.0 | Optional guide130 not yet integrated; consistent dialogs need this increment |
| Persistence | 8.0 | Snapshot migration/recovery;132's confirmed deletion/cache repair not on main |
| Performance assurance | 4.0 | Representative physical profile/release frame/memory/soak measurements missing |
| Security assurance | 6.5 | Scoped advisory/pinning checks; not full native/history/backend security acceptance |
| CI/CD | 7.0 | Broad gates; iOS install and Android combined-mode failures impede integration |
| Android readiness | 7.0 | Builds/emulator evidence; physical hardware and production signing/store gates |
| iOS readiness | 5.5 | Build evidence; current installed acceptance can fail before launch |
| Online readiness | 2.0 | Overlapping draft90/94 need one accepted deployed authority, Auth/RLS/abuse tests |

## Research and audit method

Read official [Flutter accessibility guidance](https://docs.flutter.dev/ui/accessibility-and-internationalization/accessibility)
and [Apple alert guidance](https://developer.apple.com/design/human-interface-guidelines/alerts),
including its [published documentation data](https://developer.apple.com/tutorials/data/design/human-interface-guidelines/alerts.json).
Flutter recommends48px targets, intelligible semantics, usable scaling and4.5:1
normal-text contrast guidance. Apple recommends succinct, specific alert headings,
clear action verbs and safe cancellation for irreversible operations. These guide
this increment; they do not certify app-wide WCAG or competitor parity.

The available Product Design audit framework guided the bounded step review;
its context preflight found no saved context. The shared critical-overrides
reference could not be loaded, so this is a repository/Flutter evidence review,
not a claim that the complete plugin workflow was executed. Cloud runtime guidance
was read and the selected environment verified. No canvas or mock redesign was needed.

Capture tool: repository Flutter widget screenshot harness, production
MatchDialogs and real application theme. It captures actual dialog rendering with
bundled Cinzel/Nunito and icons, not generated images. The background test button
is a harness to isolate the bounded dialogs; it is not a complete installed match
or a new/disconnected gameplay screen. Existing live MatchScreen regressions
separately verify exit/restart commands, save warnings, repeated taps and lifecycle.

## Step review and implementation

1. **Saved exit — inconsistency corrected.** Baseline capture shows purple controls
   and Roboto because a nested ThemeData.dark replaces the app theme. The new
   regression fails against that baseline: expectedNunito, actualRoboto. Remove
   the override and use inherited gold, Cinzel headings, Nunito functional text
   and configured48dp minimum controls. Preserve the saved-progress message and
   false/true/null navigation outcomes.
2. **Unconfirmed save exit — warning preserved.** Keep the explicit recovery-risk
   warning and Stay/Leave actions. Use scrollable content with visible actions,
   safe insets and uncapped system text scaling. No warning is replaced with a
   success claim; persistence and exit timing remain unchanged.
3. **Restart — consistent and usable.** Share the presentation helper, shorten
   headings to Leave match?/Restart match?, and provide stable restart/action keys.
   Keep the destructive-progress warning, Cancel/Restart and match reset semantics.
   A200% screenshot review rejected the initial three-line heading; final shorter
   headings reduce clutter without shrinking functional text or capping TextScaler.

All24 baseline screenshots were freshly captured before production edits and
inspected at representative normal/enlarged sizes. Final captures exercise all
three steps at320×640,360×800,393×873,430×932 with44/34px safe insets and100%/200%
text. They are widget evidence, not installed-device or owner visual approval.
The specified solid heading/background pair calculates13.08:1; ivory functional
text/background calculates17.08:1. These are narrow color-pair checks, not whole-
app contrast certification. Motion, native screen-reader behavior, physical input and whole-app contrast
cannot be approved from these PNGs alone.

## Verification and reproducibility

From apps/mobile, pinned Flutter3.35.7/Dart3.9.2:

```sh
dart format --output=none --set-exit-if-changed lib test tool integration_test test_driver
flutter analyze --no-pub --fatal-infos
flutter test --no-pub --reporter expanded test/match_confirmation_accessibility_test.dart test/match_exit_confirmation_test.dart test/match_restart_lifecycle_test.dart test/match_chrome_controls_test.dart
flutter test --no-pub --reporter expanded
python3 tool/verify_responsive_screenshots.py --premium-flows
```

For before captures, use the recorded base in an isolated worktree and copy only
the capture test, selecting `--dart-define=CONFIRMATION_CAPTURE_LABEL=before`.
The new branded-text regression intentionally fails on that base; select only
viewport cases to reproduce the baseline captures. The label changes output names
only, not app behavior. CI uploads final confirmation-after PNGs through its
existing screenshot-artifact upload. Exact counts, commits and CI links are in
this PR's handoff; pending checks must not be reported passed.

## Security receipt

Today's [OSV receipt](evidence/pub-advisories-2026-12-11.json) checks68 exact locked
hosted Pub packages with no known public advisories returned. Scope explicitly
excludes Flutter/native code, SDK, secrets, Git history and runtime authorization.
The immutable workflow-reference guard passes. No dependencies or SDK were changed;
SDK-incompatible104 and draft authority90/94 remain held for their own review.

## Ordered gap closure

| Priority | Gap | Action / acceptance |
| --- | --- | --- |
| P0 integration | iOS installs fail before app launch | Inspect stage and installer/guest evidence; justified correction and fresh installed pass; no blind retry/timeouts |
| P0 integration |131 Android combined-mode deadline | Diagnose actual stage cost; retain every scenario, screenshot and required assertions |
| P1 data UX |132 retry/acknowledgement recovery unmerged | Preserve130 then132 after applicable gates; retain guide and later127 help |
| P1 interaction | Confirmation theme/scaling mismatch | This focused implementation; require regression and screenshot review |
| P1 acceptance | Physical Android/iPhone GPU/performance/soak/accessibility | Document devices, builds, measurements and actual TalkBack/VoiceOver results |
| P1 global product | Localization/settings/privacy/store readiness | English/Hindi/Telugu resources, explicit owner privacy/contact/store/signing details |
| P1 online | Competing authority designs and unavailable backend acceptance | Reconcile90/94, accepted single server authority, then scoped Auth/RLS/replay/race/reconnect/load tests |
| P2 maintenance | Large files and historical documentation drift | Small behavior-preserving extraction, source-linked active status, retained historical receipts |

No merge, new gameplay recording, physical acceptance, store approval, online
service or9/9.5 production-ready verdict is implied by this PR.
