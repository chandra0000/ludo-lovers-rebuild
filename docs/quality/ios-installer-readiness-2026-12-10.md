# iOS installation readiness and retained failure evidence

PR126 platform runs48374578486 and48452377896 exceeded the90-second
`simctl install` deadline before any application launch. A retained native
screenshot shows SpringBoard; launchctl lists installation services. This
identifies the failing stage, not the cause of the service stall. Other heads
passed installed acceptance, including123 on48452266951 and127 on48452492672.
Passing a descendant does not turn126's failed check into a pass.

The existing gate checked simulator boot state but did not query the installation
service before mutating it. Add one30-second `simctl listapps` service-readiness
query on the owned isolated device. A failed, timed-out or empty reply prevents
installation and fails acceptance; no automatic retry is added. The installation
deadline remains90 seconds, boot readiness180, driver180 and build300. This is
an additional health gate, not an increased installation timeout or a proven
root-cause correction. Only a new exact-head run can verify the change.

On failure, collect the owned guest's last3minutes of installd, installation
coordination and proxy logs in addition to the existing screenshot/service/port
evidence. The query has the same10-second diagnostic bound and64KiB output cap;
truncation and query failures are explicit. Original acceptance errors and
isolated-device cleanup remain authoritative. No query uses another booted device.

Three host regressions verify ordering, unchanged installation deadline, no
installation/retry after a failed health query, and rejection of an empty reply.
Production Dart, visuals, approved assets, game rules and saved-state behavior
are unchanged. Earlier failures remain recorded. Physical-device, GPU, owner
visual and store release gates are not cleared by this work.
