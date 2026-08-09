# EF0-A3 Application Boundary Enforcement Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the first governed Planning application entrance so frozen EF0-A2 intents can enter only through an Application Session and Intent Handler before reaching an abstract Domain Boundary.

**Architecture:** TypeScript remains the semantic authority for entry-result policy; Swift mirrors that policy and owns the product runtime entrance. An actor-based `PlanningApplicationSession` manages the in-flight request lifecycle and invokes one injected `PlanningIntentHandler`; the Handler is the only component allowed to call the abstract `PlanningDomainBoundary`. No concrete Domain, persistence, AI, coordinator, or broad UI integration is part of EF0-A3.

**Tech Stack:** TypeScript, JSON-compatible discriminated unions, Vitest, Swift 5, Swift Concurrency actors, Foundation Codable, `swiftc` parity harness, Xcode iOS Simulator Debug build.

---

## Authorization prerequisite

This plan is non-executable until a Human Approval record authorizes exactly `EF0-A3 Application Boundary Enforcement only`. The current state is `SUBMITTED — PENDING HUMAN APPROVAL`.

After approval, implementation must begin by activating the exact EF0-A3 Registry/Gate record. It must not begin by creating Session or Handler code.

## Architecture Design

```text
Typed SwiftUI PlanningIntent
        ↓
PlanningApplicationSession (single lifecycle owner)
        ↓
PlanningIntentHandler (single dispatch owner)
        ↓
PlanningDomainBoundary protocol (port only)
```

Authority and responsibility:

| Component | Owns | Must not own |
| --- | --- | --- |
| EF0-A2 Planning Contract | Intent shape, version, request identity | Runtime dispatch |
| Entry Result Contract | authorized/rejected/unavailable semantics | Domain result or ViewState |
| PlanningApplicationSession | in-flight request lifecycle and one Handler call | Business logic, persistence, AI |
| PlanningIntentHandler | intent authorization and Domain Boundary dispatch | Request storage, UI, Repository |
| PlanningDomainBoundary | abstract `startPlanning` entry seam | Concrete implementation in EF0-A3 |

## Core System Design

The semantic result contract must be closed and versioned:

```ts
export const PLANNING_ENTRY_BOUNDARY_VERSION = "1.0.0" as const;

export type PlanningEntryAuthorizationResult =
  | {
      boundaryVersion: "1.0.0";
      status: "authorized";
      requestId: string;
      intentKind: "startPlanning";
      reason: "start_planning_entry_authorized";
    }
  | {
      boundaryVersion: "1.0.0";
      status: "rejected";
      requestId: string;
      reason: "invalid_contract" | "duplicate_request" | "domain_rejected";
    }
  | {
      boundaryVersion: "1.0.0";
      status: "unavailable";
      requestId: string;
      intentKind: "submitGoal" | "resumePlanning";
      reason: "planning_unavailable";
    };
```

The Domain port must remain smaller than a coordinator:

```ts
export type PlanningDomainBoundary = {
  startPlanning(input: { requestId: string }): Promise<"accepted" | "rejected">;
};
```

No other Domain method is permitted in EF0-A3. `submitGoal` and `resumePlanning` must return `planning_unavailable` without touching the port.

## Planned file map

