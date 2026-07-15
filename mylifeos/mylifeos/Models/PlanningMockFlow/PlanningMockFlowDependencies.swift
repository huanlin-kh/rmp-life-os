import Foundation

nonisolated struct PlanningMockRequest: Equatable, Sendable {
    let metadata: PlanningMockRequestMetadata
    let payload: PlanningJSONValue
}

protocol PlanningMockGenerating: Sendable {
    func generate(_ request: PlanningMockRequest) async throws -> PlanningMockCandidateEnvelope
}

protocol PlanningClock: Sendable {
    func nowISO8601() -> String
    func wait(milliseconds: Int) async throws
}

protocol PlanningMockTodayActionLinking: Sendable {
    func createTaskItemID(stepId: String, requestId: String) async throws -> String
}

nonisolated enum PlanningMockRuntimeError: Error, Equatable, Sendable {
    case scenarioNotFound
    case emptyCandidate
    case malformedCandidate
    case timedOut
    case staleResponse
    case invalidPresentation
    case saveFailed
}

struct PlanningSystemClock: PlanningClock {
    func nowISO8601() -> String { ISO8601DateFormatter().string(from: Date()) }

    func wait(milliseconds: Int) async throws {
        try await Task.sleep(for: .milliseconds(milliseconds))
    }
}

nonisolated struct PlanningMockTodayActionLinker: PlanningMockTodayActionLinking {
    func createTaskItemID(stepId: String, requestId _: String) async throws -> String {
        "mock-task-\(stepId)"
    }
}
