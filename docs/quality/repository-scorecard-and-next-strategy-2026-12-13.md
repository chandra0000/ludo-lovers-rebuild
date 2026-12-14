# Repository scorecard and next implementation strategy

Reviewed on 2026-12-13 against main
`f9dc4fe193edfa203af5cc1b947f9415da68d614`.
Application tree: `edb9a13a16d15e2e40e3bf397708a2fcd64dbfdc`.
Complete tree: `0b30e3b98d03c1376e21c6cd4dfcf8d8c5e47b6d`.

Finalized on 2026-12-14 after rechecking that main is unchanged. Runtime and
security receipts retain their actual 2026-12-13 execution dates; this is not a
claim that device tests or the advisory query were repeated on 2026-12-14.

**Local-game engineering: 7.9/10. Commercial release readiness: 5.5/10.
Production release: NO-GO. The 9.0–9.5 target has not been achieved.**

These are provisional review judgments, not certifications, measured market
parity, or an average of every feature's existence. Earlier target scores do not
automatically become achieved scores. Strong local rules do not prove online
security, GPU performance, device accessibility, or store approval.

This documentation increment does not change application code, assets, rules,
mode availability or release gates. Preserve earlier dated reports as historical
evidence; use this snapshot for the next strategy rather than their old counts.

## Scope and current evidence

Inventory: 477 tracked paths, 98 production Dart files and 125 Dart test files.
Focused review covers live navigation, setup/match orchestration, engine/session,
geometry, AI, preferences, current tests/workflows, architecture/release documents,
open PR/issue status, connected Notion decisions and retained native evidence.
This is not a line-by-line security audit of every file or all Git history.

| Evidence | Current result and limit |
| --- | --- |
| Main integration | #141 then #127 merged at the owner's renewed request after iOS failures were disclosed; merged tree exactly equals reviewed candidate `efc6347c8df203494088c908c568895ed182f67a` |
| Formatting/analyzer/full suite | Strict 239-file format, fatal-info analysis and 796 Flutter tests PASS on the reviewed tree; fresh main foundation [49125470885](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49125470885) also PASS |
| Host QA | 78 host tests PASS in the previous exact-tree execution; not rerun merely for this documentation change |
| Engine campaign | [49122044161](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49122044161): 100,200 primary matches, 300 additional full-event replays, all ten shards and aggregate verifier PASS |
| Android builds | Debug/profile/release APK and validation AAB checks PASS; not production signing or installed release-build acceptance |
| Installed Android | Fresh main [49125470854](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49125470854) checkpoint PASS; normal-APK two/three-player force-stop/restoration [49122044169](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49122044169) PASS |
| Recording | [49125124712](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49125124712): four viewport jobs, eleven installed integration cases each PASS; genuine MP4s decoded; primary motion and all four native match PNGs inspected |
| iOS | Simulator build and macOS widget captures PASS; fresh main installed acceptance [49125470870](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49125470870) FAILS before installation at a 30-second simulator inventory query |
| Security, fresh in this audit | OSV returned no known public advisories for 68 exact resolved hosted Pub packages at 2026-12-13T15:41:19Z; immutable workflow-reference check PASS. [Receipt](evidence/pub-advisories-2026-12-13.json) |
| Backend inventory, fresh in this audit | Connected Supabase account returned `projects: []`; no accessible project was inspected or changed. This does not prove that no project exists in another account |

The primary current recording is 56.220533 seconds, H.264, 360×800, without audio.
SHA256: `72a03d58f4970b30fc5fe2f6769852c28a72ecfbb6f5f59b526722fb5732af83`.
It shows home, actual match UI, seeded rolls, release/travel/capture, AI handoff,
victory and rematch, with visible scenario-reset disclosures. It is a debug
integration APK using Skia software on an Android 13/API33 x86_64 emulator.
Average encoded cadence is 7.58fps including holds; median active cadence is
13.53fps. **The 30fps recording target is not met.** This is not a measurement
that production builds run at 13.53fps. Physical profile/release evidence is absent.
Requested 393×873 has an exact native PNG; its native video encodes392×872.

The existing [engine evidence report](engine-exhaustive-validation-2026-12-12.md)
records the earlier inspected campaign's 513,227 restorations and 4,699,019
rejection probes. Those counters are not fabricated as fresh device results.

