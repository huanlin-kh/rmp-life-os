import Foundation

private actor AuditProbe {
    private(set) var stages: [ApplicationIntentAuditStage] = []
    func append(_ stage: ApplicationIntentAuditStage) { stages.append(stage) }
}

@main
struct MVPIntentHarness {
    @MainActor
    static func main() async throws {
        let probe = AuditProbe()
        let handler = ApplicationIntentHandler { _, stage in await probe.append(stage) }
        let session = ApplicationIntentSession(handler: handler)
        let submit = ApplicationIntent(
            schemaVersion: "1.0.0", requestId: "request-submit", operation: .submit,
            target: .planning, actorReference: "human-1", correlationId: "correlation-1",
            subjectId: "goal-1", expectedVersion: 1, humanConfirmed: false,
            payload: ["action": "submit"]
        )
        var executions = 0
        let first: ApplicationIntentExecutionResult<String> = await session.dispatch(submit) {
            executions += 1
            return "ok"
        }
        let second: ApplicationIntentExecutionResult<String> = await session.dispatch(submit) {
            executions += 1
            return "duplicate"
        }
        guard case .success("ok") = first, case .success("ok") = second, executions == 1 else {
            fatalError("idempotency failed")
        }

        let cancel = ApplicationIntent(
            schemaVersion: "1.0.0", requestId: "request-cancel", operation: .cancel,
            target: .planning, actorReference: "human-1", correlationId: "correlation-1",
            subjectId: "goal-1", expectedVersion: 1, humanConfirmed: false,
            payload: ["action": "cancel"]
        )
        let cancelled: ApplicationIntentExecutionResult<String> = await session.dispatch(cancel) { "never" }
        guard case .failure(.cancelled) = cancelled else { fatalError("cancel failed") }

        let invalid = ApplicationIntent(
            schemaVersion: "2.0.0", requestId: "bad", operation: .delete,
            target: .problemArchive, actorReference: "human-1", correlationId: "bad-correlation",
            subjectId: nil, expectedVersion: nil, humanConfirmed: false, payload: [:]
        )
        let rejected: ApplicationIntentExecutionResult<String> = await session.dispatch(invalid) { "never" }
        guard case .failure(.invalidIntent) = rejected else { fatalError("validation failed") }
        print("MVP-T12_SWIFT_INTENT_PASS")
    }
}
