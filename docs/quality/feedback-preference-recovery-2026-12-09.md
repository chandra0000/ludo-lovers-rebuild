# Recover wrong-type feedback preferences

Source: PR123 after QA124, `f1e7f9097ef01e6f96377542f94d98ba5d3ab2da`.
This focused follow-up belongs after the existing local-game integration stack.

Four regressions reproduced a TypeError when a bool, int, double or string-list
occupied `game_feedback_preferences_v1`. The store called getString before its
decoder guard. MatchScreen catches this error and retains its in-memory defaults,
so this is not evidence of an app crash or the cause of the Android startup failure.
The malformed preference remained stored and failed again on later matches.

The store now validates the untyped value, removes only the malformed feedback key
and returns the existing sound/haptic/reduced-motion defaults. Healthy JSON and
schema1 remain unchanged. Actual platform/storage errors still propagate to the
existing UI recovery boundary; no dice, engine, roster, save or geometry changes.

The regressions verify fallback, key removal, preservation of preferred names and
an unrelated setting, and a subsequent successful preference save/load. Existing
feedback-control and match-interaction regressions remain required. Native runtime,
physical-device and release acceptance remain separate gates.