## Individual scores

| Category | Score /10 | Why it stops here |
| --- | ---: | --- |
| Engine and versioned rules | 9.3 | Authoritative immutable transitions, extensive matrices and 100k campaign; samples are not proof of every history, and mode wording still needs product alignment |
| Gameplay correctness/reliability | 8.9 | Broad commands, Team-Up, lifecycle and installed Android checks; physical interruption/soak and current installed iOS acceptance incomplete |
| Software architecture | 7.7 | Pure core and focused controllers exist, but large orchestration, an import cycle, a misplaced presenter and incomplete boundary guards remain |
| Local modes and AI | 8.6 | Real 2/3/4-player local, opposite two-seat mapping, Classic/Quick/Team-Up and seeded difficulty settings; wider human/device acceptance open |
| Board fidelity and geometry | 9.2 | Approved bytes, calibrated anchors, route/lane/safe-cell tests and real captures; owner/physical visual acceptance not complete |
| UI and visual hierarchy | 7.6 | Distinct royal identity, readable native typography, consistent cards; no controlled usability/retention study or owner 9/10 visual acceptance |
| Animation and interaction feel | 7.2 | Genuine engine-driven dice, movement, capture and rematch; production GPU frame pacing and tactile/audio validation missing |
| Navigation and onboarding | 8.0 | Optional/replayable guide, immediate lobby, Help, confirmations and storage recovery are integrated; settings/account/deep-link paths remain incomplete |
| Persistence and recovery | 8.5 | Versioned saves, native recovery and acknowledged storage errors; interrupted writes/upgrades, low-memory and long-session physical acceptance missing |
| Accessibility | 7.0 | Semantics, text scaling, controls and direct-pawn alternatives tested; full contrast and TalkBack/VoiceOver/device audit not complete |
| Localization/global readiness | 3.0 | Unicode names and fallback exist; no ARB/localization delegates or complete English/Hindi/Telugu translation flow |
| Performance assurance | 4.5 | Profiling/simulation tools and isolation exist; no valid physical profile/release p50/p95/p99, memory/battery/startup dataset |
| Security assurance | 6.8 | Locked dependency checks, pinned actions and defensive inputs; native/history/secrets/privacy/online authorization scope is unverified |
| CI/delivery automation | 7.5 | Meaningful builds, tests, campaign receipts and recordings; iOS acceptance remains unreliable and release configuration incomplete |
| Android release readiness | 7.5 | Real emulator/build evidence; signed distribution, installed release, physical hardware and Play declarations remain open |
| iOS readiness | 4.5 | Builds/captures exist, but current installed simulator gate fails; physical iPhone/signing/device distribution not accepted |
| Online multiplayer readiness | 1.5 | An RFC and two drafts exist; current main has no shipped Auth/room/server integration or authenticated two-client acceptance |
| Documentation/release governance | 7.0 | Rich evidence and decisions, but contradictory historical status, open obsolete PRs/issues and no single maintained current gate ledger |

### Scoring method

The local-engineering summary weights engine/correctness 25% at 9.1,
architecture 15% at 7.7, local modes/AI 10% at 8.6, UI/interaction/navigation 15%
at 7.6, persistence 10% at 8.5, accessibility 5% at 7.0, CI/security practices 10%
at 7.1 and platform/performance assurance 10% at 5.5. Weighted result 7.89 rounds
to 7.9. Inputs are editorial assessments, not precise benchmark measurements.
Unshipped online and localization are shown separately rather than disguised
inside a local-engine score. Commercial readiness 5.5 is a gate-based judgment,
not that weighted average: hardware, iOS, performance, privacy/signing and
commercial online requirements remain unaccepted.

## Current feature inventory: working versus unfinished

