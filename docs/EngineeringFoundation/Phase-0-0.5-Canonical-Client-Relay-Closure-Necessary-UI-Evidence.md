# Canonical Client↔Relay Closure Necessary UI Evidence

Status: **LOCAL PASS / 100 OF 100 INHERITED AND REVALIDATED**

The accepted Necessary UI surface remains intact. Exact 73 adds one minimal
authentication gate at the existing application entry, covering unauthenticated,
authenticating, authenticated, expired, revoked, restore-failed, and
service-paused states without creating a second product entry. Loading, success,
empty, failure, paused, recovery, and history behavior remain covered by the
repository full regression and successful iOS Debug/Release builds.

- Second product UI entry: `0`
- UI direct Provider dependency: `0`
- UI direct persistence authority: `0`
- Existing Necessary UI regression failures: `0`
- Authentication lifecycle UI states: `7/7 locally represented`
- New snapshot drift: `0`

Simulator and physical-device observations are recorded only after their dedicated E2E gates execute.
