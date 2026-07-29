# CSA-V1-EX1 — Conceptual Architecture Documentation During CBP4

Status: APPROVED

Date: 2026-07-29

Parent Delivery Milestone: `Growth Path AI (CBP4)`

Implementation Authority: NONE

Architecture Exception: PASS

## 1. Decision

`Growth Path AI (CBP4)` remains the only delivery milestone authorized by the Milestone Dashboard. This exception does not change the delivery order and does not authorize this branch to implement CBP4.

The exception authorizes only the Conceptual System Architecture v1.0 candidate document, its dedicated acceptance test, independent Architecture Review, Freeze Record, and the global governance registrations required for that documentation sequence.

## 2. Exact Scope

Only the following paths are authorized:

- `docs/Exceptions/CSA-V1-EX1-CBP4-Progression.md`
- `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md`
- `docs/ConceptualSystemArchitectureV1Review.md`
- `docs/ConceptualSystemArchitectureV1FreezeRecord.md`
- `tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts`
- `docs/FreezePolicy.md`
- `docs/RMP-Roadmap.md`
- `docs/CHANGELOG.md`

No path outside this exact list is authorized by `CSA-V1-EX1`.

## 3. Forbidden Scope

This exception does not authorize:

- implementation of CBP4 on this branch;
- Database or API design or implementation;
- Runtime, Kernel, Engine, AI, UI, Prompt, Provider, persistence, deployment, or product implementation;
- M7 opening or implementation;
- modification of any M1–M6 Frozen module;
- modification of the frozen Technical Architecture or any existing Runtime or Kernel authority;
- modification or addition of the byte-zero `RMP-Freeze-Exception-V1` record in `docs/RMP-Roadmap.md`.

## 4. Preserved Invariants

- CSE remains the single semantic commit authority.
- `PlanningCoordinator` remains the unique Planning orchestration entry.
- SwiftUI remains the only formal product delivery surface; Next.js remains test, preview, and Mock support only.
- Projection remains a rebuildable non-fact read model and never becomes an Entity or fact authority.
- Engine remains stateless and cannot save results or emit committed Events.
- Dashboard and MDS continue to govern delivery sequence; CBP4 remains the only Allowed Next Step.

## 5. Verification

The dedicated governance regression is mandatory:

```bash
npx vitest run tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts
```

The test must keep `Growth Path AI (CBP4)` as the Dashboard's only authorized delivery progression and reject Conceptual System Architecture, Database Design, and M7 as Allowed Next Steps.