| Path | Responsibility |
| --- | --- |
| `docs/EngineeringFoundation/EF0-A3-Human-Authorization-Record.md` | Human approval and exact construction allowlist |
| `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json` | Active fail-closed EF0-A3 work unit after approval |
| `scripts/check-milestone-gate.ts` | Exact EF0-A3 Registry validation and Dashboard rendering |
| `scripts/check-milestone-gate.test.ts` | Approval, broadened-scope, and successor rejection tests |
| `src/core/planning-application-boundary/types.ts` | TypeScript entry-result and Domain-port authority |
| `src/core/planning-application-boundary/validate.ts` | Closed-object result validation |
| `src/core/planning-application-boundary/handler.ts` | Minimal authorized/unavailable dispatch policy |
| `src/core/planning-application-boundary/session.ts` | In-flight lifecycle and duplicate-request enforcement |
| `src/core/planning-application-boundary/index.ts` | Public exports only |
| `mylifeos/mylifeos/Application/Planning/PlanningEntryAuthorization.swift` | Swift mirror result and Domain protocol |
| `mylifeos/mylifeos/Application/Planning/PlanningIntentHandler.swift` | Swift Handler implementation |
| `mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift` | Swift actor session |
| `docs/EngineeringFoundation/EF0-A3-Legacy-View-Boundary-Allowlist.json` | Exact pre-existing View bypass baseline |
| `tests/kernel/ef0-a3-application-boundary/entry-result.test.ts` | result validation tests |
| `tests/kernel/ef0-a3-application-boundary/handler.test.ts` | dispatch and Domain-spy unit tests |
| `tests/kernel/ef0-a3-application-boundary/session.test.ts` | lifecycle and duplicate-request unit tests |
| `tests/kernel/ef0-a3-application-boundary/main.swift` | Swift runtime harness |
| `tests/kernel/ef0-a3-application-boundary/swift-runtime.test.ts` | compile/run Swift session parity |
| `tests/kernel/ef0-a3-application-boundary/architecture.acceptance.test.ts` | forbidden dependency and legacy-ratchet Gate |
| `docs/EngineeringFoundation/EF0-A3-Architecture-Review.md` | four-domain architecture verdict |
| `docs/EngineeringFoundation/EF0-A3-Freeze-Evidence-Report.md` | final reproducibility evidence |
| `docs/EngineeringFoundation/EF0-A3-Freeze-Decision-Record.md` | Human freeze decision after all Gates pass |

No SwiftUI View file is planned for modification.

### Task 1: Activate the approved EF0-A3 governance work unit

**Files:**

- Create after approval: `docs/EngineeringFoundation/EF0-A3-Human-Authorization-Record.md`
- Modify: `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- Modify: `scripts/check-milestone-gate.test.ts`
- Modify: `scripts/check-milestone-gate.ts`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Record the Human Approval without implementation claims**

Create the approval record with these normative values:

```text
Artifact: EF0-A3 Application Boundary Enforcement
Authorization: APPROVED
Predecessor: EF0-A2 FROZEN
Predecessor Baseline: fcfa5f47e2c02264bddc8615101f917a38f9e6d9
Allowed Step: Application Boundary Enforcement only
Automatic Successor: NONE
```

- [ ] **Step 2: Write a failing Gate test for the exact EF0-A3 record**

Add a test fixture whose expected active record is:

```ts
{
  id: "EF0-A3",
  name: "Application Boundary Enforcement",
  phase: "Phase0",
  predecessor: "EF0-A2",
  predecessorBaseline: "fcfa5f47e2c02264bddc8615101f917a38f9e6d9",
  authorizationStatus: "approved",
  allowedStep: "Application Boundary Enforcement only",
  restrictions: [
    "No PlanningCoordinator",
    "No Repository",
    "No SwiftData",
    "No AI Gateway",
    "No Memory",
    "No Personal Model",
    "No Phase 1 Runtime",
    "No UI redesign",
    "M7 locked",
    "No automatic successor"
  ]
}
```

Assert that the Dashboard renders `EF0-A3 Application Boundary Enforcement — AUTHORIZED` and that broadened scope, wrong predecessor SHA, arrays with multiple active units, or any successor field fail closed.

- [ ] **Step 3: Run the Gate test and verify RED**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts --reporter=dot
```

Expected: FAIL because the Gate does not recognize EF0-A3.

- [ ] **Step 4: Implement the minimum exact-record Gate support**

Extend the existing Foundation record reader with an exact EF0-A3 predicate. Do not generalize it into arbitrary successor activation.

- [ ] **Step 5: Generate and verify the Dashboard**

Run:

```bash
npm run gate
```

Expected:

```text
foundationAuthorization: EF0-A3 Application Boundary Enforcement — AUTHORIZED
M7: LOCKED
```

- [ ] **Step 6: Commit the isolated authorization activation**

```bash
git commit -m "docs: authorize EF0-A3 boundary enforcement"
```

### Task 2: Define the entry authorization result without changing EF0-A2

**Files:**

- Create: `src/core/planning-application-boundary/types.ts`
- Create: `src/core/planning-application-boundary/validate.ts`
- Create: `src/core/planning-application-boundary/index.ts`
- Create: `tests/kernel/ef0-a3-application-boundary/entry-result.test.ts`

- [ ] **Step 1: Write failing closed-contract tests**

Test all three status variants and reject:

