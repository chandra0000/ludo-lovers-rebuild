# Recover malformed local preference types

Source base: PR122 b60f64b95c45f9f4d4cacfa2e621c1a76b8c5f9a.
This is a separate local persistence hardening change, not a new save schema.

## Confirmed defect

SavedMatchStore.load and PlayerNamePreferences.load called getString before their
JSON error handling. A supported SharedPreferences value of bool/int/double/list
under either key throws TypeError; Home starts both loaders asynchronously, so
this can surface as an uncaught startup error instead of a safe absent-save/name
fallback. Eight dedicated reproduction cases failed before the correction.
This is corrupt local data handling, not a demonstrated remote vulnerability.

## Correction

Inspect the stored Object before casting. A missing value keeps the existing
fallback. A non-string value removes only that malformed key and returns no saved
match or no preferred names. A valid string follows the existing versioned decoder,
migrations and validation. Genuine storage I/O/write errors are not swallowed.
No engine rules, board assets, player IDs, mode gates, schema/storage keys or
healthy saved games/names change. No raw saved data or player names are logged.

Eight type regressions verify both stores, preserving the other valid store and
an unrelated key. A ninth regression launches the actual Flutter app with both
keys malformed and verifies Home, no misleading Resume and clean teardown.
Existing save/upgrade/named-flow checks remain required. The focused20-test group
passed before final lint-only comma corrections. Complete591-test execution,
strict formatting, fatal-info analysis and exact-head CI/native checks remain
separate verification gates; this document does not claim unexecuted passes.

Native process death, physical device, performance and owner/release acceptance
remain separate. This improves one reproduced local startup failure mode; it does
not certify every OS storage error or complete production readiness.
