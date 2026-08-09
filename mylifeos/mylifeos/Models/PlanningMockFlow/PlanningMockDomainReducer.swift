import Foundation

nonisolated struct PlanningMockDomainTransition: Equatable, Sendable {
    let aggregate: PlanningContractAggregate
    let newEvents: [PlanningJSONValue]
}

nonisolated struct PlanningMockDomainReductionResult: Equatable, Sendable {
    let accepted: Bool
    let code: String
    let transition: PlanningMockDomainTransition?
}

nonisolated struct PlanningMockDomainRequestIdentity: Equatable, Sendable {
    let requestId: String
    let requestFingerprint: String
    let expectedFingerprint: String
}

nonisolated enum PlanningMockDomainMutation: Equatable, Sendable {
    case confirmGoalUnderstanding
    case installRoadmap(
        goal: PlanningContractGoal,
        roadmapVersion: PlanningContractRoadmapVersion,
        roadmap: PlanningContractRoadmap,
        stages: [PlanningContractStage],
        generationAudit: PlanningJSONValue
    )
    case requestPositionFollowUp(session: PlanningContractPositioningSession, question: PlanningJSONValue)
    case resolvePositioning(session: PlanningContractPositioningSession)
    case activateCurrentQuest(PlanningContractQuest)
    case activateMilestones([PlanningContractMilestone])
    case activateSteps([PlanningContractStep])
    case linkToday(stepId: String, taskItemId: String)
}

