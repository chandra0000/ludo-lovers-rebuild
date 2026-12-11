# Local integration and installed QA receipt — 2026-12-11

## Scope and exact source

Application/QA head: `2646f067dbe573d5a377034c947d3fc75b6e0008` on
`feat/lobby-storage-recovery`. Accepted main merge:
`b275200954f34818face95b02ed47e1845cf495c`.
Both have tree `4677fd712ec3a771c457186f1d9898a33ed0b359`.
GitHub synthetic PR test commit `71fa429fadc9be5504320e45b7b1dc8fc985b6f0`
has that same tree. Application lib tree:
`9fad699fd9babbed726fcf40384eccaeff2a1ae1`; recording receipts match.
This receipt adds documentation only; it does not claim its own commit produced
new APKs or videos. Historical failures and owner/device/store gates remain.

## Integrated changes — VERIFIED COMPLETE

| PR | Change | Reviewed head | Main merge |
| --- | --- | --- | --- |
| [135](https://github.com/chandra0000/ludo-lovers-rebuild/pull/135) | Correct premature native iOS launch partition | `4804f3536199c1c01e3a15368b432453611526ef` | `9a17944243fe476e1656148163dd5328bcf1b768` |
| [136](https://github.com/chandra0000/ludo-lovers-rebuild/pull/136) | Independently bounded installed mode cases and test readiness | `ec67d35cf24edf6236e82dacd4dac817f71c087e` | `ae3bcd456ae43de3207d6336593a28a87999f13c` |
| [132](https://github.com/chandra0000/ludo-lovers-rebuild/pull/132) | Lobby storage error recovery and acknowledged saved-match deletion | `2646f067dbe573d5a377034c947d3fc75b6e0008` | `b275200954f34818face95b02ed47e1845cf495c` |

Each merge retained ancestry and matched the reviewed tree. No force push or
stale blanket integration. Earlier 133/134/130 work remains included. Older open
PRs are not implicitly merged, closed or certified by this receipt.

135 removes only an arbitrary 30-second launch partition introduced in 134;
native receipt plus VM readiness still share the original 60-second deadline.
A simulated 40+1-second startup failed before and passes after; absent VM still
fails at the shared 60-second deadline. Real native success does not prove the
underlying cause of previous installation/launch failures.

136's polling-only experiment still failed Android at the old aggregate 180-second
mode-fixture limit. Its final revision registers all six navigation scenarios
independently with stricter 60-second case limits. This deliberately replaces
the aggregate fixture gate; it does not retain or silently extend it. Whole-run
Android 360-second and iOS 180-second driver limits, route/capture deadlines and
all scenario actions, screenshots and authoritative assertions remain. All six
cases have explicit regression coverage. Production animation timing is unchanged.

132 guards navigation until storage reads are known, offers retry, ignores stale
completions after disposal, confirms deletion, requires platform acknowledgement
and reconciles optimistic preference cache on failed deletion. Slow destructive
writes remain guarded until their actual completion. Save schema, names/settings,
MatchSession, rules, mode gates, board, logo and other approved visuals are preserved.

## Checks — VERIFIED COMPLETE for the reviewed application tree

Pinned Flutter 3.35.7/Dart 3.9.2. Commands ran from apps/mobile unless noted:

- Strict `dart format --output=none --set-exit-if-changed lib test tool integration_test test_driver`: 233 files unchanged.
- `flutter analyze --no-pub --fatal-infos`:clean.
- `flutter test --no-pub`: 681 tests passed locally in 7m58s.
- Root Python orchestration suite: 62 tests passed.
- [Foundation48785105129](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785105129):format, analysis, full tests, screenshots, profile/release APK builds passed.
- [Platform48785105170](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785105170):Android debug APK, unsigned iOS simulator build, responsive tests and installed iOS navigation/modes passed.
- [Android checkpoint48785231358](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785231358):all installed cases and mandatory captures passed. Five mode cases 22.464–25.465s; remembered difficulty 10.189s. Debug test timings are not production frame benchmarks.
- [Simulation48785105107](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785105107): 3000 matches and 30 replays passed using `dart run tool/production_gameplay_simulation.dart --samples=100`,
  numeric seeds 20261128–20261227 across 30 configurations; deliberately capped
  simulation failed closed as required.
- [Normal APK recovery48785105157](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785105157):production randomness/native preferences, opposite Orange/Magenta two-player and configured three-player cases passed. New process IDs were observed. A saved roll 1 at version 1 resumed through one authorized no-move pass to version 2, without another roll. This does not certify recovery at every animation/state or on physical devices.
- [Recording48785392215](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215):all four viewport jobs passed.

Post-merge main workflows are separate executions and may still be running when
this receipt is published. The inspected main tree equals the passing reviewed
tree; no unexecuted post-merge check is described as passed.

## Genuine recording and screenshot evidence

Android 13/API 33, x86_64 `sdk_gphone64_x86_64`, Pixel 2 AVD profile, Ubuntu 24.04 host.
Recording: installed debug integration APK, Skia software renderer; emulator
SwANGLE, density 160. Thus requested viewport and native PNG pixel dimensions
match. Default-renderer Android checkpoint/recovery are separate from software
recording. iOS: iPhone 16 Pro simulator, iOS 18.5, Xcode 16.4 build 16F6, debug; not a
physical iPhone.

| Requested logical viewport | Encoded MP4 | Seconds | Average encoded fps | Median active cadence fps | Video artifact |
| --- | --- | ---: | ---: | ---: | --- |
| 320×640 | 320×640 | 59.363 | 5.273 | 8.924 | [16524422212](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16524422212) |
| 360×800 | 360×800 | 60.350 | 6.214 | 12.320 | [16524317309](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16524317309) |
| 393×873 | 392×872 | 56.162 | 6.001 | 12.580 | [16523242319](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16523242319) |
| 430×932 | 430×932 | 55.827 | 5.535 | 12.177 | [16523971652](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16523971652) |

Each ZIP contains original `gameplay-android.mp4`, commit/lib-tree, recorder
finalization, event/snapshot and stream-verification receipts. All four fully
decode locally as H.264; none meets 30 fps capture target. Active cadence uses the
median positive encoded interval <=150 ms, excluding idle holds. It is not physical
app performance. Largest 360 frame hold 2.409s. The 393 native PNG is 393×873 while
its MP4 is 392×872; report both, not a false exact-size video claim. QA applied no
video cropping, interpolation, frame generation or transcoding.

360 MP4 SHA256:
`1a88e8b5d91af991b98964612cda8e223762c9efcd2ca9c6ef2266be253b1217`.
The entire clip was decoded; a full 1 fps contact sheet and denser roll/movement
samples plus landed/capture/AI/victory frames were inspected. Names, Material icons,
board, corners and HUD are readable in reviewed installed captures, without the
old test-font block glyphs. Full-stream black detection found no intervals at
`d=0.08,pix_th=0.02,pic_th=0.98`; that narrow diagnostic is not proof of every
startup/device path.

The footage starts at Home then enters seeded live MatchScreen fixtures. It
shows roll 6/deploy, roll 3/travel/turn change, staged capture/bonus, seeded AI 17
roll 4/move/human handoff, roll 1/no-move pass, staged exact finish/victory and rematch.
21 persisted snapshots and 18 stage markers retain typed events/versions. Repeated
saves of the same version are not additional accepted commands. Fixture-reset
cards explicitly disclose position/AI-seat changes. Production randomness/rules
are unchanged. Preparing-board screens remain visible; no floating pawns over a
missing board were observed in the reviewed clip. It is not a continuous
launcher→splash→setup journey; those normal-app surfaces are separate PNGs.

Original screenshot artifacts: [Android12](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785231358/artifacts/16524291367),
[iOS12](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785105170/artifacts/16523639031).
All decode; iOS 1206×2622 lengths/dimensions match the native manifest. Recording
capture sets each contain 41 original PNGs: 164 total, all decoded at their requested
sizes. Representative compact/standard/tall matches, installed launcher and Home
were visually inspected. PNG links: [320](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16522653123),
[360](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16524282279),
[393](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16523739108),
[430](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16523022219).
Video/normal-APK artifacts expire 2027-01-10; native PNG artifacts expire 2027-03-11.
Download retained evidence before expiration. Artifacts are not regenerated footage.

## Open gates — BLOCKED or NOT STARTED, not production approval

- **BLOCKED: capture/performance target.** All software recordings miss 30 fps;
  physical Android/iPhone profile/release 60 fps, p50/p95/p99, memory and soak evidence
  is unavailable here. Recording overhead and software rendering are not isolated
  measurements of production performance.
- **IMPLEMENTED, AWAITING VERIFICATION: owner visual acceptance.** Existing dice-face
  seams remain visible; this increment does not repair the dice renderer or claim
  visual 9/10. Final owner approval and native screen-reader review remain open.
- **BLOCKED: hosted iOS installer reliability.** Predecessor main runs
  [48780782633](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48780782633) and
  [48784994555](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48784994555)
  failed `simctl install` at 90s, before gameplay. Exact PR-tree native runs passed;
  neither proves the underlying installer cause is fixed. No unchanged retry or
  timeout increase was used to hide those failures. Collect installer/system and
  host-pressure evidence before a controlled runner comparison.
- **BLOCKED: full device recovery and release.** Narrow emulator force-stop tests
  do not clear all-state process death, physical accessibility, signing/store,
  privacy/localization, iOS physical-device or owner gates.
- **NOT STARTED in this increment: online launch.** Drafts 90/94 still require one
  accepted server authority, real deployment/Auth/RLS/security/load acceptance.
  No online rooms/chat or commercial approval is asserted.

The 9.0–9.5 scores remain targets. This bounded integration/QA increment does not
justify assigning a new whole-repository score. Preserve the dated scope and
limitations of earlier scorecards instead of promoting their targets to facts.
