# EF0-A3 Authorization Request

- **Request status:** SUBMITTED — PENDING HUMAN APPROVAL
- **Requested construction:** EF0-A3 Application Boundary Enforcement
- **Phase:** Phase 0 — Governance Foundation
- **Submitted on:** 2026-08-09 (Asia/Shanghai)
- **Implementation authority:** NONE
- **Runtime change in this request:** NONE

## 1. Current Frozen State

EF0-A2 Application Contract Foundation:

```text
STATUS: FROZEN
VERSION: 1.0.0
BASELINE: fcfa5f47e2c02264bddc8615101f917a38f9e6d9
```

Evidence:

| Gate | Result |
| --- | --- |
| EF0-A2 governance | 38/38 PASS |
| Full regression | 1666/1666 PASS |
| TypeScript | PASS |
| iOS Simulator Debug Build | PASS |
| EF0-A2 frozen-path drift | NONE |

Authoritative evidence:

- `docs/EngineeringFoundation/EF0-A2-Freeze-Evidence-Report.md`;
- `docs/EngineeringFoundation/EF0-A2-Freeze-Decision-Record.md`;
- `docs/EngineeringFoundation/EF0-A2-Final-Freeze-Closure-Report.md`.

Freeze does not authorize its successor. This request does not modify or reopen the EF0-A2 baseline.

## 2. Requested Construction

Authorize:

```text
EF0-A3 Application Boundary Enforcement
```

Building meaning: install the first governed application entrance on top of the frozen EF0-A2 contract.

Target route:

```text
SwiftUI Intent
↓
EF0-A2 Application Contract
↓
PlanningApplicationSession
↓
Intent Handler
↓
Planning Domain Boundary
```

EF0-A3 creates the entrance and enforcement seam. It does not build the downstream Planning runtime.

## 3. Objective

Establish a controlled, testable application entry boundary that:

- receives only frozen EF0-A2 `PlanningIntent` values;
- owns the request lifecycle inside `PlanningApplicationSession`;
- dispatches intents through one Intent Handler boundary;
- permits only `startPlanning` during EF0-A3;
- returns structured `authorized`, `rejected`, or `unavailable` entry results;
- exposes a Planning Domain Boundary port without implementing Domain behavior;
- prevents new SwiftUI code from reaching Repository or AI Provider directly.

This entrance is the future unique application path. Existing pre-EF0-A3 direct View paths are recorded legacy debt and are not migrated by this construction unit.

## 4. Allowed Scope

Only the following construction is requested:

1. `PlanningApplicationSession`;
2. Intent Handling Boundary;
3. Entry Authorization Result;
4. abstract Planning Domain Boundary port and test double only;
5. request lifecycle and duplicate-request protection;
6. boundary validation, unit, integration, and architecture tests;
7. a fail-closed legacy boundary allowlist that rejects new View → Repository / AI Provider bypasses;
8. EF0-A3 architecture review and freeze evidence after implementation verification.

Authorized intent behavior proposed by the plan:

| Intent | EF0-A3 result | Domain call |
| --- | --- | --- |
| `startPlanning` | `authorized` when the injected Domain Boundary accepts entry | Exactly once |
| `submitGoal` | `unavailable / planning_unavailable` | Never |
| `resumePlanning` | `unavailable / planning_unavailable` | Never |
| malformed or duplicate request | `rejected` | Never |

## 5. Forbidden Scope

This request does not authorize:

- `PlanningCoordinator`;
- concrete Domain implementation or Domain state mutation;
- Repository ports or implementations;
- SwiftData, `UserDefaults`, files, remote storage, migration, or sync;
- AI Gateway, AI Service, provider, model, Prompt, or tool calls;
- Memory or Personal Model;
- Phase 1 Runtime or Minimum Evolution Loop;
- broad UI redesign or migration of existing Planning screens;
- changes to the frozen EF0-A2 Contract without an approved Freeze Exception;
- changes to M1–M6 Frozen modules;
- M7 activation;
- automatic authorization of EF0-A4 or any successor.

If implementation discovers one of these dependencies, it must be recorded as a blocked dependency and not implemented.

## 6. Required Deliverable

The proposed construction specification is:

- `docs/superpowers/plans/2026-08-09-ef0-a3-application-boundary-enforcement.md`.

It contains:

1. Architecture Design;
2. Core System Design;
3. Engineering Implementation sequence;
4. Validation Gate;
5. Freeze Criteria.

## 7. Approval Gate

Requested human decision:

```text
APPROVE EF0-A3 APPLICATION BOUNDARY ENFORCEMENT
```

Approval must explicitly accept the exact allowlist, file plan, result semantics, validation commands, and frozen EF0-A2 predecessor baseline. Until that decision is recorded:

```text
EF0-A2: FROZEN
EF0-A3 Request: SUBMITTED
EF0-A3 Authorization: PENDING HUMAN APPROVAL
EF0-A3 Implementation: NOT AUTHORIZED
EF0-A4+: LOCKED
M7: LOCKED
```

No implementation may begin from this request alone.
