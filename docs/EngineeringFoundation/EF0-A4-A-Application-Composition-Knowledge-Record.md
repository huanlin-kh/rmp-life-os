# EF0-A4-A Application Composition Knowledge Record

Status: ARCHITECTURE + ENGINEERING CANDIDATE — NOT FROZEN  
Authorized direction: Composition Hardening only

## Architectural Answer

Application dependencies are created at `PlanningApplicationAssembly.makeContext()` from factories held by `PlanningCompositionDependencies`. The returned `PlanningCompositionContext` makes the graph explicit without activating it.

## Lifetime and Identity

- The lifetime is **per composition context**.
- Each factory is invoked exactly once for each `makeContext()` call.
- The context preserves the exact dependency identities returned by the factories.
- Missing dependencies are excluded by non-optional Swift types.

## Execution Ownership

**Existing Authorized Flow remains the execution owner.** Before EF0-A4-A, `PlanningMockFlowContainer` authorized entry through `PlanningApplicationSession` and then invoked `PlanningExistingFlowBridge`; after EF0-A4-A, that same frozen route remains active and unchanged.

The new assembly is adjacent and not wired into SwiftUI. It creates no command, calls no session method, and invokes no Existing Flow method. Therefore it cannot acquire execution authority.

## Unique Authority Protection

- Composition does not create PlanningCoordinator.
- Composition does not create a second planning orchestrator.
- Composition does not call Store, Repository, persistence, AI Service, or AI Gateway.
- Composition does not modify the existing coordinator or its authority.
- Composition does not modify EF0-A2, EF0-A3, UI, Kernel, M7, or any future-phase asset.

## Construction Level

- Theory: not applicable; the composition rule was already authorized.
- Architecture: complete candidate.
- Integration: intentionally not performed; active UI flow is unchanged.
- Runtime: limited to deterministic dependency construction in an isolated harness; no business runtime is added.
