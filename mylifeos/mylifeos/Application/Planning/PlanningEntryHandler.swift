import Foundation

protocol PlanningIntentHandling: Sendable {
    func handle(_ intent: PlanningIntent) async -> PlanningEntryAuthorizationResult
}

struct PlanningEntryHandler: PlanningIntentHandling {
    func handle(_ intent: PlanningIntent) async -> PlanningEntryAuthorizationResult {
        switch intent.kind {
        case .startPlanning:
            return .authorized(requestId: intent.requestId)
        case .submitGoal, .resumePlanning:
            return .unavailable(requestId: intent.requestId, intentKind: intent.kind)
        }
    }
}
