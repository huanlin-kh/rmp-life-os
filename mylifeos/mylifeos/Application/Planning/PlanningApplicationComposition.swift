import Foundation

@MainActor
struct PlanningBoundaryRuntime {
    let entrySession: PlanningApplicationSession
    let existingFlow: PlanningExistingFlowBridge
}

@MainActor
enum PlanningApplicationComposition {
    static func makeDefaultRuntime() -> PlanningBoundaryRuntime {
        let coordinator = PlanningCoordinator.makeDefaultMockFlow()
        return PlanningBoundaryRuntime(
            entrySession: PlanningApplicationSession(),
            existingFlow: PlanningExistingFlowBridge(coordinator: coordinator)
        )
    }
}
