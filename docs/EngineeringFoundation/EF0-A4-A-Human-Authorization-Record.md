# EF0-A4-A Application Composition Hardening Human Authorization Record

Human decision: `APPROVE EF0-A4-A APPLICATION COMPOSITION HARDENING`  
Authorization baseline: `992da1c370962486dfdf64aa583a2830443eb262`  
Approved on: 2026-08-09 (Asia/Shanghai)  
Scope: EF0-A4-A Composition only  
Implementation: AUTHORIZED / NOT STARTED  
Freeze authority: NOT GRANTED  
Automatic successor: NONE

## Authorized Objective

Establish new, independently testable Application Composition assets that make dependency injection, Composition Root responsibility, dependency identity, and object-graph lifetime explicit.

Execution ownership remains unchanged:

```text
PlanningMockFlowContainer
→ PlanningExistingFlowBridge
→ existing PlanningCoordinator
→ Existing Flow
```

## Authorized File Scope

Only new assets under:

- `docs/EngineeringFoundation/EF0-A4-A-*`;
- `docs/superpowers/plans/*ef0-a4-a*`;
- `mylifeos/mylifeos/Application/Planning/Composition/`;
- `tests/kernel/ef0-a4-a-application-composition/`.

## Authorized Construction

- Composition Knowledge and rules;
- Composition Contract;
- `PlanningApplicationAssembly`;
- `PlanningCompositionDependencies`;
- immutable `PlanningCompositionContext`;
- dependency injection and lifetime validation;
- unit, Swift, integration, architecture, and frozen-boundary tests;
- EF0-A4-A Implementation Report;
- EF0-A4-A Freeze Evidence Report.

## Explicitly Forbidden

- modification of any EF0-A2 or EF0-A3 frozen path;
- Handler execution or ownership migration;
- Execution Ownership Migration;
- Existing Flow replacement;
- new, wrapped, or second `PlanningCoordinator`;
- Coordinator construction, calls, or authority changes inside EF0-A4-A;
- UI flow or presentation changes;
- Repository, SwiftData, storage, AI Gateway, Memory, Personal Model, or Phase 1;
- Kernel/CSE or M1–M6 changes;
- EF0-A4-B, EF0-A5, M7, or any automatic successor.

## Required Acceptance

Implementation must prove:

1. Application dependencies are created by one explicit Assembly entry;
2. one Assembly call creates one immutable Composition Context;
3. existing execution ownership is unchanged;
4. no Store, Repository, Service, AI, second Coordinator, or View bypass is introduced;
5. EF0-A2 and EF0-A3 frozen paths have zero drift;
6. focused tests, full regression, TypeScript, Governance Gate, and iOS Debug Build pass;
7. EF0-A4-A stops at `Implementation COMPLETE / Human Freeze Decision PENDING`.

## Stop Rule

Implementation may begin within the exact scope above. After the Implementation Report and Freeze Evidence Report are complete, stop. Do not mark EF0-A4-A FROZEN and do not begin EF0-A4-B without a separate Human Decision.
