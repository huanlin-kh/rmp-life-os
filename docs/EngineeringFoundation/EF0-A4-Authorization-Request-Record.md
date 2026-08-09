# EF0-A4 Application Runtime Coordination Authorization Request Record

- **Request status:** SUPERSEDED — REPLACED BY EF0-A4-A REVISED REQUEST
- **Requested construction:** EF0-A4 Application Runtime Coordination Foundation
- **Phase:** Phase 0 — Governance Foundation
- **Submitted on:** 2026-08-09 (Asia/Shanghai)
- **Predecessor:** EF0-A3 Application Boundary Foundation — FROZEN
- **Predecessor baseline:** `1bb40f4f186337c8bac8f2f71a807145743e8c95`
- **Freeze closure:** `e445fbb6a5946989d621bf421cfd73412307d77e`
- **Implementation authority granted by this request:** NONE
- **EF0-A4 current state:** NOT AUTHORIZED
- **Automatic successor:** NONE

This record requests a Human decision. Creating or reviewing it does not authorize source changes, does not reopen EF0-A2 or EF0-A3, and does not authorize all of Phase 0.

Authorization review result: `B — DO NOT AUTHORIZE EF0-A4 AS CURRENTLY WRITTEN`. See `EF0-A4-Authorization-Review-Record.md`.

This mixed Runtime Coordination request is closed and must not be approved or implemented. Its Direction A successor is `EF0-A4-A-Application-Composition-Hardening-Authorization-Request.md`.

## 1. Construction Objective

EF0-A3 established a governed entrance:

```text
SwiftUI
↓
PlanningApplicationSession
↓
PlanningIntentHandling
↓
PlanningEntryHandler
↓
PlanningEntryAuthorizationResult
```

EF0-A4 proposes the next structural step: upgrade the controlled entrance into a bounded, observable application runtime coordination path.

Target architecture:

```text
PlanningIntent
↓
PlanningApplicationSession (EF0-A3 frozen)
↓
PlanningRuntimeIntentHandler
↓
PlanningExecutionContext
↓
PlanningExistingFlowBridge (EF0-A3 frozen)
↓
PlanningCoordinator (existing unique Planning orchestrator)
↓
Existing Flow
```

EF0-A4 would own application request dispatch, ephemeral execution lifecycle, safe error termination, and audit context. It would not own Domain decisions, persistence, AI generation, Personal Model changes, or evolution semantics.

The existing `PlanningCoordinator` remains the unique Planning-chain orchestrator. EF0-A4 must not create a second Coordinator or move business rules into the Application layer.

## 2. Architectural Boundary

### 2.1 Requested future file allowlist

If Human Approval is granted, implementation may be planned only within:

- `docs/EngineeringFoundation/EF0-A4-*`;
- `docs/superpowers/plans/*ef0-a4*`;
- new files under `src/core/planning-application-runtime/`;
- new files under `mylifeos/mylifeos/Application/Planning/Runtime/`;
- new tests under `tests/kernel/ef0-a4-application-runtime/`;
- one controlled EF0-A3 composition-seam exception in `mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift` solely to inject the approved Runtime Handler.

No other existing file is included in the requested implementation allowlist. The exact implementation plan and final file list must be reviewed after authorization and before source construction.

### 2.2 Proposed application-layer components

The authorization would permit design and implementation planning for:

- `PlanningRuntimeIntentHandler`: conforms to the frozen `PlanningIntentHandling` seam and coordinates authorization plus runtime dispatch;
- `PlanningIntentDispatcher`: maps an authorized intent to one approved execution target;
- `PlanningExecutionContext`: request-scoped, in-memory lifecycle state;
- `PlanningRuntimeAuditContext`: structured request ID, intent kind, timestamps, transitions, execution target, and terminal status;
- `PlanningRuntimeOutcome`: closed internal success/failure/cancellation result that cannot mutate the EF0-A2 public contract;
- safe timeout, cancellation, duplicate-completion, and error-mapping boundaries;
- a narrow adapter to the frozen `PlanningExistingFlowBridge` without modifying `PlanningCoordinator` behavior.

