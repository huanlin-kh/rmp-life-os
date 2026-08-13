# MVP-T06 Task Package

Task: **MVP-T06 — Gate 3 Legacy Classification and Isolation**
Stage: **A — Read-Only Scope Definition**
Admission parent: `ad9546c1910be99ed53d32e16c07d5445ba7b716`
Parent tree: `046a7c4ae39bb76750c5dd6c5efcce8c7984f145`

## Authority and objective

Dashboard admits only `MVP-T06 Gate 3 Legacy Classification and Isolation only`.
Gate 1 and Gate 2 remain COMPLETE/FROZEN, Gate 4 is inactive, and M7 remains
LOCKED. Stage A inventories every legacy authority surface visible from the
fixed parent, assigns one primary classification and freezes the only proposed
Stage B file set. It does not change Runtime, tests, Registry or Dashboard.

## Stage A exact paths

Stage A may add exactly these nine files:

1. `docs/EngineeringFoundation/MVP-T06-Task-Package.md`
2. `docs/EngineeringFoundation/MVP-T06-Legacy-Entry-Inventory.md`
3. `docs/EngineeringFoundation/MVP-T06-Legacy-Ownership-Matrix.md`
4. `docs/EngineeringFoundation/MVP-T06-Exact-Manifest.md`
5. `docs/EngineeringFoundation/MVP-T06-Frozen-Impact-Report.md`
6. `docs/EngineeringFoundation/MVP-T06-Isolation-and-Cutover-Plan.md`
7. `docs/EngineeringFoundation/MVP-T06-Migration-and-Recovery-Plan.md`
8. `docs/EngineeringFoundation/MVP-T06-Validation-Plan.md`
9. `docs/EngineeringFoundation/MVP-T06-Construction-Authorization-Request.md`

## Stage B completion contract

Stage B must first prove the admitted forbidden paths with RED tests, then apply
the smallest isolation. Active product UI may emit intent but may not own AI,
Repository, SwiftData, or business UserDefaults writes. Legacy migration bytes
remain readable and immutable. Existing test/preview assets stay outside the
production authority chain. Every path outside the Exact Manifest fails closed.

## Stop conditions

Stop on a 13th Runtime path, a 9th Test path, a 15th Governance/Evidence path,
an unapproved Gate 1 exception, any Gate 2 product-byte modification, an unknown
production writer, data deletion, or failed final validation. MVP-T07, Gate 4,
Phase Final Freeze, M7 unlock, push and PR are excluded.
