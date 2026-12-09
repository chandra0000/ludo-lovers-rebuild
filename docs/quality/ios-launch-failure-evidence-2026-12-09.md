# Installed iOS launch-failure evidence

Jobs148513668899 and148514747198 built and installed their integration apps,
but did not expose the expected VM service within the existing60-second deadline.
Their console/unified logs do not establish a Flutter exception or a reliable
root cause. Do not label them infrastructure failures or count missing PNGs as passed.

The existing QA launcher now retains a native screenshot for its own isolated
simulator, that simulator's process-service list and listeners on the requested
loopback VM port when acceptance raises. Each diagnostic command is bounded10s,
output is capped and failures are recorded. The original exception is re-raised
and the existing simulator/process cleanup still runs. No service/driver/build
deadline, app code, renderer, authentication flag or required screenshot gate changes.

Host regressions cover owned-device/port targeting, no-device safety and preservation
of the original failure when diagnostics time out. Existing build-before-boot checks
remain. A hosted run is required to verify actual native collection; host mocks are
not simulator acceptance. The new evidence may distinguish a blocked launch from
an unexpected VM binding; no root-cause correction or physical release gate is claimed.