Names are proposed architecture identifiers, not pre-authorized code. Human approval must accept or revise them before implementation.

### 2.3 Frozen and protected files

The following remain read-only and must have zero implementation drift:

- `src/core/planning-application-contract/` and the Swift EF0-A2 mirror;
- `src/core/planning-application-boundary/`;
- `PlanningApplicationSession.swift`;
- `PlanningEntryAuthorizationResult.swift`;
- `PlanningEntryHandler.swift`;
- `PlanningExistingFlowBridge.swift`;
- `PlanningExistingFlowCompatibility.swift`;
- `PlanningMockFlowContainer.swift`;
- active `StarterGuidePage` delegation;
- existing `PlanningCoordinator` and its Domain reducer/presenter behavior;
- M1–M6 Frozen modules and Kernel/CSE;
- Foundation Registry and generated Dashboard until a separate Human Authorization decision is recorded.

The requested `PlanningApplicationComposition.swift` exception is narrow: dependency injection only. It cannot change route semantics, create a second product entry, instantiate Repository/SwiftData/AI directly, or bypass the frozen Session.

## 3. Expected Deliverables

If EF0-A4 is later approved and implemented, it must produce:

1. **Application Runtime Knowledge and Rules**
   - lifecycle states and legal transitions;
   - single-dispatch, timeout, cancellation, and terminal-state rules;
   - no business or evolution semantics.
2. **Runtime Contract**
   - execution context;
   - internal outcome and error boundary;
   - audit context with version and request identity;
   - fail-closed validation.
3. **Application Runtime Coordination**
   - Runtime Intent Handler;
   - Intent Dispatcher;
   - request-scoped lifecycle management;
   - adapter to the existing unique PlanningCoordinator path.
4. **Error Handling Boundary**
   - thrown errors never escape to SwiftUI;
   - invalid or unavailable execution returns a closed safe result;
   - exactly one terminal outcome per request.
5. **Auditability**
   - deterministic transition history for each request;
   - timestamps, request ID, intent kind, target, result, and error category;
   - no Prompt, raw AI output, secrets, or unnecessary personal data.
6. **Validation Package**
   - unit tests;
   - Session/Dispatcher integration tests;
   - Swift boundary harness;
   - architecture and frozen-path regression;
   - full regression, TypeScript typecheck, Governance Gate, and iOS Debug Build.
7. **Implementation and Freeze Preparation Reports**
   - EF0-A4 Implementation Report;
   - EF0-A4 Freeze Evidence Report;
   - stop before Human Freeze Decision.

EF0-A4 implementation completion would not itself grant Freeze status or successor authorization.

## 4. Non-Goals

EF0-A4 does not request authority for:

- a new or replacement `PlanningCoordinator`;
- changes to existing Coordinator, reducer, presenter, or Domain rules;
- Repository ports or implementations;
- SwiftData, `UserDefaults`, files, migration, sync, or remote storage;
- AI Gateway, AI Service, provider, model, Prompt, tool, or network calls;
- Personal Model Runtime;
- Memory or Experience Memory;
- Human Model, World Model, or Strategy Intelligence;
- Phase 1 Minimum Evolution Loop;
- action completion, evidence generation, reflection, proposal, or version update;
- broad SwiftUI redesign or migration;
- changes to EF0-A2 Contract semantics or versions;
- changes to EF0-A3 Session, Handler, Authorization Result, Container, or Entry boundary;
- Kernel/CSE or M1–M6 Frozen modules;
- M7 activation;
- EF0-A5 or any successor.

If any proposed EF0-A4 design requires a prohibited dependency, implementation must stop and record the dependency. It must not be added for convenience.

## 5. Acceptance Criteria

EF0-A4 may be accepted only when all of the following are proven:

### Architecture

- SwiftUI continues to call only the frozen Application Session entry;
- every runtime execution originates from a validated EF0-A2 `PlanningIntent`;
- the Runtime Handler is reached through the frozen `PlanningIntentHandling` seam;
- `PlanningCoordinator` remains the unique Planning-chain orchestrator;
- no View reaches Coordinator, Repository, persistence, or AI directly;
- Application components contain lifecycle/orchestration only, not Domain business rules.

