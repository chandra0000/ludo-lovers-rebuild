# Artifact index readiness

Security run48370011480 checked68 hosted Pub packages with no known advisories,
then failed report retrieval. Its logs prove archive16315154506 returned302 while
the following download action's current-run index returned zero artifacts. The
archive-only probe therefore did not cover the reader's actual index dependency.
This is a failed evidence roundtrip, not a passing security job or advisory finding.

Require the exact nonexpired artifact ID in the current-run index before probing
its archive endpoint. Poll only missing entries or404 within the same15-second
outer bound; both requests share the existing per-probe budget. Authentication,
rate-limit, service, malformed/expired data and network errors remain failures.
Tokens and signed URLs are not printed. The pinned digest-enforcing reader and
byte-identical report verification remain unchanged. No timeout is increased.

Tests reproduce the archive/index visibility mismatch, exact ID/expiry validation,
shared network budget and fail-closed errors. A fresh hosted roundtrip is required
before merge. This does not certify backend/native/SDK security or change app code.
