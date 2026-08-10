# EF0-A4-B Runtime Coordination Authority Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build an isolated, non-activating Application Runtime Coordination foundation that closes post-authorization delegation lifecycles without changing Planning execution ownership.

**Architecture:** The frozen EF0-A3 Session and Handler continue to interpret Intent and produce `PlanningEntryAuthorizationResult`. A new actor consumes equivalent read-only authorization evidence, invokes an abstract test-only execution delegate at most once, and returns a safe terminal coordination outcome. No production delegate, Composition wiring, SwiftUI call site, Existing Flow reference, state commit, or Planning authority migration is included.

**Tech Stack:** Swift 6 concurrency, Foundation, Vitest, `swiftc`, TypeScript governance tests, Markdown governance records.

---

### Task 1: Knowledge and contract boundary

**Files:**
- Create: `docs/EngineeringFoundation/EF0-A4-B-Runtime-Coordination-Knowledge-Record.md`
- Create: `docs/EngineeringFoundation/EF0-A4-B-Runtime-Coordination-Contract.md`
- Create: `mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinationContract.swift`
- Test: `tests/kernel/ef0-a4-b-runtime-coordination/swift-runtime-coordination-main.swift`
- Test: `tests/kernel/ef0-a4-b-runtime-coordination/runtime-coordination.test.ts`

- [ ] **Step 1: Write a failing executable contract test**

Define a Swift harness that imports the not-yet-created coordination types and checks:

```swift
let rejected = PlanningRuntimeAuthorizationEvidence.rejected(requestId: "rejected-1")
let unavailable = PlanningRuntimeAuthorizationEvidence.unavailable(requestId: "unavailable-1")
let authorized = PlanningRuntimeAuthorizationEvidence.authorized(requestId: "authorized-1")
```

The test must require stable request identity, explicit authorized/rejected/unavailable evidence, transient lifecycle states, safe terminal outcomes, and an abstract `PlanningExecutionDelegating` boundary.

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
npx vitest run tests/kernel/ef0-a4-b-runtime-coordination/runtime-coordination.test.ts
```

Expected: compile failure because the Runtime Coordination contract and coordinator do not exist.

- [ ] **Step 3: Add knowledge and contract records**

Record these invariant rules:

```text
Rejected/unavailable -> closed without delegation
Authorized -> at most one abstract delegation
Terminal -> never returns to delegating
State -> transient only
Production activation -> forbidden
```

- [ ] **Step 4: Implement the minimal Swift contract**

Create only:

```swift
enum PlanningRuntimeAuthorizationEvidence: Equatable, Sendable
enum PlanningRuntimeCoordinationState: Equatable, Sendable
struct AuthorizedPlanningExecutionRequest: Equatable, Sendable
enum PlanningExecutionDelegateOutcome: Equatable, Sendable
enum PlanningRuntimeCoordinationOutcome: Equatable, Sendable
protocol PlanningExecutionDelegating: Sendable
```

The contract may contain validation and safe public error reasons but no execution, persistence, UI, business semantics, or domain mutation.

### Task 2: Isolated reference coordinator

**Files:**
- Create: `mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinator.swift`
- Modify: `tests/kernel/ef0-a4-b-runtime-coordination/swift-runtime-coordination-main.swift`

- [ ] **Step 1: Extend the failing harness with lifecycle behaviors**

Require:

```text
rejected/unavailable: delegate call count 0
authorized: delegate call count 1
duplicate: delegate call count remains 1
completed/failed/cancelled: terminal state preserved
request identity: unchanged at delegate boundary and result
```

- [ ] **Step 2: Re-run and verify RED**

Run the focused Vitest command and confirm failure because `PlanningRuntimeCoordinator` is missing.

- [ ] **Step 3: Implement the minimal actor**

The actor owns only an in-memory dictionary keyed by request ID:

```swift
actor PlanningRuntimeCoordinator {
    private var states: [String: PlanningRuntimeCoordinationState] = [:]

    func coordinate(
        _ evidence: PlanningRuntimeAuthorizationEvidence,
        using delegate: any PlanningExecutionDelegating
    ) async -> PlanningRuntimeCoordinationOutcome
}
```

It must set `.delegating` before awaiting the delegate, fail closed for duplicates, map delegate outcomes to terminal results, and expose read-only state lookup for tests.

- [ ] **Step 4: Run and verify GREEN**

Run the focused test and require all Runtime Coordination behavior assertions to pass.

### Task 3: Boundary and ownership enforcement

**Files:**
- Create: `tests/kernel/ef0-a4-b-runtime-coordination/boundary-validation.test.ts`

- [ ] **Step 1: Write boundary tests**

The tests must scan new Swift sources and fail on production dependencies:

```text
SwiftUI, PlanningExistingFlowBridge, PlanningCoordinator,
Store, Repository, SwiftData, AI, Memory, PersonalModel, Phase1
```

They must also prove no references to EF0-A4-B runtime types exist outside the authorized new directory, its focused tests, and governance docs.

- [ ] **Step 2: Run boundary tests**

Expected: PASS only when the source is isolated, non-activating, and contains no second Planning authority.

- [ ] **Step 3: Prove frozen and active path drift is zero**

Compare EF0-A2, EF0-A3, EF0-A4-A, `PlanningMockFlowContainer`, and `PlanningExistingFlowBridge` against authorization baseline `7470584b46edc2d5c0e5f07d1401935e2c5dcad8`.

### Task 4: Architecture review and candidate governance state

**Files:**
- Create: `docs/EngineeringFoundation/EF0-A4-B-Architecture-Review.md`
- Create: `docs/EngineeringFoundation/EF0-A4-B-Implementation-Report.md`
- Create: `docs/EngineeringFoundation/EF0-A4-B-Freeze-Evidence-Report.md`
- Modify: `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- Modify: `scripts/check-milestone-gate.ts`
- Modify: `docs/MilestoneDashboard.md` through the Gate generator
- Modify: `tests/kernel/ef0-a4-b-runtime-coordination/authorization.acceptance.test.ts`

