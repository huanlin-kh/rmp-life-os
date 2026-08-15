import Foundation

private actor AuditProbe {
    private(set) var stages: [ApplicationIntentAuditStage] = []
    func append(_ stage: ApplicationIntentAuditStage) { stages.append(stage) }
}

@main
struct MVPProductionFlowHarness {
    @MainActor
    static func main() async throws {
        let probe = AuditProbe()
        let handler = ApplicationIntentHandler { _, stage in await probe.append(stage) }
        let session = ApplicationIntentSession(handler: handler)

        for target in [ApplicationIntentTarget.base, .honor, .companion] {
            let intent = ApplicationIntent(
                schemaVersion: "1.0.0", requestId: "submit-\(target.rawValue)",
                operation: .submit, target: target, actorReference: "current-human",
                correlationId: "flow-\(target.rawValue)", subjectId: nil,
                expectedVersion: nil, humanConfirmed: false,
                payload: ["action": "submit", "source": "mvp-t14-production-flow"]
            )
            let result: ApplicationIntentExecutionResult<String> = await session.dispatch(intent) { "ok" }
            guard case .success("ok") = result else { fatalError("flow dispatch failed") }
        }

        let retry = ApplicationIntent(
            schemaVersion: "1.0.0", requestId: "retry-base", operation: .retry,
            target: .base, actorReference: "current-human", correlationId: "recovery-base",
            subjectId: nil, expectedVersion: nil, humanConfirmed: false,
            payload: ["action": "retry"]
        )
        let retried: ApplicationIntentExecutionResult<String> = await session.dispatch(retry) { "recovered" }
        guard case .success("recovered") = retried else { fatalError("retry failed") }

        let cancel = ApplicationIntent(
            schemaVersion: "1.0.0", requestId: "cancel-base", operation: .cancel,
            target: .base, actorReference: "current-human", correlationId: "recovery-base",
            subjectId: nil, expectedVersion: nil, humanConfirmed: false,
            payload: ["action": "cancel"]
        )
        let cancelled: ApplicationIntentExecutionResult<String> = await session.dispatch(cancel) { "late" }
        guard case .failure(.cancelled) = cancelled else { fatalError("cancel failed") }

        let resume = ApplicationIntent(
            schemaVersion: "1.0.0", requestId: "resume-companion", operation: .resume,
            target: .companion, actorReference: "current-human", correlationId: "resume-companion",
            subjectId: nil, expectedVersion: nil, humanConfirmed: false,
            payload: ["action": "resume"]
        )
        let resumed: ApplicationIntentExecutionResult<String> = await session.dispatch(resume) { "resumed" }
        guard case .success("resumed") = resumed else { fatalError("resume failed") }

        print("MVP-T14_PRODUCTION_FLOW_PASS")
    }
}
