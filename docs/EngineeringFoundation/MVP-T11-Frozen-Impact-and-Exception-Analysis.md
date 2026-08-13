# MVP-T11 Frozen Impact and Exception Analysis

## Required narrow Exceptions

| Path | Frozen authority | Permitted semantic delta |
| --- | --- | --- |
| `mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift` | EF0-A3 and EF0-A4-A adjacency | Route default dependency factories through the frozen Assembly and expose injected context creation; no execution or new Coordinator semantics |
| `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift` | EF0-A3 active entry | Remove View-owned Runtime construction and consume the injected context; preserve authorization-before-execution and presentation flow |
| `mylifeos/mylifeos/mylifeosApp.swift` | Gate 1 Exact 32 product root | Own/inject one App Composition Root and lifecycle signal while preserving the unique AI capability and SwiftUI product surface |

## Frozen assets that must not change

- EF0-A4-A `PlanningApplicationAssembly`, `PlanningCompositionDependencies` and
  `PlanningCompositionContext` remain byte-identical.
- `PlanningApplicationSession`, `PlanningExistingFlowBridge`,
  `PlanningCoordinator`, Repository/SwiftData, Governance Audit Contract/Store,
  TypeScript Planning contracts and all Gate Candidate identities remain fixed.
- EF0-A4-B Runtime Coordination remains non-activated; T11 does not create a
  production delegate or transfer Coordinator authority.

## Architecture preservation

Activation reuses the frozen dependency seam instead of changing its contract.
The App root is a lifecycle owner, not a second business executor, Repository,
AI entry or state-machine authority. SwiftUI receives an optional/injected
context and fails closed when unavailable; it cannot construct a fallback.

## Decision

Frozen impact is **CONDITIONALLY ADMISSIBLE** only with explicit Human approval
of the three exact Runtime Exceptions and five exact regression reconciliation
paths. Without that approval, MVP-T11 construction is BLOCKED.
