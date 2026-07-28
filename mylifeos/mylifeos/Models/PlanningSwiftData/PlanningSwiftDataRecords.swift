import Foundation
import SwiftData

nonisolated protocol PlanningSwiftDataRecordMetadata: AnyObject {
    var id: String { get }
    var schemaVersion: String { get }
    var entityVersion: Int { get }
    var createdAt: String { get }
    var updatedAt: String { get }
    var migrationId: String? { get }
}

nonisolated protocol PlanningSwiftDataPayloadRecord: PlanningSwiftDataRecordMetadata {
    var payload: Data { get }
}

nonisolated struct PlanningSwiftDataRecordMetadataValues: Sendable, Equatable {
    let schemaVersion: String
    let entityVersion: Int
    let createdAt: String
    let updatedAt: String
    let migrationId: String?
}

nonisolated enum PlanningSwiftDataRecordValidationError: Error, Equatable {
    case emptyID
    case emptySchemaVersion
    case invalidEntityVersion
    case emptyCreatedAt
    case emptyUpdatedAt
    case emptyMigrationID
    case emptyRequiredField
    case invalidAggregateVersion
    case invalidOrder
}

nonisolated private enum PlanningSwiftDataRecordValidator {
    static func validate(id: String, metadata: PlanningSwiftDataRecordMetadataValues) throws {
        guard !id.isEmpty else { throw PlanningSwiftDataRecordValidationError.emptyID }
        guard !metadata.schemaVersion.isEmpty else { throw PlanningSwiftDataRecordValidationError.emptySchemaVersion }
        guard metadata.entityVersion >= 1 else { throw PlanningSwiftDataRecordValidationError.invalidEntityVersion }
        guard !metadata.createdAt.isEmpty else { throw PlanningSwiftDataRecordValidationError.emptyCreatedAt }
        guard !metadata.updatedAt.isEmpty else { throw PlanningSwiftDataRecordValidationError.emptyUpdatedAt }
        if let migrationId = metadata.migrationId, migrationId.isEmpty {
            throw PlanningSwiftDataRecordValidationError.emptyMigrationID
        }
    }

    static func validate(order: Int) throws {
        guard order >= 1 else { throw PlanningSwiftDataRecordValidationError.invalidOrder }
    }

    static func validate(required values: [String]) throws {
        guard values.allSatisfy({ !$0.isEmpty }) else {
            throw PlanningSwiftDataRecordValidationError.emptyRequiredField
        }
    }

    static func validate(optional values: [String?]) throws {
        try validate(required: values.compactMap { $0 })
    }

    static func validate(aggregateVersion: Int) throws {
        guard aggregateVersion >= 1 else { throw PlanningSwiftDataRecordValidationError.invalidAggregateVersion }
    }
}

