# EF0-A4-A Governance State Migration Authorization Request

Request date: 2026-08-10 (Asia/Shanghai)  
Request baseline: `b33653fffd213f9ee9ac4ca69ddfa77d202c05df`  
Requested authority: Governance state migration only  
Implementation authority: NOT GRANTED  
Freeze authority: NOT GRANTED  
Automatic successor: NONE

## 1. Request Purpose

Request Human Authority to permit one bounded governance migration that aligns the Foundation Registry, generated Milestone Dashboard, Governance Gate, and historical state assertions with the already-approved and implemented EF0-A4-A candidate.

This request does not reopen EF0-A4-A Composition construction. It exists only because the current full regression contains six historical governance assertions that still require the current Registry/Dashboard to equal the prior EF0-A3-only state.

## 2. Current Evidence

| Item | Current state |
| --- | --- |
| EF0-A3 Application Boundary | FROZEN; predecessor authority remains valid |
| EF0-A4-A Authorization | APPROVED |
| EF0-A4-A Composition implementation | Candidate present at `e7aa93998de76c7391b31c7185ae04be3d8726d5` |
| EF0-A4-A focused tests | 8/8 PASS |
| TypeScript | PASS |
| iOS Debug build | PASS |
| Governance Gate | GREEN |
| Full regression | 1703/1709 PASS; six governance-state assertion failures |
| Human Freeze Decision | Not yet admissible |
| EF0-A4-B | NOT AUTHORIZED |

The current Registry already identifies EF0-A4-A as `approved`. The migration must therefore preserve two different facts instead of overwriting one with the other:

1. EF0-A3 remains the frozen predecessor foundation.
2. EF0-A4-A becomes the current implemented candidate awaiting Human Freeze Decision.

## 3. Requested Migration

### 3.1 Registry migration

Authorize the Foundation governance state to represent:

```text
Frozen predecessor:
EF0-A3 Application Boundary — FROZEN

Current construction unit:
EF0-A4-A Application Composition Hardening — IMPLEMENTED CANDIDATE

Freeze:
NOT GRANTED

Next allowed action:
EF0-A4-A Human Freeze Decision only
```

The migration may change the Registry structure only as needed to distinguish immutable predecessor authority from current construction status. It must not delete, weaken, or relabel the EF0-A3 Freeze Record.

### 3.2 Dashboard synchronization

Authorize the generated Dashboard and its generator to display:

- Current construction unit: EF0-A4-A Application Composition Hardening;
- Authorization: APPROVED;
- Implementation: COMPLETE candidate;
- Freeze: PENDING Human Decision;
- Frozen predecessor: EF0-A3 remains FROZEN;
- Next allowed action: `EF0-A4-A Human Freeze Decision only`;
- M7 remains LOCKED;
- EF0-A4-B remains NOT AUTHORIZED.

`docs/MilestoneDashboard.md` is generated output. Any synchronization must be implemented through the governed generator and then regenerated; manual-only Dashboard editing is not sufficient evidence.

### 3.3 Governance test migration

Authorize only the stale state assertions to migrate from:

```text
Current Registry/Dashboard must remain EF0-A3 FROZEN
```

to:

```text
EF0-A3 remains the frozen predecessor
+
EF0-A4-A is the Human-authorized implemented candidate
+
the only next action is EF0-A4-A Human Freeze Decision
```

Historical tests must continue proving the validity of EF0-A2 and EF0-A3 Freeze Records. They may not be weakened, deleted, skipped, filtered, or converted into unconditional assertions.

## 4. Requested File Allowlist

If approved, migration may modify only:

- `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`;
- `scripts/check-milestone-gate.ts`;
- generated `docs/MilestoneDashboard.md`;
- `tests/kernel/ef0-a2-application-contract/ef0-a2-freeze.acceptance.test.ts`;
- `tests/kernel/ef0-a3-application-boundary/boundary-validation.test.ts`;
- `tests/kernel/ef0-a3-application-boundary/ef0-a3-freeze-closure.acceptance.test.ts`;
- `tests/kernel/product-architecture-v2-authority-hygiene.acceptance.test.ts`;
- new evidence or focused migration tests under `tests/kernel/ef0-a4-a-application-composition/`;
- `docs/EngineeringFoundation/EF0-A4-A-Governance-State-Migration-*`;
- status-only corrections to `docs/EngineeringFoundation/EF0-A4-A-Implementation-Report.md` and `docs/EngineeringFoundation/EF0-A4-A-Freeze-Evidence-Report.md` after fresh validation succeeds.

No other existing file is included in this request.

## 5. Explicitly Forbidden

- modification of any Swift file under `mylifeos/mylifeos/Application/Planning/Composition/`;
- modification of EF0-A3 frozen product assets;
- modification of EF0-A2 Contract definitions, schemas, mirrors, or fixtures;
- modification or construction of `PlanningCoordinator`;
- Handler ownership or execution ownership migration;
- Existing Flow replacement;
- UI flow change or UI redesign;
- Store, Repository, SwiftData, storage, AI Gateway, Memory, Personal Model, Kernel, M7, or Phase 1 work;
- Runtime capability expansion of any kind;
- deleting, skipping, excluding, or weakening failing governance tests merely to obtain green output;
- claiming EF0-A4-A FROZEN;
- authorizing or entering EF0-A4-B;
- automatic successor authorization.

## 6. Required Validation

An approved migration is acceptable only if fresh evidence proves:

1. EF0-A3 remains explicitly and traceably FROZEN.
2. EF0-A4-A is represented as `IMPLEMENTED CANDIDATE`, not `FROZEN`.
3. Registry, Gate output, and generated Dashboard agree on the same state.
4. The only Foundation next action is `EF0-A4-A Human Freeze Decision only`.
5. All changed historical tests still validate their original freeze evidence while reading the new current-state model.
6. EF0-A4-A Composition tests pass.
7. Full regression passes with zero failures.
8. TypeScript passes.
9. iOS Debug build succeeds.
10. Governance Gate is GREEN.
11. EF0-A2, EF0-A3, Composition source, PlanningCoordinator, UI, Runtime, and M7 have zero unauthorized drift.

## 7. Expected Post-Migration State

Only after every Required Validation item passes may the state become:

```text
EF0-A4-A Implementation
COMPLETE

↓

Freeze Criteria
PASS

↓

Human Freeze Decision
PENDING
```

EF0-A4-A remains unfrozen until a separate Human Freeze Decision is submitted and recorded.

## 8. Stop Rule

This document is an Authorization Request only. No migration may begin until Human Authority explicitly approves:

```text
APPROVE EF0-A4-A GOVERNANCE STATE MIGRATION
```

After an approved migration reaches the expected state, stop and wait for the separate EF0-A4-A Human Freeze Decision. Do not enter EF0-A4-B.

## Authorization Status

```text
EF0-A4-A Governance State Migration Authorization
PENDING HUMAN DECISION

Implementation
NOT AUTHORIZED
```
