import Foundation

struct GoalPathArchitectGenerationAudit: Equatable, Sendable {
    let knowledgeVersion: String
    let promptVersion: String
    let outputSchemaVersion: String
    let modelIdentifier: String
    let providerRequestId: String?
    let startedAt: String
    let completedAt: String
    let latencyMilliseconds: Int
    let rawResponse: String
    let validationSucceeded: Bool
    let validationErrors: [String]
}

struct GoalPathArchitectGenerationResult: Sendable {
    let architecture: GoalPathArchitecture
    let audit: GoalPathArchitectGenerationAudit
}

extension GoalPathArchitectAIService {
    func generateWithAudit(
        profile: GoalReadinessProfile,
        repairInstructions: [String] = []
    ) async throws -> GoalPathArchitectGenerationResult {
        let started = Date()
        let architecture = try await generate(
            profile: profile,
            repairInstructions: repairInstructions
        )
        let completed = Date()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let rawResponse = String(
            decoding: try encoder.encode(architecture),
            as: UTF8.self
        )
        return GoalPathArchitectGenerationResult(
            architecture: architecture,
            audit: GoalPathArchitectGenerationAudit(
                knowledgeVersion: "1.0.0",
                promptVersion: "growth-path-ai.prompt.v1",
                outputSchemaVersion: "1.0.0",
                modelIdentifier: APIConfig.chatModel(for: .growthPath),
                providerRequestId: nil,
                startedAt: ISO8601DateFormatter().string(from: started),
                completedAt: ISO8601DateFormatter().string(from: completed),
                latencyMilliseconds: max(0, Int(completed.timeIntervalSince(started) * 1_000)),
                rawResponse: rawResponse,
                validationSucceeded: true,
                validationErrors: []
            )
        )
    }
}

@MainActor
protocol ExpeditionBlueprintAuthoritativeProjectionPublishing {
    func publish(_ snapshot: ExpeditionTerritorySnapshot)
}

@MainActor
private struct PlanningExistingFlowNoOpProjectionPublisher:
    ExpeditionBlueprintAuthoritativeProjectionPublishing
{
    func publish(_ snapshot: ExpeditionTerritorySnapshot) {}
}

@MainActor
enum PlanningCoordinatorExpeditionProjectionCapability {
    static let publisher: any ExpeditionBlueprintAuthoritativeProjectionPublishing =
        PlanningExistingFlowNoOpProjectionPublisher()
}
