# Explicit native iOS launch receipt within the existing deadline

## Observed failure

Main664737ae31247922e138b397ba7dbc255dbf86cb has exactly the validated133 tree.
Post-merge foundation48719732577 and Android checkpoint48719732550 pass, but
platform48719732650 fails its installed iOS step. The integration app builds in
35.128s, boot readiness completes in63.827s and installation succeeds in23.784s.
The following console-attached launch does not establish a VM service within60s.

Downloaded artifact16490690014 contains an empty integration-console.txt,147-byte
unified log, no Runner entry in the captured service list and no listener on the
requested loopback port49385. The valid1206×2622 screenshot shows SpringBoard
with Ludo Lovers installed, not a running match or a black gameplay board.
Cleanup shutdown/delete succeeds. These observations do not establish an app
regression, console-attachment root cause or a specific simulator defect.
Earlier132/126 install timeouts are distinct failures, not this launch failure.
No unchanged retry was performed.

## Controlled harness correction

Use one noninteractive simctl launch and require its native PID receipt for the
exact expected bundle before probing Dart. A pending console-attached process
is no longer treated as launch evidence. Validate one positive signed32-bit PID;
reject empty, wrong-bundle, duplicate, negative/zero and malformed receipts.
Store merged native stdout/stderr in integration-console.txt and the accepted
receipt in launch-receipt.json. Preserve the pre-launch Runner unified-log stream.

The original combined launch/VM budget remains60seconds. Native launch is capped
at30seconds; elapsed launch time is deducted from the remaining VM budget. It is
not30+60. Each HTTP probe is capped by remaining time. No retry, driver, screenshot,
build, install, test or cleanup deadline is increased. Existing driver180s and
required screenshot checks remain. Failed launch/receipt/VM prevents driver entry.
Partial native timeout output is retained and diagnostic write failure cannot
replace the original native failure. The new stage log distinguishes native
command completion from VM readiness. Loopback debug profiling/auth settings,
production app, bundle identity and owned-simulator cleanup remain unchanged.

The controlled variable is the test launcher, not game code. Success will verify
this execution path, not prove the underlying historical timeout cause or
physical iOS acceptance. A remaining install/boot/VM failure must remain red.

## Validation

All61 host tests pass locally, including seven new tests for receipt validation,
noninteractive arguments, combined deadline accounting, invalid-receipt rejection,
native timeout output, original-error preservation and stderr/stage diagnostics.
Python compilation and git diff checks pass. apps/ and all production artifacts
are byte-identical to merged133; rerunning its625 Flutter tests locally would not
exercise this Python-only change. Hosted cross-platform acceptance will compile
and install the real app and retain its existing navigation/mode checks.

Fresh exact-head runtime evidence and final conclusions belong in the PR handoff.
A source edit or unit mock is not a verified native fix. No main merge, timeout
increase, hidden failure, physical/device/GPU, owner visual or store approval is
claimed for this candidate.
