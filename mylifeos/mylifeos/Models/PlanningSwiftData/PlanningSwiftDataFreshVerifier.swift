import Foundation
import SwiftData

nonisolated enum PlanningSwiftDataFreshVerifier {
  static func ownedRecordIDs(
    modelContainer: ModelContainer,
    migrationId: String,
    excludingMigrationRecordID: String
  ) throws -> [String] {
    let context = ModelContext(modelContainer)
    context.autosaveEnabled = false
    var ids: [String] = []
    ids += try context.fetch(FetchDescriptor<PlanningGoalRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningRoadmapRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningStageRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningQuestRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningMilestoneRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningStepRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningPositioningSessionRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningAIGenerationRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningEventRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningUserCorrectionRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningTodayActionLinkRecord>())
      .filter { $0.migrationId == migrationId }.map(\.id)
    ids += try context.fetch(FetchDescriptor<PlanningMigrationRecord>())
      .filter {
        $0.migrationId == migrationId && $0.id != excludingMigrationRecordID
      }.map(\.id)
    return ids
  }

  static func recordSet(
    modelContainer: ModelContainer,
    goalId: String
  ) throws -> PlanningSwiftDataRecordSet? {
    let context = ModelContext(modelContainer)
    context.autosaveEnabled = false
    let goals = try context.fetch(FetchDescriptor<PlanningGoalRecord>()).filter { $0.id == goalId }
    guard goals.count <= 1 else { throw PlanningSwiftDataCodecError.duplicateID }
    guard let goal = goals.first else { return nil }
    let roadmaps = try context.fetch(FetchDescriptor<PlanningRoadmapRecord>()).filter {
      $0.goalId == goalId
    }
    let roadmapIDs = Set(roadmaps.map(\.id))
    let quests = try context.fetch(FetchDescriptor<PlanningQuestRecord>()).filter {
      $0.goalId == goalId
    }
    let questIDs = Set(quests.map(\.id))
    let milestones = try context.fetch(FetchDescriptor<PlanningMilestoneRecord>()).filter {
      questIDs.contains($0.questId)
    }
    let milestoneIDs = Set(milestones.map(\.id))
    let steps = try context.fetch(FetchDescriptor<PlanningStepRecord>()).filter {
      milestoneIDs.contains($0.milestoneId)
    }
    let stepIDs = Set(steps.map(\.id))
    let envelope = try JSONDecoder().decode(
      PlanningSwiftDataGoalPayloadEnvelope.self, from: goal.payload)
    let allRoadmapVersions = try context.fetch(FetchDescriptor<PlanningRoadmapVersionRecord>())
      .filter { $0.goalId == goalId }
    let visibleVersionIDs: Set<String>
    if let rootVersionIds = envelope.root.roadmapVersionIds {
      visibleVersionIDs = Set(rootVersionIds)
    } else {
      let versionByID = Dictionary(uniqueKeysWithValues: allRoadmapVersions.map { ($0.id, $0) })
      var fallback = Set(roadmaps.map(\.versionId))
      if let active = goal.activeRoadmapVersionId { fallback.insert(active) }
      var pendingVersionIDs = Array(fallback)
      while let id = pendingVersionIDs.popLast() {
        guard let parent = versionByID[id]?.parentVersionId,
          !fallback.contains(parent) else { continue }
        fallback.insert(parent)
        pendingVersionIDs.append(parent)
      }
      visibleVersionIDs = fallback
    }
    return PlanningSwiftDataRecordSet(
      root: envelope.root,
      goal: goal,
      roadmapVersions: allRoadmapVersions.filter { visibleVersionIDs.contains($0.id) },
      roadmaps: roadmaps,
      stages: try context.fetch(FetchDescriptor<PlanningStageRecord>()).filter {
        roadmapIDs.contains($0.roadmapId)
      },
      quests: quests,
      milestones: milestones,
      steps: steps,
      positioningSessions: try context.fetch(FetchDescriptor<PlanningPositioningSessionRecord>())
        .filter { $0.goalId == goalId },
      aiGenerations: try context.fetch(FetchDescriptor<PlanningAIGenerationRecord>()).filter {
        $0.goalId == goalId
      },
      events: try context.fetch(FetchDescriptor<PlanningEventRecord>()).filter {
        $0.aggregateId == goalId
          && (PlanningSwiftDataCodec.isCheckpointRecord($0)
            ? $0.aggregateVersion == envelope.root.aggregateVersion
            : $0.aggregateVersion <= envelope.root.aggregateVersion)
      },
      userCorrections: try context.fetch(FetchDescriptor<PlanningUserCorrectionRecord>()).filter {
        $0.goalId == goalId
      },
      todayActionLinks: try context.fetch(FetchDescriptor<PlanningTodayActionLinkRecord>()).filter {
        stepIDs.contains($0.stepId)
      },
      migrations: [])
  }
}
