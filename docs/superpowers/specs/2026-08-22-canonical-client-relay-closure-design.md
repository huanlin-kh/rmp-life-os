# Canonical Client Authentication, Relay E2E, and Release Closure Design

## Authority and scope

Supabase Auth is the only Client JWT/session authority. `RelaySessionAuthority` is an in-memory projection used only by the Relay request boundary; it cannot sign in, mint tokens, refresh sessions, or persist credentials. `ApplicationCompositionRoot` owns installation and lifecycle coordination. Provider secrets remain Relay-server-only.

This design closes Phase 0–0.5 Client authentication, Client↔Relay production wiring, bounded Staging E2E, and non-production release operations. It does not add membership, subscription, account-management, Production deployment, Closed Beta release, or a second product entry.

## Components

### Environment boundary

`ClientAuthEnvironment` reads three non-secret values from the generated Info.plist or process environment: Supabase URL, Supabase publishable key, and Relay URL. All URLs must be HTTPS. Missing, malformed, or secret-shaped configuration fails closed before a session or Relay request is created.

### Session source and storage

`SupabaseAuthSessionAdapter` wraps the pinned official Supabase Swift Auth client. The SDK's Keychain-backed local storage is the only persisted Client session store. Access and refresh tokens never enter `UserDefaults`, SwiftData, UI models, analytics, logs, Evidence, or snapshots.

`ClientAuthSession` is a validated short-lived projection containing the Supabase user UUID, JWT session UUID, expiry, and access token. The session UUID is read from the authenticated JWT `session_id` claim; missing or malformed identities are rejected rather than substituted.

### Lifecycle coordinator

`ClientAuthLifecycleController` is the single bridge from Supabase Auth events to `RelaySessionAuthority`. It restores on cold start, serializes concurrent refresh, atomically replaces the Relay projection after refresh, clears it on sign-out/revocation/expiry/corruption/refresh failure, clears the in-memory projection while backgrounded, and revalidates on foreground entry. Restart restoration is permitted only through Supabase Auth.

### Application ownership and UI

`ApplicationCompositionRoot.live()` creates the production environment, Supabase adapter, lifecycle controller, and existing planning composition. `mylifeosApp` forwards startup and scene-phase events to that root. `ClientAuthenticationGateView` provides only the minimum Phase 0–0.5 states and sign-in/sign-out/retry actions; it does not become an account center. Credentials remain transient view state and passwords are cleared after every attempt.

### Relay invalidation

`RelayURLProtocol` already fails closed when no session projection exists. It additionally invalidates the projection when the Relay returns the strict `UNAUTHORIZED` or `REVOKED` safe error. The lifecycle controller observes this non-sensitive invalidation event and moves the UI to the matching safe state. All request and Evidence correlation identities remain RFC 4122 UUIDs.

## Data flow

```text
mylifeosApp
→ ApplicationCompositionRoot
→ ClientAuthLifecycleController
→ SupabaseAuthSessionAdapter
→ Supabase Auth / Keychain session
→ RelaySessionAuthority
→ RelayURLProtocol / RelayRequestAdapter
→ Relay Security → Audit → Observability → Evaluation → Recovery
→ typed safe response
→ existing Command/Event state transition
→ SwiftUI
```

## Error handling

- No configuration or no valid session: fail closed locally; Relay network calls are zero.
- Refresh/restore/corrupt-session failure: clear the Relay projection before publishing a safe UI state.
- Sign-out, revocation, or expiry: clear immediately and deny future Relay requests.
- Unknown Supabase, repository, transport, or Relay errors: expose only bounded safe states; never surface raw token/provider/database content.
- Duplicate lifecycle events and concurrent refreshes converge to one authoritative session result.

## Test strategy

Tests are written and observed failing before production changes. Offline XCTest covers the full lifecycle matrix with a deterministic fake `ClientAuthSessionProvider`. Static governance tests prove production Composition Root ownership, package pinning, non-secret configuration, token-sink prohibitions, and no direct Provider boundary. A dedicated Staging XCTest scheme signs in a synthetic Supabase account through the production adapter and Composition Root, then exercises the real Client↔Relay boundary. Full TypeScript, lint, Swift, Debug/Release, V1–V6, Clean Replay A/B, Hosted CI, zero-secret, bounded Provider, accessibility, rollback, and release-operation gates remain mandatory.

## Identity

Canonical identity is derived from Governance Parent `3c0d8886894f7af010b3f52131663eb074a9f7a0`. Exact 54 is superseded because it omitted the production authentication/lifecycle dependency chain. Historical Exact 80 remains superseded and unrecoverable. The new natural identity is Exact 73: `49 ADD / 24 MODIFY / 0 DELETE`, ordered Path SHA-256 `072284c1d119eb866dd3b18914eeaaf1d0f24fbe12d52bb7cf5fb73deb5cf8ac`.