@Model
nonisolated final class PlanningGoalRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var aggregateVersion: Int
    var status: String
    var activeRoadmapVersionId: String?
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, aggregateVersion: Int, status: String, activeRoadmapVersionId: String?, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [status])
        try PlanningSwiftDataRecordValidator.validate(optional: [activeRoadmapVersionId])
        try PlanningSwiftDataRecordValidator.validate(aggregateVersion: aggregateVersion)
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.aggregateVersion = aggregateVersion
        self.status = status
        self.activeRoadmapVersionId = activeRoadmapVersionId
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningRoadmapVersionRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var goalId: String
    var roadmapId: String
    var parentVersionId: String?
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, goalId: String, roadmapId: String, parentVersionId: String?, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [goalId, roadmapId])
        try PlanningSwiftDataRecordValidator.validate(optional: [parentVersionId])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.goalId = goalId
        self.roadmapId = roadmapId
        self.parentVersionId = parentVersionId
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningRoadmapRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var goalId: String
    var versionId: String
    var activeStageId: String?
    var loopFromStageId: String?
    var loopToStageId: String?
    var trackStageIds: [String]
    var status: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, goalId: String, versionId: String, activeStageId: String?, loopFromStageId: String?, loopToStageId: String?, trackStageIds: [String], status: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [goalId, versionId, status] + trackStageIds)
        try PlanningSwiftDataRecordValidator.validate(optional: [activeStageId, loopFromStageId, loopToStageId])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.goalId = goalId
        self.versionId = versionId
        self.activeStageId = activeStageId
        self.loopFromStageId = loopFromStageId
        self.loopToStageId = loopToStageId
        self.trackStageIds = trackStageIds
        self.status = status
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningStageRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var roadmapId: String
    var dependencyIds: [String]
    var parallelStageIds: [String]
    var order: Int
    var status: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, roadmapId: String, dependencyIds: [String], parallelStageIds: [String], order: Int, status: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(order: order)
        try PlanningSwiftDataRecordValidator.validate(required: [roadmapId, status] + dependencyIds + parallelStageIds)
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.roadmapId = roadmapId
        self.dependencyIds = dependencyIds
        self.parallelStageIds = parallelStageIds
        self.order = order
        self.status = status
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningQuestRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var goalId: String
    var roadmapVersionId: String
    var stageId: String
    var generationId: String
    var status: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, goalId: String, roadmapVersionId: String, stageId: String, generationId: String, status: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [goalId, roadmapVersionId, stageId, generationId, status])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.goalId = goalId
        self.roadmapVersionId = roadmapVersionId
        self.stageId = stageId
        self.generationId = generationId
        self.status = status
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningMilestoneRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var questId: String
    var dependencyIds: [String]
    var generationId: String
    var order: Int
    var status: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, questId: String, dependencyIds: [String], generationId: String, order: Int, status: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(order: order)
        try PlanningSwiftDataRecordValidator.validate(required: [questId, generationId, status] + dependencyIds)
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.questId = questId
        self.dependencyIds = dependencyIds
        self.generationId = generationId
        self.order = order
        self.status = status
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningStepRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var milestoneId: String
    var generationId: String
    var order: Int
    var status: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, milestoneId: String, generationId: String, order: Int, status: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(order: order)
        try PlanningSwiftDataRecordValidator.validate(required: [milestoneId, generationId, status])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.milestoneId = milestoneId
        self.generationId = generationId
        self.order = order
        self.status = status
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningPositioningSessionRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var goalId: String
    var roadmapVersionId: String
    var primarySelectionStageId: String?
    var answerQuestionIds: [String]
    var answerOptionIds: [String]
    var completedStageIds: [String]
    var currentStageId: String?
    var upcomingStageIds: [String]
    var status: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, goalId: String, roadmapVersionId: String, primarySelectionStageId: String?, answerQuestionIds: [String], answerOptionIds: [String], completedStageIds: [String], currentStageId: String?, upcomingStageIds: [String], status: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [goalId, roadmapVersionId, status]
            + answerQuestionIds + answerOptionIds + completedStageIds + upcomingStageIds)
        try PlanningSwiftDataRecordValidator.validate(optional: [primarySelectionStageId, currentStageId])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.goalId = goalId
        self.roadmapVersionId = roadmapVersionId
        self.primarySelectionStageId = primarySelectionStageId
        self.answerQuestionIds = answerQuestionIds
        self.answerOptionIds = answerOptionIds
        self.completedStageIds = completedStageIds
        self.currentStageId = currentStageId
        self.upcomingStageIds = upcomingStageIds
        self.status = status
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningAIGenerationRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var goalId: String
    var targetId: String
    var status: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, goalId: String, targetId: String, status: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [goalId, targetId, status])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.goalId = goalId
        self.targetId = targetId
        self.status = status
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningEventRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var aggregateId: String
    var aggregateVersion: Int
    var commandId: String
    var entityId: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, aggregateId: String, aggregateVersion: Int, commandId: String, entityId: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [aggregateId, commandId, entityId])
        try PlanningSwiftDataRecordValidator.validate(aggregateVersion: aggregateVersion)
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.aggregateId = aggregateId
        self.aggregateVersion = aggregateVersion
        self.commandId = commandId
        self.entityId = entityId
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningUserCorrectionRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var goalId: String
    var targetId: String
    var resultingVersionId: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, goalId: String, targetId: String, resultingVersionId: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [goalId, targetId, resultingVersionId])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.goalId = goalId
        self.targetId = targetId
        self.resultingVersionId = resultingVersionId
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningTodayActionLinkRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var stepId: String
    var taskItemId: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, stepId: String, taskItemId: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [stepId, taskItemId])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.stepId = stepId
        self.taskItemId = taskItemId
        self.payload = payload
    }
}

@Model
nonisolated final class PlanningMigrationRecord: PlanningSwiftDataPayloadRecord {
    var id: String
    var schemaVersion: String
    var entityVersion: Int
    var createdAt: String
    var updatedAt: String
    var migrationId: String?
    var selectedGoalId: String
    var status: String
    var sourceFingerprint: String
    var destinationFingerprint: String
    var candidateSetFingerprint: String
    var payload: Data

    init(id: String, metadata: PlanningSwiftDataRecordMetadataValues, selectedGoalId: String, status: String, sourceFingerprint: String, destinationFingerprint: String, candidateSetFingerprint: String, payload: Data) throws {
        try PlanningSwiftDataRecordValidator.validate(id: id, metadata: metadata)
        try PlanningSwiftDataRecordValidator.validate(required: [
            selectedGoalId, status, sourceFingerprint, destinationFingerprint, candidateSetFingerprint,
        ])
        self.id = id
        schemaVersion = metadata.schemaVersion
        entityVersion = metadata.entityVersion
        createdAt = metadata.createdAt
        updatedAt = metadata.updatedAt
        migrationId = metadata.migrationId
        self.selectedGoalId = selectedGoalId
        self.status = status
        self.sourceFingerprint = sourceFingerprint
        self.destinationFingerprint = destinationFingerprint
        self.candidateSetFingerprint = candidateSetFingerprint
        self.payload = payload
    }
}
