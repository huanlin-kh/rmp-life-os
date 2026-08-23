# Canonical Client↔Relay Closure Construction Evidence

Status: **LOCAL CONSTRUCTION AND VALIDATION PASS / EXTERNAL GATES PENDING**

## Scope

- Exact: `73 paths / 49 ADD / 24 MODIFY / 0 DELETE`
- Ordered Path SHA-256: `072284c1d119eb866dd3b18914eeaaf1d0f24fbe12d52bb7cf5fb73deb5cf8ac`
- Manifest-external paths: `0`
- Path 74: `PROHIBITED`

## TDD result

Four focused TypeScript files first failed because the Supabase Auth adapter,
session lifecycle, production Composition Root wiring, and application lifecycle
did not exist. The offline XCTest target then failed at the missing Relay
invalidation boundary. After the minimum implementation, the focused
TypeScript suite passed `10/10` and the lifecycle XCTest suite passed `16/16`.

The production path is now Supabase Auth → `ClientAuthSessionProvider` →
`ClientAuthLifecycleController` → `RelaySessionAuthority`. Refresh replaces the
Relay projection atomically; restore, logout, expiry, revocation, corrupt
session, background, and restart paths clear or revalidate without persisting or
logging token material.

The pre-Candidate review also closed the authenticated-boundary race and
identity gaps with behavior-first regression coverage: a late restore cannot
overwrite a newer sign-in, an old Relay response cannot invalidate a refreshed
projection, expired projections fail locally, JWT user/session UUIDs must
match the official Supabase session, server-side Supabase keys are rejected,
revocation/sign-out close the old auth-event epoch, and app termination destroys
the in-memory session. The generated Info.plist
has explicit non-secret build-setting channels for the Supabase URL,
publishable key, and Relay URL; Hosted CI compiles the Staging E2E target
without credentials.

The terminal-state regression was fixed under a second explicit RED/GREEN
cycle: pending sign-out plus token refresh and revocation plus token refresh
both first reproduced an erroneous return to `authenticated`, then passed after
the terminal transition advanced and cancelled the old observation epoch.

## Local gates

- Auth/lifecycle focused TypeScript: `4/4 files; 10/10 tests PASS`
- Offline lifecycle XCTest: `16/16 PASS`
- Client↔Relay focused regression: `10/10 files; 34/34 tests PASS`
- Full tests / P0: `246/246 files; 2138/2138 tests PASS`
- P1 Frozen/Foundation: `185/185 files; 1669/1669 tests PASS`
- P2 Existing Product Track: `13/13 files; 181/181 tests PASS`
- P3 Cross-Track Governance: `8/8 files; 27/27 tests PASS`
- TypeScript: `PASS`
- Lint: `0 errors / 34 inherited warnings`
- iOS Debug Build: `PASS`
- iOS Release Build: `PASS`

Candidate identity, Clean Replay A/B, Hosted CI, Staging E2E, applicable device
validation, and release operations remain pending and are not inferred from
these local results.
