# Repository resumption review — 5 December 2026

## Verified source and review scope

Current main is `ef335c871fda69e63404fa47c84c7a743bdb62b2`. The latest
intended loading/AI/QA stack ends at PR120
`5f8ec353604946be92c68e90f29a694ce6f50a6e`; it is not merged main.
A fresh isolated checkout preserves both refs. No AGENTS.md was found in the
checkout or its workspace parents. Architecture, decisions, testing/release
instructions and the connected Notion branding/QA update were read.

The [inventory](evidence/repository-inventory-2026-12-05.json) covers all418 tracked
files:217 Dart files,115 test Dart files, seven workflows and82 documentation/
evidence files.360 UTF-8 files were scanned; critical startup, setup, readiness,
command/session, save, recording and CI paths received semantic review.
Binary assets were inventoried and protected assets hashed, not rewritten.
This is not a claim of manual line-by-line review of every file or a penetration test.

Main still has earlier loading behavior. PR118's coordinated preparation and
PR119's remembered difficulty exist only in the open implementation stack.
Historical handbook statements about disabled modes, double-tap selection and
old test counts are snapshots, not current mode availability. At the reviewed
candidate Local2/3/4, Classic, Quick, Team Up and VS Computer are available in
ModeRegistry; no online service is exposed. Local2 uses opposite Orange/Magenta.

## Findings and focused corrections

| Priority | Evidence | Decision |
| --- | --- | --- |
| P0 integration | PR114 advanced from fd0ec262 to d13c5d5 after later branches were created. Its seven-file correction retains current@1 as the new-match default; descendants still selected current@2 | Forward-port that exact correction without merging/resetting branches. Explicit v2 snapshots remain supported; seating schema2 is independent of rule version1 |
| P1 acceptance | PR120 Android320 job141047216132 fails at local_mode_navigation.dart:126, ensureVisible / Iterable.single: No element | AI difficulty is below a lazily built ListView boundary. Scroll until it is built before interacting and before reading restored selection; run the complete shared scenario at all four mandatory logical sizes |
| P1 test readiness | Full local suite reproduced a disabled emoji tap in match_surface_chrome_test.dart; one pump does not guarantee real image decode | Await the same board/logo readiness helper before interaction and retain all picker/toast/target assertions; initialize mock preferences per test |
| P1 iOS evidence | PR120 platform46167176929 stops during integration APK-equivalent simulator compilation at its existing300-second deadline, before installation. It is not a reproduced Flutter app crash | Build before creating/booting the simulator to remove avoidable concurrent resource demand. Retain per-stage elapsed/deadline/outcome diagnostics. Keep300 seconds; root cause of Xcode slowness remains unproven until rerun evidence |
| P1 local resilience follow-up | SavedMatchStore and PlayerNamePreferences use getString before their decode try/catch | Wrong-type preference corruption is a concrete source-review gap requiring a regression reproduction and a separate focused fix; do not describe it as an exploited vulnerability |
| P1 release evidence | No representative physical GPU frame/memory/soak/accessibility measurements, signing/store or owner visual acceptance | Keep gates open. Software recording is useful correctness/visual evidence, not60fps acceptance |
| P2 maintenance | MatchScreen969 lines, LudoGame1249, setup612; historical docs conflict with current registry | Continue focused extraction only with lifecycle regression protection; use this dated checkpoint rather than silently rewriting history |
| P1 online | Draft90/94 authority designs overlap; connected Supabase projects list is empty on this review | Reconcile one authority design before hosted Auth/RLS/abuse/reconnect acceptance. This does not block an appropriately scoped offline release |

No rules are moved to widgets, no assets or coordinate tables changed, and no
release gates, timeouts or required tests are weakened.

## CI and real video reinspection

Exact PR120 head above:

- [Foundation46167176959](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/46167176959): SUCCESS.
- [Default-renderer Android46167183307](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/46167183307): SUCCESS.
- [Normal-APK process recovery46167176927](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/46167176927): SUCCESS.
- [Platform46167176929](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/46167176929): Android build SUCCESS, iOS integration build FAILURE.
- [Recording46167183213](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/46167183213): three jobs SUCCESS,320 navigation FAILURE. Its MP4 artifact does not turn the job green.