- [ ] **Step 1: Write the candidate governance assertion first**

Require Registry and Dashboard to report exactly:

```text
EF0-A4-B Implementation — COMPLETE CANDIDATE
Production Activation — NOT AUTHORIZED
Freeze Criteria — PENDING REVIEW
Human Freeze Decision — NOT YET
Allowed Next Step — EF0-A4-B Freeze Review only
```

- [ ] **Step 2: Run and verify RED**

Expected: failure while Registry still reports `not_started`.

- [ ] **Step 3: Record architecture and evidence**

The review must distinguish Runtime Coordination authority from Planning execution authority and list exact changed files and fresh test/build evidence. The Freeze Evidence Report is preparation evidence only and must remain `PENDING REVIEW`.

- [ ] **Step 4: Migrate governance state and render Dashboard**

Set implementation to `complete_candidate`, Freeze to `pending_review`, activation to `not_authorized`, and next action to `EF0-A4-B Freeze Review only`.

- [ ] **Step 5: Run and verify GREEN**

Run focused governance tests and confirm M7 remains locked with no successor or activation authorization.

### Task 5: Full verification and exact-scope commit

**Files:**
- Verify all files listed above and no others.

- [ ] **Step 1: Run focused tests**

```bash
npx vitest run tests/kernel/ef0-a4-b-runtime-coordination
```

- [ ] **Step 2: Run TypeScript and full regression**

```bash
npx tsc --noEmit
npm test
```

- [ ] **Step 3: Run iOS Debug Build and Governance Gate**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
npm run gate -- M7
```

Expected: build success; Gate reports no failed items and keeps M7 `LOCKED / DO_NOT_START`.

- [ ] **Step 4: Audit scope and commit exact paths**

Confirm no frozen file, UI file, Existing Flow file, production delegate, Repository, SwiftData, AI, Memory, Personal Model, Phase 1, Kernel, or M7 implementation changed. Commit only EF0-A4-B new assets and governance-state files.

## Self-Review

- Spec coverage: Knowledge, Contract, isolated coordinator, unit/integration behavior, ownership enforcement, architecture review, evidence preparation, governance migration, and full verification are covered.
- Placeholder scan: no TBD/TODO or unspecified behavior remains.
- Type consistency: the same evidence, delegate, coordinator, state, and outcome names are used throughout.
- Scope: no production activation, Existing Flow replacement, PlanningCoordinator reference, frozen modification, state persistence, or successor Gate is included.