### Lifecycle

- every accepted request has a unique request ID and one request-scoped Execution Context;
- legal transitions are explicit and testable;
- one request dispatches at most once and terminates exactly once;
- duplicate, timeout, cancellation, unavailable, and thrown-error paths terminate safely;
- no lifecycle state survives through hidden global mutable state or persistence.

### Audit and errors

- Handler and dispatch transitions are reconstructable from structured audit events;
- audit events have version, source time, request ID, intent kind, target, and terminal outcome;
- raw AI output, Prompt, secrets, and unrelated personal data are absent;
- errors cross back to SwiftUI only as closed, versioned safe results;
- runtime execution success is not interpreted as personal growth or evolution.

### Engineering and governance

- EF0-A4 unit, integration, Swift, architecture, and freeze-preparation tests are 100% PASS;
- full regression, TypeScript typecheck, Governance Gate, and iOS Debug Build pass;
- EF0-A2 and all non-excepted EF0-A3 frozen paths have zero drift;
- the composition-seam exception contains dependency injection only;
- M7 remains locked;
- EF0-A4 stops at Implementation / Freeze Ready until a separate Human Freeze Decision.

## 6. Risk Analysis

| Risk | Potential impact | Required control |
| --- | --- | --- |
| EF0-A2 Contract drift | Runtime convenience changes public intent/result semantics | Treat EF0-A2 as read-only; validate against frozen baseline and contract regressions |
| EF0-A3 boundary erosion | Session, Handler, or Container becomes a mixed business/runtime object | Inject through the existing Handler seam; prohibit changes outside the one composition exception |
| Dual orchestration authority | A new application Coordinator competes with `PlanningCoordinator` | Do not create another Coordinator; Dispatcher owns lifecycle routing only |
| Existing Flow double execution | Session and Container both trigger the same flow | Enforce request identity, at-most-once dispatch, and exactly-one terminal transition |
| Hidden state or persistence | Execution lifecycle becomes an unauthorized Repository | Keep Execution Context request-scoped and in memory; prohibit storage imports |
| Error leakage | SwiftUI receives infrastructure errors or inconsistent state | Map every failure into a closed Runtime Outcome; test thrown, timeout, cancellation, and malformed paths |
| Audit becomes surveillance | Logs retain personal content, Prompt, or secrets | Audit only identifiers, transition metadata, target, timing, and categorized outcomes |
| Application layer absorbs Domain rules | Runtime coordination becomes a second Domain authority | Restrict Application logic to validation, lifecycle, dispatch, and error boundaries |
| False evolution claim | Successful execution is treated as growth | Explicitly prohibit Personal Model, Evidence, Reflection, Proposal, and Version Update semantics |
| Scope expansion through composition | Narrow injection exception becomes UI or infrastructure rewiring | Exact diff review and frozen-path allowlist regression before acceptance |

## 7. Requested Human Decision

### Option A — Approve exact EF0-A4 construction

```text
APPROVE EF0-A4 APPLICATION RUNTIME COORDINATION FOUNDATION
SCOPE: EF0-A4 ONLY
APPROVE THE SINGLE PLANNINGAPPLICATIONCOMPOSITION DEPENDENCY-INJECTION EXCEPTION
DO NOT AUTHORIZE EF0-A5, PHASE 1, M7, OR ANY NON-GOAL
```

Approval would authorize creation of a detailed EF0-A4 Construction Plan and subsequent implementation only within the approved allowlist and MDS sequence. It would not authorize all Phase 0 and would not grant EF0-A4 Freeze.

### Option B — Hold

```text
DO NOT AUTHORIZE EF0-A4
PRESERVE EF0-A3 FROZEN STATE
```

## 8. Current Governance State

Until a new Human Authorization Record explicitly chooses Option A:

```text
EF0-A2 Contract Foundation
FROZEN

EF0-A3 Application Boundary Foundation
FROZEN

EF0-A4 Authorization Request
SUBMITTED — PENDING HUMAN APPROVAL

EF0-A4 Implementation
NOT AUTHORIZED

EF0-A5 / Phase 1 / M7
NOT AUTHORIZED
```

No source implementation may begin from this request alone.
