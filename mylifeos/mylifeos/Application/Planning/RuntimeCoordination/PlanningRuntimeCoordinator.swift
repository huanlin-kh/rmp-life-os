import Foundation

actor PlanningRuntimeCoordinator {
    private var states: [String: PlanningRuntimeCoordinationState] = [:]
    private let governanceAudit: (any GovernanceAuditRecording)?

    init(governanceAudit: (any GovernanceAuditRecording)? = nil) {
        self.governanceAudit = governanceAudit
    }

    func coordinate(
        _ evidence: PlanningRuntimeAuthorizationEvidence,
        using delegate: any PlanningExecutionDelegating
    ) async -> PlanningRuntimeCoordinationOutcome {
        let requestId = evidence.requestId
        guard states[requestId] == nil else {
            return .closedWithoutDelegation(
                requestId: requestId,
                reason: .duplicateRequest
            )
        }

        switch evidence {
        case .rejected:
            states[requestId] = .closed
            guard await record(.commandRejected, requestId: requestId, status: .rejected, reason: "rejected") else {
                return .failed(requestId: requestId, reason: .executionFailed)
            }
            return .closedWithoutDelegation(requestId: requestId, reason: .rejected)
        case .unavailable:
            states[requestId] = .closed
            guard await record(.commandRejected, requestId: requestId, status: .rejected, reason: "unavailable") else {
                return .failed(requestId: requestId, reason: .executionFailed)
            }
            return .closedWithoutDelegation(requestId: requestId, reason: .unavailable)
        case .authorized:
            states[requestId] = .delegating
            guard await record(.commandAccepted, requestId: requestId, status: .accepted, reason: "authorized") else {
                states[requestId] = .failed
                return .failed(requestId: requestId, reason: .executionFailed)
            }
            let request = AuthorizedPlanningExecutionRequest(
                requestId: requestId,
                authorizationEvidence: evidence
            )

            switch await delegate.execute(request) {
            case .completed:
                states[requestId] = .completed
                return .completed(requestId: requestId)
            case .failed:
                states[requestId] = .failed
                return .failed(requestId: requestId, reason: .executionFailed)
            case .cancelled:
                states[requestId] = .cancelled
                return .cancelled(requestId: requestId)
            }
        }
    }

    func state(for requestId: String) -> PlanningRuntimeCoordinationState? {
        states[requestId]
    }

    private func record(
        _ type: GovernanceAuditEventType,
        requestId: String,
        status: GovernanceAuditResultStatus,
        reason: String
    ) async -> Bool {
        guard let governanceAudit else { return true }
        let now = ISO8601DateFormatter().string(from: Date())
        do {
            _ = try await governanceAudit.record(GovernanceAuditDraft(
                eventId: UUID().uuidString, eventType: type, occurredAt: now,
                actorType: .system, actorReference: "planning-runtime",
                sessionId: "planning-runtime", requestId: requestId,
                correlationId: requestId, causationId: nil,
                inputVersion: nil, outputVersion: nil, resultStatus: status,
                reasonCode: reason, source: "planning_runtime_coordinator", metadata: [:]
            ))
            return true
        } catch { return false }
    }
}
