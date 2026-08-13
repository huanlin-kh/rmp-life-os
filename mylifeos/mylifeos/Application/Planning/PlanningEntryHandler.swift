import Foundation

protocol PlanningIntentHandling: Sendable {
    func handle(_ intent: PlanningIntent) async -> PlanningEntryAuthorizationResult
}

struct PlanningEntryHandler: PlanningIntentHandling {
    private let governanceAudit: any GovernanceAuditRecording

    init(governanceAudit: any GovernanceAuditRecording = GovernanceAuditComposition.live) {
        self.governanceAudit = governanceAudit
    }

    func handle(_ intent: PlanningIntent) async -> PlanningEntryAuthorizationResult {
        guard await record(intent, type: .intentReceived, status: .received, reason: "intent_received") else {
            return .rejected(requestId: intent.requestId, reason: .invalidContract)
        }
        let result: PlanningEntryAuthorizationResult
        switch intent.kind {
        case .startPlanning:
            result = .authorized(requestId: intent.requestId)
        case .submitGoal, .resumePlanning:
            result = .unavailable(requestId: intent.requestId, intentKind: intent.kind)
        }
        let accepted: Bool
        switch result {
        case .authorized: accepted = true
        case .rejected, .unavailable: accepted = false
        }
        guard await record(
            intent,
            type: accepted ? .commandAccepted : .commandRejected,
            status: accepted ? .accepted : .rejected,
            reason: accepted ? "command_accepted" : "command_rejected"
        ) else { return .rejected(requestId: intent.requestId, reason: .invalidContract) }
        return result
    }

    private func record(
        _ intent: PlanningIntent,
        type: GovernanceAuditEventType,
        status: GovernanceAuditResultStatus,
        reason: String
    ) async -> Bool {
        let now = ISO8601DateFormatter().string(from: Date())
        do {
            _ = try await governanceAudit.record(GovernanceAuditDraft(
                eventId: UUID().uuidString, eventType: type, occurredAt: now,
                actorType: .user, actorReference: "planning-user",
                sessionId: "planning-entry", requestId: intent.requestId,
                correlationId: intent.requestId, causationId: nil,
                inputVersion: nil, outputVersion: nil, resultStatus: status,
                reasonCode: reason, source: "planning_entry_handler",
                metadata: ["operation": intent.kind.rawValue]
            ))
            return true
        } catch { return false }
    }
}
