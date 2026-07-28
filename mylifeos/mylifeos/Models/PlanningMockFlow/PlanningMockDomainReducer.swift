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
        generationAudit: PlanningJSONValue?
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
                aiGenerations: generationAudit.map { aggregate.aiGenerations + [$0] },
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
