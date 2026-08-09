import Foundation

@MainActor
struct PlanningCompositionContext {
    let entrySession: PlanningApplicationSession
    let existingFlow: PlanningExistingFlowBridge
}
