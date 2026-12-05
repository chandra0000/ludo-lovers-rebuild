# Bound native driver evidence export

This QA-only follow-up keeps the entire production lib tree identical to PR123
`a20ca116a60a9d41d3bc0fd07eba252346c037a2` (lib tree
`2b9391bac3fc8e67dd62058faa0056a5b98929d3`). No game, UI, assets, schema or rules change.

## Observed failure and isolated stage

PR122 platform47539825517 passes installed iOS. PR123 platform47540676260 fails
in host attach/export despite printing All tests passed. Its retained stage ledger
shows integration compilation35.043s, boot readiness106.158s, install53.749s,
then host driver failure at180.748s against the unchanged180s deadline. Native
screenshots were uploaded (artifact15942265975,43540666 ZIP bytes).
Old failed runs remain failures; test output alone does not certify a green job.

The pinned extended integration driver validates/screenshots, closes its VM driver,
prints All tests passed, then invokes its default response callback before exit.
That callback pretty-encodes and writes the entire response including all PNG byte
arrays, duplicating images already written by onScreenshot. The failure is isolated
to that post-result export window; no app crash or engine failure is inferred.
CPU versus filesystem delay inside that export is not separately measured.

## Focused correction

Use an explicit response callback that keeps non-image diagnostic data and replaces
SDK screenshot arrays with receipts: name, PNG filename, byte length and IHDR
dimensions. Every receipt requires an existing file of the expected size and a
valid PNG header; duplicate/path-traversal names, missing/partial/invalid files fail.
The real screenshot callback and required-PNG verifier remain mandatory. PNG files
are unchanged and flushed; no screenshot is disabled, synthesized or dropped.
Android's external native-capture/ack path legitimately has no SDK screenshot
array; its existing Python PNG checks remain independent and required.

The metadata write is bounded and rejects non-image JSON above1MiB instead of
silently discarding it. On failed tests it preserves the same compact diagnostics;
the SDK still exits nonzero. The normal180s host deadline and all test/build/attach
limits are unchanged. The installed-iOS artifact includes the JSON receipt beside
its real PNGs. No force-exit-after-pass-log or suppressed test assertion is added.

Seven regressions cover a2MiB image retained byte-for-byte while JSON stays under
1KiB, missing/partial/bad images, unsafe/duplicate names, overlarge non-image data,
and Android's empty-SDK response. Full598 tests, strict formatting, fatal-info
analysis and fresh installed iOS/default Android checks are required. Host40 checks
and immutable workflow pins remain required. Implementation is not a native pass.

This fixes a concrete evidence-export cost. The earlier PR114 native accessibility
activation/handle assertion is a different historical failure, not silently relabeled
fixed. Physical hardware, GPU performance, owner visuals, store signing and hosted
online security remain separate gates.
