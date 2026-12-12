# Engine validation campaign — 2026-12-12

## Contracts and scope

Baseline: `8f401195d6cd2d880dbb92968c4de3a36654a741`.
The approved default stays `ludo-lovers-current@1`. This increment changes tests,
the existing pure-Dart simulation tool, its evidence verifier and CI only. It does
not change MatchSession, LudoGame, rule profiles, saves, assets, geometry, player
seats or mode availability. No replacement engine or UI rules are introduced.

The physical shared route has52 distinct cells. Each colour traverses51 of those
positions (relative0–50), five private lane positions51–55 and separate finish56.
The existing approved-cell regression pins all52 logical cells and four approved
diagonal transitions. The new matrix covers every colour, relative progress and
roll, private-lane anchors, yard socket uniqueness, wraparound and range rejection.

## Rule and command matrices

- Default profile identity and every compatibility player count remain fixed.
- Every seat × progress−1…56 × die1…6 across current@1, experimental current@2,
  Classic@1, Quick@1 and Team-Up@1: deployment, legal paths, exact finish,
  overshoot rejection, single bonus grant, immutable inputs and state versions.
- Every reachable shared destination, opponent colour and stack size1…4:
  compatibility capture-all, Classic protected stacks, safe-cell protection,
  capture events, bonus and turn recipient.
- Third-six behaviour across every seat/profile, including snapshot restoration.
- All eight Team-Up safe cells with both opposing colours/four pawns each;
  friendly sharing; arrival sizes1…8 versus1…8; both departure-priority owners
  across all stack sizes; no bonus for protected-departure friendly losses.
- Every final player/pawn, incomplete/complete partner, all16 finished-seat subsets,
  transferred scheduled/bonus turns and all-eight-pawn team victory.
- Every supported mode/player count, initial/legal-roll/no-move/finished phase,
  before/after restoration: all command kinds reject wrong match/actor, blank IDs,
  stale/future versions, duplicate receipts, invalid dice/pawn indices, overlapping
  rolls, premature moves, illegal passes and post-victory work without mutation.

Classic and Quick currently reject landing on an opponent stack even on a safe
cell, and their hard-blockade check applies to intermediate safe stacks too.
Compatibility permits safe coexistence; Team-Up protects all safe occupants.
This is an explicitly recorded profile distinction, not a new rule approval.
Changing existing Classic/Quick semantics requires an approved versioned decision;
this validation increment preserves them. Historical rules documents contain older
milestone caveats; executable current profiles and later decisions remain intact.

## Reproducible 100,200-match campaign

Use Flutter3.35.7/Dart3.9.2 and locked dependencies, from `apps/mobile`:

```sh
flutter pub get --enforce-lockfile
dart compile exe tool/production_gameplay_simulation.dart -o /tmp/ludo-engine-simulation
for shard in 0 1 2 3 4 5 6 7 8 9; do
  /tmp/ludo-engine-simulation --samples=334 --seed-base=$((20261212 + shard * 334)) --output=test-artifacts/engine-shard-${shard}.json || exit 1
done
python3 ../../.github/scripts/verify_engine_campaign.py --directory test-artifacts --output test-artifacts/engine-campaign-summary.json
```

The existing runner drives MatchSession, authoritative legal seeded AI and save
code. Ten disjoint seed ranges ×334 seeds ×30 mode/player/difficulty configurations
produce100,200 primary matches.300 additional replays compare full ordered typed
event payloads and final snapshots; these are not counted toward the100,000 target.
Every accepted transition checks versions, roster, profile, legal AI and event
ordering. Periodic recovery probes reject duplicate/stale/future/unauthorized/
illegal work; duplicate receipts are checked again after restoration. Every
terminal game verifies its objective, all eight Team-Up pawns where applicable,
and rejection of further commands. Original10,000-roll caps remain fail-closed.

The report records exact source SHA, application-lib tree, working runner blob,
SDK, seed ranges, completed/attempted/replayed counts, restoration/rejection counts,
event coverage and elapsed time. A cap failure is not a completed match. The
aggregate rejects missing/overlapping shards, mixed source/SDK, missing cases,
incorrect counters, unfinished runs and missing team/event coverage. Verifier
unit tests deliberately corrupt those receipts. Source/runtime identity must match
within each campaign; local and hosted campaigns are separate evidence.

