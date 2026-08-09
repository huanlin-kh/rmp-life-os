# EF0-A4-A Application Composition Hardening Authorization Request

- **Request status:** HUMAN APPROVED — AUTHORIZATION CLOSED
- **Requested construction:** EF0-A4-A Application Composition Hardening
- **Direction:** A — Composition Hardening only
- **Phase:** Phase 0 — Governance Foundation
- **Submitted on:** 2026-08-09 (Asia/Shanghai)
- **Predecessor:** EF0-A3 Application Boundary Foundation — FROZEN
- **Predecessor baseline:** `1bb40f4f186337c8bac8f2f71a807145743e8c95`
- **EF0-A3 Freeze closure:** `e445fbb6a5946989d621bf421cfd73412307d77e`
- **Supersedes:** EF0-A4 Application Runtime Coordination Authorization Request
- **Implementation authority:** AUTHORIZED / NOT STARTED
- **EF0-A4-A current state:** AUTHORIZED
- **Automatic successor:** NONE

This request implements the correction required by `EF0-A4-Authorization-Review-Record.md`. It asks whether a Composition-only Phase 0 construction unit may begin. It does not request Execution Ownership Migration and does not authorize all of EF0-A4, all of Phase 0, or any successor.

## 1. Construction Objective

EF0-A3 already provides the active authorized flow:

```text
SwiftUI
↓
PlanningApplicationComposition
↓
PlanningApplicationSession
↓
Authorization Result
↓
PlanningMockFlowContainer
↓
PlanningExistingFlowBridge
↓
PlanningCoordinator
↓
Existing Flow
```

EF0-A4-A does not replace this flow. Its only objective is to define and verify a stable Application composition structure around the already-frozen dependencies.

The construction problem is:

```text
Current
Production construction + dependency bundle exist,
but composition contract, injection seam, and lifetime rules are implicit.

Target
Explicit composition contract
↓
Injected frozen dependencies
↓
One composition context
↓
Existing authorized flow remains unchanged
```

EF0-A4-A establishes an architectural assembly seam for controlled dependency creation and testing. It creates no new product behavior and makes no claim that execution ownership has moved.

## 2. Authority Declaration

Execution authority remains exactly where it is today:

| Responsibility | Authority after EF0-A4-A |
| --- | --- |
| Validate and authorize Planning entry | Frozen `PlanningApplicationSession` / `PlanningEntryHandler` |
| Submit goal and invoke existing flow actions | Frozen `PlanningMockFlowContainer` |
| Bridge SwiftUI presentation to the existing flow | Frozen `PlanningExistingFlowBridge` |
| Planning orchestration | Existing unique `PlanningCoordinator` |
| Domain state transitions | Existing Coordinator / reducer path |
| Dependency assembly contract | New EF0-A4-A Composition assets only |

EF0-A4-A must not become an execution authority, state-transition authority, Domain authority, persistence authority, or AI authority.

## 3. Requested Scope

If Human Approval is granted, EF0-A4-A may proceed through MDS within this exact scope:

### 3.1 Composition Knowledge

Define:

- the composition root responsibility;
- dependency ownership and lifetime;
- one-context-per-assembly rules;
- injection invariants;
- identity preservation for injected dependencies;
- forbidden dependency categories;
- no-execution and no-side-effect rules.

### 3.2 Composition Contract

Define a platform-local Application composition contract for:

- `PlanningApplicationAssembly`;
- `PlanningCompositionDependencies`;
- `PlanningCompositionContext`;
- dependency factory inputs;
- context creation result;
- fail-closed validation of missing or duplicated dependency construction.

`PlanningCompositionContext` is a dependency object-graph context only. It is not a request context, Intent lifecycle, audit log, dispatcher, transaction, or execution state machine.

### 3.3 Application Assembly

Permit a new Assembly implementation that:

- receives frozen Session and Existing Flow dependencies through factories or explicit injection;
- creates one immutable Composition Context;
- invokes each dependency factory at most once per context;
- does not instantiate, call, wrap, or replace `PlanningCoordinator`;
- does not invoke Handler methods or Existing Flow actions;
- contains no Repository, SwiftData, AI, storage, network, Kernel, or Domain dependency;
- has no global singleton and stores no user state.

