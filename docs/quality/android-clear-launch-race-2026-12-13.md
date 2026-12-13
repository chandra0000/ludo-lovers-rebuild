# Android package-clear launch race

## Confirmed evidence
PR #127 revision a4d9488fc8ca7c903942b38382acc0bdbd137d66, process recovery run https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49117500756 failed before reaching Home.

Retained startup-logcat records:
- 13:53:06.655: initial package force-stop for clear data.
- 13:53:06.719: harness starts MainActivity.
- 13:53:07.007: delayed clearApplicationUserData force-stop removes MainActivity.
- 13:53:07.035: ActivityManager kills the pending process start as invalid.

The launch receipt alone did not prove the delayed package clear was complete. This is a demonstrated harness race; it does not establish the cause of independent GPU or iOS simulator failures.

## Correction
Before clearing, emit a unique log marker. Require the package-specific terminal ActivityManager clearApplicationUserData acknowledgement after that marker before launching. The existing 15-second clear budget includes marker, clear, and acknowledgement. Fail closed and retain clear-data-readiness.jsonl. No application, renderer, rules, Home deadline, or retry changes.

Host regression checks cover marker ordering, wrong package, initial versus terminal acknowledgement, a single clear invocation, and deadline expiration without launch.

## Verification
Implementation awaiting fresh CI and installed-emulator verification. Historical failing evidence is retained. iOS guest RPC responsiveness remains a separate unresolved blocker. Physical-device and production GPU acceptance remain open.
