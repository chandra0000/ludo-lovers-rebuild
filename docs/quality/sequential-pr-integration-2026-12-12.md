# Sequential PR integration review — 2026-12-12

This is a forward-only review against main `30df61f713c6dc4cff45b748dcfc54ef1b866425`.
Do not merge a historic branch merely to empty the PR list. Preserve the approved
board, logo, geometry, command boundary, rule profiles and current presentation.
No draft is promoted automatically and no obsolete PR is closed by this review.

## Remaining PR decisions

| PR | Classification | Evidence and next action |
| --- | --- | --- |
| #126 | Verified complete; merged | Head `fb6dd0436ae2e08e682551c87840467247c7aa7c` merges current main without force push. Retains both installer diagnostics and newer launch PID/shared deadline logic. All703 local Flutter tests,65 host tests, strict format and fatal-info analysis pass. All fresh foundation, simulation (3000 completed matches and30 deterministic replays), Android profile/release/normal-APK recovery, installed Android checkpoint and iOS simulator gates passed. Merge `8f401195d6cd2d880dbb92968c4de3a36654a741` has the exact tested tree. Both native screenshot sets decoded (12 PNGs each). |
| #127 | Requires forward integration after126 | Preserve current home storage/optional onboarding and add Rules & Help. Metadata comes from the same profile used to create a match. Fresh production-theme responsive and native route checks are required. |
| #104 | Blocked dependency compatibility | Actual solver log: audioplayers6.8.1 requires Flutter>=3.44.0; repository pins3.35.7. The tests never ran. Missing artifacts are downstream, not a separate root cause. Do not bypass constraints or silently upgrade the SDK. |
| #80 | Already implemented | Its head `0e6478d2affee11fe6251ca7ae61208520d209a9` is an ancestor of main. GitHub rejects retargeting to main with422: no new commits. No synthetic merge is needed. |
| #12 | Superseded | Current CI already performs full strict formatting and reports diffs. Old patch adds a temporary diagnostic marker to engine code; do not reintroduce it. |
| #23 | Superseded foundation | Current authoritative MatchSession and isolated Team Up profile/tests supersede this historic engine foundation. Current project-status and engine-boundary documents already contain identical content from the branch. |
| #40 | Superseded | Focus-frame widget is byte-identical to main; old MatchScreen changes must not replace current responsive HUD/accessibility. |
| #84 | Superseded | Board-artwork test is byte-identical to main. Current first-frame loading/retry widget has evolved beyond the old indicator patch. |
| #85 | Superseded presentation | Current active-player header, scaffold and tested beveled dice supersede the older five-file patch. Do not regress presentation to merge old ancestry. |
| #82 | Requires selective comparison, not a branch merge | Old pawn-target/typography/dice patch overlaps current direct selection and138 seam correction. Verify any unique coverage separately; preserve direct on-board targets. |
| #115 | Requires selective comparison | Current geometry already defines finishProgress and rejects invalid progress. Capture, landing and rematch guards have evolved in all nine touched files. Any missing scenario needs a forward regression test, not old coordinate tables. |
| #88 | Superseded simulator approach | Current harness owns its isolated simulator, validates app PID receipts and enforces shared launch deadlines/cleanup. Do not replace it with obsolete provisioned-device assumptions. |
| #78 | Requires refreshed experiment | Historical renderer comparison changes stale baseline SHAs and conflicts with current diagnostic workflows. Default GPU acceptance remains a separate open gate; software recording does not clear it. |
| #29 | Blocked visual-contract decision | Old raw-source mask is not the current approved board derivative/registration. Do not swap approved rendering simply because the historic draft exists. Requires explicit pixel/visual parity review. |
| #39 | Requires forward-porting and measurements | Isolated renderer benchmark screen/tests are absent from current main. Draft experiment needs current geometry/assets and comparable physical profile measurements; no whole-game Flame migration. |
| #90 | Blocked joint authority review | Draft wire decoder is not a hosted authenticated service. Resolve its boundary with94; assess authorization, idempotent roll generation and stale-command handling before exposing online play. |
| #94 | Blocked security/product/runtime acceptance | Draft adds Dart HTTP authority, Edge relay and SQL, including virtual-coin escrow. SQL/RLS, concurrent balances, authenticated clients and deployment are unverified. Reconcile one authority design and approved economy scope; keep online unavailable. |

## Native acceptance scope

Help captures and assertions are added to the existing installed navigation case,
not a separate demonstration app. Both the introduction and settings/save guidance
must be acknowledged by native screenshot capture. Existing repeated exits,
local modes, names, geometry and gameplay assertions stay enabled.

Production-themed widget checks cover320x640,360x800,393x873,430x932 at100% and200%
text scale with24dp safe insets. These are widget evidence, not physical acceptance.

## Gates that remain independent

A green merge is not owner visual approval, physical Android/iPhone acceptance,
production GPU/60fps evidence, release signing/store configuration, backend RLS
or authenticated online acceptance. Existing recordings and benchmark limitations
remain historical evidence and must not be relabelled as current performance.

This ledger records inspected decisions, not a claim that every PR was merged.
