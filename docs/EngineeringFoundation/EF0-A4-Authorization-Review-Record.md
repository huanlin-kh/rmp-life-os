# EF0-A4 Authorization Review Record

- **Artifact reviewed:** EF0-A4 Application Runtime Coordination Authorization Request
- **Review date:** 2026-08-09 (Asia/Shanghai)
- **Review authority:** RMP Phase 0 Governance Architecture Audit
- **Decision:** B — RETURN FOR REVISION
- **EF0-A4 Authorization:** NOT APPROVED
- **EF0-A4 Implementation:** NOT AUTHORIZED
- **EF0-A3:** FROZEN and unchanged
- **M7:** LOCKED

## Final Decision

```text
B — DO NOT AUTHORIZE EF0-A4 AS CURRENTLY WRITTEN
PRESERVE EF0-A3 FROZEN STATE
RETURN EF0-A4 REQUEST FOR BOUNDARY CORRECTION
```

The request has valuable controls, but its proposed runtime path cannot be implemented truthfully within its own frozen-file allowlist. Approval would create either a non-functional runtime shell or competing execution ownership.

## 1. Frozen Boundary Review

| Check | Result | Evidence |
| --- | --- | --- |
| EF0-A2 Contract remains read-only | PASS | Request explicitly protects the TypeScript contract and Swift mirror |
| EF0-A3 Session, Handler, Result, Container remain read-only | PARTIAL / BLOCKED | Request protects them, but the proposed execution path cannot replace their current behavior without changing at least the Container or Handler semantics |
| EF0-A3 composition file remains frozen | FAIL AS WRITTEN | Request asks for a `PlanningApplicationComposition.swift` exception while the approval checklist requires EF0-A3 Boundary unchanged |
| M7 remains locked | PASS | Request explicitly prohibits M7 activation |

The requested composition exception may be reasonable in a future corrected request, but it must be classified explicitly as either:

1. a permitted dependency-injection change that preserves the frozen EF0-A3 semantic boundary; or
2. an EF0-A3 Freeze Exception requiring separate approval.

The current request uses both interpretations and therefore is not sufficiently closed for construction authorization.

## 2. Authority Duplication Review

**Result: PASS.**

The request correctly states that the existing `PlanningCoordinator` remains the unique Planning-chain orchestrator and prohibits a second Coordinator. `PlanningIntentDispatcher` is described as lifecycle routing rather than a competing Domain authority.

This part of the request should be preserved unchanged.

## 3. Downstream Scope Review

**Result: PASS.**

The request explicitly excludes:

- Repository;
- SwiftData and other persistence;
- AI Gateway, AI Service, Provider, Prompt, and network calls;
- Memory;
- Personal Model;
- Phase 1 Evolution Loop;
- Kernel/CSE and M1–M6 Frozen modules;
- broad UI redesign;
- EF0-A5 and M7.

No downstream capability is authorized by this review.

## 4. Construction Objective Review

**Result: BLOCKED.**

The stated goal should be Application Composition / Runtime Assembly only. The request instead combines two different goals:

1. composition and dependency injection;
2. request execution dispatch into `PlanningExistingFlowBridge → PlanningCoordinator`.

Current runtime facts are:

```text
PlanningApplicationComposition
→ creates PlanningApplicationSession
→ creates PlanningExistingFlowBridge
→ creates the existing PlanningCoordinator
```

and:

```text
PlanningMockFlowContainer
→ asks PlanningApplicationSession for authorization
→ after .authorized, directly calls existingFlow.submitGoal(...)
→ independently calls existingFlow.resumeLatest()
```

The proposed EF0-A4 path is:

```text
PlanningApplicationSession
→ PlanningRuntimeIntentHandler
→ PlanningExecutionContext
→ PlanningExistingFlowBridge
→ PlanningCoordinator
```

Both paths would own execution. The request acknowledges double execution as a risk but does not provide an authorized ownership transfer that can eliminate it.

There is also a contract mismatch:

- `startPlanning` intentionally has no payload;
- the current goal submission requires `goal`, `deadline`, and optional context in the Container;
- `submitGoal` has only `goalText` in EF0-A2;
- `resumePlanning` has `goalId`, while the current Container invokes parameterless `resumeLatest()`;
- the frozen EF0-A3 Handler currently returns `planning_unavailable` for `submitGoal` and `resumePlanning`.

Therefore a Runtime Handler cannot truthfully own the existing execution path without modifying frozen semantics or inventing missing data.

## 5. Acceptance Criteria Review

**Result: PARTIAL / BLOCKED.**

The request contains strong general criteria for lifecycle, audit, errors, tests, frozen-path drift, Governance Gate, and iOS Build. However, it lacks the decisive acceptance proof:

```text
Exactly one component owns the transition from authorization to Existing Flow execution.
```

“At-most-once dispatch” inside a new dispatcher is insufficient when the frozen Container retains an independent execution call outside that dispatcher.

A corrected request must require all of the following:

- one explicit execution owner;
- one active Application composition root;
- proof that no second `PlanningCoordinator` instance or execution route is created;
- no Container + Runtime Handler double dispatch;
- payload compatibility between EF0-A2 Intent and the Existing Flow method invoked;
- dependency-injection path proof;
- no View bypass;
- focused tests, full regression, TypeScript, Governance Gate, and iOS Debug Build.

## 6. Necessity Review

**Result: NOT YET PROVEN.**

Application Composition is a valid Phase 0 foundation concern. However, the current baseline already has `PlanningApplicationComposition.makeDefaultRuntime()`, which assembles Session, Bridge, and the existing Coordinator for the active Container.

The request does not yet identify the exact missing composition invariant that EF0-A4 must add without duplicating existing assembly. New lifecycle and audit components are justified only after that invariant is stated and tied to a single execution owner.

EF0-A4 is worth constructing now only if the revised request proves that it closes a Phase 0 structural gap rather than adding future convenience infrastructure.

## 7. Required Revision

Submit an amended EF0-A4 request that chooses exactly one of these bounded directions:

### Direction A — Composition Hardening only

- define one Application composition root and its lifetime;
- inject the already-frozen Session and Existing Flow dependencies;
- prohibit runtime dispatch into Coordinator;
- add no new execution semantics;
- prove one Coordinator instance/path and no View bypass.

This direction may remain inside EF0-A3 semantics, but its value beyond the existing composition must be stated precisely.

### Direction B — Execution Ownership Transfer

- explicitly request the exact EF0-A3 Freeze Exception required to move execution ownership out of `PlanningMockFlowContainer`;
- define which Intent carries every required Existing Flow input;
- identify the sole execution owner;
- eliminate the legacy Container dispatch path;
- prove contract compatibility and no double execution.

Direction B is materially broader and cannot be hidden inside a composition-only exception.

The revised request must not combine Directions A and B.

## 8. Governance State After Review

```text
EF0-A2 Contract Foundation
FROZEN

EF0-A3 Application Boundary Foundation
FROZEN

EF0-A4 Authorization Request
RETURNED FOR REVISION

EF0-A4 Authorization
NOT APPROVED

EF0-A4 Implementation
NOT AUTHORIZED

M7
LOCKED
```

Registry and Dashboard must remain unchanged. No EF0-A4 source construction may begin from this review.

## Revision Resolution

Direction A was selected. The replacement request is `EF0-A4-A-Application-Composition-Hardening-Authorization-Request.md`. This review does not approve that replacement; it must receive a separate Human Authorization Decision.
