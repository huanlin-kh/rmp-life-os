import Foundation

actor PlanningApplicationSession {
    private let intentHandler: any PlanningIntentHandling
    private var inFlightRequestIds: Set<String> = []

    init(intentHandler: any PlanningIntentHandling = PlanningEntryHandler()) {
        self.intentHandler = intentHandler
    }

    func submit(_ intent: PlanningIntent) async -> PlanningEntryAuthorizationResult {
        guard !inFlightRequestIds.contains(intent.requestId) else {
            return .rejected(requestId: intent.requestId, reason: .duplicateRequest)
        }

        inFlightRequestIds.insert(intent.requestId)
        defer { inFlightRequestIds.remove(intent.requestId) }
        return await intentHandler.handle(intent)
    }
}