nonisolated enum PlanningMockDomainReducer {
    static func reduce(
        aggregate: PlanningContractAggregate,
        commandId: String,
        expectedAggregateVersion: Int,
        occurredAt: String,
        request: PlanningMockDomainRequestIdentity? = nil,
        mutation: PlanningMockDomainMutation
    ) -> PlanningMockDomainReductionResult {
        guard expectedAggregateVersion == aggregate.aggregateVersion else {
            return reject("STALE_AGGREGATE_VERSION")
        }
        guard !commandId.isEmpty, !aggregate.processedCommandIds.contains(commandId) else {
            return reject("DUPLICATE_COMMAND")
        }
        if let request {
            guard !request.requestId.isEmpty,
                  request.requestFingerprint == request.expectedFingerprint else {
                return reject("INVALID_FINGERPRINT")
            }
        }

        let targetVersion = aggregate.aggregateVersion + 1
        let eventType: String
        let entityType: String
        let entityId: String
        let next: PlanningContractAggregate

        switch mutation {
        case .confirmGoalUnderstanding:
            guard aggregate.goal.status == .readyForPositioning else {
                return reject("ILLEGAL_EDGE")
            }
            eventType = "goal_understanding_confirmed"
            entityType = "goal"
            entityId = aggregate.goal.id
            next = replacing(
                aggregate,
                version: targetVersion,
                goal: replacingGoal(aggregate.goal, status: .active, updatedAt: occurredAt),
                commandId: commandId
            )

        case let .installRoadmap(goal, roadmapVersion, roadmap, stages, generationAudit):
            guard goal.id == aggregate.goal.id,
                  roadmap.goalId == aggregate.goal.id,
                  roadmap.versionId == roadmapVersion.id,
                  roadmapVersion.goalId == aggregate.goal.id,
                  !stages.isEmpty,
                  stages.allSatisfy({ $0.roadmapId == roadmap.id }),
                  unique(stages.map(\.id)) else {
                return reject("UNKNOWN_ID")
            }
            guard aggregate.roadmaps.isEmpty, aggregate.stages.isEmpty else {
                return reject("ILLEGAL_EDGE")
            }
            guard let request, validateInstallRoadmapGenerationAudit(
                generationAudit,
                request: request,
                aggregate: aggregate,
                goal: goal,
                roadmapVersion: roadmapVersion,
                roadmap: roadmap,
                stages: stages,
                occurredAt: occurredAt
            ) else {
                return reject("INVALID_GENERATION_AUDIT")
            }
            eventType = "roadmap_installed"
            entityType = "roadmap"
            entityId = roadmap.id
            next = replacing(
                aggregate,
                version: targetVersion,
                goal: replacingGoal(
                    goal,
                    status: .readyForPositioning,
                    activeRoadmapVersionId: .some(roadmapVersion.id),
                    updatedAt: occurredAt
                ),
                roadmapVersions: [roadmapVersion],
                roadmaps: [roadmap],
                stages: stages,
                aiGenerations: aggregate.aiGenerations + [generationAudit],
                commandId: commandId
            )

        case let .requestPositionFollowUp(session, question):
            guard session.goalId == aggregate.goal.id,
                  aggregate.roadmapVersions.contains(where: { $0.id == session.roadmapVersionId }),
                  session.status == .needsFollowUp else {
                return reject("UNKNOWN_ID")
            }
            guard aggregate.positioningSessions.last?.status != .resolved else {
                return reject("ILLEGAL_EDGE")
            }
            eventType = "positioning_follow_up_requested"
            entityType = "positioning_session"
            entityId = session.id
            next = replacing(
                aggregate,
                version: targetVersion,
                positioningSessions: aggregate.positioningSessions + [session],
                aiGenerations: aggregate.aiGenerations + [question],
                commandId: commandId
            )

        case let .resolvePositioning(session):
            guard session.goalId == aggregate.goal.id,
                  aggregate.roadmapVersions.contains(where: { $0.id == session.roadmapVersionId }),
                  session.status == .resolved,
                  let currentStageId = session.currentStageId,
                  aggregate.stages.contains(where: { $0.id == currentStageId }) else {
                return reject("UNKNOWN_ID")
            }
            guard aggregate.positioningSessions.last?.status != .resolved else {
                return reject("ILLEGAL_EDGE")
            }
            eventType = "positioning_resolved"
            entityType = "positioning_session"
            entityId = session.id
            next = replacing(
                aggregate,
                version: targetVersion,
                roadmaps: aggregate.roadmaps.map {
                    $0.versionId == session.roadmapVersionId
                        ? replacingRoadmap($0, activeStageId: currentStageId, status: .active, updatedAt: occurredAt)
                        : $0
                },
                stages: aggregate.stages.map {
                    replacingStage(
                        $0,
                        status: $0.id == currentStageId
                            ? .current
                            : (session.completedStageIds.contains($0.id) ? .completed : .upcoming),
                        updatedAt: occurredAt
                    )
                },
                positioningSessions: aggregate.positioningSessions + [session],
                commandId: commandId
            )

        case let .activateCurrentQuest(quest):
            guard aggregate.goal.id == quest.goalId,
                  aggregate.roadmapVersions.contains(where: { $0.id == quest.roadmapVersionId }),
                  aggregate.stages.contains(where: { $0.id == quest.stageId && $0.status == .current }) else {
                return reject("UNKNOWN_ID")
            }
            guard !aggregate.quests.contains(where: { $0.status == .active }) else {
                return reject("ILLEGAL_EDGE")
            }
            eventType = "current_quest_activated"
            entityType = "quest"
            entityId = quest.id
            next = replacing(
                aggregate,
                version: targetVersion,
                quests: aggregate.quests + [quest],
                commandId: commandId
            )

        case let .activateMilestones(milestones):
            guard let quest = aggregate.quests.first(where: { $0.status == .active }),
                  !milestones.isEmpty,
                  unique(milestones.map(\.id)),
                  milestones.allSatisfy({ $0.questId == quest.id }) else {
                return reject("UNKNOWN_ID")
            }
            guard !aggregate.milestones.contains(where: { $0.questId == quest.id }) else {
                return reject("ILLEGAL_EDGE")
            }
            eventType = "milestones_activated"
            entityType = "quest"
            entityId = quest.id
            next = replacing(
                aggregate,
                version: targetVersion,
                milestones: aggregate.milestones + milestones,
                commandId: commandId
            )

        case let .activateSteps(steps):
            guard let milestoneId = steps.first?.milestoneId,
                  !steps.isEmpty,
                  unique(steps.map(\.id)),
                  steps.allSatisfy({ $0.milestoneId == milestoneId }),
                  aggregate.milestones.contains(where: {
                      $0.id == milestoneId && [.ready, .active].contains($0.status)
                  }) else {
                return reject("UNKNOWN_ID")
            }
            guard !aggregate.steps.contains(where: { $0.milestoneId == milestoneId }) else {
                return reject("ILLEGAL_EDGE")
            }
            eventType = "steps_activated"
            entityType = "milestone"
            entityId = milestoneId
            next = replacing(
                aggregate,
                version: targetVersion,
                steps: aggregate.steps + steps,
                commandId: commandId
            )

        case let .linkToday(stepId, taskItemId):
            guard aggregate.steps.contains(where: { $0.id == stepId }), !taskItemId.isEmpty else {
                return reject("UNKNOWN_ID")
            }
            guard !aggregate.todayActionLinks.contains(where: { value($0, "stepId") == stepId }) else {
                return reject("ILLEGAL_EDGE")
            }
            eventType = "step_linked_to_today"
            entityType = "step"
            entityId = stepId
            let link: PlanningJSONValue = .object([
                "id": .string("today-link:\(stepId)"),
                "schemaVersion": .string("1.0.0"),
                "entityVersion": .number(1),
                "createdAt": .string(occurredAt),
                "updatedAt": .string(occurredAt),
                "stepId": .string(stepId),
                "taskItemId": .string(taskItemId),
                "linkedAt": .string(occurredAt),
            ])
            next = replacing(
                aggregate,
                version: targetVersion,
                todayActionLinks: aggregate.todayActionLinks + [link],
                commandId: commandId
            )
        }

        let event: PlanningJSONValue = .object([
            "id": .string("event:\(commandId)"),
            "schemaVersion": .string("1.0.0"),
            "entityVersion": .number(1),
            "createdAt": .string(occurredAt),
            "updatedAt": .string(occurredAt),
            "aggregateId": .string(aggregate.id),
            "aggregateVersion": .number(Double(targetVersion)),
            "commandId": .string(commandId),
            "actor": .string("system"),
            "eventType": .string(eventType),
            "entityType": .string(entityType),
            "entityId": .string(entityId),
            "fromStatus": .null,
            "toStatus": .null,
            "payload": .object([:]),
            "occurredAt": .string(occurredAt),
        ])
        let aggregateWithEvent = replacing(next, events: next.events + [event])
        return PlanningMockDomainReductionResult(
            accepted: true,
            code: "OK",
            transition: PlanningMockDomainTransition(aggregate: aggregateWithEvent, newEvents: [event])
        )
    }

    private static let generationAuditKeys: Set<String> = [
        "id", "schemaVersion", "entityVersion", "createdAt", "updatedAt", "goalId", "targetId",
        "responsibility", "requestFingerprint", "outputSchemaVersion", "model", "promptVersion",
        "providerRequestId", "rawResponse", "parsedCandidate", "validationResult", "retryCount",
        "startedAt", "completedAt", "latencyMs", "status",
    ]
    private static let validationResultKeys: Set<String> = ["ok", "errors", "knowledgeVersion", "generationId"]
    private static let snapshotKeys: Set<String> = ["domain", "summaryPath"]
    private static let summaryKeys: Set<String> = ["id", "title", "summary", "sourceStageIds", "order"]

    private static func validateInstallRoadmapGenerationAudit(
        _ audit: PlanningJSONValue,
        request: PlanningMockDomainRequestIdentity,
        aggregate: PlanningContractAggregate,
        goal: PlanningContractGoal,
        roadmapVersion: PlanningContractRoadmapVersion,
        roadmap: PlanningContractRoadmap,
        stages: [PlanningContractStage],
        occurredAt: String
    ) -> Bool {
        guard isVisibleIdentifier(request.requestId),
              isVisibleIdentifier(request.requestFingerprint),
              validateInstallRoadmapComponents(
                  aggregate: aggregate,
                  goal: goal,
                  roadmapVersion: roadmapVersion,
                  roadmap: roadmap,
                  stages: stages,
                  occurredAt: occurredAt
              ),
              case let .object(object) = audit,
              exactKeys(object, expected: generationAuditKeys),
              string(object, "id") == "ai-generation:\(request.requestId)",
              string(object, "schemaVersion") == "1.0.0",
              number(object, "entityVersion") == 1,
              string(object, "createdAt") == occurredAt,
              string(object, "updatedAt") == occurredAt,
              string(object, "goalId") == goal.id,
              string(object, "targetId") == roadmapVersion.id,
              string(object, "status") == "succeeded",
              string(object, "responsibility") == PlanningMockResponsibility.goalAnalysis.rawValue,
              string(object, "requestFingerprint") == request.requestFingerprint,
              string(object, "outputSchemaVersion") == "1.0.0",
              visibleString(object, "model"),
              visibleString(object, "promptVersion"),
              visibleString(object, "rawResponse"),
              visibleString(object, "startedAt"),
              visibleString(object, "completedAt"),
              providerRequestIDIsNilOrVisible(object),
              isNonNegativeInteger(number(object, "latencyMs")),
              number(object, "retryCount") == 0,
              case let .object(validationResult)? = object["validationResult"],
              exactKeys(validationResult, expected: validationResultKeys),
              boolean(validationResult, "ok") == true,
              emptyArray(validationResult, "errors"),
              string(validationResult, "knowledgeVersion") == "1.0.0",
              string(validationResult, "generationId") == request.requestId,
              let expectedCandidate = expectedGoalAnalysisCandidate(
                  goal: goal,
                  roadmapVersion: roadmapVersion,
                  roadmap: roadmap,
                  stages: stages
              ),
              object["parsedCandidate"] == expectedCandidate else {
            return false
        }
        return true
    }

    private static func validateInstallRoadmapComponents(
        aggregate: PlanningContractAggregate,
        goal: PlanningContractGoal,
        roadmapVersion: PlanningContractRoadmapVersion,
        roadmap: PlanningContractRoadmap,
        stages: [PlanningContractStage],
        occurredAt: String
    ) -> Bool {
        let expectedRoadmapID = "roadmap:\(goal.id)"
        let expectedVersionID = "roadmap-version:\(goal.id):1"
        guard aggregate.id == aggregate.goal.id,
              goal.id == aggregate.goal.id,
              goal.schemaVersion == aggregate.goal.schemaVersion,
              goal.entityVersion == aggregate.goal.entityVersion,
              goal.createdAt == aggregate.goal.createdAt,
              goal.originalText == aggregate.goal.originalText,
              goal.updatedAt == occurredAt,
              goal.deadline == aggregate.goal.deadline,
              goal.optionalContext == aggregate.goal.optionalContext,
              goal.status == .analyzing,
              goal.activeRoadmapVersionId == nil,
              [goal.originalText, goal.normalizedText, goal.successDefinition].allSatisfy(hasVisibleText),
              roadmapVersion.id == expectedVersionID,
              roadmapVersion.schemaVersion == "1.0.0",
              roadmapVersion.entityVersion == 1,
              roadmapVersion.createdAt == occurredAt,
              roadmapVersion.updatedAt == occurredAt,
              roadmapVersion.goalId == goal.id,
              roadmapVersion.roadmapId == expectedRoadmapID,
              roadmapVersion.parentVersionId == nil,
              roadmapVersion.changeReason == "initial_mock_generation",
              roadmapVersion.creationSource == "mock_fixture",
              roadmapVersion.confirmedAt == nil,
              roadmapVersion.isActive,
              exactKeys(roadmapVersion.snapshot, expected: snapshotKeys),
              case let .string(domain)? = roadmapVersion.snapshot["domain"],
              hasVisibleText(domain),
              case let .array(summaries)? = roadmapVersion.snapshot["summaryPath"],
              roadmap.id == expectedRoadmapID,
              roadmap.schemaVersion == "1.0.0",
              roadmap.entityVersion == 1,
              roadmap.createdAt == occurredAt,
              roadmap.updatedAt == occurredAt,
              roadmap.goalId == goal.id,
              roadmap.versionId == expectedVersionID,
              roadmap.status == .ready,
              isFiniteUnitInterval(roadmap.confidence),
              roadmap.warnings.allSatisfy(hasVisibleText),
              !(roadmap.confidence < 0.6 && roadmap.warnings.isEmpty),
              roadmap.tracks.isEmpty,
              roadmap.loop == nil,
              roadmap.activeStageId == nil,
              validateCanonicalStages(stages, roadmapID: expectedRoadmapID, occurredAt: occurredAt),
              validateCanonicalSummaryPath(summaries, stageIDs: Set(stages.map(\.id))) else {
            return false
        }
        return true
    }

    private static func validateCanonicalStages(
        _ stages: [PlanningContractStage],
        roadmapID: String,
        occurredAt: String
    ) -> Bool {
        guard (3...8).contains(stages.count),
              unique(stages.map(\.id)),
              stages.map(\.order).sorted() == Array(1...stages.count) else {
            return false
        }
        let stageIds = Set(stages.map(\.id))
        return stages.allSatisfy { stage in
            stage.schemaVersion == "1.0.0"
                && stage.entityVersion == 1
                && stage.createdAt == occurredAt
                && stage.updatedAt == occurredAt
                && stage.roadmapId == roadmapID
                && stage.status == .upcoming
                && [
                    stage.id, stage.title, stage.summary, stage.stateBefore,
                    stage.stateAfter, stage.goalContribution,
                ].allSatisfy(hasVisibleText)
                && !stage.entryEvidence.isEmpty
                && stage.entryEvidence.allSatisfy(hasVisibleText)
                && !stage.completionEvidence.isEmpty
                && stage.completionEvidence.allSatisfy(hasVisibleText)
                && stageIds.isSuperset(of: Set(stage.dependencyIds))
                && stageIds.isSuperset(of: Set(stage.parallelStageIds))
        }
    }

    private static func validateCanonicalSummaryPath(
        _ summaries: [PlanningJSONValue],
        stageIDs stageIds: Set<String>
    ) -> Bool {
        guard (3...6).contains(summaries.count),
              summaries.compactMap(summaryOrder).sorted() == Array(1...summaries.count) else {
            return false
        }
        var summaryIDs = Set<String>()
        return summaries.allSatisfy { summary in
            guard case let .object(object) = summary,
                  exactKeys(object, expected: summaryKeys),
                  let id = string(object, "id"),
                  let title = string(object, "title"),
                  let summaryText = string(object, "summary"),
                  let sourceStageIds = stringArray(object, "sourceStageIds"),
                  [id, title, summaryText].allSatisfy(hasVisibleText),
                  sourceStageIds.allSatisfy(hasVisibleText),
                  stageIds.isSuperset(of: Set(sourceStageIds)),
                  summaryIDs.insert(id).inserted else {
                return false
            }
            return true
        }
    }

    private static func summaryOrder(_ value: PlanningJSONValue) -> Int? {
        guard case let .object(object) = value,
              let order = number(object, "order"),
              order.isFinite,
              order >= 1,
              order <= Double(Int.max),
              order.rounded(.towardZero) == order else {
            return nil
        }
        return Int(order)
    }

    private static func stringArray(
        _ object: [String: PlanningJSONValue],
        _ key: String
    ) -> [String]? {
        guard case let .array(values)? = object[key] else { return nil }
        let strings = values.compactMap { value -> String? in
            guard case let .string(string) = value else { return nil }
            return string
        }
        return strings.count == values.count ? strings : nil
    }

    private static func isFiniteUnitInterval(_ value: Double) -> Bool {
        value.isFinite && (0...1).contains(value)
    }

    private static func expectedGoalAnalysisCandidate(
        goal: PlanningContractGoal,
        roadmapVersion: PlanningContractRoadmapVersion,
        roadmap: PlanningContractRoadmap,
        stages: [PlanningContractStage]
    ) -> PlanningJSONValue? {
        guard case let .string(domain)? = roadmapVersion.snapshot["domain"],
              case let .array(summaryPath)? = roadmapVersion.snapshot["summaryPath"] else {
            return nil
        }
        return .object([
            "responsibility": .string(PlanningMockResponsibility.goalAnalysis.rawValue),
            "originalText": .string(goal.originalText),
            "normalizedText": .string(goal.normalizedText),
            "successDefinition": .string(goal.successDefinition),
            "domain": .string(domain),
            "pathType": .string(roadmap.pathType.rawValue),
            "confidence": .number(roadmap.confidence),
            "warnings": .array(roadmap.warnings.map(PlanningJSONValue.string)),
            "stages": .array(stages.map { stage in
                .object([
                    "id": .string(stage.id),
                    "title": .string(stage.title),
                    "summary": .string(stage.summary),
                    "stateBefore": .string(stage.stateBefore),
                    "stateAfter": .string(stage.stateAfter),
                    "goalContribution": .string(stage.goalContribution),
                    "entryEvidence": .array(stage.entryEvidence.map(PlanningJSONValue.string)),
                    "completionEvidence": .array(stage.completionEvidence.map(PlanningJSONValue.string)),
                    "dependencyIds": .array(stage.dependencyIds.map(PlanningJSONValue.string)),
                    "parallelStageIds": .array(stage.parallelStageIds.map(PlanningJSONValue.string)),
                    "order": .number(Double(stage.order)),
                ])
            }),
            "summaryPath": .array(summaryPath),
        ])
    }

    private static func exactKeys(_ object: [String: PlanningJSONValue], expected: Set<String>) -> Bool {
        Set(object.keys) == expected
    }

    private static func string(_ object: [String: PlanningJSONValue], _ key: String) -> String? {
        guard case let .string(value)? = object[key] else { return nil }
        return value
    }

    private static func number(_ object: [String: PlanningJSONValue], _ key: String) -> Double? {
        guard case let .number(value)? = object[key] else { return nil }
        return value
    }

    private static func boolean(_ object: [String: PlanningJSONValue], _ key: String) -> Bool? {
        guard case let .boolean(value)? = object[key] else { return nil }
        return value
    }

    private static func emptyArray(_ object: [String: PlanningJSONValue], _ key: String) -> Bool {
        guard case let .array(value)? = object[key] else { return false }
        return value.isEmpty
    }

    private static func visibleString(_ object: [String: PlanningJSONValue], _ key: String) -> Bool {
        guard let value = string(object, key) else { return false }
        return hasVisibleText(value)
    }

    private static func providerRequestIDIsNilOrVisible(_ object: [String: PlanningJSONValue]) -> Bool {
        guard let value = object["providerRequestId"] else { return false }
        switch value {
        case .null: return true
        case let .string(providerRequestId): return isVisibleIdentifier(providerRequestId)
        default: return false
        }
    }

    private static func isNonNegativeInteger(_ value: Double?) -> Bool {
        guard let value else { return false }
        return value.isFinite && value >= 0 && value.rounded(.towardZero) == value
    }

    private static func isVisibleIdentifier(_ value: String) -> Bool {
        let scalars = value.unicodeScalars
        return !scalars.isEmpty && scalars.allSatisfy { scalar in
            !CharacterSet.whitespacesAndNewlines.contains(scalar)
                && !CharacterSet.controlCharacters.contains(scalar)
                && !isDefaultIgnorable(scalar)
        }
    }

    private static func hasVisibleText(_ value: String) -> Bool {
        let scalars = value.unicodeScalars
        return scalars.contains { scalar in
            !CharacterSet.whitespacesAndNewlines.contains(scalar)
                && !CharacterSet.controlCharacters.contains(scalar)
                && !isDefaultIgnorable(scalar)
        } && scalars.allSatisfy { !CharacterSet.controlCharacters.contains($0) }
    }

    private static func isDefaultIgnorable(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x00AD, 0x034F, 0x061C, 0x115F...0x1160, 0x17B4...0x17B5,
             0x180B...0x180F, 0x200B...0x200F, 0x202A...0x202E, 0x2060...0x206F,
             0x3164, 0xFE00...0xFE0F, 0xFEFF, 0xFFA0, 0xFFF0...0xFFF8,
             0x1BCA0...0x1BCA3, 0x1D173...0x1D17A, 0xE0000...0xE0FFF:
            return true
        default:
            return false
        }
    }

    private static func reject(_ code: String) -> PlanningMockDomainReductionResult {
        PlanningMockDomainReductionResult(accepted: false, code: code, transition: nil)
    }

    private static func unique(_ ids: [String]) -> Bool {
        !ids.contains(where: \.isEmpty) && Set(ids).count == ids.count
    }

    private static func value(_ json: PlanningJSONValue, _ key: String) -> String? {
        guard case let .object(object) = json,
              case let .string(value)? = object[key] else { return nil }
        return value
    }

    private static func replacingGoal(
        _ goal: PlanningContractGoal,
        status: PlanningGoalStatus,
        activeRoadmapVersionId: String?? = nil,
        updatedAt: String
    ) -> PlanningContractGoal {
        PlanningContractGoal(
            id: goal.id, schemaVersion: goal.schemaVersion, entityVersion: goal.entityVersion + 1,
            createdAt: goal.createdAt, updatedAt: updatedAt, originalText: goal.originalText,
            normalizedText: goal.normalizedText, successDefinition: goal.successDefinition,
            deadline: goal.deadline, optionalContext: goal.optionalContext, status: status,
            activeRoadmapVersionId: activeRoadmapVersionId ?? goal.activeRoadmapVersionId
        )
    }

    private static func replacingRoadmap(
        _ roadmap: PlanningContractRoadmap,
        activeStageId: String,
        status: PlanningRoadmapStatus,
        updatedAt: String
    ) -> PlanningContractRoadmap {
        PlanningContractRoadmap(
            id: roadmap.id, schemaVersion: roadmap.schemaVersion,
            entityVersion: roadmap.entityVersion + 1, createdAt: roadmap.createdAt,
            updatedAt: updatedAt, goalId: roadmap.goalId, versionId: roadmap.versionId,
            pathType: roadmap.pathType, status: status, confidence: roadmap.confidence,
            warnings: roadmap.warnings, tracks: roadmap.tracks, loop: roadmap.loop,
            activeStageId: activeStageId
        )
    }

    private static func replacingStage(
        _ stage: PlanningContractStage,
        status: PlanningStageStatus,
        updatedAt: String
    ) -> PlanningContractStage {
        PlanningContractStage(
            id: stage.id, schemaVersion: stage.schemaVersion,
            entityVersion: stage.entityVersion + 1, createdAt: stage.createdAt,
            updatedAt: updatedAt, roadmapId: stage.roadmapId, title: stage.title,
            summary: stage.summary, stateBefore: stage.stateBefore, stateAfter: stage.stateAfter,
            goalContribution: stage.goalContribution, entryEvidence: stage.entryEvidence,
            completionEvidence: stage.completionEvidence, dependencyIds: stage.dependencyIds,
            parallelStageIds: stage.parallelStageIds, status: status, order: stage.order
        )
    }

    private static func replacing(
        _ aggregate: PlanningContractAggregate,
        version: Int? = nil,
        goal: PlanningContractGoal? = nil,
        roadmapVersions: [PlanningContractRoadmapVersion]? = nil,
        roadmaps: [PlanningContractRoadmap]? = nil,
        stages: [PlanningContractStage]? = nil,
        quests: [PlanningContractQuest]? = nil,
        milestones: [PlanningContractMilestone]? = nil,
        steps: [PlanningContractStep]? = nil,
        positioningSessions: [PlanningContractPositioningSession]? = nil,
        aiGenerations: [PlanningJSONValue]? = nil,
        events: [PlanningJSONValue]? = nil,
        todayActionLinks: [PlanningJSONValue]? = nil,
        commandId: String? = nil
    ) -> PlanningContractAggregate {
        PlanningContractAggregate(
            id: aggregate.id, schemaVersion: aggregate.schemaVersion,
            aggregateVersion: version ?? aggregate.aggregateVersion,
            goal: goal ?? aggregate.goal,
            roadmapVersions: roadmapVersions ?? aggregate.roadmapVersions,
            roadmaps: roadmaps ?? aggregate.roadmaps,
            stages: stages ?? aggregate.stages,
            quests: quests ?? aggregate.quests,
            milestones: milestones ?? aggregate.milestones,
            steps: steps ?? aggregate.steps,
            positioningSessions: positioningSessions ?? aggregate.positioningSessions,
            aiGenerations: aiGenerations ?? aggregate.aiGenerations,
            userCorrections: aggregate.userCorrections,
            events: events ?? aggregate.events,
            todayActionLinks: todayActionLinks ?? aggregate.todayActionLinks,
            processedCommandIds: commandId.map { aggregate.processedCommandIds + [$0] }
                ?? aggregate.processedCommandIds
        )
    }
}
