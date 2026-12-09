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
