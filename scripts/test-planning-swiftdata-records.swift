import Foundation
import SwiftData

@MainActor
private struct InjectedStoreFailureBuilder: PlanningSwiftDataContainerBuilding {
    struct ExpectedFailure: Error {}

    func makeContainer(
        schema: Schema,
        migrationPlan: any SchemaMigrationPlan.Type,
        configuration: ModelConfiguration
    ) throws -> ModelContainer {
        _ = schema
        _ = migrationPlan
        _ = configuration
        throw ExpectedFailure()
    }
}

private struct PlanningSwiftDataRecordTestSummary: Codable {
    let checksPassed: Int
    let recordKinds: Int
    let failures: [String]
}

@main
@MainActor
enum PlanningSwiftDataRecordTestMain {
    static let createdAt = "2026-07-22T00:00:00.000Z"
    static let updatedAt = "2026-07-22T00:01:00.000Z"
    static let payload = Data("{}".utf8)

    static func check(_ name: String, _ condition: @autoclosure () -> Bool, passed: inout Int, failures: inout [String]) {
        if condition() { passed += 1 } else { failures.append(name) }
    }

    static func records() throws -> [any PlanningSwiftDataRecordMetadata] {
        let common = PlanningSwiftDataRecordMetadataValues(
            schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt,
            migrationId: "migration-1"
        )
        return [
            try PlanningGoalRecord(id: "goal-1", metadata: common, aggregateVersion: 8, status: "active", activeRoadmapVersionId: "version-1", payload: payload),
            try PlanningRoadmapVersionRecord(id: "version-1", metadata: common, goalId: "goal-1", roadmapId: "roadmap-1", parentVersionId: nil, payload: payload),
            try PlanningRoadmapRecord(id: "roadmap-1", metadata: common, goalId: "goal-1", versionId: "version-1", activeStageId: "stage-1", loopFromStageId: nil, loopToStageId: nil, trackStageIds: ["stage-1"], status: "active", payload: payload),
            try PlanningStageRecord(id: "stage-1", metadata: common, roadmapId: "roadmap-1", dependencyIds: [], parallelStageIds: [], order: 1, status: "current", payload: payload),
            try PlanningQuestRecord(id: "quest-1", metadata: common, goalId: "goal-1", roadmapVersionId: "version-1", stageId: "stage-1", generationId: "generation-1", status: "active", payload: payload),
            try PlanningMilestoneRecord(id: "milestone-1", metadata: common, questId: "quest-1", dependencyIds: [], generationId: "generation-1", order: 1, status: "active", payload: payload),
            try PlanningStepRecord(id: "step-1", metadata: common, milestoneId: "milestone-1", generationId: "generation-1", order: 1, status: "today", payload: payload),
            try PlanningPositioningSessionRecord(id: "position-1", metadata: common, goalId: "goal-1", roadmapVersionId: "version-1", primarySelectionStageId: "stage-1", answerQuestionIds: ["question-1"], answerOptionIds: ["option-1"], completedStageIds: [], currentStageId: "stage-1", upcomingStageIds: ["stage-2"], status: "resolved", payload: payload),
            try PlanningAIGenerationRecord(id: "generation-1", metadata: common, goalId: "goal-1", targetId: "stage-1", status: "succeeded", payload: payload),
            try PlanningEventRecord(id: "event-1", metadata: common, aggregateId: "goal-1", aggregateVersion: 8, commandId: "command-1", entityId: "goal-1", payload: payload),
            try PlanningUserCorrectionRecord(id: "correction-1", metadata: common, goalId: "goal-1", targetId: "stage-1", resultingVersionId: "version-2", payload: payload),
            try PlanningTodayActionLinkRecord(id: "link-1", metadata: common, stepId: "step-1", taskItemId: "task-1", payload: payload),
            try PlanningMigrationRecord(id: "migration-1", metadata: common, selectedGoalId: "goal-1", status: "started", sourceFingerprint: String(repeating: "a", count: 64), destinationFingerprint: String(repeating: "b", count: 64), candidateSetFingerprint: String(repeating: "c", count: 64), payload: payload),
        ]
    }

