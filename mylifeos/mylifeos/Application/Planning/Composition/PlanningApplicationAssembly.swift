import Foundation

@MainActor
struct PlanningApplicationAssembly {
    private let dependencies: PlanningCompositionDependencies

    init(dependencies: PlanningCompositionDependencies) {
        self.dependencies = dependencies
    }

    func makeContext() -> PlanningCompositionContext {
        PlanningCompositionContext(
            entrySession: dependencies.makeEntrySession(),
            existingFlow: dependencies.makeExistingFlow()
        )
    }
}
