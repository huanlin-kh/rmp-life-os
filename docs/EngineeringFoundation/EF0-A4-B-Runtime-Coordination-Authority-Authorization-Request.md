# EF0-A4-B Runtime Coordination Authority Foundation Authorization Request

Request date: 2026-08-10 (Asia/Shanghai)
Request baseline: `d133ed5de0245e4bb431d0b41e4715961e1743c3`
Predecessor: EF0-A4-A Application Composition Foundation — FROZEN
Requested scope: Non-activating Runtime Coordination Authority Foundation only
Implementation authority: GRANTED / FROZEN
Freeze authority: GRANTED / CLOSED BY OPTION A
Activation authority: NOT GRANTED
Automatic successor: NONE

## 1. Construction Objective

Authorize a bounded EF0-A4-B construction unit that defines and proves the transient lifecycle between a frozen EF0-A3 authorization result and an abstract execution delegate.

EF0-A4-A is necessary but insufficient because it answers only where Application dependencies are created. It intentionally performs no execution and defines no post-authorization lifecycle. EF0-A4-B would add the missing coordination rule:

```text
authorization evaluated
→ delegation eligibility
→ at-most-once abstract delegation
→ completed / failed / cancelled
```

This is infrastructure governance, not a Planning feature.

## 2. Architectural Boundary

EF0-A4-B would sit adjacent to the active application path:

```text
Frozen EF0-A3 Authorization Result
↓ read-only evidence
EF0-A4-B Runtime Coordination
↓ abstract delegate used only by isolated tests
Terminal Coordination Outcome
```

It would not be wired into SwiftUI, `PlanningMockFlowContainer`, `PlanningExistingFlowBridge`, or the existing PlanningCoordinator.

The active production route remains unchanged throughout EF0-A4-B construction.

## 3. Runtime Ownership Definition

| Question | Authority after EF0-A4-B |
| --- | --- |
| Who defines Intent vocabulary and meaning? | EF0-A2 Contract Authority |
| Who admits entry and returns authorized/rejected/unavailable? | EF0-A3 Session / Handler Authority |
| Who creates the dependency graph? | EF0-A4-A Composition Authority |
| Who owns post-authorization transient coordination state? | EF0-A4-B only |
| Who performs Planning business execution? | Existing Flow / unique PlanningCoordinator |
| Who commits Domain state? | Existing Coordinator / reducer path |
| Who owns the active product entry? | Existing governed SwiftUI path |

EF0-A4-B has no right to reinterpret an Intent, override authorization, perform business execution, or commit Domain state.

## 4. Allowed Changes

If Human Approval is granted, work may proceed through MDS in this exact order: Knowledge → Contract → isolated reference implementation → unit tests → integration/boundary tests → architecture review → Freeze preparation.

Allowed new assets only:

- `docs/EngineeringFoundation/EF0-A4-B-*`;
- `docs/superpowers/plans/*ef0-a4-b*`;
- approved design specification `docs/superpowers/specs/2026-08-10-ef0-a4-b-runtime-coordination-authority-design.md`;
- new Swift assets under `mylifeos/mylifeos/Application/Planning/RuntimeCoordination/`;
- new tests under `tests/kernel/ef0-a4-b-runtime-coordination/`.

Permitted concepts:

- transient coordination state and terminal outcome;
- authorization-proof input;
- abstract execution delegation protocol;
- at-most-once delegation enforcement;
- duplicate, failure, and cancellation closure;
- isolated fake delegate used only by tests;
- frozen-boundary and no-activation validation.

No existing product source file is included in the requested allowlist.

## 5. Forbidden Changes

- any modification of EF0-A2 Contract Authority assets;
- any modification of EF0-A3 Boundary Authority assets;
- any modification of EF0-A4-A Composition Authority assets;
- SwiftUI, View, Container, or active flow integration;
- production adapter to `PlanningExistingFlowBridge` or Existing Flow;
- direct or indirect construction, wrapping, modification, or duplication of PlanningCoordinator;
- Intent semantic interpretation or transformation;
- Handler ownership migration;
- Execution Ownership Migration;
- Domain state mutation or commit;
- Store, Repository, SwiftData, UserDefaults, FileManager, network, or remote synchronization;
- AI Gateway, AI Service, Memory, Personal Model, Phase 1 Evolution Loop, Kernel, M7, or business capability expansion;
- UI redesign or broad refactoring;
- EF0-A4-C or any automatic successor;
- production activation of EF0-A4-B.

