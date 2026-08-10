import Foundation

actor RuntimeCoordinationTestDelegate: PlanningExecutionDelegating {
    private let outcome: PlanningExecutionDelegateOutcome
    private let delayNanoseconds: UInt64
    private var calls = 0
    private var requests: [AuthorizedPlanningExecutionRequest] = []

    init(
        outcome: PlanningExecutionDelegateOutcome,
        delayNanoseconds: UInt64 = 0
    ) {
        self.outcome = outcome
        self.delayNanoseconds = delayNanoseconds
    }

    func execute(
        _ request: AuthorizedPlanningExecutionRequest
    ) async -> PlanningExecutionDelegateOutcome {
        calls += 1
        requests.append(request)
        if delayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: delayNanoseconds)
        }
        return outcome
    }

    func snapshot() -> (calls: Int, requests: [AuthorizedPlanningExecutionRequest]) {
        (calls, requests)
    }
}

@main
struct EF0A4BRuntimeCoordinationHarness {
    static func main() async throws {
        let rejectedEvidence = PlanningRuntimeAuthorizationEvidence.rejected(
            boundaryVersion: "1.0.0",
            requestId: "rejected-1",
            reason: "policy_rejected"
        )
        let rejectedDelegate = RuntimeCoordinationTestDelegate(outcome: .completed)
        let rejectedCoordinator = PlanningRuntimeCoordinator()
        let rejectedOutcome = await rejectedCoordinator.coordinate(
            rejectedEvidence,
            using: rejectedDelegate
        )

        let unavailableEvidence = PlanningRuntimeAuthorizationEvidence.unavailable(
            boundaryVersion: "1.0.0",
            requestId: "unavailable-1",
            reason: "temporarily_unavailable"
        )
        let unavailableDelegate = RuntimeCoordinationTestDelegate(outcome: .completed)
        let unavailableCoordinator = PlanningRuntimeCoordinator()
        let unavailableOutcome = await unavailableCoordinator.coordinate(
            unavailableEvidence,
            using: unavailableDelegate
        )

        let completedEvidence = PlanningRuntimeAuthorizationEvidence.authorized(
            boundaryVersion: "1.0.0",
            requestId: "completed-1",
            reason: "entry_authorized"
        )
        let completedDelegate = RuntimeCoordinationTestDelegate(outcome: .completed)
        let completedCoordinator = PlanningRuntimeCoordinator()
        let completedOutcome = await completedCoordinator.coordinate(
            completedEvidence,
            using: completedDelegate
        )
        let terminalDuplicateOutcome = await completedCoordinator.coordinate(
            completedEvidence,
            using: completedDelegate
        )

        let duplicateEvidence = PlanningRuntimeAuthorizationEvidence.authorized(
            boundaryVersion: "1.0.0",
            requestId: "duplicate-1",
            reason: "entry_authorized"
        )
        let duplicateDelegate = RuntimeCoordinationTestDelegate(
            outcome: .completed,
            delayNanoseconds: 30_000_000
        )
        let duplicateCoordinator = PlanningRuntimeCoordinator()
        let firstTask = Task {
            await duplicateCoordinator.coordinate(duplicateEvidence, using: duplicateDelegate)
        }
        try? await Task.sleep(nanoseconds: 5_000_000)
        let secondOutcome = await duplicateCoordinator.coordinate(
            duplicateEvidence,
            using: duplicateDelegate
        )
        let firstOutcome = await firstTask.value

        let failedEvidence = PlanningRuntimeAuthorizationEvidence.authorized(
            boundaryVersion: "1.0.0",
            requestId: "failed-1",
            reason: "entry_authorized"
        )
        let failedDelegate = RuntimeCoordinationTestDelegate(outcome: .failed)
        let failedCoordinator = PlanningRuntimeCoordinator()
        let failedOutcome = await failedCoordinator.coordinate(
            failedEvidence,
            using: failedDelegate
        )

        let cancelledEvidence = PlanningRuntimeAuthorizationEvidence.authorized(
            boundaryVersion: "1.0.0",
            requestId: "cancelled-1",
            reason: "entry_authorized"
        )
        let cancelledDelegate = RuntimeCoordinationTestDelegate(outcome: .cancelled)
        let cancelledCoordinator = PlanningRuntimeCoordinator()
        let cancelledOutcome = await cancelledCoordinator.coordinate(
            cancelledEvidence,
            using: cancelledDelegate
        )

        let rejectedSnapshot = await rejectedDelegate.snapshot()
        let unavailableSnapshot = await unavailableDelegate.snapshot()
        let completedSnapshot = await completedDelegate.snapshot()
        let duplicateSnapshot = await duplicateDelegate.snapshot()
        let failedSnapshot = await failedDelegate.snapshot()
        let cancelledSnapshot = await cancelledDelegate.snapshot()

        let payload: [String: Any] = [
            "rejected": [
                "outcome": describe(rejectedOutcome),
                "state": describe(await rejectedCoordinator.state(for: "rejected-1")),
                "delegateCalls": rejectedSnapshot.calls,
            ],
            "unavailable": [
                "outcome": describe(unavailableOutcome),
                "state": describe(await unavailableCoordinator.state(for: "unavailable-1")),
                "delegateCalls": unavailableSnapshot.calls,
            ],
            "completed": [
                "outcome": describe(completedOutcome),
                "state": describe(await completedCoordinator.state(for: "completed-1")),
                "delegateCalls": completedSnapshot.calls,
                "delegatedRequestId": completedSnapshot.requests.first?.requestId ?? "",
                "proofPreserved": completedSnapshot.requests.first?.authorizationEvidence == completedEvidence,
            ],
            "concurrentDuplicate": [
                "outcomes": [describe(firstOutcome), describe(secondOutcome)],
                "state": describe(await duplicateCoordinator.state(for: "duplicate-1")),
                "delegateCalls": duplicateSnapshot.calls,
            ],
            "terminalDuplicate": [
                "outcome": describe(terminalDuplicateOutcome),
                "state": describe(await completedCoordinator.state(for: "completed-1")),
                "delegateCalls": completedSnapshot.calls,
            ],
            "failed": [
                "outcome": describe(failedOutcome),
                "state": describe(await failedCoordinator.state(for: "failed-1")),
                "delegateCalls": failedSnapshot.calls,
            ],
            "cancelled": [
                "outcome": describe(cancelledOutcome),
                "state": describe(await cancelledCoordinator.state(for: "cancelled-1")),
                "delegateCalls": cancelledSnapshot.calls,
            ],
        ]

        let data = try JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
        print(String(decoding: data, as: UTF8.self))
    }

    private static func describe(
        _ outcome: PlanningRuntimeCoordinationOutcome
    ) -> String {
        switch outcome {
        case .completed(let requestId):
            return "completed:\(requestId)"
        case .failed(let requestId, let reason):
            return "failed:\(reason.rawValue):\(requestId)"
        case .cancelled(let requestId):
            return "cancelled:\(requestId)"
        case .closedWithoutDelegation(let requestId, let reason):
            return "closed:\(reason.rawValue):\(requestId)"
        }
    }

    private static func describe(
        _ state: PlanningRuntimeCoordinationState?
    ) -> String {
        state?.rawValue ?? "none"
    }
}
