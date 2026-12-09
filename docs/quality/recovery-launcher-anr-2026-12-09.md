# Recovery emulator launcher ANR investigation

PR118 head `cc9ade6c67affcd73d636aeff3dda0b40a77ffa7` passed568 local tests,
analysis/format and41 host checks, hosted foundation48361599497 and Android build.
Installed recovery48361599295 failed at the strict ActivityManager launch receipt.
Artifact16313996062 was downloaded and inspected, including the early logcat,
native failure screenshot, launch receipt and current-window dump.

## Established sequence

- 17:33:46.691 emulator time: ActivityManager reports an ANR in
  `com.google.android.apps.nexuslauncher`, input dispatch timeout/no focused window.
- Its guest memory-pressure report has some avg10=16.95 and full avg10=2.93.
- 17:33:54.242: Ludo Lovers is requested for the first time, after the launcher ANR.
- The Flutter library loads and the VM service opens. ActivityManager then reports
  Status: timeout / LaunchState: UNKNOWN after10929ms. No successful launch is claimed.
- The inspected screenshot and window dump show Pixel Launcher's ANR dialog above
  MainActivity. This establishes a pre-application launcher failure obstructing this
  acceptance attempt; it does not explain every historical timeout or certify the app.

## Single-variable mitigation under verification

Raise only the recovery emulator's guest RAM from2048M to3072M. The job recorded
15983MiB host RAM and14268MiB available immediately before emulator boot, so host
capacity supports this bounded guest increase. Keep API33/google_apis/x86_64,
Pixel2 profile, SwANGLE/default Flutter renderer,512M heap, existing deadlines,
normal APK, native preference writes, strict launch guard and all state assertions.
No dialog dismissal, test suppression, automatic retry or timeout increase.

Guest memory pressure is observed evidence; that the capacity change eliminates
the launcher ANR must still be established by a fresh run. This is not an application
code fix,2GiB physical-device acceptance,60fps proof or release approval. Preserve
the failed run and its diagnostics even if the fresh run passes. Other PR snapshots
still require their own applicable acceptance and sequential integration gates.