| Capability | Status | Evidence / next gap |
| --- | --- | --- |
| Approved board/logo/colour identities | VERIFIED COMPLETE for code and automated contracts | Physical and owner approval remain separate |
| Turn order and geometry | VERIFIED COMPLETE for covered contracts | Orange→Green→Magenta→Blue; preserve 52 shared cells, relative0–50, private51–55, finish56 and approved diagonals |
| Local 2/3/4 players and editable names | VERIFIED COMPLETE for automated/Android scope | Opposite Orange/Magenta for two seats; Unicode20-grapheme limit and stable actor IDs |
| Classic/Quick/Team-Up | VERIFIED COMPLETE for code and covered regression/native scope | Current registry marks all three available; do not repeat old documentation claiming these modes are absent |
| Easy/Medium/Hard AI | VERIFIED COMPLETE for covered behavior | Seeded legal evaluation and remembered setup; physical latency/strength measurement pending |
| Save/resume/restart/rematch | VERIFIED COMPLETE for covered behavior | Broader physical interruption/durability/soak pending |
| Optional guide/Rules & Help/exit recovery | VERIFIED COMPLETE for integrated code and existing tests | Improve through measured usability, not another disconnected lobby |
| Royal HUD, square avatars, direct pawn targets | VERIFIED COMPLETE for current code | Preserve #95 direct selection; do not restore the full-width pawn-picker modal |
| Audio/haptics/reduced motion | IMPLEMENTED, AWAITING VERIFICATION for full device acceptance | Audio assets/pools and independent toggles already exist; do not reimplement as missing |
| Complete global settings | NOT STARTED for remaining scope | Existing match feedback sheet has sound/haptics/reduced motion; AI/names live in setup. Language/privacy/music are not a complete settings hub |
| English/Hindi/Telugu localization | NOT STARTED | Unicode names do not localize interface text |
| Local history/results progression | NOT STARTED for expanded scope | Current victory/rematch work; no verified persistent statistics/achievements/history product |
| Auth/accounts/private rooms | NOT STARTED on main | Draft90/94 are reference work, not deployed services |
| Online friends/chat/matchmaking | NOT STARTED | Existing chat/reactions are local presentation; never market them as an online backend |
| Tournament/Love Mode/virtual economy | BLOCKED on specifications and dependencies | Optional future scope, not local-beta blockers; no real-money or withdrawable rewards approval |
| Physical performance/accessibility/store release | BLOCKED on acceptance/resources | Builds and emulator captures cannot clear these gates |

Current technology is Flutter with Navigator routes and a Riverpod StateNotifier
presentation adapter; GoRouter and Supabase client packages are not in main's
pubspec. Flame is a dependency with isolated renderer work, not the production
rules authority. Do not describe a desired stack as an implemented stack.

## Confirmed architecture gaps and safe correction

1. `MatchScreen` is 969 lines; setup 612 and Home 532 lines. Size alone is not a
   defect, but composition, persistence/lifecycle and feedback coordination are
   difficult to review together. Extract read-only board/dice/status components
   without transferring controller ownership or rules into widgets.
2. Home imports Onboarding and Onboarding imports Home. Require a caller-owned
   completion/navigation callback to remove the cycle while preserving actual
   lobby return, optional guide replay and save/error behavior.
3. `lib/features/game/domain/ludo_turn_engine.dart` imports Riverpod and is a
   presentation coordinator over MatchSession. Relocate/rename it as a presenter;
   do not replace MatchSession or incorrectly claim this is a second rules engine.
4. `MatchController` is an unused command-construction helper, while live command
   and AI controllers repeat command metadata construction. Consolidate a pure
   application command factory with exact metadata/idempotency regressions.
5. The current boundary test scans only `lib/src/game/domain` and `application`
   with a regex, permits every `dart:` import, and does not inspect conditional
   import alternatives, all domain-named paths, cycles or resolved authority calls.
   Use AST-based import/export/part graphs and resolved-type guards; negative
   fixtures must prove the guard catches aliases, conditional Flutter/Flame and
   `dart:ui` violations without flagging legitimate callbacks/static factories.
   Pure AI evaluation of immutable candidate snapshots is legitimate; distinguish
   it from bypassing MatchSession for a live accepted transition.
6. An isolated architecture WIP exists locally and at `wip/architecture-cloud-recovery`.
   **It is not shipped or merge-ready.** Reconcile useful diffs onto this main;
   preserve #127 Help and #141's strict `< playerTrackLength` landing boundary.
   Never replace entire live files with the older WIP snapshot.

The pure 1249-line LudoGame should not be mechanically rewritten for a score.
Only extract policy pieces when reviewed tests and a concrete maintenance need
justify it. Keep commands, snapshots, profiles and typed events compatible.

