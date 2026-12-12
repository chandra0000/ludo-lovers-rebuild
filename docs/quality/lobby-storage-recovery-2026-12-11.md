# Lobby storage recovery and safe saved-match deletion

## Source and integration

Reviewed main: `784b0a365bbdc24eea762b46ee8f07ac22b3c675`.
Implementation base: PR130 `c5fcbddffc779cbed80c47e14295132cb27dfdea`.
Branch: `feat/lobby-storage-recovery`, stacked after PR130 to preserve the latest
royal lobby, optional guide, typography and enlarged-text layout. Do not merge a
stale predecessor over this branch. No branch was merged or force-pushed.

## Confirmed defects and correction

The old lobby awaited saved-match/name reads without recovery. An I/O exception
could escape the asynchronous callback, while deletion had no confirmation.
`SharedPreferences.remove` also mutates its cache before native acknowledgement:
false was ignored, and a thrown removal could make a durable save disappear from
the process cache. Neither outcome proves that the disk save was deleted.

The native-channel regression tests were run against the original adapter. Both
failed: false incorrectly completed successfully; the exception case returned a
null cached snapshot despite the durable fake-native record still existing.
These are storage-adapter reproductions, not evidence of a physical-device fault.

The focused correction:

- A lobby-only controller coordinates reads, status, retry and deletion. It does
  not issue gameplay commands or calculate rules. Generation checks reject stale
  read results; disposal suppresses late callbacks.
- Failed or eight-second-unconfirmed reads expose an inline live status and retry.
  Starting/resuming a match is guarded while local data is uncertain, preventing
  an unchecked replacement of a possibly recoverable save. The optional guide is
  still available. Successful reads do not change the ordinary lobby composition.
- Deletion requires explicit confirmation. Only successful platform acknowledgement
  removes the saved-match card. False/throw retains the last known snapshot and
  reconciles the plugin cache. A subsequent retry explicitly refreshes durable
  match storage before entry is re-enabled.
- A slow deletion shows a bounded eight-second notice, but the underlying write
  remains awaited. `Future.timeout` cannot cancel platform writes; unlocking entry
  early would allow that removal to race a new save. No retry launches another
  deletion while acknowledgement is pending. A stuck operation remains guarded;
  the notice explains closing/reopening the app rather than promising cancellation.
- Player names, unrelated preferences, save keys, snapshot schemas, migration,
  rule profiles, mode gates, artwork and MatchSession remain unchanged. Only an
  explicit user-confirmed saved-match key removal is attempted.

## Verification procedure

From `apps/mobile`, pinned Flutter3.35.7 / Dart3.9.2:

```sh
dart format --output=none --set-exit-if-changed lib test tool integration_test test_driver
flutter analyze --no-pub --fatal-infos
flutter test --no-pub --reporter expanded test/home_storage_recovery_test.dart test/saved_match_removal_failure_test.dart
flutter test --no-pub --reporter expanded
python3 tool/verify_responsive_screenshots.py --premium-flows
```

From repository root:

```sh
python3 -m unittest discover -s .github/scripts -p 'test_*.py'
```

New tests cover native false/thrown removal, cache reconciliation, successful
key-scoped removal, stale reads, disposal, failed match/name reads, timeout/retry,
confirmation/cancel, failed deletion recovery and slow deletion guarding.
The four mandatory logical sizes are exercised with44/34px safe insets and100% /
200% text scaling. Real bundled fonts/icons load for widget captures. Sixteen
`home-recovery-*.png` / `home-discard-confirm-*.png` artifacts are uploaded by the
existing foundation workflow. These are real Flutter widget captures; they are
not installed-device screenshots or owner visual approval.

Exact executed counts, final source SHA and hosted run links belong in the PR
handoff after completion. A prior successful run is not verification of this revision.

## Evidence-based repository rating

Main is unchanged at the reviewed SHA. Keep its provisional engineering score
at7.0/10 and commercial readiness at5.5/10. Unmerged work does not improve main's
score. These are engineering judgments, not measured competitor parity.

| Category | Main score /10 | Gap to the target |
| --- | ---: | --- |
| Architecture | 8.0 | Large orchestration files; continue focused, regression-protected extraction |
| Engine | 8.5 | Broader long-match invariant/replay and physical lifecycle evidence |
| Gameplay correctness | 8.0 | Complete current-revision installed acceptance across public modes |
| Local product | 7.5 | Clear released/preview distinctions and remaining recovery UX |
| UI/UX | 7.5 | Owner review of final installed captures and localization |
| Board fidelity | 9.0 | Strong preservation tests; final owner/device acceptance remains |
| Animation | 7.0 | GPU recordings and measured performance, rather than software cadence |
| Accessibility | 6.5 | Physical TalkBack/VoiceOver, contrast and interaction audit |
| Navigation/onboarding | 6.0 | PR130 not integrated; large-text installed acceptance |
| Persistence | 8.0 | This confirmed deletion/cache gap; real-device interruption testing |
| Performance assurance | 4.0 | Representative physical profile/release frame/memory/soak measurements |
| Security assurance | 6.5 | Full credential/dependency/native/backend threat coverage |
| CI/CD | 7.0 | Resolve installed Android combined-test timeout with stage evidence |
| Android readiness | 7.0 | Current installed matrix, GPU, physical hardware, production signing |
| iOS readiness | 5.5 | Physical device, signing/store, current revision installed matrix |
| Online readiness | 2.0 | Reconcile draft90/94 authority; deployment, auth, RLS and abuse tests |

## Remaining release gates

[Issue131](https://github.com/chandra0000/ludo-lovers-rebuild/issues/131) tracks the
PR130 Android combined installed-mode test exceeding its180-second test deadline.
Its triggering slowness remains unproven; this change neither raises the deadline
nor marks the scenario passed. PR126/127's separate native failures remain outside
this increment. Draft online authority and incompatible dependency branches must
not be merged wholesale.

No new Android gameplay MP4, physical-device result,60fps claim, store signing,
process-death certification, hosted online service,9/10 acceptance or owner visual
approval is implied. The next priorities are the installed-test blocker, validated
integration, physical GPU/accessibility/soak acceptance, then the single approved
online authority design. Adding unrelated modes or decoration would not close
those production gates.
