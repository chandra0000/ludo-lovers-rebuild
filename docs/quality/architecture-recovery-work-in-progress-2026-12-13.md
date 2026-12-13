# Architecture recovery checkpoint — not merge-ready

This branch preserves in-progress work while the selected Cloud computer cannot start. It is separate from the unpublished local refactor/architecture-boundaries workspace and does not overwrite it.

Prepared changes: explicit caller-owned onboarding completion; presentation-only turn coordinator moved out of the domain directory; shared command factory; extracted live board/dice/status presentation; dialog composition moved to MatchDialogs. Current@1, MatchSession authority, geometry and approved assets remain unchanged.

This is an unverified checkpoint, not a production-ready PR. Complete parser/resolved-type boundary tests, format/analysis, full regressions, actual before/after captures and installed checks before integration. Reconcile the independently investigated home-lane feedback boundary fix and any newer main changes before publishing a reviewable PR. No test, screenshot, native or owner release gate is cleared.