```ts
expect(validatePlanningEntryAuthorizationResult({
  boundaryVersion: "1.0.0",
  status: "unavailable",
  requestId: "req-2",
  intentKind: "submitGoal",
  reason: "planning_unavailable",
  repository: {}
})).toEqual({ ok: false, error: "entry result contains forbidden or unknown fields" });
```

Also reject missing `requestId`, unknown status, wrong version, empty strings, `authorized` for a non-`startPlanning` intent, and an arbitrary error reason.

- [ ] **Step 2: Run the entry-result test and verify RED**

```bash
npx vitest run tests/kernel/ef0-a3-application-boundary/entry-result.test.ts --reporter=dot
```

Expected: FAIL because the boundary module does not exist.

- [ ] **Step 3: Implement only the types and exact-key validator**

Use the union in Core System Design. The validator must return a typed `{ ok: true, value } | { ok: false, error }` result and must not import AI, persistence, UI, or Domain implementations.

- [ ] **Step 4: Run the test and typecheck**

```bash
npx vitest run tests/kernel/ef0-a3-application-boundary/entry-result.test.ts --reporter=dot
npx tsc --noEmit
```

Expected: PASS.

- [ ] **Step 5: Commit the result contract**

```bash
git commit -m "feat: define EF0-A3 entry authorization result"
```

### Task 3: Implement the minimal Intent Handler policy

**Files:**

- Create: `src/core/planning-application-boundary/handler.ts`
- Create: `tests/kernel/ef0-a3-application-boundary/handler.test.ts`

- [ ] **Step 1: Write failing Handler tests with a Domain spy**

The accepted test must prove one call:

```ts
expect(domain.calls).toEqual([{ requestId: "req-start" }]);
expect(result).toEqual({
  boundaryVersion: "1.0.0",
  status: "authorized",
  requestId: "req-start",
  intentKind: "startPlanning",
  reason: "start_planning_entry_authorized"
});
```

Separate tests must prove `submitGoal` and `resumePlanning` return `planning_unavailable` with `domain.calls` still empty. A Domain rejection must return `rejected / domain_rejected`.

- [ ] **Step 2: Run the Handler test and verify RED**

```bash
npx vitest run tests/kernel/ef0-a3-application-boundary/handler.test.ts --reporter=dot
```

- [ ] **Step 3: Implement exact three-variant dispatch**

Use exhaustive `switch (intent.kind)`. Do not add fallback planning behavior, persistence, AI, retry, queue, or coordinator logic.

