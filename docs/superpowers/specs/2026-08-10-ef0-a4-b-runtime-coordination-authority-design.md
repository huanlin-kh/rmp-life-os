# EF0-A4-B Runtime Coordination Authority Foundation Design

Date: 2026-08-10
Status: IMPLEMENTATION COMPLETE CANDIDATE / FREEZE REVIEW PASS / HUMAN FREEZE DECISION PENDING
Selected direction: Non-activating Runtime Coordination Authority Foundation

## 1. Context

The frozen Phase 0 sequence currently establishes:

```text
EF0-A2
Contract communication authority

EF0-A3
Application entry and authorization authority

EF0-A4-A
Dependency composition authority
```

These foundations answer what may enter the Application and where dependencies are created. They do not yet define one explicit post-authorization coordination lifecycle between an authorized result and an execution delegate.

EF0-A4-B fills only that architectural gap. It does not add Planning business capability and does not activate a new production path.

## 2. Approaches Considered

### Direction A — Runtime Coordination Authority Foundation — selected

Define the post-authorization lifecycle, abstract delegation contract, isolated reference coordinator, and boundary tests. Keep it disconnected from SwiftUI and Existing Flow.

Benefits: ownership becomes explicit before activation; no competing production executor; frozen assets remain unchanged.

### Direction B — Active Runtime Coordination

Immediately replace the current Container-to-Bridge execution path.

Rejected for this Gate because it would require Freeze Exceptions and an atomic authority migration. Mixing foundation construction with activation would make ownership evidence ambiguous.

### Direction C — Ownership Audit only

Write governance documents without an executable coordination seam.

Rejected because documents alone cannot prove exactly-once delegation, terminal behavior, cancellation, or error closure.

## 3. Construction Objective

Establish one independently testable authority for the lifecycle that begins after EF0-A3 has produced an authorization result and ends when an abstract execution delegate returns a terminal coordination outcome.

The lifecycle is:

```text
authorization evaluated
├─ rejected / unavailable
│  └─ closed without delegation
└─ authorized
   └─ delegation ready
      └─ delegating
         ├─ completed
         ├─ failed
         └─ cancelled
```

The coordinator owns only this transient coordination state. It does not interpret business meaning, execute Planning behavior, or commit Domain state.

## 4. Ownership Model

| Authority | Owner |
| --- | --- |
| Planning Intent schema and semantic vocabulary | EF0-A2 Contract Authority |
| Entry admission, duplicate request protection, and authorization result | EF0-A3 Session / Handler Authority |
| Dependency graph creation and identity | EF0-A4-A Composition Authority |
| Post-authorization transient delegation lifecycle | EF0-A4-B Runtime Coordination Authority |
| Planning business execution | Existing Flow / unique PlanningCoordinator |
| Domain state transition and commit | Existing Coordinator / reducer authority |
| Product entry and presentation | Existing governed SwiftUI path |

EF0-A4-B receives authorization evidence; it cannot reinterpret, upgrade, or override it. Rejected and unavailable outcomes are terminal and can never reach a delegate.

## 5. Component Design

Potential implementation names are descriptive, not pre-authorized APIs:

- `PlanningRuntimeCoordinationState`: transient lifecycle state;
- `AuthorizedPlanningExecutionRequest`: request identity plus authorization proof, without business interpretation;
- `PlanningExecutionDelegating`: abstract exactly-once execution boundary;
- `PlanningRuntimeCoordinator`: isolated reference coordinator that enforces the lifecycle;
- `PlanningRuntimeCoordinationOutcome`: completed, failed, cancelled, or closed-without-delegation result.

The production code must not construct or reference `PlanningCoordinator`, `PlanningExistingFlowBridge`, a Store, Repository, persistence system, AI provider, or View.

No production implementation of `PlanningExecutionDelegating` is part of EF0-A4-B. Tests use a controlled fake delegate only to prove lifecycle behavior.

## 6. Data and Control Flow

```text
Frozen EF0-A3 Authorization Result
↓ read-only evidence
EF0-A4-B Runtime Coordination
↓ only when authorized, at most once
Abstract Execution Delegate
↓ terminal outcome only
EF0-A4-B Coordination Result
```

This flow is executable only in isolation. The active application remains:

```text
PlanningMockFlowContainer
→ PlanningApplicationSession
→ PlanningExistingFlowBridge
→ unique PlanningCoordinator
```

No active application call is rerouted by this design.

## 7. Error and Cancellation Rules

- rejected or unavailable authorization closes without delegation;
- duplicate coordination for the same request is rejected before delegation;
- a delegate is invoked at most once for one authorized request;
- delegate failure becomes a safe coordination failure result and cannot expose infrastructure details;
- cancellation becomes a terminal coordination state;
- no failed or cancelled lifecycle may commit Domain state through EF0-A4-B;
- terminal states cannot transition back to delegating.

## 8. Frozen Boundary Relationship

EF0-A4-B may read frozen public types but may not modify their definitions or behavior:

- EF0-A2 remains Contract Authority;
- EF0-A3 remains entry and authorization authority;
- EF0-A4-A remains Composition Authority and remains inactive in SwiftUI;
- the Existing Flow and unique PlanningCoordinator retain execution ownership.

Any future application activation requires a separate Human-authorized Activation Gate. That Gate must atomically replace the old post-authorization call path; two active execution entries may never coexist.

## 9. Validation Design

Focused tests must prove:

1. rejected and unavailable authorization never delegate;
2. authorized requests delegate at most once;
3. request identity and authorization proof are preserved;
4. completion, failure, and cancellation are terminal;
5. duplicate and illegal transitions fail closed;
6. coordination source contains no production Existing Flow, Coordinator, UI, persistence, AI, Store, or Repository dependency;
7. all EF0-A2, EF0-A3, and EF0-A4-A frozen paths have zero drift;
8. no active SwiftUI or Existing Flow source changes;
9. focused tests, full regression, TypeScript, Governance Gate, and iOS Debug Build pass.

## 10. Non-Goals

- product behavior or Planning feature expansion;
- production activation;
- SwiftUI migration;
- Handler or execution ownership migration;
- Existing Flow replacement;
- second or wrapped PlanningCoordinator;
- Domain state writes;
- Repository or SwiftData migration;
- AI Gateway, Memory, Personal Model, Phase 1 Evolution Loop, Kernel, or M7;
- audit persistence, telemetry platform, networking, or remote synchronization.

## 11. Completion Boundary

EF0-A4-B completion may prove an isolated Runtime Coordination Authority Foundation only. It must stop at:

```text
EF0-A4-B Implementation
COMPLETE CANDIDATE

Production Activation
NOT AUTHORIZED

Human Freeze Decision
PENDING
```

Freeze and Activation remain separate Human decisions.
