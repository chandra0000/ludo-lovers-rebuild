# Android startup acceptance evidence

PR116 head `3b6ec8b9cd89a270f9f4874919177b7806dcdaa5` passed foundation checks
and the Android build, but installed recovery run
[47547789328](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/47547789328)
failed before reaching home. Its inspected screenshot shows the Android launcher,
not the game. The failure UI dump targeted `/dev/tty`, which produced no usable XML.
The post-failure logcat tail lost startup events amid emulator boot traffic.
These findings do not establish an application crash or an infrastructure root cause.

The harness now requires an ActivityManager `am start -W` acknowledgement for the
correct component, retains each launch receipt, streams startup logcat before
installation and preserves it on failure. Failure XML uses the existing working
UIAutomator path, with activity diagnostics alongside it. Recorder processes are
bounded and reaped even when a test raises. Existing deadlines, production APK,
default renderer, native preferences and state assertions are unchanged.

Host regression checks cover zero-exit launch errors, wrong activities, valid short
and fully qualified component names, receipt retention and forced log-reader cleanup.
An installed recovery pass is still required; diagnostics alone do not fix or clear
the unresolved startup gate. The separate iOS failure in run47547789313 reached
launch but never exposed its VM service; no Flutter exception was captured. Its
root cause likewise remains unproven and is not covered by this Android change.