### 3.4 Composition Validation

Permit focused tests proving:

- injected dependency identity is preserved;
- one assembly produces one context with one Session reference and one Bridge reference;
- construction performs no Planning Flow action;
- no second Coordinator or execution route is introduced;
- active SwiftUI and Existing Flow source remain unchanged;
- all frozen paths have zero drift.

## 4. Requested File Allowlist

Implementation may be planned only in new assets under:

- `docs/EngineeringFoundation/EF0-A4-A-*`;
- `docs/superpowers/plans/*ef0-a4-a*`;
- `mylifeos/mylifeos/Application/Planning/Composition/`;
- `tests/kernel/ef0-a4-a-application-composition/`.

No existing source file is included in the requested allowlist.

Specifically, this request does **not** request a modification or Freeze Exception for `PlanningApplicationComposition.swift`. The new Composition assets must remain adjacent, independently testable architectural assets until a future separately governed activation decision exists.

## 5. Frozen Boundary

The following must have zero drift:

- all EF0-A2 Contract paths;
- `src/core/planning-application-boundary/`;
- `PlanningApplicationSession.swift`;
- `PlanningEntryAuthorizationResult.swift`;
- `PlanningEntryHandler.swift`;
- `PlanningApplicationComposition.swift`;
- `PlanningExistingFlowBridge.swift`;
- `PlanningExistingFlowCompatibility.swift`;
- `PlanningMockFlowContainer.swift`;
- active `StarterGuidePage` delegation;
- existing `PlanningCoordinator`, reducer, presenter, fixtures, and Existing Flow pages;
- Repository, SwiftData, AI, Kernel/CSE, and M1–M6 Frozen modules;
- Foundation Registry and generated Dashboard until a separate Human Authorization Decision is recorded.

Any need to modify a frozen path is a blocker. It must not be implemented through an implicit exception.

## 6. Explicit Non-Goals

EF0-A4-A does not authorize:

- Handler execution migration;
- Execution Ownership Migration;
- a Runtime Intent Handler;
- an Intent Dispatcher;
- a request-scoped `PlanningExecutionContext`;
- runtime audit events or an execution outcome contract;
- changes to `PlanningApplicationSession` lifecycle or semantics;
- changes to `PlanningEntryHandler` availability rules;
- replacement or modification of Existing Flow;
- a new, wrapped, or second `PlanningCoordinator`;
- Coordinator authority changes;
- Container execution changes;
- UI route, state, presentation, or interaction changes;
- Repository, SwiftData, `UserDefaults`, files, migration, sync, or storage;
- AI Gateway, AI Service, Provider, Prompt, model, tools, or network calls;
- Memory, Personal Model, World Model, Strategy Intelligence, or Phase 1 Evolution Loop;
- Kernel/CSE or M1–M6 changes;
- M7 activation;
- EF0-A4-B, EF0-A5, or any successor.

## 7. Expected Deliverables

If authorized, EF0-A4-A must produce:

1. `EF0-A4-A Application Composition Knowledge Record`;
2. `EF0-A4-A Application Composition Contract`;
3. new Swift Composition assets inside the approved directory;
4. focused unit and architecture boundary tests;
5. frozen-path drift evidence for EF0-A2 and EF0-A3;
6. `EF0-A4-A Implementation Report`;
7. `EF0-A4-A Freeze Evidence Report`;
8. full regression, TypeScript, Governance Gate, and iOS Debug Build evidence;
9. a mandatory stop before Human Freeze Decision.

Implementation completion would mean `IMPLEMENTED / FREEZE READY`, not `FROZEN`.

## 8. Acceptance Criteria

### Composition structure

- one explicit EF0-A4-A Assembly entry exists;
- one Assembly call produces exactly one immutable Composition Context;
- dependency factories are invoked at most once per created context;
- the context contains only the injected frozen Application dependencies and composition metadata;
- no hidden singleton, persistence, global mutable state, or user state is introduced.

### Authority preservation