If a dependency requires any forbidden change, record it as a future Gate dependency and stop. Do not implement it.

## 6. Acceptance Criteria

EF0-A4-B may be presented for Freeze Review only when fresh evidence proves:

1. rejected and unavailable authorization outcomes never invoke a delegate;
2. one authorized request invokes the abstract delegate at most once;
3. request identity and authorization proof are preserved without reinterpretation;
4. completion, failure, cancellation, duplicate, and illegal-transition behavior fail closed;
5. EF0-A4-B changes only transient coordination state and writes no Domain state;
6. no second, wrapped, or referenced production PlanningCoordinator exists in EF0-A4-B source;
7. no production Existing Flow adapter or active UI path exists;
8. EF0-A2, EF0-A3, and EF0-A4-A frozen paths have zero drift;
9. active SwiftUI and Existing Flow sources have zero drift;
10. EF0-A4-B focused tests pass;
11. full regression passes;
12. TypeScript passes;
13. iOS Debug Build succeeds;
14. Governance Gate is GREEN;
15. M7 remains LOCKED;
16. Registry and Dashboard do not claim activation, Freeze, or successor authorization.

## 7. Risk Analysis

### Risk: second execution entry

Mitigation: no production delegate implementation, UI wiring, Existing Flow adapter, or activation is authorized. The active route remains the sole production executor.

### Risk: duplicate Session lifecycle authority

Mitigation: EF0-A3 Session owns admission, request duplication protection, and authorization. EF0-A4-B begins only after an authorization result and owns only post-authorization delegation state.

### Risk: semantic authority leakage

Mitigation: authorization evidence and request identity are read-only. EF0-A4-B cannot interpret or transform Intent meaning.

### Risk: hidden Domain state mutation

Mitigation: no Store, Repository, reducer, Coordinator, persistence, or production delegate dependency is allowed.

### Risk: reference implementation mistaken for active runtime

Mitigation: the implementation remains isolated and uncomposed. A future Activation Gate must atomically replace the existing post-authorization path and prove that two active entries cannot coexist.

### Risk: frozen predecessor drift

Mitigation: byte-governed regression checks cover EF0-A2, EF0-A3, EF0-A4-A, active UI, and Existing Flow paths.

## 8. Expected Deliverables

If authorized, EF0-A4-B must produce:

1. Runtime Coordination Knowledge Record;
2. Runtime Coordination Contract;
3. isolated reference coordination implementation;
4. unit and boundary validation tests;
5. Architecture Review;
6. EF0-A4-B Implementation Report;
7. EF0-A4-B Freeze Evidence Report;
8. explicit proof that Production Activation remains NOT AUTHORIZED.

## 9. Required Stop State

After successful construction and validation:

```text
EF0-A4-B Implementation
COMPLETE CANDIDATE

Production Activation
NOT AUTHORIZED

Human Freeze Decision
PENDING

Successor
NOT AUTHORIZED
```

Do not automatically Freeze, activate, or enter a successor Gate.

## 10. Human Decision

### Option A — Approve bounded construction

```text
APPROVE EF0-A4-B RUNTIME COORDINATION AUTHORITY FOUNDATION
DO NOT AUTHORIZE PRODUCTION ACTIVATION
```

Effect: permits only the new-file, non-activating construction scope above. Implementation must stop at Freeze Review.

### Option B — Return for revision

```text
DO NOT AUTHORIZE EF0-A4-B
RETURN AUTHORIZATION REQUEST FOR REVISION
```

Effect: EF0-A4-A remains the current frozen Foundation and no EF0-A4-B construction begins.

## Authorization Status

```text
EF0-A4-B Authorization
APPROVED

Implementation
FROZEN

Production Activation
NOT AUTHORIZED

Freeze Authority
GRANTED / CLOSED

Freeze Criteria
PASS

Human Freeze Decision
OPTION A — APPROVED
```
