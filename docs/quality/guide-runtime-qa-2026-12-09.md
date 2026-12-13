# Guide branch installed-recovery follow-up

PR127 sourcefd0c937 passed611 local Flutter tests, hosted foundation, simulation
and installed iOS/Android platform checks. Its separate normal-APK recovery run
48355165571 failed before home. Artifact16309762394 was downloaded and inspected:
the screenshot shows the Android launcher; the only receipt says `Starting: Intent`.
No ActivityManager completion status was retained, and `/dev/tty` produced no
usable failure hierarchy. The startup cause remains unproven.

Reuse PR116's validated bounded `am start -W` receipt guard and early logcat stream,
retaining PR127's package-scoped Home checks and prohibition on tapping legacy
SKIP in unrelated windows. Use the working UIAutomator path and retain activity
diagnostics on failure. All42 host checks pass, including rejected/wrong activity
receipts, package filtering and cleanup after test failure. The original15s ADB,
45s home readiness and workflow deadlines remain unchanged.

No application/library, asset, rule, state or preference change is included. The
prior611-test and native platform receipts remain evidence for the unchanged app
tree, not a passing new recovery run. A fresh installed recovery run is required.
Do not label the startup failure infrastructure or claim its root cause is fixed
merely because diagnostic coverage improved. No release gate is cleared.


## Forward integration — 2026-12-12

Reconciled with main after126 (`8f401195d6cd2d880dbb92968c4de3a36654a741`).
The current storage-recovery home screen and optional onboarding remain intact.
Help is read-only and uses the production theme and exact ModeDefinition profiles.
Executed locally:712 Flutter tests passed (6m02), fatal-info analysis passed,
strict formatting passed (236 files unchanged),65 host tests passed. The nine
focused Help checks include100%/200% text scaling at all four target viewports.
Widget captures use bundled fonts and are not installed-device acceptance.

The existing installed navigation case now opens and scrolls Help, requires two
acknowledged native captures, returns to the same lobby, then continues all three
exit/re-entry cycles. It scrolls the setup entry into view after guide navigation.
Fresh exact-head hosted platform, APK recovery and Android checkpoint checks are
required before merge; no previous run is substituted for the new route.
