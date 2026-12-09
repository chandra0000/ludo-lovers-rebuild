# Release dependency rate-limit and cache scope

Refreshed PR119/122/126 release jobs148514963742/148516586261/148517365996
failed at mergeReleaseNativeLibs. Their logs identify the same upstream artifact,
`com.google.guava:listenablefuture:1.0`, and Maven Central HTTP429. Flutter's built-in
retry also failed. These runs remain failed; there is no compiler/rule defect
established by those download errors and no blind repeated rerun is appropriate.

The workflow already restores Gradle caches, but its immutable exact cache key is
shared with debug-only native jobs. A debug job can seed that key without release
runtime dependencies. A later release job hitting the same exact key cannot save
its additional downloaded files back into it. This is a source-reviewed cache
coverage limitation, not proof that caching alone caused the upstream rate limit.

Give the release job a release-specific key, retaining the same committed Pub-lock
and Gradle-wrapper hashes. Restore earlier release caches first, then existing
generic Gradle caches. A successful release job can now seed its complete dependency
set separately. No dependencies, repositories, TLS checks, credentials, action pins,
timeouts, compilation steps or failure handling are changed. No mirror or manually
injected JAR is introduced. A fresh successful profile/release/AAB job is required.

This does not guarantee cold-build Maven availability or repair a currently active
HTTP429 response. Backend rate limits remain external failures until an actual
build succeeds. The application tree is unchanged; store signing, physical/GPU
acceptance and production readiness remain separate gates.
