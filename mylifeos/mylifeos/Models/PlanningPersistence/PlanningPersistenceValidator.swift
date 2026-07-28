import Foundation

nonisolated struct PlanningPersistenceEventRange: Equatable, Sendable {
    let start: Int
    let end: Int
}

nonisolated enum PlanningPersistenceValidator {
    static let maximumAggregateBytes = 16_777_216
    static let maximumEventBytes = 262_144

    static func validateAggregate(
        _ aggregate: PlanningContractAggregate,
        exactBytes: Data,
        targetVersion: Int
    ) throws {
        guard exactBytes.count <= maximumAggregateBytes else { throw persistenceError(.aggregateInvalid) }
        guard aggregate.schemaVersion == PlanningPersistenceKnowledge.schemaVersion,
              aggregate.goal.schemaVersion == PlanningPersistenceKnowledge.schemaVersion else {
            throw persistenceError(.unsupportedSchemaVersion)
        }
        guard !aggregate.id.isEmpty, aggregate.id == aggregate.goal.id,
              aggregate.aggregateVersion == targetVersion,
              (1...PlanningPersistenceEncoding.maximumCommitVersion).contains(targetVersion),
              !aggregate.goal.normalizedText.isEmpty,
              isExactISO8601(aggregate.goal.updatedAt) else {
            throw persistenceError(.aggregateInvalid)
        }
        guard hasValidAggregateInvariants(aggregate) else { throw persistenceError(.aggregateInvalid) }
        let canonical = try PlanningPersistenceEncoding.encodeAggregate(aggregate)
        guard canonical == exactBytes else { throw persistenceError(.integrityMismatch) }
    }

    static func validateEventDelta(
        exactBytes: Data,
        goalId: String,
        storedVersion: Int,
        targetVersion: Int
    ) throws -> PlanningPersistenceEventRange {
        guard !exactBytes.isEmpty, exactBytes.last == 0x0A else { throw persistenceError(.eventSequenceInvalid) }
        let payload = exactBytes.dropLast()
        guard !payload.isEmpty else { throw persistenceError(.eventSequenceInvalid) }
        let lines = payload.split(separator: 0x0A, omittingEmptySubsequences: false)
        guard !lines.isEmpty, lines.allSatisfy({ !$0.isEmpty }) else { throw persistenceError(.eventSequenceInvalid) }

        guard storedVersion >= 0, storedVersion < PlanningPersistenceEncoding.maximumCommitVersion,
              (1...PlanningPersistenceEncoding.maximumCommitVersion).contains(targetVersion) else {
            throw persistenceError(.eventSequenceInvalid)
        }
        var versions: [Int] = []
        var decodedEvents: [PlanningJSONValue] = []
        for line in lines {
            guard line.count <= maximumEventBytes else { throw persistenceError(.eventSequenceInvalid) }
            let data = Data(line)
            let event: PlanningJSONValue
            do {
                event = try JSONDecoder().decode(PlanningJSONValue.self, from: data)
            } catch {
                throw persistenceError(.eventSequenceInvalid)
            }
            let parsed = try parseEvent(event)
            guard parsed.aggregateId == goalId else { throw persistenceError(.eventSequenceInvalid) }
            _ = parsed.id
            versions.append(parsed.aggregateVersion)
            decodedEvents.append(event)
        }

        let expectedStart = storedVersion + 1
        guard targetVersion == expectedStart, versions.first == expectedStart,
              versions.last == targetVersion,
              Set(versions).count == versions.count,
              zip(versions, versions.dropFirst()).allSatisfy({ $1 == $0 + 1 }) else {
            throw persistenceError(.eventSequenceInvalid)
        }
        let canonical = try PlanningPersistenceEncoding.encodeEventDelta(decodedEvents)
        guard canonical == exactBytes else { throw persistenceError(.integrityMismatch) }
        return PlanningPersistenceEventRange(start: expectedStart, end: targetVersion)
    }

    static func validateHead(_ head: PlanningPersistenceHead, goalId: String) throws {
        guard head.storageFormatVersion == PlanningPersistenceKnowledge.storageFormatVersion else {
            throw persistenceError(.unsupportedSchemaVersion)
        }
        guard !head.goalId.isEmpty, head.goalId == goalId, head.aggregateVersion > 0 else {
            throw persistenceError(.aggregateInvalid)
        }
        guard head.commitDirectory == (try PlanningPersistenceEncoding.commitDirectory(for: head.aggregateVersion)) else {
            throw persistenceError(.encodingFailed)
        }
        guard isSHA256(head.commitHash) else { throw persistenceError(.integrityMismatch) }
    }

    static func validateHash(_ expectedHash: String, exactBytes: Data) throws {
        guard isSHA256(expectedHash), PlanningPersistenceEncoding.sha256Hex(exactBytes) == expectedHash else {
            throw persistenceError(.integrityMismatch)
        }
    }

    static func isExactISO8601(_ value: String) -> Bool {
        PlanningPersistenceStructureValidator.isoDate(value) != nil
    }

    static func isSHA256(_ value: String) -> Bool {
        value.count == 64 && value.utf8.allSatisfy { (0x30...0x39).contains($0) || (0x61...0x66).contains($0) }
    }

    private static func hasValidAggregateInvariants(_ aggregate: PlanningContractAggregate) -> Bool {
        hasValidEntityShapesAndUniqueIds(aggregate)
            && hasValidReferences(aggregate)
            && hasValidOrders(aggregate)
            && !hasCycle(aggregate.stages.map { ($0.id, $0.dependencyIds) })
            && !hasCycle(aggregate.milestones.map { ($0.id, $0.dependencyIds) })
            && hasValidCardinalitiesAndCurrentEntities(aggregate)
            && hasValidRecommendedSteps(aggregate)
    }

    private static func hasValidEntityShapesAndUniqueIds(_ aggregate: PlanningContractAggregate) -> Bool {
        let goal = aggregate.goal
        guard validBase(goal.id, goal.schemaVersion, goal.entityVersion, goal.createdAt, goal.updatedAt),
              !goal.originalText.isEmpty, !goal.normalizedText.isEmpty,
              !goal.successDefinition.isEmpty, !goal.deadline.isEmpty,
              aggregate.processedCommandIds.allSatisfy({ !$0.isEmpty }) else {
            return false
        }

        let typedBases = aggregate.roadmapVersions.map { ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt) }
            + aggregate.roadmaps.map { ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt) }
            + aggregate.stages.map { ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt) }
            + aggregate.quests.map { ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt) }
            + aggregate.milestones.map { ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt) }
            + aggregate.steps.map { ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt) }
            + aggregate.positioningSessions.map { ($0.id, $0.schemaVersion, $0.entityVersion, $0.createdAt, $0.updatedAt) }
        guard typedBases.allSatisfy({ validBase($0.0, $0.1, $0.2, $0.3, $0.4) }) else { return false }

        let jsonEntities = aggregate.aiGenerations + aggregate.userCorrections
            + aggregate.events + aggregate.todayActionLinks
        let jsonIds = jsonEntities.compactMap(persistedJSONEntityId)
        guard jsonIds.count == jsonEntities.count else { return false }

        let entityIds = [goal.id] + typedBases.map(\.0) + jsonIds
        return Set(entityIds).count == entityIds.count
    }

    private static func validBase(
        _ id: String,
        _ schemaVersion: String,
        _ entityVersion: Int,
        _ createdAt: String,
        _ updatedAt: String
    ) -> Bool {
        !id.isEmpty && !schemaVersion.isEmpty && entityVersion >= 1 && !createdAt.isEmpty && !updatedAt.isEmpty
    }

    private static func persistedJSONEntityId(_ value: PlanningJSONValue) -> String? {
        guard case let .object(object) = value,
              case let .string(id)? = object["id"], !id.isEmpty,
              case let .string(schemaVersion)? = object["schemaVersion"], !schemaVersion.isEmpty,
              case let .number(entityVersion)? = object["entityVersion"],
              entityVersion.isFinite, entityVersion >= 1, entityVersion.rounded() == entityVersion,
              case let .string(createdAt)? = object["createdAt"], !createdAt.isEmpty,
              case let .string(updatedAt)? = object["updatedAt"], !updatedAt.isEmpty else {
            return nil
        }
        return id
    }

    private static func hasValidReferences(_ aggregate: PlanningContractAggregate) -> Bool {
        let roadmapIds = Set(aggregate.roadmaps.map(\.id))
        let versionIds = Set(aggregate.roadmapVersions.map(\.id))
        let stageIds = Set(aggregate.stages.map(\.id))
        let questIds = Set(aggregate.quests.map(\.id))
        let milestoneIds = Set(aggregate.milestones.map(\.id))
        let stepIds = Set(aggregate.steps.map(\.id))

        if let active = aggregate.goal.activeRoadmapVersionId,
           !active.isEmpty, !versionIds.contains(active) { return false }
        for roadmap in aggregate.roadmaps {
            guard roadmapIds.contains(roadmap.id), versionIds.contains(roadmap.versionId) else { return false }
            if let active = roadmap.activeStageId,
               !active.isEmpty, !stageIds.contains(active) { return false }
        }
        for stage in aggregate.stages {
            guard roadmapIds.contains(stage.roadmapId),
                  (stage.dependencyIds + stage.parallelStageIds).allSatisfy(stageIds.contains) else {
                return false
            }
        }
        for quest in aggregate.quests {
            guard versionIds.contains(quest.roadmapVersionId), stageIds.contains(quest.stageId) else { return false }
        }
        for milestone in aggregate.milestones {
            guard questIds.contains(milestone.questId), milestone.dependencyIds.allSatisfy(milestoneIds.contains) else {
                return false
            }
        }
        guard aggregate.steps.allSatisfy({ milestoneIds.contains($0.milestoneId) }) else { return false }
        for session in aggregate.positioningSessions {
            guard versionIds.contains(session.roadmapVersionId) else { return false }
            var references = session.completedStageIds + session.upcomingStageIds
            if let current = session.currentStageId, !current.isEmpty { references.append(current) }
            guard references.allSatisfy(stageIds.contains) else { return false }
        }
        for link in aggregate.todayActionLinks {
            guard case let .object(object) = link,
                  case let .string(stepId)? = object["stepId"], stepIds.contains(stepId) else { return false }
        }
        return true
    }

    private static func hasValidOrders(_ aggregate: PlanningContractAggregate) -> Bool {
        aggregate.roadmaps.allSatisfy { roadmap in
            contiguous(aggregate.stages.filter { $0.roadmapId == roadmap.id }.map(\.order))
        } && aggregate.quests.allSatisfy { quest in
            contiguous(aggregate.milestones.filter { $0.questId == quest.id }.map(\.order))
        } && aggregate.milestones.allSatisfy { milestone in
            contiguous(aggregate.steps.filter { $0.milestoneId == milestone.id }.map(\.order))
        }
    }

    private static func contiguous(_ values: [Int]) -> Bool {
        values.isEmpty || values.sorted() == Array(1...values.count)
    }

    private static func hasCycle(_ nodes: [(String, [String])]) -> Bool {
        let graph = Dictionary(nodes, uniquingKeysWith: { first, _ in first })
        var state: [String: UInt8] = [:]
        for start in graph.keys where state[start] == nil {
            state[start] = 1
            var stack: [(id: String, nextDependency: Int)] = [(start, 0)]
            while let frame = stack.last {
                let dependencies = graph[frame.id] ?? []
                if frame.nextDependency >= dependencies.count {
                    state[frame.id] = 2
                    stack.removeLast()
                    continue
                }
                let dependency = dependencies[frame.nextDependency]
                stack[stack.count - 1].nextDependency += 1
                guard graph[dependency] != nil else { continue }
                if state[dependency] == 1 { return true }
                if state[dependency] == nil {
                    state[dependency] = 1
                    stack.append((dependency, 0))
                }
            }
        }
        return false
    }

    private static func hasValidCardinalitiesAndCurrentEntities(_ aggregate: PlanningContractAggregate) -> Bool {
        for roadmap in aggregate.roadmaps {
            let stages = aggregate.stages.filter { $0.roadmapId == roadmap.id }
            guard (3...8).contains(stages.count) else { return false }
            if roadmap.status == .active {
                let current = stages.filter { $0.status == .current }
                guard current.count == 1, roadmap.activeStageId == current[0].id else { return false }
            }
        }
        for quest in aggregate.quests {
            let count = aggregate.milestones.filter { $0.questId == quest.id }.count
            guard count == 0 || (3...6).contains(count) else { return false }
        }
        let currentQuestCount = aggregate.quests.filter { quest in
            switch quest.status {
            case .generating, .ready, .active, .blocked: return true
            case .completed, .replaced: return false
            }
        }.count
        return currentQuestCount <= 1
    }

    private static func hasValidRecommendedSteps(_ aggregate: PlanningContractAggregate) -> Bool {
        aggregate.milestones.allSatisfy { milestone in
            let steps = aggregate.steps.filter { $0.milestoneId == milestone.id }
            return steps.isEmpty || steps.filter(\.isRecommended).count == 1
        }
    }

    private struct ParsedEvent {
        let id: String
        let aggregateId: String
        let aggregateVersion: Int
    }

    private static func parseEvent(_ event: PlanningJSONValue) throws -> ParsedEvent {
        guard case let .object(object) = event else { throw persistenceError(.eventSequenceInvalid) }
        guard case let .string(schemaVersion)? = object["schemaVersion"] else {
            throw persistenceError(.eventSequenceInvalid)
        }
        guard schemaVersion == PlanningPersistenceKnowledge.schemaVersion else {
            throw persistenceError(.unsupportedSchemaVersion)
        }
        guard case let .string(id)? = object["id"], !id.isEmpty,
              case let .number(entityVersion)? = object["entityVersion"],
              entityVersion.isFinite, entityVersion >= 1, entityVersion.rounded() == entityVersion,
              case let .string(createdAt)? = object["createdAt"], !createdAt.isEmpty,
              case let .string(updatedAt)? = object["updatedAt"], !updatedAt.isEmpty,
              case let .string(aggregateId)? = object["aggregateId"], !aggregateId.isEmpty,
              case let .number(rawVersion)? = object["aggregateVersion"],
              rawVersion.isFinite, rawVersion >= 1, rawVersion.rounded() == rawVersion,
              rawVersion <= Double(PlanningPersistenceEncoding.maximumCommitVersion),
              case .string? = object["commandId"],
              case let .string(actor)? = object["actor"], ["user", "system"].contains(actor),
              case .string? = object["eventType"],
              case let .string(entityType)? = object["entityType"], validEventEntityTypes.contains(entityType),
              case .string? = object["entityId"],
              isStringOrNull(object["fromStatus"]), isStringOrNull(object["toStatus"]),
              case .object? = object["payload"],
              case .string? = object["occurredAt"] else {
            throw persistenceError(.eventSequenceInvalid)
        }
        return ParsedEvent(id: id, aggregateId: aggregateId, aggregateVersion: Int(rawVersion))
    }

    private static let validEventEntityTypes: Set<String> = [
        "goal", "roadmap", "stage", "quest", "milestone", "step",
        "positioning_session", "ai_generation",
    ]

    private static func isStringOrNull(_ value: PlanningJSONValue?) -> Bool {
        switch value {
        case .string?, .null?: return true
        default: return false
        }
    }

    private static func persistenceError(_ code: PlanningPersistenceErrorCode) -> PlanningPersistenceError {
        PlanningPersistenceError(code: code, context: nil)
    }
}
