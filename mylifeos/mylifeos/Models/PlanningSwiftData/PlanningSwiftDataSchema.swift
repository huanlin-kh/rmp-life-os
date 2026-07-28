import Foundation
import SwiftData

enum PlanningSwiftDataSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static let models: [any PersistentModel.Type] = [
        PlanningGoalRecord.self,
        PlanningRoadmapVersionRecord.self,
        PlanningRoadmapRecord.self,
        PlanningStageRecord.self,
        PlanningQuestRecord.self,
        PlanningMilestoneRecord.self,
        PlanningStepRecord.self,
        PlanningPositioningSessionRecord.self,
        PlanningAIGenerationRecord.self,
        PlanningEventRecord.self,
        PlanningUserCorrectionRecord.self,
        PlanningTodayActionLinkRecord.self,
        PlanningMigrationRecord.self,
    ]
}

enum PlanningSwiftDataMigrationPlan: SchemaMigrationPlan {
    static let schemas: [any VersionedSchema.Type] = [PlanningSwiftDataSchemaV1.self]
    static let stages: [MigrationStage] = []
}

nonisolated enum PlanningSwiftDataImmutableCollisionError: Error, Equatable {
    case roadmapVersionID(String)
    case eventID(String)
}

enum PlanningSwiftDataImmutableCollisionGuard {
    static func rejectRoadmapVersionCollision(id: String, in context: ModelContext) throws {
        var descriptor = FetchDescriptor<PlanningRoadmapVersionRecord>(
            predicate: #Predicate { record in record.id == id }
        )
        descriptor.fetchLimit = 1
        if try !context.fetch(descriptor).isEmpty {
            throw PlanningSwiftDataImmutableCollisionError.roadmapVersionID(id)
        }
    }

    static func rejectEventCollision(id: String, in context: ModelContext) throws {
        var descriptor = FetchDescriptor<PlanningEventRecord>(
            predicate: #Predicate { record in record.id == id }
        )
        descriptor.fetchLimit = 1
        if try !context.fetch(descriptor).isEmpty {
            throw PlanningSwiftDataImmutableCollisionError.eventID(id)
        }
    }
}
