# Installed iOS semantics baseline

## Observed failure

PR127 head `8cb4695ccbf21dd8a447fb7ed23aaa932ec24db7`, platform run
[48374661110](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/48374661110),
attempt 2, iOS job 148821732433, completed navigation but failed Flutter's
end-of-test semantics-handle verification. The retained unified log records:

- First test setup: outstanding handles 0, native semantics false.
- Native callback during that test: handles 1 before, 2 after; native true.
- First test teardown: handles 1, native true.
- Following tests start and end with 1 platform-owned handle and pass.

The pinned Flutter 3.35.7 SemanticsBinding creates a persistent platform-owned
handle when native semantics activates. WidgetTester records its baseline
before the test body and treats a later increase as a leak. The evidence
identifies this activation race; it does not establish an application-owned
SemanticsHandle leak. All four remaining local-stack heads contained the
identical integration entrypoint blob `f1bc229f8c68cb4b4715199ae5257424e90301ba`.

## Focused correction

Enable test-platform semantics in suite setup, before WidgetTester records its
baseline, and restore the native value in suite teardown. This keeps semantics
enabled throughout installed navigation. Flutter's individual test-owned handle
and ticker leak checks remain unchanged. No assertion, screenshot, scenario or
deadline is removed. Two regression cases verify repeated native notifications
do not add a late handle, separately owned handles must be disposed, and the
following test still exposes its semantic label.

This changes test support only. Production Dart, assets, rules, persistence,
rosters, renderer and UI are unchanged. The separate PR126 installation timeout
occurred before launch and is not explained or fixed by this correction.

## Acceptance

Local regression and full-suite results are recorded in the integration handoff.
A new exact-head installed iOS check is required before merging the corrected
entrypoint. Earlier failed runs remain historical evidence and are not counted
as passing. Physical-device, GPU performance and owner visual gates remain open.