- [ ] **Step 4: Run Handler and contract tests**

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts tests/kernel/ef0-a3-application-boundary/entry-result.test.ts tests/kernel/ef0-a3-application-boundary/handler.test.ts --reporter=dot
```

Expected: PASS and EF0-A2 remains unchanged.

- [ ] **Step 5: Commit the Handler**

```bash
git commit -m "feat: add EF0-A3 planning intent handler"
```

### Task 4: Add the request-lifecycle Session

**Files:**

- Create: `src/core/planning-application-boundary/session.ts`
- Create: `tests/kernel/ef0-a3-application-boundary/session.test.ts`

- [ ] **Step 1: Write failing lifecycle tests**

Test that the Session:

- accepts a typed frozen EF0-A2 intent;
- forwards exactly once to its Handler;
- rejects the same `requestId` while it is in flight;
- removes the ID after authorized, unavailable, rejected, or thrown Handler completion;
- retains no completed history or user data.

The duplicate result must be:

```ts
{
  boundaryVersion: "1.0.0",
  status: "rejected",
  requestId: "req-duplicate",
  reason: "duplicate_request"
}
```

- [ ] **Step 2: Run the Session test and verify RED**

```bash
npx vitest run tests/kernel/ef0-a3-application-boundary/session.test.ts --reporter=dot
```

- [ ] **Step 3: Implement the in-memory Session**

Use a private `Set<string>` for in-flight IDs and a `try/finally` cleanup. Do not introduce durable state, cache, Repository, retries, telemetry, or scheduling.

- [ ] **Step 4: Run all TypeScript EF0-A3 tests**

```bash
npx vitest run tests/kernel/ef0-a3-application-boundary --reporter=dot
npx tsc --noEmit
```

Expected: PASS.

- [ ] **Step 5: Commit the Session**

```bash
git commit -m "feat: add EF0-A3 planning application session"
```

### Task 5: Mirror and execute the entrance in Swift

**Files:**

- Create: `mylifeos/mylifeos/Application/Planning/PlanningEntryAuthorization.swift`
- Create: `mylifeos/mylifeos/Application/Planning/PlanningIntentHandler.swift`
- Create: `mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift`
- Create: `tests/kernel/ef0-a3-application-boundary/main.swift`
- Create: `tests/kernel/ef0-a3-application-boundary/swift-runtime.test.ts`

- [ ] **Step 1: Write a failing Swift compile-and-run parity test**

The harness must inject a spy conforming to:

```swift
protocol PlanningDomainBoundary: Sendable {
    func startPlanning(requestId: String) async -> PlanningDomainEntryDecision
}
```

It must submit all three frozen intent kinds and emit JSON proving:

- `startPlanning` is authorized and calls the spy once;
- `submitGoal` and `resumePlanning` are unavailable;
- no unsupported intent calls the Domain spy;
- two concurrent identical request IDs produce one handled result and one duplicate rejection.

- [ ] **Step 2: Run the Swift runtime test and verify RED**

```bash
npx vitest run tests/kernel/ef0-a3-application-boundary/swift-runtime.test.ts --reporter=dot
```

- [ ] **Step 3: Implement Swift result and Domain port**

Mirror the exact TypeScript serialized fields and enum raw values. Do not define a concrete Domain adapter.

- [ ] **Step 4: Implement the Swift Handler**

Use exhaustive switching over the frozen `PlanningIntent.Kind`. Only `.startPlanning` may call the injected port.

- [ ] **Step 5: Implement the actor Session**

Declare:

```swift
actor PlanningApplicationSession {
    private var inFlightRequestIDs: Set<String> = []
    private let handler: PlanningIntentHandler

    func submit(_ intent: PlanningIntent) async -> PlanningEntryAuthorization
}
```

Use `defer` to remove request IDs. Do not expose mutable Session state to SwiftUI.

- [ ] **Step 6: Run parity and iOS build**

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts tests/kernel/ef0-a3-application-boundary/swift-runtime.test.ts --reporter=dot
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build
```

Expected: PASS and `BUILD SUCCEEDED`.

- [ ] **Step 7: Commit the Swift entrance**

```bash
git commit -m "feat: add Swift EF0-A3 application entrance"
```

### Task 6: Enforce the no-bypass architecture boundary

**Files:**

- Create: `docs/EngineeringFoundation/EF0-A3-Legacy-View-Boundary-Allowlist.json`
- Create: `tests/kernel/ef0-a3-application-boundary/architecture.acceptance.test.ts`
- Read only: `docs/Legacy.md`

- [ ] **Step 1: Generate and review the exact legacy baseline**

Record only existing SwiftUI View files that directly reference Repository, SwiftData, or AI Service/Provider symbols. Every entry must contain the path, matched symbol, and evidence date. The allowlist is debt evidence, not authorization.

- [ ] **Step 2: Write the failing architecture ratchet**

The test must assert:

```text
current direct View bypass set == approved legacy allowlist
```

It must fail on every new bypass, every broadened wildcard, and any `Repository`, `SwiftData`, `AIService`, `AIProvider`, `PlanningCoordinator`, persistence, or prompt symbol under `src/core/planning-application-boundary` or `mylifeos/mylifeos/Application/Planning`.

- [ ] **Step 3: Verify the ratchet fails before the reviewed allowlist exists**

```bash
npx vitest run tests/kernel/ef0-a3-application-boundary/architecture.acceptance.test.ts --reporter=dot
```

- [ ] **Step 4: Add the exact reviewed allowlist and rerun**

Expected: PASS without modifying any View.

- [ ] **Step 5: Commit the Boundary Gate**

```bash
git commit -m "test: enforce EF0-A3 application boundary"
```

### Task 7: Run the EF0-A3 Validation Gate

**Files:**

- Create: `docs/EngineeringFoundation/EF0-A3-Architecture-Review.md`

- [ ] **Step 1: Run focused EF0-A2 and EF0-A3 verification**

```bash
npx vitest run tests/kernel/ef0-a2-application-contract tests/kernel/ef0-a3-application-boundary scripts/check-milestone-gate.test.ts --reporter=dot
npx tsc --noEmit
npm run gate
```

