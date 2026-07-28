import Foundation

enum PlanningGoalStatus: String, Codable, Equatable, Sendable {
    case draft = "draft"
    case analyzing = "analyzing"
    case readyForPositioning = "ready_for_positioning"
    case active = "active"
    case paused = "paused"
    case completed = "completed"
}

enum PlanningRoadmapStatus: String, Codable, Equatable, Sendable {
    case generating = "generating"
    case ready = "ready"
    case active = "active"
    case replanning = "replanning"
    case failed = "failed"
    case archived = "archived"
}

enum PlanningStageStatus: String, Codable, Equatable, Sendable {
    case upcoming = "upcoming"
    case current = "current"
    case completed = "completed"
    case skipped = "skipped"
}

enum PlanningQuestStatus: String, Codable, Equatable, Sendable {
    case generating = "generating"
    case ready = "ready"
    case active = "active"
    case blocked = "blocked"
    case completed = "completed"
    case replaced = "replaced"
}

enum PlanningMilestoneStatus: String, Codable, Equatable, Sendable {
    case locked = "locked"
    case ready = "ready"
    case active = "active"
    case completed = "completed"
    case skipped = "skipped"
}

enum PlanningStepStatus: String, Codable, Equatable, Sendable {
    case pending = "pending"
    case today = "today"
    case inProgress = "in_progress"
    case completed = "completed"
    case blocked = "blocked"
}

enum PlanningPositioningSessionStatus: String, Codable, Equatable, Sendable {
    case collecting = "collecting"
    case needsFollowUp = "needs_follow_up"
    case resolved = "resolved"
    case failed = "failed"
    case cancelled = "cancelled"
}

enum PlanningAIGenerationStatus: String, Codable, Equatable, Sendable {
    case queued = "queued"
    case running = "running"
    case succeeded = "succeeded"
    case invalid = "invalid"
    case retrying = "retrying"
    case failed = "failed"
    case cancelled = "cancelled"
    case stale = "stale"
}

enum PlanningPathType: String, Codable, Equatable, Sendable {
    case linear, parallel, iterative, exploratory, maintenance, hybrid
}

nonisolated struct PlanningContractGoal: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let originalText: String
    let normalizedText: String
    let successDefinition: String
    let deadline: String
    let optionalContext: String?
    let status: PlanningGoalStatus
    let activeRoadmapVersionId: String?
}

nonisolated struct PlanningContractRoadmapVersion: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let goalId: String
    let roadmapId: String
    let parentVersionId: String?
    let changeReason: String
    let creationSource: String
    let confirmedAt: String?
    let isActive: Bool
    let snapshot: [String: PlanningJSONValue]
}

nonisolated struct PlanningContractRoadmapTrack: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let stageIds: [String]
}

nonisolated struct PlanningContractRoadmapLoop: Codable, Equatable, Sendable {
    let fromStageId: String
    let toStageId: String
    let condition: String
    let maxIterations: Int?
}

nonisolated struct PlanningContractRoadmap: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let goalId: String
    let versionId: String
    let pathType: PlanningPathType
    let status: PlanningRoadmapStatus
    let confidence: Double
    let warnings: [String]
    let tracks: [PlanningContractRoadmapTrack]
    let loop: PlanningContractRoadmapLoop?
    let activeStageId: String?
}

nonisolated struct PlanningContractStage: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let roadmapId: String
    let title: String
    let summary: String
    let stateBefore: String
    let stateAfter: String
    let goalContribution: String
    let entryEvidence: [String]
    let completionEvidence: [String]
    let dependencyIds: [String]
    let parallelStageIds: [String]
    let status: PlanningStageStatus
    let order: Int
}

nonisolated struct PlanningContractQuest: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let goalId: String
    let roadmapVersionId: String
    let stageId: String
    let title: String
    let objective: String
    let whyNow: String
    let estimatedEffort: String
    let completionCriteria: [String]
    let status: PlanningQuestStatus
    let generationId: String
}

nonisolated struct PlanningContractMilestone: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let questId: String
    let title: String
    let objective: String
    let completionEvidence: [String]
    let dependencyIds: [String]
    let status: PlanningMilestoneStatus
    let order: Int
    let generationId: String
}

nonisolated struct PlanningContractStep: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let milestoneId: String
    let title: String
    let instruction: String
    let completionCriterion: String
    let estimatedMinutes: Int
    let order: Int
    let status: PlanningStepStatus
    let isRecommended: Bool
    let generationId: String
}

nonisolated struct PlanningContractPositioningAnswer: Codable, Equatable, Sendable {
    let questionId: String
    let optionId: String
    let evidence: String
    let answeredAt: String
}

nonisolated struct PlanningContractPositioningSession: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let goalId: String
    let roadmapVersionId: String
    let primarySelectionStageId: String?
    let answers: [PlanningContractPositioningAnswer]
    let currentQuestionIndex: Int
    let completedStageIds: [String]
    let currentStageId: String?
    let upcomingStageIds: [String]
    let confidence: Double?
    let followUpReason: String?
    let status: PlanningPositioningSessionStatus
}

nonisolated struct PlanningContractAggregate: Codable, Equatable, Sendable {
    let id: String
    let schemaVersion: String
    let aggregateVersion: Int
    let goal: PlanningContractGoal
    let roadmapVersions: [PlanningContractRoadmapVersion]
    let roadmaps: [PlanningContractRoadmap]
    let stages: [PlanningContractStage]
    let quests: [PlanningContractQuest]
    let milestones: [PlanningContractMilestone]
    let steps: [PlanningContractStep]
    let positioningSessions: [PlanningContractPositioningSession]
    let aiGenerations: [PlanningJSONValue]
    let userCorrections: [PlanningJSONValue]
    let events: [PlanningJSONValue]
    let todayActionLinks: [PlanningJSONValue]
    let processedCommandIds: [String]
}

nonisolated enum PlanningJSONValue: Codable, Equatable, Sendable {
    case string(String)
    case number(Double)
    case boolean(Bool)
    case object([String: PlanningJSONValue])
    case array([PlanningJSONValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { self = .null }
        else if let value = try? container.decode(Bool.self) { self = .boolean(value) }
        else if let value = try? container.decode(Double.self) { self = .number(value) }
        else if let value = try? container.decode(String.self) { self = .string(value) }
        else if let value = try? container.decode([String: PlanningJSONValue].self) { self = .object(value) }
        else if let value = try? container.decode([PlanningJSONValue].self) { self = .array(value) }
        else { throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value") }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case let .string(value): try container.encode(value)
        case let .number(value): try container.encode(value)
        case let .boolean(value): try container.encode(value)
        case let .object(value): try container.encode(value)
        case let .array(value): try container.encode(value)
        case .null: try container.encodeNil()
        }
    }
}
