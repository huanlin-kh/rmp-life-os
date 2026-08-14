import Foundation

@MainActor
final class ApplicationIntentSession {
    private let handler: ApplicationIntentHandler
    private var completed: [String: Any] = [:]
    private var executing: Set<String> = []
    private var cancelledCorrelations: Set<String> = []

    init(handler: ApplicationIntentHandler) {
        self.handler = handler
    }

    func dispatch<Output: Sendable>(
        _ intent: ApplicationIntent,
        operation: @MainActor () async throws -> Output
    ) async -> ApplicationIntentExecutionResult<Output> {
        if intent.operation == .cancel {
            cancelledCorrelations.insert(intent.correlationId)
            return await handler.handle(intent, operation: operation)
        }
        if let prior = completed[intent.requestId] as? Output {
            return .success(prior)
        }
        guard executing.insert(intent.requestId).inserted else {
            return .failure(.duplicateRequest)
        }
        defer { executing.remove(intent.requestId) }
        let result = await handler.handle(intent, operation: operation)
        guard !cancelledCorrelations.contains(intent.correlationId) else {
            return .failure(.cancelled)
        }
        if case let .success(output) = result {
            completed[intent.requestId] = output
        }
        return result
    }
}
