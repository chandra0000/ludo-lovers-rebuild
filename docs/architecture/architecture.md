# Architecture

## Repository layout

```text
apps/mobile/
  assets/                 Runtime images and fonts
  lib/
    main.dart             Flutter entry point
    src/
      app.dart            MaterialApp, theme, root navigation
      features/
        home/             Home screen and navigation
        match/            Match screen and presentation
      game/
        domain/           Pure rules, geometry, AI and saved-match DTO
        application/      Authoritative MatchSession command boundary
        infrastructure/   SharedPreferences storage adapter
        presentation/     Flutter-specific player styling
  test/                   Unit, geometry, asset, and widget tests

assets/images/
  board/                  Canonical board artwork
  branding/               App icon and brand artwork

docs/
  product/                Product requirements
  architecture/           Architecture and module boundaries
  game/                   Rules profile
  assets/                 Asset contract
  engineering/            Rendering, animation, development, QA
```

The current Flutter source lives under `apps/mobile`. Keep Flutter-specific code inside that app.

## Phase 1 authority and presentation boundaries — 2026-12-14

Current local command flow:

```text
MatchScreen / MatchTurnCoordinator
  → MatchCommandController
  → MatchTurnPresenter
  → MatchSession.execute
  → immutable LudoGame + typed events
```

`MatchCommandFactory` is the single pure constructor for local roll/move/pass
command metadata. It captures the supplied session's match ID, seat actor ID and
state version; callers retain existing command IDs and seeded roll generation.
It grants no authority: MatchSession still rejects wrong actors, stale/duplicate
commands and illegal actions. The former unused `MatchController` constructor
helper has been relocated/reused rather than retained as a second implementation.

`MatchTurnPresenter` is the Riverpod adapter previously named `LudoTurnEngine`.
It now lives in `src/features/match`, not a competing `features/game/domain`
directory. Phase names/values, automatic-choice presentation, restoration and
accepted/rejected dispatch behavior are unchanged; they are not saved schema
fields. Canonical rules/application code remains independent of Flutter/Flame.

Read-only rendering surfaces are `MatchBoardScene`, `MatchDicePresentation` and
`MatchStatusPresentation`/`MatchStatusLabel`. MatchScreen retains route/lifecycle,
controller disposal, persistence and feedback ownership. The board borrows the
existing animation controllers and UI key registry; it never creates a session,
clock or storage adapter. Its `readFrame` callback is evaluated on every animation
tick, since capture/landing metadata can change without rebuilding MatchScreen.
Do not replace that callback with a frame cached only at parent build time.

The parsed import graph checks canonical engine paths, conditional directives,
part ownership, storage-to-presentation backedges, read-only view dependencies,
public type-name uniqueness and production import cycles. A resolved-member guard
checks calls and tear-offs, aliases, dynamic receivers and command constructors.
Only the presenter dispatches production UI commands directly to MatchSession;
only the factory constructs their metadata. Pure `SeededLudoAi` look-ahead is an
explicit exception for immutable candidate `LudoGame` evaluation, not for live
session execution. These are engineering regression gates, not an online security
boundary or a proof against arbitrary metaprogramming/runtime code generation.

Later dated sections below preserve historical implementation evidence. Consult
the current `ModeRegistry` for availability: its existing local modes are available
at this baseline, while compatibility/current@1 remains the default. Older notes
describing Classic/Quick/Team as previews are historical, not a new gate override.

## Dependency direction

- Domain rules and board geometry must not depend on Flutter widgets.
- Presentation reads game state and sends user actions to the domain layer.
- Animation interpolates between authoritative game positions; it never decides whether a move is legal.
- Asset paths and visual calibration are documented and tested.
- Tests should exercise rules independently from widget rendering wherever possible.

## State flow

1. A player requests a dice roll.
2. The UI asks the game layer to roll a value.
3. The engine calculates legal pawn choices.
4. The player selects a legal pawn.
5. The engine returns the next immutable game state.
6. Presentation animates from the previous pawn position to the new authoritative position.
7. The UI displays the resulting turn, capture, extra turn, or winner.

## Current implementation note — 2026-11-16

`MatchSession` owns accepted roll/move/pass transitions over immutable `LudoGame`.
`MatchCommandController` dispatches commands; dedicated turn, AI, animation and
persistence controllers coordinate presentation without duplicating rules.
Human dice remain injectable, seeded local randomness is preserved, and AI chooses
only engine-legal moves. No rule-profile defaults change in this work.

The pure `SavedMatch` DTO and codec live in `game/domain/persistence/saved_match.dart`.
`game/infrastructure/persistence/saved_match_store.dart` owns SharedPreferences I/O.
The snapshot constructor copies AI seats into an unmodifiable set so queued writes
capture the original metadata. Storage key, JSON schemas and migration behavior
are unchanged. Internal consumers now import the DTO and adapter explicitly.

