import Foundation

@MainActor
enum PlanningApplicationComposition {
    static func makeDefaultContext() -> PlanningCompositionContext {
        let coordinator = PlanningCoordinator.makeDefaultMockFlow()
        let assembly = PlanningApplicationAssembly(
            dependencies: PlanningCompositionDependencies(
                makeEntrySession: { PlanningApplicationSession() },
                makeExistingFlow: { PlanningExistingFlowBridge(coordinator: coordinator) }
            )
        )
        return assembly.makeContext()
    }
}