## Rule-policy decisions that must not be silently changed

Default remains `ludo-lovers-current@1`. Existing Classic/Quick reject opponent
stack destinations even on safe cells, and their intermediate blockade policy
includes safe stacks; compatibility permits safe coexistence, and Team-Up protects
safe occupants. The campaign records this distinction. It is not newly approved
as a universal “Ludo King rule.” Confirm the intended product wording; preserve
existing profiles or propose a separately approved version, never mutate @1.

Online disconnect grace, timeout/forfeit, host departure, AI substitution, invite
reuse, login providers, initial release scope and tournament tie policies also
need explicit decisions before implementing outcomes. Player display names never
become IDs. Do not adopt paid dice rerolls or monetization from a competitor.

## Security assessment: findings versus assurance gaps

No exploitable vulnerability was confirmed in this bounded review. The fresh
OSV receipt reports zero known advisories for 68 hosted Pub versions, **not** a
clean bill for Flutter/engine/native SDKs, Gradle/CocoaPods, repository history,
secrets, licensing, signing or deployed authentication/RLS. The workflow pin guard
passes. PR #104's SDK incompatibility is a compatibility blocker, not a demonstrated
security vulnerability.

Before online availability: secret/history/native dependency inventory and SBOM;
verified JWT expiry/issuer/audience and membership; scoped reads/subscriptions;
least-privilege grants/RLS including update USING/WITH CHECK; server RNG; durable
idempotent receipts with request hashes; atomic snapshot/result/outbox commit;
rate limits, replay/race/disconnect/restart tests, account deletion and retention.
Never use editable user_metadata for authorization or ship service-role secrets.
Supabase Edge Functions cannot be assumed to execute the Dart rules engine.
One trusted Dart authority should reuse the pure engine rather than duplicate
rules in SQL/JavaScript or trust client dice/results/saves.

The connected Supabase inventory currently exposes no projects. Provisioning,
region/billing, Auth provider and staging/production access are external setup
decisions; no resources, migrations, keys or account permissions were changed.

## Ordered implementation strategy

The [machine-readable backlog](next-implementation-backlog-2026-12-13.csv)
contains explicit IDs, priorities, dependencies and acceptance criteria. Tasks
are proposals unless already verified above; no promised dates or invented owners.
P0 means a release blocker here, not a claim of a proven critical exploit.

```mermaid
flowchart TD
  I[iOS service diagnosis and healthy installed run] --> G[Local release evidence gate]
  A[Architecture guards and cycle/factory cleanup] --> B[Read-only MatchScreen extractions]
  B --> P[Physical profile and release measurements]
  P --> G
  U[Localization, settings and measured onboarding] --> G
  R[Signing, privacy, accessibility and store acceptance] --> G
  A --> D[One accepted online authority design]
  D --> S[Staging project and Auth/profile foundation]
  S --> T[Shared Dart authority, RLS, durable receipts and outbox]
  T --> C[Private Classic 2-player acceptance]
  C --> F[4-player and reconnection/load acceptance]
  F --> M[Matchmaking and moderated social]
  M --> X[Optional Team-Up online and tournament foundation]
```

### Increment 1: restore trustworthy acceptance and freeze the baseline

- Keep the current app unchanged while diagnosing iOS: retain inventory/boot/
  launch receipts and host/guest evidence; use one controlled variable per
  justified experiment. ARM app-free control reproduces post-boot inventory
  timeout; Intel fails boot readiness. Underlying cause is still unproven.
- Require an actual installed iOS run on a documented healthy runtime; no blind
  reruns, screenshot removal, relaxed driver assertions or timeout inflation.
- Maintain exact source/tree receipts and a current release ledger. Earlier
  merge permission did not make failed iOS acceptance green or authorize release.
- Obtain representative physical Android/iPhone access and production signing/
  store owner information. Do not pretend emulator checks close these gates.

### Increment 2: complete architecture work through small PRs

- First PR: AST/resolved architecture regressions, Home/Onboarding cycle removal,
  presenter location/name and shared command-construction factory. Avoid changing
  rules, command ID sequencing, snapshot schema, AI rolls or RNG behavior.