The actual [360 native recording](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/46167183213/artifacts/15271654546)
was downloaded again, ffprobe-checked, fully decoded and inspected using overview,
dense startup and representative motion frames.57.613989s,360×800,H264,435 frames,
average7.550248fps. The artifact reports median active cadence13.176fps. The target
30fps is not met. Native Android API33, debug integration APK, Skia software.
The clip shows preparation followed by the complete approved square board/HUD,
authoritative dice/release/movement, staged capture/AI, turn handoff and victory.
900ms seeded-scenario cards disclose roster/position replacement; they are not
production navigation or edited footage. Fixtures use current@1 rolls6/3,
capture3/2, AI seed17 and near-victory1. This historical source video does not
verify the new forward-port/acceptance correction. No physical acceptance claimed.

## Legacy comparison

Reference-only legacy `ee7a4fe2ffcdde93f2945df345acec08e8f87a5f` has134 tracked
files,30 library Dart files and50 test Dart files. Actual domain Team Up helpers,
engine tests and local prototype were inspected; architecture plans are not features.

| Feature | Legacy actual source | Rebuild reviewed candidate | Decision |
| --- | --- | --- | --- |
| Local engine/Classic | Path-based local engine and provisional rule profile | MatchSession, versioned profiles, immutable commands/replay | Preserve rebuild authority; no duplicate engine |
| Team Up | team_up_rules.dart and dedicated engine/rules tests | TeamUpPolicy, domain tests and live team HUD | Already migrated; validate current source, do not blindly copy |
| Quick | No dedicated working Quick implementation found in library inventory | Versioned Quick profile and mode-specific tests | Retain rebuild implementation |
| AI/local seating | Prototype/controller behavior | Seeded difficulty, opposite2 and configured3/4 seats | Retain rebuild; preference improvement is PR119 |
| Save/recovery | No equivalent accepted production recovery evidence established | Snapshot migrations, normal-APK process recovery | Keep current schema and durability checks |
| Social | Plans do not establish working rooms/friends service | Real local presets/reactions; no hosted online service | Preserve honest local labeling |
| Auth/private rooms | Backend documentation, not deployed authority | Draft90/94 and RFC, outside released local app | Architecture/security review before integration |
| Tournament/Love/coins | Vision/navigation plans, not verified services | No accepted production service | No fabricated parity, rewards or placeholder launch buttons |

## Security and release order

The source scan found no private-key blocks or Supabase secret-key pattern in
tracked UTF-8 files, and the immutable workflow-reference guard passes. This
limited pattern check does not cover full Git history, all credential formats,
SDK/native vulnerabilities or hosted authorization. The fresh OSV query checked all68 locked hosted Pub packages with no known
advisories returned; its [receipt](evidence/pub-advisories-2026-12-05.json) excludes
SDK/native code and runtime security. An unavailable query is BLOCKED, never clean.

Integration remains114→116→117→118→119→120→this follow-up, subject to fresh
review/checks at each final ref. Reconcile114's updated current@1 commit into each
immediate child after integration; the forward-port here preserves the same end
state without claiming ancestry was repaired.115 requires selective forward-port
review from its stale base,104 requires a separately validated Flutter SDK upgrade,
121 is an independent artifact-reader update, and90/94 need joint architecture
review. Older UI branches must not overwrite direct pawn selection or approved art.
No PR was merged/closed and no branch was force-pushed during this resumption.

## Production sequence after a green local baseline

1. Complete compact/native iOS acceptance and reconcile the stack.
2. Reproduce/fix typed preference corruption independently; retain snapshot compatibility.
3. Complete English/Hindi/Telugu strings, help/privacy and persisted settings in focused changes.
4. Run physical Android/iPhone GPU/profile/accessibility/soak checks and owner visual review.
5. Introduce one server-authoritative private-Classic/Auth architecture behind gates,
   then two-client security/reconnect/load acceptance; no economy without approval.

Evidence-based readiness remains NO-GO for a global online production release.
No9.5 score is assigned from implementation or CI alone.

## Available local verification

Pinned Flutter3.35.7 / Dart3.9.2 was installed in the fresh environment and the
committed Pub lockfile resolved without dependency changes. The compact navigation
failure was reproduced before correction, then all four complete shared navigation
cases passed. Fatal-info analysis and40 host regressions pass. The old full-suite
attempt exposed the emoji readiness race recorded above; it is retained as failed,
not counted green. A fresh complete suite is required after that correction.

The [local simulation receipt](evidence/production-simulation-2026-12-05.json)
records3000 primary matches plus30 repeated matches, seeds20261128–20261227,
15256 snapshot restorations and30512 rejection probes on the candidate current@1
source. Its wrapper explicitly records the dirty-worktree application tree because
the existing runner reports committed HEAD. This avoids attributing the changed
rules default to the older base tree. Native exact-head CI remains separate.
