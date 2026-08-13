# MVP-T10 Scope, Non-goals and Reuse Matrix Plan

Status: **EXECUTED / HUMAN ACCEPTED**

## Scope plan

Record the MVP's target user, core problem, minimum end-to-end user value,
included product surfaces, success criteria, data boundary, Human decision
points and release ceiling. Every included capability must map to a later
authorized MVP task and an existing authority owner.

## Non-goals plan

Explicitly exclude Phase 0.5 and successor Phase work, M7, Personal Model,
Memory, Evolution Loop, cloud synchronization, autonomous AI decisions,
identity mutation, second product entry, second persistence authority and broad
UI redesign unless separately authorized.

## Phase 0 reuse matrix plan

Inventory at minimum:

| Reusable foundation | Frozen source | Later-use rule |
| --- | --- | --- |
| Application AI boundary | Gate 1 | Reuse the unique capability/composition entry |
| Persistence boundary | Gate 2 | Reuse Repository/SwiftData authority and recovery |
| Legacy containment | Gate 3 | Reuse compatibility boundary; do not restore writers |
| Governance Audit | Gate 4 | Reuse append-only/redacted event path |
| Workspace protection | MVP-T02 | Preserve asset ownership and recovery classification |
| Engineering regression | MVP-T08 | Preserve accepted Profile/Build/Candidate evidence |
| Phase 0 Freeze | MVP-T09 | Any change requires an explicit Frozen Exception |

The final Reuse Matrix must bind exact evidence paths, Candidate or Freeze
identity, authority owner, allowed consumers, prohibited duplication,
validation and rollback.

## Classification rule

Every admitted capability is classified as exactly one of `SATISFIED`, `REUSE`,
`UPGRADE`, `NEW BUILD`, or `BLOCKED`. `SATISFIED` means its MVP completion
condition is already met by accepted evidence. `REUSE` means later work must use
the existing Frozen authority unchanged. `UPGRADE` and `NEW BUILD` require a
future formal Task Card and Dashboard authorization. `BLOCKED` means the
authority needed to define or construct it is absent.

## Validation and rollback

Validate Registry references, Dashboard parity, TypeScript, focused governance,
scope consistency and zero product/Frozen byte changes. Rollback is a separately
authorized revert of only MVP-T10 governance results.