- Second PR: board scene, dice presentation and status projection extraction.
  Parent MatchScreen retains lifecycle/controller ownership. Preserve approved
  assets, touch targets, pointer routing, loading gates and direct/fanned pawns.
- Require strict format/fatal-info analysis/full suite, meaningful negative guard
  tests, deterministic campaign where engine boundaries change, and actual
  before/after pixel parity at four viewports with real fonts and reduced motion.
  No snapshot-only golden may approve animation or interaction correctness.

### Increment 3: prove performance and native reliability before optimizing

- Measure profile/release builds on a named midrange Android and iPhone, using
  default production renderer. Record OS, SDK, renderer, refresh rate, thermal
  state, workload, sample count and duration. Run without screen recording for
  the primary measurements, then separately quantify capture overhead.
- Record UI/raster p50/p95/p99, missed frames against 16.67ms/60Hz, startup/image
  decode, input acknowledgement, AI turn latency, memory and energy. Exercise all
  sixteen pawns, dice/captures, cold cache, 30 rematches and a 60-minute soak.
- Investigate only measured hotspots: repaint bounds, allocations, asset decode,
  audio pools, lifecycle listeners, timers and retained route/controller objects.
  Require no unbounded warmed-memory growth and no stuck input/duplicate effects.
- Flutter remains production rendering. Refresh #39/#78 as isolated experiments
  only if profiling suggests a renderer bottleneck; Flame must earn a change
  through equal-state/assets/geometry/device measurements and maintainability.

### Increment 4: global usability and complete local product

- Add ARB/localization delegates for English/Hindi/Telugu, translator review,
  licensed script fallback, plural/number/accessibility strings and long-text
  tests. Prepare RTL chrome without mirroring fixed physical board seats.
- Consolidate existing names, AI difficulty and feedback preferences into an
  accessible settings/privacy/rules flow. Do not add a fake music switch without
  an implemented/licensed audio-focus-safe music feature.
- Test first-run and returning-user goals with people: first roll, legal pawn
  selection, capture/extra turn comprehension, resume and exit. Record task times,
  confusion and failure rates before choosing an onboarding/navigation redesign.
- Keep Cinzel/Nunito, current royal composition, editable Unicode names, square
  avatars, centre logo/dice and independent HUD zones. No forced account/tour for
  offline play and no full-width choose-pawn modal.
- Add versioned local match summaries/history only with stable result IDs and
  idempotent persistence. Resume/rematch cannot duplicate results. Do not invent
  runner-up rankings or global player statistics from transient seat/name IDs.
- TalkBack/VoiceOver, focus order, contrast, enlarged text, audio interruption and
  reduced-motion tests require native acceptance, not screenshots alone.

### Increment 5: local release engineering

- Native Android/iOS runners are not tracked; current CI generates them and
  reapplies branding. Choose reviewed committed runners or a versioned/pinned
  scaffold contract before signing; verify entitlements, manifests, permissions,
  icons, splash, package IDs, build tools and reproducibility. Preserve current IDs.
- Replace validation-only/debug signing with approved production signing paths;
  verify installed release APK/AAB/internal distribution and iOS device-target
  builds. Version 0.1.0+1 is not a completed release/versioning strategy.
- Complete privacy/Data Safety/contact/content-rating/asset-rights declarations,
  rollback/crash/ANR/telemetry runbooks and owner screenshot approval. Font OFL
  files exist; that alone does not establish rights for every artwork/audio asset.
- A truthful local-only release does not need tournaments/friends/coins. It still
  needs these platform, hardware, accessibility, privacy and signing gates.

### Increment 6: Auth and private Classic online, then expansion

- Reconcile useful work from #90/#94 into **one** accepted authority ADR; reuse
  [the existing RFC](../architecture/online-classic-private-rooms-rfc.md).
  Select deployment/provider, identity flows, disconnect policy and data retention
  before building outcomes. Exclude virtual economy from the initial service.
- Provision approved isolated development/staging services, then implement Auth/
  profiles with offline guest play preserved, secure session handling, recovery
  and account deletion. A login form is not multiplayer acceptance.
- Extract/share the pure Dart domain under the architecture guards. Add verified
  membership, server-generated rolls, transactional versions/receipts/outbox and
  authorized realtime snapshot/event delivery. Test service restart and retries
  against durable receipts, not only bounded in-memory command history.
