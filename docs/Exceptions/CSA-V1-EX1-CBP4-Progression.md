# CSA-V1-EX1 — Conceptual Architecture Documentation During CBP4

Status: APPROVED AND CLOSED

Date: 2026-07-29

Parent Delivery Milestone: `Growth Path AI (CBP4)`

Implementation Authority: NONE

Architecture Exception: PASS

## Decision

CBP4 remains the only Dashboard-authorized delivery milestone. `Growth Path AI (CBP4)` remains the exact Allowed Next Step, and this exception neither changes delivery order nor authorizes this branch to implement CBP4.

Before explicit user freeze confirmation, `Status: APPROVED` authorizes only the candidate conceptual architecture and independent Architecture Review; it does not authorize any freeze-registration change.

After explicit user freeze confirmation, authorization is limited to the precisely enumerated freeze-registration changes: candidate metadata, review confirmation, Freeze Record, exception closure, the named FreezePolicy, Roadmap, and CHANGELOG sections or entries, and the dedicated acceptance test.

All freeze-registration changes and the Exception transition from `APPROVED` to `APPROVED AND CLOSED` must be completed in the same atomic commit; no intermediate open state is permitted, and Implementation Authority remains `NONE`.

The user explicitly confirmed the canonical freeze on 2026-07-29. This record is now closed and does not remain an open implementation exception; it grants no authority for implementation or any further architecture change.

## Scope

Only the following paths and named responsibilities are authorized:

- `docs/Exceptions/CSA-V1-EX1-CBP4-Progression.md` — this authorization record while `APPROVED`, then only its atomic transition to `APPROVED AND CLOSED` after explicit user freeze confirmation.
- `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` — candidate conceptual architecture only. Before confirmation this covers candidate content; afterward it permits only freeze metadata in the atomic freeze-registration commit.
- `docs/ConceptualSystemArchitectureV1Review.md` — independent architecture review only. Before confirmation this covers the review; afterward it permits only the user-confirmation result in the atomic freeze-registration commit.
- `docs/ConceptualSystemArchitectureV1FreezeRecord.md` — freeze evidence only after explicit user confirmation. It must be created in the atomic freeze-registration commit.
- `tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts` — only CSA governance and architecture invariants. Its freeze-stage changes must remain in the atomic freeze-registration commit.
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
