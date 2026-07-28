import CryptoKit
import Foundation

protocol PlanningLegacyUserDefaultsDataSource: Sendable {
  func expeditionBlueprintData() async -> Data?
}

nonisolated struct PlanningLegacySystemUserDefaultsDataSource: PlanningLegacyUserDefaultsDataSource {
  func expeditionBlueprintData() async -> Data? {
    UserDefaults.standard.data(forKey: "expedition_blueprint_v1")
  }
}

nonisolated enum PlanningLegacyUserDefaultsUnavailableReason: Equatable, Sendable {
  case corruptRoot
  case emptyExpeditionGoal
  case invalidMappedAggregate
}

nonisolated enum PlanningLegacyUserDefaultsConflictReason: Equatable, Sendable {
  case ambiguousMilestoneTitle(String)
}

nonisolated enum PlanningLegacyUserDefaultsMapping: Equatable, Sendable {
  case absent
  case mapped(
    descriptor: PlanningSwiftDataSourceDescriptor,
    aggregate: PlanningContractAggregate
  )
  case conflict(PlanningLegacyUserDefaultsConflictReason)
  case unavailable(PlanningLegacyUserDefaultsUnavailableReason)
}

nonisolated struct PlanningLegacyUserDefaultsSource: Sendable {
  private static let sourceID = "user_defaults:expedition_blueprint_v1:expedition"
  private static let timestamp = "1970-01-01T00:00:00.000Z"
  private let dataSource: any PlanningLegacyUserDefaultsDataSource

  init(dataSource: any PlanningLegacyUserDefaultsDataSource) {
    self.dataSource = dataSource
  }

  @MainActor
  func scan() async -> PlanningLegacyUserDefaultsMapping {
    guard let data = await dataSource.expeditionBlueprintData() else { return .absent }
    let snapshot: LegacySnapshot
    let rawSnapshot: PlanningJSONValue
    do {
      guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
            let territories = root["territories"] as? [String: Any] else {
        return .unavailable(.corruptRoot)
      }
      guard let expedition = territories["远征"] else { return .absent }
      let expeditionData = try JSONSerialization.data(
        withJSONObject: expedition, options: [.sortedKeys])
      snapshot = try JSONDecoder().decode(LegacySnapshot.self, from: expeditionData)
      rawSnapshot = try JSONDecoder().decode(PlanningJSONValue.self, from: expeditionData)
    } catch { return .unavailable(.corruptRoot) }
    guard !snapshot.goalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      return .unavailable(.emptyExpeditionGoal)
    }
    do {
      try validate(snapshot)
      let aggregate = try map(snapshot, rawSnapshot: rawSnapshot)
      try PlanningSwiftDataCodec.validateAggregateBoundary(aggregate)
      let canonicalSource = try Self.encoder.encode(rawSnapshot)
      let sourceFingerprint = Self.sha256(canonicalSource)
      let candidateSeed = CandidateSeed(
        sourceId: Self.sourceID, sourceFingerprint: sourceFingerprint, goalId: aggregate.id)
      let candidateSetFingerprint = Self.sha256(try Self.encoder.encode([candidateSeed]))
      let eventHistoryFingerprint = Self.sha256(try Self.encoder.encode(aggregate.events))
      let object = try JSONSerialization.jsonObject(with: JSONEncoder().encode(aggregate))
        as? [String: Any] ?? [:]
      let normalized = aggregate.goal.normalizedText
      let semanticFingerprint = Self.sha256(Data(normalized.utf8))
      let descriptor = PlanningSwiftDataSourceDescriptor(
        schemaVersion: "1.0.0", sourceKind: .userDefaultsExpedition,
        sourceId: Self.sourceID, sourceFingerprint: sourceFingerprint,
        candidateSetFingerprint: candidateSetFingerprint,
        eventHistoryFingerprint: eventHistoryFingerprint, eventCount: aggregate.events.count,
        lastEventAggregateVersion: nil, goalId: aggregate.id,
        goalStatus: aggregate.goal.status, aggregateVersion: aggregate.aggregateVersion,
        validity: "valid",
        semanticIdentity: PlanningSwiftDataSemanticIdentity(
          normalizedGoalText: normalized, goalFingerprint: semanticFingerprint,
          architectureAndStageIdentity:
            PlanningSwiftDataMigrationContractValidator.deriveArchitectureAndStageIdentity(
              aggregate: object)))
      let request = PlanningSwiftDataImportRequest(
        schemaVersion: "1.0.0", migrationId: "legacy-user-defaults-source-validation",
        source: descriptor, aggregate: aggregate,
        expectedDestinationFingerprint: sourceFingerprint, rowOwnershipField: "migrationId")
      guard PlanningSwiftDataMigrationContractValidator.validateImportRequest(request).ok else {
        return .unavailable(.invalidMappedAggregate)
      }
      return .mapped(descriptor: descriptor, aggregate: aggregate)
    } catch let conflict as MappingConflict {
      return .conflict(.ambiguousMilestoneTitle(conflict.title))
    } catch {
      return .unavailable(.invalidMappedAggregate)
    }
  }

  private func map(
    _ snapshot: LegacySnapshot,
    rawSnapshot: PlanningJSONValue
  ) throws -> PlanningContractAggregate {
    let architecture = snapshot.goalPathArchitecture
    let profile = snapshot.goalReadinessProfile
    let original = Self.firstNonblank(
      profile?.originalGoal, architecture?.goalUnderstanding.originalGoal, snapshot.ultimateGoal)!
    let normalized = Self.firstNonblank(
      profile?.normalizedGoal, architecture?.goalUnderstanding.normalizedGoal, original)!
      .trimmingCharacters(in: .whitespacesAndNewlines)
    let identitySeed = LegacyIdentitySeed(
      normalizedGoalText: normalized,
      legacyGoalFingerprint: snapshot.goalFingerprint,
      orderedArchitectureStages: architecture?.stages.map {
        LegacyIdentityStageSeed(id: $0.id, title: $0.title)
      } ?? [])
    let identityHash = Self.sha256(try Self.encoder.encode(identitySeed))
    let goalID = "goal:user-defaults:\(identityHash)"
    let roadmapID = "roadmap:\(identityHash)"
    let roadmapVersionID = "roadmap-version:\(identityHash):1"

    var currentStageID: String?
    var completedStageIDs: [String] = []
    var upcomingStageIDs: [String] = []
    if let architecture, let position = snapshot.startingPointPosition {
      currentStageID = try uniqueStageID(title: position.currentMilestone, in: architecture)
      completedStageIDs = try position.completed.compactMap {
        try mappedStageID(title: $0, in: architecture)
      }
      upcomingStageIDs = try position.uncompleted.compactMap {
        try mappedStageID(title: $0, in: architecture)
      }
      completedStageIDs.removeAll { $0 == currentStageID }
      upcomingStageIDs.removeAll { $0 == currentStageID }
      guard Set(completedStageIDs).isDisjoint(with: Set(upcomingStageIDs)) else {
        throw MappingFailure.invalidPosition
      }
    }

    let status: PlanningGoalStatus
    if currentStageID != nil { status = .active }
    else if architecture != nil { status = .readyForPositioning }
    else { status = .analyzing }
    let goal = PlanningContractGoal(
      id: goalID, schemaVersion: "1.0.0", entityVersion: 1,
      createdAt: Self.timestamp, updatedAt: Self.timestamp, originalText: original,
      normalizedText: normalized,
      successDefinition: Self.firstNonblank(
        profile?.successEvidence.joined(separator: "；"),
        architecture?.goalUnderstanding.successDefinition, "待确认")!,
      deadline: Self.firstNonblank(
        profile?.deadline, architecture?.goalUnderstanding.deadline, "未设置期限")!,
      optionalContext: Self.optionalContext(snapshot), status: status,
      activeRoadmapVersionId: architecture == nil ? nil : roadmapVersionID)

    let stages: [PlanningContractStage] = architecture?.stages.enumerated().map { index, value in
      PlanningContractStage(
        id: value.id, schemaVersion: "1.0.0", entityVersion: 1,
        createdAt: Self.timestamp, updatedAt: Self.timestamp, roadmapId: roadmapID,
        title: value.title, summary: value.summary, stateBefore: value.stateBefore,
        stateAfter: value.stateAfter, goalContribution: value.goalContribution,
        entryEvidence: value.entryEvidence.map(\.text),
        completionEvidence: value.completionEvidence.map(\.text),
        dependencyIds: value.dependsOn, parallelStageIds: value.canRunInParallelWith,
        status: value.id == currentStageID ? .current
          : completedStageIDs.contains(value.id) ? .completed : .upcoming,
        order: index + 1)
    } ?? []

    let roadmap: PlanningContractRoadmap? = architecture.map { value in
      let pathType = PlanningPathType(rawValue: value.pathArchitecture.pathType.rawValue)!
      return PlanningContractRoadmap(
        id: roadmapID, schemaVersion: "1.0.0", entityVersion: 1,
        createdAt: Self.timestamp, updatedAt: Self.timestamp, goalId: goalID,
        versionId: roadmapVersionID,
        pathType: pathType,
        status: currentStageID == nil ? .ready : .active,
        confidence: value.pathArchitecture.confidence, warnings: value.warnings,
        tracks: value.tracks.map {
          PlanningContractRoadmapTrack(id: $0.id, title: $0.title, stageIds: $0.stageIds)
        },
        loop: value.loopRules.enabled
          ? PlanningContractRoadmapLoop(
            fromStageId: value.loopRules.feedbackStageId,
            toStageId: value.loopRules.loopStartStageId,
            condition: value.loopRules.replanCondition, maxIterations: nil)
          : nil,
        activeStageId: currentStageID)
    }
    let roadmapVersion: PlanningContractRoadmapVersion? = try architecture.map { _ in
      guard case let .object(rawObject) = rawSnapshot,
            let rawArchitecture = rawObject["goalPathArchitecture"] else {
        throw MappingFailure.invalidArchitecture
      }
      var auditSnapshot: [String: PlanningJSONValue] = [
        "legacyAuditVersion": .string("1.0.0"),
        "goalPathArchitecture": rawArchitecture,
      ]
      if let value = rawObject["goalReadinessProfile"] {
        auditSnapshot["goalReadinessProfile"] = value
      }
      if let value = rawObject["startingPointPosition"] {
        auditSnapshot["startingPointCurrentPosition"] = value
      }
      if let value = rawObject["generatedLevels"] {
        auditSnapshot["generatedLevels"] = value
      }
      if let value = rawObject["goalFingerprint"] {
        auditSnapshot["goalFingerprint"] = value
      }
      auditSnapshot["legacyActionTaskIds"] = Self.legacyActionCandidateEvidence(
        snapshot.generatedLevels)
      return PlanningContractRoadmapVersion(
        id: roadmapVersionID, schemaVersion: "1.0.0", entityVersion: 1,
        createdAt: Self.timestamp, updatedAt: Self.timestamp, goalId: goalID,
        roadmapId: roadmapID, parentVersionId: nil,
        changeReason: "legacy_user_defaults_import", creationSource: "legacy_user_defaults",
        confirmedAt: Self.timestamp, isActive: true, snapshot: auditSnapshot)
    }

    let positioning: [PlanningContractPositioningSession] = {
      guard let position = snapshot.startingPointPosition, let currentStageID else { return [] }
      return [PlanningContractPositioningSession(
        id: "positioning:\(identityHash):1", schemaVersion: "1.0.0", entityVersion: 1,
        createdAt: Self.timestamp, updatedAt: Self.timestamp, goalId: goalID,
        roadmapVersionId: roadmapVersionID, primarySelectionStageId: currentStageID,
        answers: [], currentQuestionIndex: 0, completedStageIds: completedStageIDs,
        currentStageId: currentStageID, upcomingStageIds: upcomingStageIDs,
        confidence: position.confidence, followUpReason: nil, status: .resolved)]
    }()
    return PlanningContractAggregate(
      id: goalID, schemaVersion: "1.0.0", aggregateVersion: 1, goal: goal,
      roadmapVersions: roadmapVersion.map { [$0] } ?? [], roadmaps: roadmap.map { [$0] } ?? [],
      stages: stages, quests: [], milestones: [], steps: [],
      positioningSessions: positioning, aiGenerations: [], userCorrections: [], events: [],
      todayActionLinks: [], processedCommandIds: [])
  }

  private func uniqueStageID(title: String, in architecture: GoalPathArchitecture) throws -> String {
    let matches = architecture.stages.filter { Self.sameTitle($0.title, title) }
    guard matches.count <= 1 else { throw MappingConflict(title: title) }
    guard let match = matches.first else { throw MappingFailure.missingCurrentStage }
    return match.id
  }

  @MainActor
  private func validate(_ snapshot: LegacySnapshot) throws {
    if let profile = snapshot.goalReadinessProfile {
      guard GoalReadinessEngine.evaluate(profile).status == .readyForArchitecture else {
        throw MappingFailure.invalidProfile
      }
    }
    if let architecture = snapshot.goalPathArchitecture {
      do {
        if let profile = snapshot.goalReadinessProfile {
          try GoalPathArchitectureParser.validate(architecture, against: profile)
        } else {
          try GoalPathArchitectureParser.validate(architecture)
        }
      } catch { throw MappingFailure.invalidArchitecture }
      if !snapshot.pathMilestones.isEmpty {
        guard snapshot.pathMilestones.count == architecture.stages.count,
              snapshot.pathMilestones.allSatisfy(Self.nonblank) else {
          throw MappingFailure.invalidArchitecture
        }
        var keys = Set<String>()
        for title in snapshot.pathMilestones where !keys.insert(Self.titleKey(title)).inserted {
          throw MappingConflict(title: title.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        guard zip(snapshot.pathMilestones, architecture.stages).allSatisfy({
          Self.sameTitle($0.0, $0.1.title)
        }) else { throw MappingFailure.invalidArchitecture }
      }
    }
    if let position = snapshot.startingPointPosition {
      guard snapshot.goalPathArchitecture != nil else {
        throw MappingFailure.invalidPosition
      }
      guard Self.nonblank(position.currentMilestone), (0...1).contains(position.confidence),
            position.completed.allSatisfy(Self.nonblank),
            position.uncompleted.allSatisfy(Self.nonblank) else {
        throw MappingFailure.invalidPosition
      }
      let completed = position.completed.map(Self.titleKey)
      let upcoming = position.uncompleted.map(Self.titleKey)
      guard Set(completed).count == completed.count,
            Set(upcoming).count == upcoming.count else {
        throw MappingFailure.invalidPosition
      }
    }
    let orders = snapshot.generatedLevels.map(\.order)
    guard orders.allSatisfy({ $0 > 0 }), Set(orders).count == orders.count else {
      throw MappingFailure.invalidGeneratedLevel
    }
    for level in snapshot.generatedLevels {
      guard Self.nonblank(level.title), Self.nonblank(level.detail),
            level.estimatedMinutes > 0 else { throw MappingFailure.invalidGeneratedLevel }
      if let explicit = level.milestoneSteps {
        let keys = explicit.map(Self.titleKey)
        guard explicit.allSatisfy(Self.nonblank), Set(keys).count == keys.count else {
          throw MappingFailure.invalidGeneratedLevel
        }
      }
    }
  }

  private func mappedStageID(
    title: String, in architecture: GoalPathArchitecture
  ) throws -> String? {
    guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
    let matches = architecture.stages.filter { Self.sameTitle($0.title, title) }
    guard matches.count <= 1 else { throw MappingConflict(title: title) }
    guard let match = matches.first else { throw MappingFailure.missingPositionStage }
    return match.id
  }

  private static func legacyActionCandidateEvidence(
    _ levels: [LegacyGeneratedLevel]
  ) -> PlanningJSONValue {
    .array(levels.sorted { $0.order < $1.order }.map { level in
      .object([
        "levelOrder": .number(Double(level.order)),
        "taskItemId": .string("远征-expedition-lv-\(level.order)"),
        "verified": .boolean(false),
        "linked": .boolean(false),
      ])
    })
  }

  private static func optionalContext(_ snapshot: LegacySnapshot) -> String? {
    let values = [snapshot.dailyTimeInvestment, snapshot.biggestObstacle, snapshot.whyWantToComplete]
      .compactMap { value -> String? in
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
      }
    return values.isEmpty ? nil : values.joined(separator: "；")
  }

  private static func sameTitle(_ lhs: String, _ rhs: String) -> Bool {
    titleKey(lhs) == titleKey(rhs)
  }

  private static func titleKey(_ value: String) -> String {
    value.trimmingCharacters(in: .whitespacesAndNewlines)
      .lowercased(with: Locale(identifier: "en_US_POSIX"))
  }

  private static func nonblank(_ value: String) -> Bool {
    !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  fileprivate static func firstNonblank(_ values: String?...) -> String? {
    values.compactMap { value in
      value.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .flatMap { $0.isEmpty ? nil : $0 }
    }.first
  }

  private static func sha256(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
  }

  private static var encoder: JSONEncoder {
    let value = JSONEncoder(); value.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    return value
  }
}

private nonisolated struct CandidateSeed: Codable {
  let sourceId: String
  let sourceFingerprint: String
  let goalId: String
}

private nonisolated struct LegacyIdentityStageSeed: Codable {
  let id: String
  let title: String
}

private nonisolated struct LegacyIdentitySeed: Codable {
  let normalizedGoalText: String
  let legacyGoalFingerprint: String?
  let orderedArchitectureStages: [LegacyIdentityStageSeed]
}

private nonisolated struct MappingConflict: Error { let title: String }
private nonisolated enum MappingFailure: Error {
  case missingCurrentStage, missingPositionStage, invalidArchitecture, invalidProfile
  case invalidPosition, invalidGeneratedLevel
}

private nonisolated struct LegacySnapshot: Codable {
  let ultimateGoal: String
  let pathMilestones: [String]
  let dailyTimeInvestment: String?
  let biggestObstacle: String?
  let whyWantToComplete: String?
  let goalPathArchitecture: GoalPathArchitecture?
  let goalReadinessProfile: GoalReadinessProfile?
  let goalFingerprint: String?
  let startingPointPosition: LegacyCurrentPosition?
  let generatedLevels: [LegacyGeneratedLevel]

  var goalText: String {
    PlanningLegacyUserDefaultsSource.firstNonblank(
      goalReadinessProfile?.originalGoal,
      goalPathArchitecture?.goalUnderstanding.originalGoal,
      ultimateGoal) ?? ""
  }

  private enum CodingKeys: String, CodingKey {
    case ultimateGoal, pathMilestones, dailyTimeInvestment, biggestObstacle, whyWantToComplete
    case goalPathArchitecture, goalReadinessProfile, goalFingerprint, startingPointPosition
    case generatedLevels
  }

  init(from decoder: Decoder) throws {
    let values = try decoder.container(keyedBy: CodingKeys.self)
    ultimateGoal = try values.decodeIfPresent(String.self, forKey: .ultimateGoal) ?? ""
    pathMilestones = try values.decodeIfPresent([String].self, forKey: .pathMilestones) ?? []
    dailyTimeInvestment = try values.decodeIfPresent(String.self, forKey: .dailyTimeInvestment)
    biggestObstacle = try values.decodeIfPresent(String.self, forKey: .biggestObstacle)
    whyWantToComplete = try values.decodeIfPresent(String.self, forKey: .whyWantToComplete)
    goalPathArchitecture = try values.decodeIfPresent(
      GoalPathArchitecture.self, forKey: .goalPathArchitecture)
    goalReadinessProfile = try values.decodeIfPresent(
      GoalReadinessProfile.self, forKey: .goalReadinessProfile)
    goalFingerprint = try values.decodeIfPresent(String.self, forKey: .goalFingerprint)
    startingPointPosition = try values.decodeIfPresent(
      LegacyCurrentPosition.self, forKey: .startingPointPosition)
    generatedLevels = try values.decodeIfPresent(
      [LegacyGeneratedLevel].self, forKey: .generatedLevels) ?? []
  }
}

private nonisolated struct LegacyCurrentPosition: Codable {
  let currentMilestone: String
  let completed: [String]
  let uncompleted: [String]
  let confidence: Double
}

private nonisolated struct LegacyGeneratedLevel: Codable {
  let order: Int
  let title: String
  let detail: String
  let estimatedMinutes: Int
  let milestoneSteps: [String]?
}