CI uses the existing engine-simulation workflow, a bounded10-shard matrix with
at most four concurrent jobs, unchanged15-minute shard deadlines and a separate
fail-closed aggregate job. Both per-shard and aggregate JSON are retained90days,
including failures. No failed test is disabled. The capped-run rejection check
still executes. Test/script changes also trigger this gate.

## Acceptance and limits

Execution results and exact commits are appended after verification. Implementation
alone is not a verified100,000-match result. This is domain acceptance, not device,
GPU, animation, native iOS, online-security or physical-performance evidence. The
pre-existing iOS pre-install simulator service blocker remains separate.

The requested9.8/10 is a target, not an automatic score. Deterministic samples do
not exhaust all possible match histories. A score increase requires review of the
measured results, profile distinctions and remaining product/release acceptance.

## Initial local verification

Before publication:80 new exhaustive matrix tests passed, fatal-info Flutter
analysis passed,75 host tests passed (including10 campaign-verifier tests).
An AOT smoke campaign completed300 primary matches and30 replay matches.
The full100,200-match campaign and complete Flutter suite remain pending here;
these smoke counts must not be presented as the full campaign.

## VERIFIED COMPLETE — executed campaign and integration

Implementation [PR139](https://github.com/chandra0000/ludo-lovers-rebuild/pull/139)
merged as `3c0e602dfad260aa24225f8fd394456d613955dc`. Reviewed code commit:
`463f88c73800c5c6349f7cfd3ffe173fc5d3867d`. GitHub tested merge ref:
`82abe4c9257f64a264cf356d122294964c410bb6`. Both that ref and merged main have
exactly the candidate tree `90a447e04870f8e22f63e23a0957e0add89dcc4d`.
Production lib/assets/lockfile are unchanged from baseline; default current@1,
geometry, accepted rules and save compatibility remain intact.

[Campaign48916208574](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48916208574)
passed all ten shards and the aggregate verifier. The original
[artifact16591064276](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48916208574/artifacts/16591064276)
was downloaded and every shard inspected. Independent local verification reproduced
the aggregate exactly using the tested source identity and actual lib/runner hashes.
The retained [raw aggregate](evidence/engine-campaign-2026-12-12.json) records:

| Measure | Actual result |
| --- | --- |
| Completed primary matches |100,200 |
| Full-event/snapshot replays, separate from primary target |300 |
| Snapshot restorations in primary games |513,227 |
| Rejected-command probes in primary games |4,699,019 |
| Compatibility / Classic / Quick completions |30,060 each |
| Team-Up completions, requiring all eight team pawns |10,020 |
| Seed values per configuration |3,340:20261212–20264551 |
| Mode/player-count/difficulty configurations |30 |

The capped negative control failed as required with zero completions/one attempted
match and is excluded from the above totals. All fourteen typed event categories
occurred; raw counts are in the aggregate. This is Linux x64 Dart3.9.2 AOT domain
evidence, not a device-performance measurement.

[Foundation48916208604](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48916208604)
passed strict formatting (236 unchanged files), fatal-info analysis, all783 Flutter
tests, profile/release APK and validation-AAB checks. Local783 tests passed in6m22;
all80 new matrix tests and75 host tests passed, including10 verifier-negative tests.
The exact-commit local smoke completed300 primary games plus30 replays; those are
separate from the hosted campaign and are not added to its100,200 target.

[Platform48916208592](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48916208592)
passed Android debug and installed iOS simulator checks. The locked
[dependency advisory check48916208527](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48916208527)
also passed. This does not clear another PR's failed native run or establish a fix
for the previously observed pre-install simulator service hang.

This evidence follow-up changes documentation/retained JSON only. It does not
relabel a documentation commit as the code revision that executed the tests.
Physical devices, GPU/frame-time performance, owner visual acceptance, online
security and store/signing remain independent. Existing Classic/Quick safe-stack
semantics are preserved and explicitly described above. The9.8 score remains a
review target rather than a certification inferred from sample count.