Required result: every command exits 0, EF0-A2 remains FROZEN, EF0-A3 is the only authorized Foundation construction unit, and M7 remains locked.

- [ ] **Step 2: Run the full regression**

```bash
npm test -- --reporter=dot
```

Required result: zero failures; the previous 1,666-test baseline must not regress.

- [ ] **Step 3: Run the iOS Debug Build**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build
```

Required result: `BUILD SUCCEEDED`.

- [ ] **Step 4: Record the four-domain Architecture Review**

The review must independently mark PASS/BLOCKED for:

1. product architecture — one future entrance, no competing UI authority;
2. core system — Session lifecycle and Handler dispatch are closed;
3. engineering — TypeScript authority and Swift mirror compile and agree;
4. lifecycle — unsupported intents fail closed and the boundary can be extended only by a new authorization.

- [ ] **Step 5: Commit the validation evidence**

```bash
git commit -m "docs: review EF0-A3 boundary enforcement"
```

### Task 8: Freeze EF0-A3 only after Human Approval of evidence

**Files:**

- Create: `docs/EngineeringFoundation/EF0-A3-Freeze-Evidence-Report.md`
- Create: `docs/EngineeringFoundation/EF0-A3-Freeze-Decision-Record.md`
- Modify by isolated hunks: `docs/FreezePolicy.md`
- Modify by isolated hunks: `docs/CHANGELOG.md`
- Modify by isolated hunks: `docs/RMP-Roadmap.md`
- Modify by isolated hunks: `docs/Legacy.md`
- Modify: `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Verify every Freeze criterion below**

- [ ] **Step 2: Create the evidence report with exact command outputs and baseline SHA**

- [ ] **Step 3: Obtain Human Approval for the Freeze Decision**

The decision must say `FROZEN`, `Contract + Session + Handler + abstract Domain Boundary only`, and list every forbidden subsystem.

- [ ] **Step 4: Change the Registry from authorized construction to frozen only after approval**

The next rendered action must be a new authorization request, never an implementation successor.

- [ ] **Step 5: Run focused tests, full regression, typecheck, Gate, and iOS Build again**

- [ ] **Step 6: Commit the isolated Freeze Closure and stop**

```bash
git commit -m "docs: freeze EF0-A3 application boundary"
```

## Validation Gate

EF0-A3 may enter Architecture Review only when all are true:

- EF0-A2 frozen paths have zero drift;
- only `startPlanning` can reach the injected Domain Boundary;
- `submitGoal` and `resumePlanning` always return `planning_unavailable`;
- malformed, duplicate, and Domain-rejected entries return structured rejection;
- Session cleans its in-flight lifecycle on every exit path;
- no completed request history is retained;
- TypeScript and Swift entry results serialize identically;
- no concrete Domain, Repository, SwiftData, AI, Memory, Personal Model, Coordinator, or UI migration exists in the change;
- the legacy View bypass set has not increased;
- focused tests, full regression, typecheck, Gate, and iOS Debug Build pass.

## Freeze Criteria

EF0-A3 may be declared FROZEN only when:

1. Human Authorization exists and matches the implemented allowlist;
2. Architecture Design matches the actual dependency direction;
3. Session and Handler have executable lifecycle and dispatch evidence;
4. authorization-result validation rejects unknown, invalid, and missing fields;
5. Boundary Tests prove no new View → Repository / AI Provider bypass;
6. EF0-A2 baseline remains unchanged;
7. Architecture Review is PASS in all four domains;
8. all required verification commands are reproducible from a recorded commit SHA;
9. Freeze Evidence and Human Freeze Decision exist;
10. Registry and generated Dashboard render EF0-A3 FROZEN and do not authorize EF0-A4.

Until all ten conditions pass, status remains `BUILDING` or `BLOCKED`; it must not be labeled FROZEN.

## Self-review

- Spec coverage: Application Session, Intent Handler, entry authorization result, Domain Boundary seam, boundary tests, Validation Gate, and Freeze Criteria are each mapped to an implementation task.
- Boundary coverage: every forbidden subsystem is excluded from the file map and asserted by architecture tests.
- Placeholder scan: no implementation step depends on TBD/TODO behavior.
- Type consistency: TypeScript and Swift use the same three status values and the same reason codes.
- Lifecycle consistency: only in-flight request IDs exist; completed history and persistence are explicitly forbidden.
