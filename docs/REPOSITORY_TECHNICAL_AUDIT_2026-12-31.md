# Repository technical audit — 2026-12-31

## Scope and evidence

This review is based on the repository tree, README, Flutter manifest, workflow definitions, current issue/PR metadata, and GitHub Actions run metadata visible on 2026-12-31. It is not a physical-device acceptance report, and it does not claim local Flutter commands were executed by this audit.

## Current architecture and strengths

- Flutter application is located under `apps/mobile`.
- The README documents a domain-first game architecture, versioned rule profiles, MatchSession command routing, and product constraints.
- `pubspec.yaml` pins the Riverpod and analyzer versions and uses constrained ranges for Flame, audio and preferences.
- The Flutter workflow uses a pinned Flutter SDK, pinned third-party actions, read-only contents permissions, strict non-mutating formatting, static analysis, tests, screenshot artifacts and benchmark capture.
- A separate dependency-security workflow is present. The 2026-12-28 main-branch dependency-security run completed successfully.

## Findings requiring attention

### P0 — Release acceptance is still evidence-gated

The physical Android acceptance protocol explicitly remains pending. Emulator/widget results are not substitutes for real-device checks. Keep board visual approval and device performance claims blocked until the documented phone runs and owner sign-off exist.

### P1 — Dependency update PR #104 is not validated

The 2026-12-25 dependency-update run failed because the update selected `audioplayers 6.8.1`, which requires Flutter SDK `>=3.44.0`, while the repository workflows pin Flutter `3.35.7`. The deterministic match simulation failed for the same dependency-resolution reason and did not execute. This is a dependency/SDK compatibility failure, not a gameplay-rule failure. Keep the dependency on a release compatible with the pinned SDK, or make a separately planned Flutter SDK upgrade with the full CI/device acceptance matrix.

### P1 — Performance PRs #151 and #152 need evidence

- PR #151 caches immutable pawn projections by game snapshot identity.
- PR #152 adds per-pawn repaint boundaries and targets PR #151's branch.
- These changes should be measured against the same release/profile build and representative device. Repaint boundaries can trade raster isolation for extra layers/memory; accept only with before/after frame timing, raster stats and memory evidence.
- Preserve the current rule profiles and game transition semantics. Performance work must not alter game rules or approved artwork.

### P1 — Open release and reliability work

Current open work includes Android multi-mode scenario timeout investigation (#131), emulator disconnect diagnosis (#83), board visual acceptance (#41), release readiness (#27), Team Up porting (#19), and authoritative engine audit (#18). Confirm issue state and owner before starting overlapping work.

### P2 — Documentation freshness

`docs/PROJECT_STATUS.md` is dated 2026-11-10 and should be updated after each verified milestone. Keep dated evidence and explicit pending gates rather than converting plans into completion claims.

## Recommended sequence

1. Re-run the dependency update against the current main commit and capture the exact Pub solver output; resolve constraints in a dedicated PR.
2. Review #151 and #152 as one performance experiment. Capture baseline and candidate profile-build metrics on the same physical Android device.
3. Complete the outstanding P0 board visual approval and physical-device scenarios before release claims.
4. Update project status only with linked commit SHAs, CI run URLs, artifact references and owner-approved evidence.
5. Keep private/online multiplayer drafts disabled from production until server authority, authentication, authorization, RLS, rate limiting, reconnect and abuse tests are complete.

## Non-goals and safeguards

- Do not change the default rule profile or reinterpret existing saved matches.
- Do not redesign, crop, stretch or recolor approved board/brand artwork.
- Do not merge existing open PRs as part of this audit.
- Do not mark physical-device acceptance complete from CI-only evidence.

## Verification record

- Main dependency-security workflow: successful on 2026-12-28.
- Dependency-update PR #104: dependency resolution failed in observed Flutter and simulation jobs on 2026-12-25 because audioplayers 6.8.1 requires Flutter >=3.44.0 but CI pins 3.35.7.
- PR #151 and #152: open at audit time; no performance acceptance evidence was established by this review.
- Physical-device acceptance: pending according to the repository protocol.