- Deliver private Classic 2 first: invite/join/ready/start, two actual accounts,
  no client-trusted seat/dice/winner, stale/duplicate/race/expired-token/outsider
  tests, reconnect and rematch. Then 4-player with the same authority.
- Only after those gates: matchmaking/load/latency, friends/invites, moderated
  presets/reactions, online Team-Up and an approved tournament format. Free-text
  chat needs mute/block/report/privacy/moderation. Love Mode/cosmetics, ads/IAP and
  non-redeemable economy are separately approved future scope, not launch shortcuts.

## Existing PR and issue disposition

Open status was refreshed for this audit. Older patch classifications below
carry the prior inspected ledger forward; they are not a claim of a new full
line-by-line re-review of every historic branch. Verify current diffs again
before any integration or closure.

| PR | Action |
| --- | --- |
| #142 | Keep draft; retain failed app-free host controls and diagnostics; not a verified iOS fix |
| #104 | Hold: audioplayers6.8.1 requires Flutter>=3.44.0, conflicting with pinned3.35.7; plan a separate measured SDK/dependency migration |
| #80 | Already shipped/ancestor; no synthetic merge required |
| #12/#23/#40/#84/#85/#88 | Superseded approaches; verify remaining unique intent, then propose closure with evidence rather than reverting main |
| #29 | Preserve approved artwork contract; requires explicit visual/geometry decision, not blind branch merge |
| #39/#78 | Refresh isolated renderer experiments only with comparable measurements |
| #82/#115 | Selectively forward-port any still-missing regression coverage; protect #95 direct selection, #138 dice correction and #141 landing fix |
| #90/#94 | Joint architecture/security review; no deployed Auth/private-room acceptance, no economy scope approval inferred |

Open issue #131 needs reconciliation with the current passing isolated native
scenario matrix before closure. #19 Team-Up should be reconciled with the shipped
engine/tests rather than implemented again. #18 simulation progress is strong,
but a physical render benchmark is separate. #83 historical emulator/GPU loss,
#41 owner artwork acceptance and #27 commercial release gates must not be closed
solely because software recordings or builds pass. No issue/PR was closed here.

## What would justify 9.0+ next time

Re-score after healthy exact-head installed iOS acceptance; architecture guard
negative cases and parity-preserving extraction; measured physical default-GPU
profile/release gameplay, startup and soak; native accessibility and reviewed
localization; production signing/privacy/internal-track evidence; and stable
authenticated private-room acceptance for an online-product score. Fix confirmed
P0/P1 issues and preserve regression evidence. More features or test counts alone
do not earn 9.5, and no commercial/store approval is granted by this review.

## Sources and research limits

- Current main, [architecture](../architecture/architecture.md),
  [testing handbook](../engineering/development-and-testing.md),
  [integration ledger](sequential-pr-integration-2026-12-12.md),
  [engine campaign](engine-exhaustive-validation-2026-12-12.md), current registry,
  source/tests and the exact runs linked above.
- [Notion project hub](https://app.notion.com/p/3f5d7b2be1cc81fea8f5f4b450a42160),
  including branding/typography prompt and later engine/integration notes.
  Historical Flame-first and unmerged-status text must not override later approved
  Flutter rendering or the actual current merge receipts. Append a dated update;
  do not rewrite historical evidence as though it was never true.
- [Official Ludo King listing](https://play.google.com/store/apps/details?id=com.ludo.king&hl=en)
  retrieved in this audit. Publisher claims include offline AI/local, online/private
  rooms, Quick, tournaments and friends/chat. This is not hands-on competitor,
  security, latency, retention or frame-rate testing; never copy proprietary assets.
- [Supabase changelog](https://supabase.com/changelog.md) retrieved before the
  read-only inventory; current APIs/CLI details must be checked again when actually
  implementing Auth/database work. No schema or service was modified by this audit.

Recommended next coding increment: architecture-boundary/cycle/factory hardening
from current main, while iOS root-cause investigation and physical-device access
proceed independently. Then extract presentation with parity, measure performance,
complete localization/settings/release gates, and implement one accepted online
authority. This sequence preserves existing improvements and limits rework.