`engine_architecture_boundary_test.dart` enforces that domain/application imports
stay in their permitted layers and use no Flutter, Flame, storage or other package
dependencies. Application may depend on domain; domain cannot depend on application.

On restoration, every pending accepted dice result is resolved for presentation,
including human seats. A human roll with no legal pawn schedules the ordinary
engine-validated pass; a single legal pawn follows the existing delayed automatic
move. No new roll is generated. Restored animation progress is not replayed.

The 576×1024 design canvas retains one uniform transform. Actual four-viewport PNGs
and native halo transparency tests protect rendering; visual and physical-device
acceptance remain separate gates.

## Rendering contract

The game artwork is a visual layer. Pawns, dice, selection states, and transient effects are separate Flutter-rendered layers above it. Do not bake changing game state into a static board image.


## Legacy repository boundary

The older `chandra0000/ludo-lovers` repository is reference-only. Current app code, game state, geometry, assets, and tests must live in this rebuild. See [legacy repository isolation and migration guardrails](legacy-repository-isolation.md) before porting any old behavior. Do not introduce a second engine or coordinate table to preserve compatibility with the old app.

## Premium V2 presentation ownership

`MatchTurnCoordinator` coordinates command dispatch, engine-legal automatic
selection and AI scheduling. It never calculates movement/capture/victory rules.
MatchScreen owns route/lifecycle integration and passes accepted events to the
animation lifecycle. Accepted command persistence has one serialized entry point.
`MatchPawnLayer`, `MatchDestinationPreview` and `MatchResultPresentation` are
read-only render/action surfaces. They do not own sessions, clocks or storage.

## Versioned local modes and recovery — 2026-11-18

The earlier schema-preservation note describes its historical increment. Current
engine/save envelopes are v4, migrate supported v1–v3 data and fail closed for
unknown versions, mismatched mode/profile/seat configuration and inconsistent team
metadata. `MatchConfiguration` records mode/version/canonical active seats;
`ModeRegistry` describes availability separately from the existence of engine code.
Compatibility remains the default; Classic/Quick/Team are gated internal previews.
Names/profiles persist independently from authoritative player IDs and team seats.

Pure `TeamUpPolicy` defines friendly relationships, immutable unsafe-stack priority,
departure/arrival resolution and scheduled-seat recipients. LudoGame invokes that
policy and emits typed capture/priority/transfer/win events; read-only team HUD and
AI consume those events/snapshots. A team result keeps winning team and final
finisher. No widget decides stack, bonus or victory behavior.

`PremiumMatchLayout` uses independent profile, square board-stage and bottom HUD
regions. Only board overlays share the calibrated 576×1024 reference transform.
The complete existing artwork extraction fits inside the square stage, and all
logical pawn anchors/hitboxes remain unchanged.

[Online architecture RFC](online-classic-private-rooms-rfc.md) is proposed, not an
implemented transport/server or authorization to deploy. The existing pure engine
will be shared after architecture acceptance; no duplicated online rules engine.

## Royal unified scaffold — current live presentation

The owner's final royal UI prompt supersedes the earlier PremiumMatchLayout
top-only profile row. GameBoardScaffold now owns one adaptive surface for FFA,
1v1, computer and Team-Up configurations. PlayerSlotResolver separates visual
Orange/Green and Blue/Magenta slots from authoritative turn order. PlayerProfileCard
shows stable profile IDs/names, participation, robot/thinking state and domain
team identity. Header/dice centers align; board overlays retain the same transform.

RoyalBackdrop uses a static, cached, pointer/semantics-excluded painter; profile
rows and dice effects clip to HUD bounds. SocialOverlayCoordinator is local-only
presentation with bounded per-seat feedback and cancelable expiry. MatchAiScheduler
now cancels its actual timer on pause/restart/dispose as well as invalidating the
generation; the authoritative session and AI evaluation are unchanged. The
legacy layout stays only as a pixel-regression reference.

## Lobby I/O boundary — 2026-12-11

HomeStorageController coordinates lobby reads/retry and confirmed removal through
HomeStorage. It preserves the last known snapshot on failure, rejects stale read
completions and guards match entry while local data is uncertain. It is separate
from MatchSession and never interprets gameplay rules. SavedMatchStore checks
removal acknowledgement and refreshes its preferences cache after failure; lobby
recovery explicitly reloads durable match storage before proceeding. A pending
platform deletion stays guarded until its actual acknowledgement, since a timeout
cannot cancel that write. Save format, keys and migrations remain unchanged.
