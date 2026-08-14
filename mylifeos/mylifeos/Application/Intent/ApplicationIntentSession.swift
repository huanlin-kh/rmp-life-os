import Foundation

@MainActor
final class ApplicationIntentSession {
    private let handler: ApplicationIntentHandler
    let viewState: ApplicationIntentViewState
    private var completed: [String: Any] = [:]
    private var executing: Set<String> = []
    private var cancelledCorrelations: Set<String> = []

    init(handler: ApplicationIntentHandler) {
        self.handler = handler
        self.viewState = ApplicationIntentViewState()
    }

    init(handler: ApplicationIntentHandler, viewState: ApplicationIntentViewState) {
        self.handler = handler
        self.viewState = viewState
    }

    func dispatch<Output: Sendable>(
        _ intent: ApplicationIntent,
        operation: @MainActor () async throws -> Output
    ) async -> ApplicationIntentExecutionResult<Output> {
        if intent.operation == .cancel {
            cancelledCorrelations.insert(intent.correlationId)
            let result = await handler.handle(intent, operation: operation)
            viewState.cancel(requestID: intent.requestId, correlationID: intent.correlationId)
            return result
        }
        if let prior = completed[intent.requestId] as? Output {
            return .success(prior)
        }
        guard executing.insert(intent.requestId).inserted else {
            viewState.fail(.duplicateRequest)
            return .failure(.duplicateRequest)
        }
        defer { executing.remove(intent.requestId) }
        if intent.operation == .retry {
            viewState.beginRetry(requestID: intent.requestId, correlationID: intent.correlationId)
        } else {
            viewState.begin(requestID: intent.requestId, correlationID: intent.correlationId)
        }
        let result = await handler.handle(intent, operation: operation)
        guard !cancelledCorrelations.contains(intent.correlationId) else {
            viewState.cancel(requestID: intent.requestId, correlationID: intent.correlationId)
            return .failure(.cancelled)
        }
        if case let .success(output) = result {
            completed[intent.requestId] = output
            viewState.succeed(outputReference: intent.requestId)
        } else if case let .failure(failure) = result {
            viewState.fail(failure)
        }
        return result
    }
}
