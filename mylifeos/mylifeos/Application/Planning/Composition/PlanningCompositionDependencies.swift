import Foundation

@MainActor
struct PlanningCompositionDependencies {
    let makeEntrySession: () -> PlanningApplicationSession
    let makeExistingFlow: () -> PlanningExistingFlowBridge

    init(
        makeEntrySession: @escaping () -> PlanningApplicationSession,
        makeExistingFlow: @escaping () -> PlanningExistingFlowBridge
    ) {
        self.makeEntrySession = makeEntrySession
        self.makeExistingFlow = makeExistingFlow
    }
}
