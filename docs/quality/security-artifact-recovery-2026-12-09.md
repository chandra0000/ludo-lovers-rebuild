# Security report artifact recovery

Baseline: `5789b9e310c645dce77c6bf96324ab79ad6ce27b`.

Scheduled run [47905753733](https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/47905753733)
passed its resolved Pub advisory query, finalized artifact `16097807572`, then failed
the name-based report download. This is a failed evidence roundtrip, not evidence
of an advisory finding or a passing overall security job. The exact artifact-service
visibility cause is not established; upgrading the reader alone did not eliminate it.

The recovery uses the upload action's immutable artifact ID and explicitly scoped
current-run GitHub API access. Only the advisory job receives `actions: read`;
repository contents remain read-only. The pinned reader, default digest rejection,
strict advisory errors, retained failure reports and byte-identical roundtrip check
are preserved. No retry, longer timeout or suppressed failure is introduced.

Local validation: immutable workflow reference checks and advisory/guard regression
tests. A successful fresh hosted upload/download roundtrip is required before merge.
This check covers public OSV Pub advisories, not SDK/native vulnerabilities, secrets,
backend authorization, production signing or physical-device acceptance.
