# Phase 2: local persistence and dice continuation — 2026-12-14

## Scope and compatibility

Baseline main: 563f677872c6c31d377b14cb959e57c16a3d6db3 (Phase 1, PR #146).
This change preserves MatchSession, current@1, board geometry/artwork, rule profiles, AI evaluation and presentation.
Launcher visibility is independent PR #147; neither branch includes the other.

## Confirmed failures and corrections

- Older screen write queues could overwrite a newer match or restore a cleared match. Storage now orders load/save/clear globally; a new match owner invalidates obsolete writers. Already-started native writes complete in order.
- Rejected/throwing native preference writes could leave SharedPreferences' optimistic cache ahead of durable state. Reload cache after failure; retain failure outcome and permit retries.
- Human dice restarted from the seed on Resume. Persist a versioned constant-size RNG continuation; consume only after MatchSession accepts a human roll. Rejected/repeated attempts do not consume it.
- Setup reused a fixed seed. Generate a secure seed once per accepted new setup; AI remains deterministic for a given seed.
- Reject malformed, unknown and absorbing RNG states before sampling, including the all-ones MWC absorbing state that would otherwise loop forever.

## Save format

SavedMatch envelope becomes v5. Engine snapshot stays v4 and preference key stays saved_local_match_v1.
v1–v4 remain readable. Those envelopes never stored RNG position: their first upgrade retains the existing seed-reset behavior; exact historical continuation cannot be reconstructed. Subsequent v5 saves continue exactly.
The local algorithm dart-vm-mwc@1 preserves the pinned Dart VM seeded dice sequence using explicit BigInt arithmetic. This is not online authority or cryptographic randomness.
The adapted SDK BSD license is bundled and registered. Future algorithm changes require a separate version and migration.

## Evidence and acceptance

Original four storage regressions reproduced before production changes. Corrected actual Home Resume test reproduced expected next roll 4 versus restarted roll 1 at seed 17.
Focused recovery tests and fatal-info analysis passed in hosted preparation run:
https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49237518273
Prepared source: 6435704a6211ff9a7f538caa32b4e625ae667044.
Tests compare 32,768 draws across eight seeds with the pinned native VM, exercise real Home Resume, repeated taps, fresh setup seed lifecycle, global storage ordering, clear supersession and failed-cache reconciliation.
Python native-process recovery validation accepts v4/v5 and rejects malformed/absorbing RNG state or recovery RNG mutation.

Full Flutter suite, normal PR CI, Android builds and installed process-death matrix require fresh final-head results. Do not treat focused tests as installed acceptance.
The Cloud root filesystem became read-only (EROFS); sources were preserved and hosted preparation used only isolated branches. Main workflows and gates were not weakened.

## Remaining gates

- Inspect current final-head CI, Android installation and force-stop recovery evidence.
- Native write acknowledgement is not a claim of filesystem fsync, power-loss safety or multi-isolate transaction support.
- iOS simulator acceptance remains open; previous main failed before app installation at simctl readiness.
- Physical Android/iPhone, production signing/store configuration, GPU performance and owner visual approval remain separate.
