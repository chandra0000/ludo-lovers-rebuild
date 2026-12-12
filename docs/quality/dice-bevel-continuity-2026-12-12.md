# Dice bevel continuity — 12 December 2026

Baseline: `25b6672fe82526497c8538e355ac60fb798927a9`.
The [previous genuine recording](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48785392215/artifacts/16524317309)
was reviewed again, including idle6–7.5s and roll8–9s. It has no audio track.
The visible idle die has backdrop-colored gaps at its rounded face joins.
This is separate from its below-target software capture cadence.

## Cause and focused change

Six rounded face panels rotate on one cube, but their backing is only a circle
with diameter88% of the face size. The circle does not cover their common corner
cutouts. The pixel regression samples a shared edge near the nearest three-face
junction over a diagnostic blue backdrop: baseline exposes blue instead of gold.
An initial screenshot harness readback stalled in fake async; using tester.runAsync
corrects that harness issue, without changing application or test deadlines.

Replace the circle with a continuous metallic body projected from the cube's
eight vertices. A small convex hull and rounded outline share the face rotation
and perspective constant. The existing face painters, pips, depth order, backface
culling, light response,420ms animation, result/callback guards,72dp control and
existing visualScale remain unchanged. The body fills joins within the projected
cube, without adding images, animation controllers or timers. The rounded silhouette
retains the approved gold direction rather than a square backing patch.

No changes to approved board/logo/pawns, geometry, MatchSession, rule profiles,
commands, AI, persistence, availability or navigation. This is not a performance
fix or a claim of60fps. Physical profile/release acceptance remains open.

## Verification and evidence

The regression covers all six authoritative faces at48/72/96logical pixels.
Real Flutter-rendered component captures are written under
`apps/mobile/test-artifacts/dice-bevel/face-*.png`; they are diagnostic component
fixtures, not substituted full-app screenshots. CI preserves them in the dedicated
`ludo-dice-bevel-component-captures` artifact, leaving existing artifact layout intact.
The unchanged-main baseline is tested separately before restoring the candidate;
its failures are expected reproduction evidence, not passing tests.

The existing authoritative result, duplicate tap, repeated value, cancellation,
restoration, reduced-motion and disposal tests remain mandatory. Full formatting,
fatal-info analysis, complete suite and fresh native/recording results are recorded
on the exact PR revision. Pending native evidence must not be described as passed.

## Separate baseline findings

Main's final platform run48788386861 contains a cancelled iOS job149994613928,
with no steps recorded. It is not a successful run and does not establish an app
or installer cause. Earlier90-second simctl installation timeouts remain retained.
The newer dependency PR104 is failing and remains unmerged pending actual log
review and compatibility with pinned Flutter3.35.7/Dart3.9.2. No blind retry,
timeout increase, runner switch or SDK upgrade is included here.

Local focused receipt: all18 baseline matrix cases fail over the original circle;
all31 candidate seam/dice/lifecycle tests pass. Strict formatting234files and
fatal-info analysis pass;62host tests pass. The full699-test expected suite and
fresh hosted acceptance are still pending at publication. Captures before and
after are actual Flutter output at2x density, without editing the logo/board.
