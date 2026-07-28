import Foundation

nonisolated enum PlanningMockAdapterBehavior: Equatable, Sendable {
    case normal
    case empty
    case malformed
    case timeout
    case stale
}

actor PlanningMockAdapter: PlanningMockGenerating {
    private let scenario: PlanningMockScenario
    private let behaviors: [PlanningMockAdapterBehavior]
    private var exchangeIndex = 0
    private var behaviorIndex = 0
    private var requestIds: [String] = []

    init(scenario: PlanningMockScenario, behaviors: [PlanningMockAdapterBehavior] = []) {
        self.scenario = scenario
        self.behaviors = behaviors
    }

    func generate(_ request: PlanningMockRequest) async throws -> PlanningMockCandidateEnvelope {
        requestIds.append(request.metadata.requestId)
        let behavior = behaviorIndex < behaviors.count ? behaviors[behaviorIndex] : .normal
        behaviorIndex += 1
        switch behavior {
        case .empty: throw PlanningMockRuntimeError.emptyCandidate
        case .malformed: throw PlanningMockRuntimeError.malformedCandidate
        case .timeout: throw PlanningMockRuntimeError.timedOut
        case .normal, .stale: break
        }

        guard exchangeIndex < scenario.exchanges.count else {
            throw PlanningMockRuntimeError.emptyCandidate
        }
        let exchange = scenario.exchanges[exchangeIndex]
        guard exchange.request.responsibility == request.metadata.responsibility,
              request.metadata.targetId == nil || exchange.request.targetId == request.metadata.targetId else {
            throw PlanningMockRuntimeError.malformedCandidate
        }
        exchangeIndex += 1
        let response = exchange.response
        return PlanningMockCandidateEnvelope(
            requestId: behavior == .stale ? "stale-\(request.metadata.requestId)" : request.metadata.requestId,
            requestFingerprint: behavior == .stale
                ? "stale-\(request.metadata.requestFingerprint)"
                : request.metadata.requestFingerprint,
            responsibility: response.responsibility,
            candidate: response.candidate,
            generationAudit: response.responsibility == .goalAnalysis
                ? PlanningMockGenerationAudit(
                    knowledgeVersion: "mock-knowledge.v1",
                    promptVersion: "planning-mock.goal-analysis.v1",
                    outputSchemaVersion: "1.0.0",
                    modelIdentifier: "planning-mock-fixture",
                    providerRequestId: "mock-provider-request",
                    startedAt: "2026-07-28T00:00:00Z",
                    completedAt: "2026-07-28T00:00:00Z",
                    latencyMilliseconds: 0,
                    rawResponse: "mock validated goal-analysis fixture",
                    validationSucceeded: true,
                    validationErrors: []
                )
                : nil
        )
    }

    func recordedRequestIds() -> [String] { requestIds }

    func recordedNetworkCallCount() -> Int { 0 }
}
