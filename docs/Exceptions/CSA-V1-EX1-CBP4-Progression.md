# CSA-V1-EX1 — Conceptual Architecture Documentation During CBP4

Status: APPROVED

Date: 2026-07-29

Parent Delivery Milestone: `Growth Path AI (CBP4)`

Implementation Authority: NONE

Architecture Exception: PASS

## Decision

CBP4 remains the only Dashboard-authorized delivery milestone. `Growth Path AI (CBP4)` remains the exact Allowed Next Step, and this exception neither changes delivery order nor authorizes this branch to implement CBP4.

The exception authorizes only the Conceptual System Architecture v1.0 candidate document, its dedicated acceptance test, independent Architecture Review, Freeze Record, and the global governance registrations required for that documentation sequence.

The rule is: Status: APPROVED authorizes only the candidate and review stages. After explicit user freeze confirmation and completion of the freeze registrations, this status must become `APPROVED AND CLOSED`; Implementation Authority remains `NONE`.

## Scope

Only the following paths and named responsibilities are authorized:

- `docs/Exceptions/CSA-V1-EX1-CBP4-Progression.md` — this architecture-documentation authorization record only.
- `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` — candidate conceptual architecture only.
- `docs/ConceptualSystemArchitectureV1Review.md` — independent architecture review only.
- `docs/ConceptualSystemArchitectureV1FreezeRecord.md` — freeze evidence only after explicit user confirmation.
- `tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts` — only CSA governance and architecture invariants.
- `docs/FreezePolicy.md` — only the `CSA-V1-EX1 Conceptual Architecture Documentation` section and, after explicit user freeze confirmation, the `Conceptual System Architecture v1.0 Frozen` section.
- `docs/RMP-Roadmap.md` — only the `Conceptual System Architecture v1.0` section; the byte-zero marker must never change.
- `docs/CHANGELOG.md` — only a `Conceptual System Architecture v1.0 - Canonical Freeze` entry after explicit user freeze confirmation.

No path, section, entry, or responsibility outside this exact list is authorized by `CSA-V1-EX1`. Whole-file authorization is not granted for any shared governance document.

## Forbidden Scope

This exception does not authorize:

- implementation of CBP4 on this branch;
- Database Design, API Design, and M7 remain unauthorized;
- Runtime, Kernel, Engine, AI, UI, Prompt, Provider, persistence, deployment, or product implementation;
- modification of any M1–M6 Frozen module;
- modification of the frozen Technical Architecture or any existing Runtime or Kernel authority;
- modification or addition of the byte-zero `RMP-Freeze-Exception-V1` record in `docs/RMP-Roadmap.md`.

## Preserved Invariants

- CSE remains the single semantic commit authority.
- `PlanningCoordinator` remains the unique Planning orchestration entry.
- SwiftUI remains the only formal product delivery surface; Next.js remains test, preview, and Mock support only.
- Projection remains a rebuildable non-fact read model and never becomes an Entity or fact authority.
- Engine remains stateless and cannot save results or emit committed Events.
- Dashboard and MDS continue to govern delivery sequence; CBP4 remains the only Allowed Next Step.

## Verification

Both governance checks are mandatory:

```bash
npx vitest run tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts
npm run gate
```

The checks must keep `Growth Path AI (CBP4)` as the Dashboard's only authorized delivery progression and reject Conceptual System Architecture, Database Design, API Design, and M7 as Allowed Next Steps.
