# Canonical Client Authentication and Relay E2E Closure Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Connect the iOS production Composition Root to Supabase Auth, close the full session lifecycle, and validate the real Client↔Relay boundary without exposing Provider secrets.

**Architecture:** The official pinned Supabase Swift client is wrapped behind `ClientAuthSessionProvider`. A main-actor lifecycle controller projects only a validated current session into the existing Relay actor and is owned by `ApplicationCompositionRoot`. The app presents a minimal authentication gate, while offline XCTest and a separate Staging E2E scheme verify the same production path.

**Tech Stack:** SwiftUI, Swift Concurrency, XCTest, Supabase Swift 2.55.1, Keychain-backed Auth storage, Node/TypeScript governance tests, Xcode 26.x, GitHub Actions.

---

### Task 1: Freeze Canonical Exact 73

**Files:** Exact Manifest, Action Identity, Identity Reconciliation, and Identity Decision records already listed in Exact 73.

- [ ] Independently derive the ordered paths from the staged Exact 54 tree plus the nineteen authentication/lifecycle/build dependencies.
- [ ] Verify both derivations produce `73` paths and SHA-256 `072284c1d119eb866dd3b18914eeaaf1d0f24fbe12d52bb7cf5fb73deb5cf8ac`.
- [ ] Resolve every action against Parent `3c0d8886894f7af010b3f52131663eb074a9f7a0`; expect `49 ADD / 24 MODIFY / 0 DELETE`.
- [ ] Run governance and Frozen tests; expected: zero failures and no path outside Exact 73.
- [ ] Commit the identity Candidate as a single-parent commit.

### Task 2: Establish authentication RED tests

**Files:**
- Create: `tests/fixtures/phase-0-0.5/client-relay/client-auth-lifecycle-matrix.json`
- Create: `tests/kernel/phase-0-closure-client-relay/client-auth-session-lifecycle.test.ts`
- Create: `tests/kernel/phase-0-closure-client-relay/client-auth-supabase-adapter.test.ts`
- Create: `tests/kernel/phase-0-closure-client-relay/client-auth-application-lifecycle.integration.test.ts`
- Create: `tests/kernel/phase-0-closure-client-relay/client-auth-security-boundary.test.ts`
- Create: `mylifeos/mylifeosLifecycleTests/ClientAuthLifecycleTests.swift`

- [ ] Add strict tests for the eleven lifecycle transitions, missing production wiring, non-UUID JWT session identity, local fail-closed behavior, and forbidden token sinks.
- [ ] Add XCTest cases using a deterministic provider actor; assert exact Relay snapshot presence/absence and state transitions.
- [ ] Run focused Node tests; expected: FAIL because Auth sources and production wiring do not exist.
- [ ] Add the offline XCTest target and run it; expected: FAIL for missing lifecycle types, not project syntax.

### Task 3: Add the pinned Supabase Auth boundary

**Files:**
- Create: `mylifeos/mylifeos/Infrastructure/Auth/ClientAuthEnvironment.swift`
- Create: `mylifeos/mylifeos/Infrastructure/Auth/ClientAuthSession.swift`
- Create: `mylifeos/mylifeos/Infrastructure/Auth/ClientAuthSessionProvider.swift`
- Create: `mylifeos/mylifeos/Infrastructure/Auth/SupabaseAuthSessionAdapter.swift`
- Modify: `mylifeos/mylifeos.xcodeproj/project.pbxproj`
- Create: `mylifeos/mylifeos.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved`

- [ ] Pin official `supabase-swift` `2.55.1` and link the `Supabase` product to both app targets.
- [ ] Implement strict HTTPS/non-secret environment parsing for `RMP_SUPABASE_URL`, `RMP_SUPABASE_PUBLISHABLE_KEY`, and `RMP_RELAY_URL`.
- [ ] Decode only UUID `sub` and `session_id` JWT claims after Supabase Auth supplies the session; reject missing, expired, or malformed values.
- [ ] Bridge restore, sign-in, refresh, sign-out, and auth-state events without logging session material.
- [ ] Run focused environment/adapter tests; expected: PASS.

### Task 4: Close the session lifecycle and Relay invalidation