- `PlanningCoordinator` remains the only Planning orchestrator;
- EF0-A4-A source contains no Coordinator construction or method call;
- Handler ownership and behavior are unchanged;
- Container remains the existing execution owner after authorization;
- no Existing Flow action is invoked during assembly;
- no UI flow, route, state, or presentation changes.

### Boundary proof

- every EF0-A2 and EF0-A3 frozen path has zero drift;
- the EF0-A4-A file diff is limited to the approved new directories and governance evidence;
- no View → Repository, View → persistence, View → AI, or View → new Assembly bypass is introduced;
- no second product entry or second execution path exists.

### Validation

- EF0-A4-A Knowledge and Contract validation: 100% PASS;
- Swift composition unit and architecture tests: 100% PASS;
- full regression: PASS;
- TypeScript typecheck: PASS;
- Governance Gate: GREEN;
- iOS Debug Build: PASS;
- M7: LOCKED.

## 9. Risk Analysis

| Risk | Impact | Required control |
| --- | --- | --- |
| Composition duplicates current runtime | Adds a second object graph or second Coordinator | Assembly receives frozen dependencies; it cannot construct or call Coordinator |
| Unused architecture asset is mislabeled Runtime | Creates a fake-completion claim | Report EF0-A4-A as Composition Architecture only; active flow remains EF0-A3 |
| Composition Context becomes Execution Context | Reintroduces ownership migration | Prohibit Intent, request lifecycle, dispatch, terminal outcome, and audit semantics |
| Hidden frozen-file modification | Silently reopens EF0-A3 | Zero-drift regression across every frozen path |
| Dependency factories create side effects | Assembly starts Planning during construction | Factories return dependencies only; tests prove no Existing Flow action |
| Global lifetime leaks state | Composition becomes an unauthorized Store | Immutable context, explicit scope, no singleton, no persistence |
| Future activation is assumed | New Assembly is wired into UI without authority | Activation requires a separate Dashboard-authorized request and exact boundary review |

## 10. Freeze Preparation Requirement

After implementation verification, EF0-A4-A must generate a Freeze Evidence Report containing:

- exact implementation baseline SHA;
- changed-file inventory;
- Composition Contract identity and version;
- dependency injection and lifetime proof;
- no-execution proof;
- no Coordinator duplication proof;
- EF0-A2 / EF0-A3 frozen-path zero-drift proof;
- focused and full regression results;
- TypeScript, Governance Gate, and iOS Debug Build results;
- explicit statement that Existing Flow execution ownership did not change;
- explicit statement that EF0-A4-A is not yet FROZEN.

The report must then request a separate Human Freeze Decision and stop.

## 11. Requested Human Decision

### Option A — Approve EF0-A4-A only

```text
APPROVE EF0-A4-A APPLICATION COMPOSITION HARDENING
SCOPE: COMPOSITION ONLY
DO NOT CHANGE EXISTING FLOW EXECUTION OWNERSHIP
DO NOT MODIFY ANY EF0-A2 OR EF0-A3 FROZEN PATH
DO NOT AUTHORIZE EF0-A4-B, EF0-A5, PHASE 1, OR M7
```

Approval would authorize an EF0-A4-A Construction Plan and implementation through Freeze Preparation only, following the full MDS sequence. It would not authorize Runtime Execution Ownership Migration and would not grant Freeze.

### Option B — Hold

```text
DO NOT AUTHORIZE EF0-A4-A
PRESERVE EF0-A3 FROZEN STATE
```

## 12. Current Governance State

Until a new Human Authorization Record explicitly chooses Option A:

```text
EF0-A2 Contract Foundation
FROZEN

EF0-A3 Application Boundary Foundation
FROZEN

Original EF0-A4 Runtime Coordination Request
SUPERSEDED / CLOSED

EF0-A4-A Revised Authorization Request
SUBMITTED — PENDING HUMAN APPROVAL

EF0-A4-A Implementation
NOT AUTHORIZED

EF0-A4-B / EF0-A5 / Phase 1 / M7
NOT AUTHORIZED
```

Registry and Dashboard remain unchanged. No source construction may begin from this request alone.

> **Human decision update:** Option A was approved on 2026-08-09. The authoritative scope is recorded in `EF0-A4-A-Human-Authorization-Record.md`. Freeze and successor authority remain ungranted.
