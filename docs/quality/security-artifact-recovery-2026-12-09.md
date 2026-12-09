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
are preserved. No longer job timeout or suppressed failure is introduced.

The first fresh run,48349717019, proved that the scoped reader could list the exact
artifact but the immediate archive request still returned404. That same archive
was downloadable through the connected API later. This narrows the failure to
archive access/availability rather than name lookup; it does not establish whether
visibility timing or token handling caused the first failure. A15-second bounded
archive-readiness probe now checks the exact authenticated endpoint before the
unchanged digest-enforcing reader runs. Only404 is polled; permission, rate-limit,
service and network errors fail immediately. No token or signed URL is printed.
The fresh roundtrip must still pass before this mitigation is accepted.

Local validation: immutable workflow reference checks and advisory/guard regression
tests. A successful fresh hosted upload/download roundtrip is required before merge.
This check covers public OSV Pub advisories, not SDK/native vulnerabilities, secrets,
backend authorization, production signing or physical-device acceptance.