**Files:**
- Create: `mylifeos/mylifeos/Infrastructure/Auth/ClientAuthLifecycleController.swift`
- Modify: `mylifeos/mylifeos/Infrastructure/Relay/RelaySessionAuthority.swift`
- Modify: `mylifeos/mylifeos/Infrastructure/Relay/RelayURLProtocol.swift`

- [ ] Implement the seven public UI states and serialized start/sign-in/refresh/sign-out/foreground/background/terminate transitions.
- [ ] Make refresh replace the Relay snapshot atomically and make every failure clear before publishing state.
- [ ] Add a non-sensitive authority invalidation stream for `expired`, `revoked`, and `signedOut`.
- [ ] Map Relay `UNAUTHORIZED` and `REVOKED` to invalidation without copying raw response content.
- [ ] Run offline lifecycle XCTest; expected: all matrix cases PASS, including concurrent refresh convergence.

### Task 5: Wire the production Composition Root and minimal UI

**Files:**
- Modify: `mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift`
- Create: `mylifeos/mylifeos/Views/ClientAuthenticationGateView.swift`
- Modify: `mylifeos/mylifeos/mylifeosApp.swift`

- [ ] Make `ApplicationCompositionRoot.live()` construct the environment, Supabase adapter, lifecycle controller, and existing planning context.
- [ ] Route cold start, active, background, and termination events through the root; keep local planning ownership unchanged.
- [ ] Add the minimal sign-in/status/retry/sign-out view and clear password state after every attempt.
- [ ] Run production-entry and security tests; expected: the only production `RelaySessionAuthority.configure` caller is the lifecycle controller reached from the Composition Root.

### Task 6: Add production-path Staging E2E

**Files:**
- Create: `mylifeos/mylifeosStagingE2ETests/ClientRelayStagingE2ETests.swift`
- Modify: `mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeos.xcscheme`
- Create: `mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeosStagingE2E.xcscheme`
- Modify: `.github/workflows/rmp-core.yml`

- [ ] Add an offline XCTest target to the ordinary scheme and a separate non-skipped Staging E2E target/scheme.
- [ ] In Staging E2E, create `ApplicationCompositionRoot.live()` from non-secret environment configuration, sign in through its production controller, and invoke the existing Relay URLSession boundary.
- [ ] Assert correlation UUID, typed response/error identity, session clear, and zero Client Provider-secret fields.
- [ ] Run zero-secret mode first; expected: safe denial and zero Provider calls.

### Task 7: Run the complete local gate and freeze the Client Candidate

**Files:** all Exact 73 paths only.

- [ ] Run focused tests, full Node tests, TypeScript, lint, Swift tests, Debug build, Release build, Contract/Schema, artifact/secret scans, V1–V6, Necessary UI, accessibility, five-system, and P0/P1 gates.
- [ ] Assert failed/pending/skip/todo/only/snapshot drift are all zero.
- [ ] Create one single-parent Client Candidate and generate Candidate identity twice; expected: byte-identical.
- [ ] Reconstruct Clean Replay A and B from the accepted identity parent; expected: identical Commit Trees and all gates PASS.

### Task 8: Hosted, Staging, bounded Provider, and release operations

**Files:** evidence and governance paths already present in Exact 73.

- [ ] Push only a dedicated validation branch and run Hosted Product and Relay CI.
- [ ] With Kill Switch ON and Provider Secret absent, create a synthetic Supabase account, authenticate through the production adapter/root, run zero-secret negative E2E, and delete the account.
- [ ] After the single non-echo Human Secret window, execute at most ten serial Provider requests and stop at USD 0.10; never put the key in Client state.
- [ ] If required, use the single device-unlock Human window for real-device accessibility/lifecycle checks.
- [ ] Restore Kill Switch ON, remove `PROVIDER_API_KEY`, delete synthetic account/session residue, and verify all temporary resources are zero.
- [ ] Record Hosted CI, E2E, five-system, accessibility, rollback, cost, and release-readiness evidence; generate one final Human Acceptance Request.

## Self-review

- Spec coverage: all sixteen Human-authorized sections map to Tasks 1–8.
- Placeholder scan: no TBD/TODO or open implementation choice remains.
- Type consistency: Supabase Auth → `ClientAuthSessionProvider` → `ClientAuthLifecycleController` → `RelaySessionAuthority` is used consistently.
- Scope: no membership, Production, Closed Beta, second state authority, or Provider secret enters the Client.