    static func main() throws {
        var passed = 0
        var failures: [String] = []

        let expectedKinds = [
            "PlanningGoalRecord", "PlanningRoadmapVersionRecord", "PlanningRoadmapRecord", "PlanningStageRecord",
            "PlanningQuestRecord", "PlanningMilestoneRecord", "PlanningStepRecord", "PlanningPositioningSessionRecord",
            "PlanningAIGenerationRecord", "PlanningEventRecord", "PlanningUserCorrectionRecord",
            "PlanningTodayActionLinkRecord", "PlanningMigrationRecord",
        ]
        let kinds = PlanningSwiftDataSchemaV1.models.map { String(describing: $0) }
        check("exact-record-kinds", kinds.count == 13 && Set(kinds) == Set(expectedKinds), passed: &passed, failures: &failures)

        let values = try records()
        check("shared-metadata", values.count == 13 && values.allSatisfy {
            !$0.id.isEmpty && !$0.schemaVersion.isEmpty && $0.entityVersion >= 1
                && !$0.createdAt.isEmpty && !$0.updatedAt.isEmpty && $0.migrationId == "migration-1"
        }, passed: &passed, failures: &failures)

        check("record-shapes", (values[0] as? PlanningGoalRecord)?.aggregateVersion == 8
            && (values[1] as? PlanningRoadmapVersionRecord)?.roadmapId == "roadmap-1"
            && (values[2] as? PlanningRoadmapRecord)?.trackStageIds == ["stage-1"]
            && (values[3] as? PlanningStageRecord)?.order == 1
            && (values[4] as? PlanningQuestRecord)?.generationId == "generation-1"
            && (values[5] as? PlanningMilestoneRecord)?.order == 1
            && (values[6] as? PlanningStepRecord)?.status == "today"
            && (values[7] as? PlanningPositioningSessionRecord)?.answerQuestionIds == ["question-1"]
            && (values[8] as? PlanningAIGenerationRecord)?.targetId == "stage-1"
            && (values[9] as? PlanningEventRecord)?.commandId == "command-1"
            && (values[10] as? PlanningUserCorrectionRecord)?.resultingVersionId == "version-2"
            && (values[11] as? PlanningTodayActionLinkRecord)?.taskItemId == "task-1"
            && (values[12] as? PlanningMigrationRecord)?.selectedGoalId == "goal-1"
            && values.allSatisfy { ($0 as? any PlanningSwiftDataPayloadRecord)?.payload == payload },
            passed: &passed, failures: &failures)

        check("versioned-schema", PlanningSwiftDataSchemaV1.versionIdentifier == Schema.Version(1, 0, 0)
            && PlanningSwiftDataMigrationPlan.schemas.count == 1
            && PlanningSwiftDataMigrationPlan.stages.isEmpty,
            passed: &passed, failures: &failures)

        let container = try PlanningSwiftDataContainerFactory.makeInMemory()
        check("in-memory-container", container.schema.entities.count == 13
            && container.configurations.count == 1
            && container.configurations.first?.isStoredInMemoryOnly == true
            && container.migrationPlan != nil,
            passed: &passed, failures: &failures)

        let baseURL = URL(fileURLWithPath: "/tmp/planning-swiftdata-production-plan", isDirectory: true)
        let storePlan = PlanningSwiftDataContainerFactory.productionStorePlan(baseDirectory: baseURL)
        check("production-store-plan", storePlan.sqliteURL == baseURL.appendingPathComponent("Planning.sqlite")
            && storePlan.artifactProtectionExpectations.map(\.url.lastPathComponent) == ["Planning.sqlite", "Planning.sqlite-wal", "Planning.sqlite-shm"]
            && storePlan.artifactProtectionExpectations.allSatisfy {
                $0.protection == FileProtectionType.completeUntilFirstUserAuthentication.rawValue
            },
            passed: &passed, failures: &failures)
        check("local-only", storePlan.remoteSyncEnabled == false, passed: &passed, failures: &failures)

        let root = FileManager.default.currentDirectoryPath
        let recordsSource = try String(contentsOfFile: root + "/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRecords.swift", encoding: .utf8)
        let schemaSource = try String(contentsOfFile: root + "/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataSchema.swift", encoding: .utf8)
        let containerSource = try String(contentsOfFile: root + "/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataContainer.swift", encoding: .utf8)
        let helperSource = try String(contentsOfFile: root + "/scripts/run-planning-swiftdata-record-swiftc.sh", encoding: .utf8)
        let features = [
            "DisableOutwardActorInference", "InferSendableFromCaptures", "GlobalActorIsolatedTypesUsability",
            "MemberImportVisibility", "InferIsolatedConformances", "NonisolatedNonsendingByDefault",
        ]
        check("source-and-runner-contract", recordsSource.components(separatedBy: "@Model").count - 1 == 13
            && recordsSource.components(separatedBy: "nonisolated final class Planning").count - 1 == 13
            && recordsSource.contains("nonisolated protocol PlanningSwiftDataRecordMetadata")
            && recordsSource.contains("nonisolated protocol PlanningSwiftDataPayloadRecord")
            && !recordsSource.contains("@Attribute(.unique)")
            && !recordsSource.contains("SortDescriptor")
            && schemaSource.contains("VersionedSchema") && schemaSource.contains("SchemaMigrationPlan")
            && containerSource.contains("cloudKitDatabase: .none")
            && !containerSource.contains("cloudKitDatabase: .automatic")
            && !containerSource.contains("cloudKitDatabase: .private")
            && !recordsSource.contains("FileManager") && !schemaSource.contains("FileManager")
            && ["-swift-version", "-warnings-as-errors", "-default-isolation", "MainActor", "mktemp -d", "subprocess.TimeoutExpired", "os.killpg"].allSatisfy(helperSource.contains)
            && features.allSatisfy(helperSource.contains)
            && ["PlanningSwiftDataRecords.swift", "PlanningSwiftDataSchema.swift", "PlanningSwiftDataContainer.swift"].allSatisfy(helperSource.contains),
            passed: &passed, failures: &failures)

        do {
            _ = try PlanningRoadmapRecord(id: "invalid-roadmap", metadata: .init(schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt, migrationId: nil), goalId: "", versionId: "version-1", activeStageId: nil, loopFromStageId: nil, loopToStageId: nil, trackStageIds: [], status: "active", payload: payload)
            failures.append("empty-reference")
        } catch PlanningSwiftDataRecordValidationError.emptyRequiredField {
            passed += 1
        }
        do {
            _ = try PlanningGoalRecord(id: "invalid-status", metadata: .init(schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt, migrationId: nil), aggregateVersion: 1, status: "", activeRoadmapVersionId: nil, payload: payload)
            failures.append("empty-status")
        } catch PlanningSwiftDataRecordValidationError.emptyRequiredField {
            passed += 1
        }
        do {
            _ = try PlanningGoalRecord(id: "invalid-migration", metadata: .init(schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt, migrationId: ""), aggregateVersion: 1, status: "draft", activeRoadmapVersionId: nil, payload: payload)
            failures.append("empty-migration-id")
        } catch PlanningSwiftDataRecordValidationError.emptyMigrationID {
            passed += 1
        }
        do {
            _ = try PlanningGoalRecord(id: "invalid-optional", metadata: .init(schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt, migrationId: nil), aggregateVersion: 1, status: "draft", activeRoadmapVersionId: "", payload: payload)
            failures.append("empty-optional-reference")
        } catch PlanningSwiftDataRecordValidationError.emptyRequiredField {
            passed += 1
        }
        do {
            _ = try PlanningGoalRecord(id: "invalid-version", metadata: .init(schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt, migrationId: nil), aggregateVersion: 0, status: "draft", activeRoadmapVersionId: nil, payload: payload)
            failures.append("invalid-aggregate-version")
        } catch PlanningSwiftDataRecordValidationError.invalidAggregateVersion {
            passed += 1
        }
        do {
            _ = try PlanningStageRecord(id: "invalid-array-reference", metadata: .init(schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt, migrationId: nil), roadmapId: "roadmap-1", dependencyIds: [""], parallelStageIds: [], order: 1, status: "current", payload: payload)
            failures.append("empty-array-reference")
        } catch PlanningSwiftDataRecordValidationError.emptyRequiredField {
            passed += 1
        }

        do {
            _ = try PlanningSwiftDataContainerFactory.makeInMemory(builder: InjectedStoreFailureBuilder())
            failures.append("injected-store-failure")
        } catch is InjectedStoreFailureBuilder.ExpectedFailure {
            passed += 1
        }

        let context = ModelContext(container)
        context.insert(try PlanningRoadmapVersionRecord(id: "immutable-version", metadata: .init(schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt, migrationId: nil), goalId: "goal-1", roadmapId: "roadmap-1", parentVersionId: nil, payload: payload))
        context.insert(try PlanningEventRecord(id: "immutable-event", metadata: .init(schemaVersion: "1.0.0", entityVersion: 1, createdAt: createdAt, updatedAt: updatedAt, migrationId: nil), aggregateId: "goal-1", aggregateVersion: 8, commandId: "command-1", entityId: "goal-1", payload: payload))
        try context.save()
        do {
            try PlanningSwiftDataImmutableCollisionGuard.rejectRoadmapVersionCollision(id: "immutable-version", in: context)
            failures.append("roadmap-version-collision")
        } catch PlanningSwiftDataImmutableCollisionError.roadmapVersionID("immutable-version") {
            do {
                try PlanningSwiftDataImmutableCollisionGuard.rejectEventCollision(id: "immutable-event", in: context)
                failures.append("event-collision")
            } catch PlanningSwiftDataImmutableCollisionError.eventID("immutable-event") {
                passed += 1
            }
        }

        let summary = PlanningSwiftDataRecordTestSummary(
            checksPassed: passed, recordKinds: kinds.count, failures: failures.sorted()
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        print(String(decoding: try encoder.encode(summary), as: UTF8.self))
    }
}
