import Foundation

actor PlanningApplicationSession {
    private let intentHandler: any PlanningIntentHandling
    private let governanceAudit: any GovernanceAuditRecording
    private var inFlightRequestIds: Set<String> = []

    init(
        intentHandler: (any PlanningIntentHandling)? = nil,
        governanceAudit: any GovernanceAuditRecording = GovernanceAuditComposition.live
    ) {
        self.governanceAudit = governanceAudit
        self.intentHandler = intentHandler ?? PlanningEntryHandler(governanceAudit: governanceAudit)
    }

    func submit(_ intent: PlanningIntent) async -> PlanningEntryAuthorizationResult {
        guard !inFlightRequestIds.contains(intent.requestId) else {
            return .rejected(requestId: intent.requestId, reason: .duplicateRequest)
        }

        inFlightRequestIds.insert(intent.requestId)
        defer { inFlightRequestIds.remove(intent.requestId) }
        return await intentHandler.handle(intent)
    }

    func authorizeStartPlanning(requestId: String) async -> PlanningEntryAuthorizationResult {
        do {
            let data = try JSONSerialization.data(withJSONObject: [
                "version": "1.0.0",
                "requestId": requestId,
                "kind": "startPlanning",
            ])
            return await submit(try JSONDecoder().decode(PlanningIntent.self, from: data))
        } catch {
            return .rejected(requestId: requestId, reason: .invalidContract)
        }
    }
}
