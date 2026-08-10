import Foundation

actor PlanningRuntimeCoordinator {
    private var states: [String: PlanningRuntimeCoordinationState] = [:]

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
            return .closedWithoutDelegation(requestId: requestId, reason: .rejected)
        case .unavailable:
            states[requestId] = .closed
            return .closedWithoutDelegation(requestId: requestId, reason: .unavailable)
        case .authorized:
            states[requestId] = .delegating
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
}
