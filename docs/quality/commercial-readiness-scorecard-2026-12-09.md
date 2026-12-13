# Commercial readiness and next product increment

## Scope and rating

Rated main: `d827493dd7c350e8f3cd8fee0adf73e9bed81d85`.
Scores are provisional engineering/product review judgments, not percentages,
store approval, owner visual acceptance or a measured comparison with Ludo King.
Unmerged improvements do not raise the main-branch scores.

**Repository quality: 6.5/10. Commercial release readiness: 4.5/10.**

| Category | /10 | Evidence and limit |
| --- | --- | --- |
| Architecture | 8.0 | Pure MatchSession boundary and extracted presentation; MatchScreen remains969 lines in the reviewed candidate |
| Engine determinism | 8.5 | Versioned/idempotent commands, seeded regressions and full-match simulation; preserve approved profiles |
| Gameplay correctness | 8.0 | Broad capture/safe/finish/team regressions; latest integrated installed matrix incomplete |
| Local modes | 7.0 | Opposite two-seat, three/four-seat and AI configurations exist; final integrated device coverage pending |
| UI/visual hierarchy | 6.5 | Approved board, royal HUD and typography; owner review and dice/pawn motion polish still need actual device evidence |
| Navigation/onboarding | 5.5 | Working setup/resume/modes; missing discoverable in-app help on main |
| Board fidelity | 9.0 | Central geometry and protected artwork/pixel tests; physical touch acceptance and owner sign-off separate |
| Accessibility | 6.0 | Targets, semantics and responsive tests; full TalkBack/VoiceOver and physical enlarged-text review missing |
| Performance assurance | 3.0 | No representative physical profile/frame/memory/soak evidence; software/debug video cadence is not release FPS |
| CI/release engineering | 6.0 | Strict checks and restored security roundtrip; stacked integration and installed iOS gates still open |
| Security assurance | 6.5 | Fail-closed locked Pub advisory scan and pinned actions; not a full SDK/native/history/backend assessment |
| Android readiness | 6.0 | Real build/runtime/recovery evidence on candidate revisions; signing/store and physical acceptance missing |
| iOS readiness | 4.5 | Historical simulator evidence; fresh116 iOS job cancelled before execution, not a runtime pass |
| Online services | 1.0 | Local reactions work; draft90/94 are not a verified hosted authenticated multiplayer service |
| Commercial readiness | 4.5 | Product shell exists; localization, owner privacy/store details, signing, devices and acceptance remain open |

## Confirmed work and dependency order

1. #125 is merged: security artifact retrieval and post-merge roundtrip pass.
2. #116 foundation and normal-APK Android recovery pass at1f6bf5d; iOS run48350128206
   was cancelled while queued with no runner. This is unavailable acceptance,
   not an established application defect. Do not bypass it or claim a pass.
3. Preserve the existing #118/#119/#120/#122/#123 local preparation, AI preference
   and recovery work; reconcile sequentially rather than duplicating features.
4. #126 follows123: wrong-type feedback recovery;602 local Flutter tests, analysis,
   format and40 host checks pass. Hosted foundation, recovery and simulation also
   pass; current platform acceptance remains pending.
5. This increment adds a discoverable Rules & Help route to Home, using existing
   royal typography/background and mode registry. Bonus and third-six descriptions
   use the exact profile metadata used by ModeRegistry.create. The route is
   read-only and does not add gameplay decisions, change saves or expose online modes.

## Help acceptance

Verify Home → Help → Home, all mode metadata, readable bundled fonts, safe areas,
scroll access and no overflow at320×640,360×800,393×873 and430×932 at100% and200%
text scaling. The entry control has a minimum48dp target. The real Flutter captures
are written to `test-artifacts/acceptance/help-*.png` and use the existing CI artifact
upload. Widget captures are not native/physical screenshots or owner approval.

## Evidence-based next priorities

- P0: finish current installed iOS acceptance and integrate the existing local stack.
- P1: recover actual storage/load failures visibly, with retry and without deleting
  healthy saves; protect navigation and repeated match exit/rematch.
- P1: English/Hindi/Telugu localization, understandable settings and user-facing
  error messages; no hardcoded-string expansion beyond the current focused help increment.
- P1: owner-provided privacy/controller/contact/store declarations, production
  signing and content-rating work. This guide is not a legal privacy policy.
- P1: physical Android/iPhone GPU frame p50/p95/p99, memory/soak and screen-reader
  acceptance; do not infer60fps from debug emulator captures.
- P2: reconcile one server-authoritative design from90/94, then authenticated private
  Classic rooms with RLS, replay/race/reconnect/load tests. Keep online unavailable
  until proven; no coins/economy or misleading social claims.

## External guidance consulted

Retrieved on2026-12-09:

- [Flutter accessibility release checklist](https://docs.flutter.dev/ui/accessibility-and-internationalization/accessibility):
  intelligible TalkBack/VoiceOver descriptions,48px tappable targets,4.5:1 contrast
  guidance and usable large text. These inform tests, not a conformance certificate.
- [Apple accessibility guidance](https://developer.apple.com/design/human-interface-guidelines/accessibility):
  page accessible; physical VoiceOver and device acceptance remain required.

The Ludo King public site returned403. The attempted Android game-quality URLs
returned404. No inaccessible page is treated as reviewed and no competitor
performance/features are asserted from those requests. Competition remains a
product target; commercial/store approval is not granted by this code review.
