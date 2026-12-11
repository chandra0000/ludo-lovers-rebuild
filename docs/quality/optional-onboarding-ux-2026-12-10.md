# Optional quick-start onboarding and lobby navigation

## Source and decisions

Base: main `784b0a365bbdc24eea762b46ee8f07ac22b3c675`, Flutter 3.35.7 / Dart 3.9.2.
The current startup implementation and `first launch goes straight from splash to
Play Now` regression are authoritative: retain direct-to-lobby startup. Older
branding notes describing automatic first-run onboarding are historical; this
increment makes the existing tutorial optional and replayable, not mandatory.
No splash delay, account requirement or mode-availability change is introduced.
The lobby header uses the full width at enlarged text sizes; mode cards stack
before their labels can split mid-word. Play Now uses the approved Nunito800
18sp starting size, retains its56dp minimum height and stays above the fold.
No system font scale is capped.

The existing royal match design, approved board/logo, profile composition,
MatchSession, rules, geometry, saves and AI remain unchanged. This branch does not
include blocked126/127 or duplicate127's longer Rules & Help reference. Both the
quick guide and that reference should remain when the independent work is integrated.

## Research before implementation

Retrieved from official sources on 10 December 2026:

- [Apple onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding),
  including the [published documentation data](https://developer.apple.com/tutorials/data/design/human-interface-guidelines/onboarding.json):
  keep onboarding fast, optional and easy to revisit; postpone nonessential setup.
- [Android navigation principles](https://developer.android.com/guide/navigation/principles):
  retain a consistent start destination and predictable Back navigation.
- [Flutter accessibility](https://docs.flutter.dev/ui/accessibility-and-internationalization/accessibility):
  minimum 48-pixel targets, suggested4.5:1 contrast, meaningful labels and usable large text.

The attempted Material3 navigation-overview URL returned404; it is not used as
supporting evidence. These sources guide this design, not certification of the
app or an independently measured competitive benchmark. No competitor artwork
or proprietary implementation was copied. Connected Supabase projects are empty;
local play requires no account, and no backend resources were changed.

## Fresh flow review and implementation

1. **Lobby — improved discovery.** Fresh baseline captures show the existing
   Play Now and mode controls but no route to the tutorial. Add a secondary
   Quick start guide action below Play Now. Reuse RoyalBackdrop instead of a
   separate brown/black lobby gradient. Existing play, setup, saved-resume,
   profile and mode actions retain their behavior and keys.
2. **Guide — improved reading and control.** Use the existing approved logo,
   Cinzel/Nunito typography and royal backdrop. Three concise steps explain local
   play, player setup and direct pawn interaction without engineering terminology.
   Visible step counts expose live semantics. Back returns to the lobby from
   step1 or to the preceding step afterward; Skip and Get Started return to the
   same lobby instance. System Back pops the route normally. Reduced motion
   changes pages without a transition.
3. **Return/setup — improved recovery.** Replaying the guide never stacks a new
   Home route or resets names/match saves. Only `onboarding_completed_v1` is written,
   retaining the existing key and skip/completion semantics. Duplicate completion
   taps and repeated guide-route activations are guarded. Rejected, thrown or8-second-unconfirmed writes expose retry
   and Return to lobby; no endless saving state. Late completion after disposal
   cannot navigate or update a disposed widget. A timeout does not cancel an
   underlying platform write, so the fallback does not promise cancellation.

The initial enlarged-text review exposed broken words in long Cinzel headings.
Short action headings and reduced decorative space address that without capping
TextScaler, shrinking functional fonts, or modifying the font assets. Content can
scroll intentionally when accessibility constraints require it; primary controls
remain outside the page's scrollable content.

## Screenshots and reproducibility

Captures use the real Flutter widgets with bundled Cinzel/Nunito, Material icons
and installed emoji fallback. They are widget-rendered evidence, not installed
Android/iOS or physical-device screenshots. No generated mockups or retouching.

Baseline production widgets were captured before editing at all four sizes.
Because the old tutorial had no lobby entry, baseline tutorial captures explicitly
push the existing widget from the test harness; they do not prove an old live route.
The new interaction suite uses the real lobby button, separately from the capture
harness, and proves return to the same Home state and preservation of stored data.
The existing installed navigation harness now opens that same button, captures
`native-quick-start-guide`, visits Next/Back/Skip, then continues its original
match-entry cycles. Original native deadlines and required screenshots remain;
new installed results must pass before they are called verified.

- Normal: `ux-after-home-{width}x{height}.png` and
  `ux-after-guide-{step}-{width}x{height}.png`.
- Enlarged: `ux-after-home-large-{width}x{height}.png` and
  `ux-after-guide-{step}-large-{width}x{height}.png`.
- Baseline local evidence uses the corresponding `ux-before-*` names.

Sizes:320×640,360×800,393×873,430×932. The enlarged interaction matrix applies
100%,130%,150% and200% system text with 44px top / 34px bottom safe areas. Real-font screenshots were
inspected at standard and compact/enlarged sizes. Existing CI screenshot uploads
include the new `test-artifacts/acceptance/ux-*.png` files automatically.

From apps/mobile:

```sh
flutter test --no-pub test/navigation_onboarding_test.dart test/navigation_ux_capture_test.dart
flutter test --no-pub
flutter analyze --no-pub --fatal-infos
dart format --output=none --set-exit-if-changed .
```

For baseline reproduction, use a separate worktree at the recorded base, copy only
`navigation_ux_capture_test.dart` from this increment, and run it with
`--dart-define=UX_CAPTURE_LABEL=before`. The label only names outputs; it does not
switch the app to older or simulated UI.

## Validation and remaining gates

The 26 focused tests cover 16 viewport/text-scale cases, replay/back/setup
and saved-data preservation, labeled48dp targets, rejected/thrown writes, duplicate
taps/disposal, reduced motion/slow-write exit, repeated guide-route activation, and four capture cases. The complete
suite and fresh hosted build/installed checks are recorded in the PR handoff;
pending checks are not called successful. Existing app-test assertions changed
only for the intentionally shorter guide headings, retaining navigation/storage
assertions and direct-to-lobby startup verification.

Board SHA256: `094ecd06ca5bbd89b86912d9a6418455dbfb3721ec990839a084e2f8bfabd85d`.
Logo SHA256: `ba8aba9f3486fa01939bafca8bea6e74a6a99bf00861dab163d8224f7dfb9793`.
Dependencies, native branding, match UI, engine and mode gates are untouched.

Owner visual approval, physical TalkBack/VoiceOver, physical-device performance,
localization and store readiness remain separate. No production-ready or9/10
claim follows from widget tests or this incremental visual improvement.

## Forward integration and installed-stage diagnostics — 11 December

PR133 merged into main as664737ae31247922e138b397ba7dbc255dbf86cb after all five
exact-head checks passed. Its actual merge treee77c59911f0305680f706a4e0d687eb95b463259
matches the preflight/reviewed tree. This forward integration retains that
confirmation/accessibility fix alongside all130 guide/lobby improvements.
No approved asset, geometry, rule, save or mode behavior changes.

Issue131 remains unresolved. Add LUDO_MODE_STAGE JSON lines to the existing shared
installed/widget navigation scenario: mode/player-count identity, phase start,
completion/failure, monotonic elapsed time and operation duration. Trace taps,
board readiness, initial storage read, screenshots and restart confirmation.
Messages contain fixed QA case/action identifiers, not display names or saved
snapshots. A failed phase is rethrown; tracing does not skip assertions or continue
after a failed capture. No waits, retries, timeouts, scenarios or required PNGs
are added/removed. The new regression verifies a failed capture is logged and
prevents a later roll. Future failures can be correlated with these stage lines
without assuming an app or infrastructure root cause.

The resulting integrated revision requires fresh local and hosted checks. Earlier
passes/failures remain historical evidence; no current131 fix is claimed merely
from adding diagnostics or merging another validated feature.

## Observable navigation readiness experiment

The4c5 candidate's new trace proves aggregate progress rather than a single stuck
board operation: local2=40.711s, local3=37.037s, Classic2=40.365s, Quick3=34.825s.
Team Up starts at153.758s and reaches exit confirmation177.550s before the180s
deadline. Five mode screenshots take25.899s combined. The old SDK success footer
is still rejected by the outer harness. Screenshots are partial evidence, not a
passing complete matrix or a physical-device performance measurement.

This follow-up replaces the earlier diagnostic-only revision's global
pumpAndSettle waits with route-and-scroll readiness. A test-only NavigatorObserver
tracks forward/reverse route transitions; visible Scrollable positions must stop,
and both conditions remain stable for two normal16ms frames. The existing10s
per-wait bound remains. Decorative effects continue running and no application
animation duration or reduced-motion preference is changed. Tests explicitly
verify forward/reverse completion, scroll completion, continuing decoration and
failure at the unchanged10s bound.

Replace the fixed2s post-roll sleep with a bounded actual readiness check:
all local fixture seats are asserted human, the production dice control must
advertise that it can roll again after resolution, and the persisted authoritative
state version must advance. Restart is not requested until those conditions hold.
This strengthens roll acceptance checks rather than skipping animations or moves.
All mode, restart, resume, AI-preference and screenshot cases remain.

Main's verified134 launcher change is incorporated through forward merge, retaining
both histories and all production UI. Only test waiting/diagnostics change beyond
that merge. The controlled Android variable is fixture readiness; runtime speed
improvement is not claimed before a fresh installed run proves it. A failure
remains a failure; no deadline increase or required-case removal is allowed.
