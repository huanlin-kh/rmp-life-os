import Foundation

nonisolated enum PlanningMockFlowPresenter {
    static func present(
        state: PlanningMockFlowState,
        aggregate: PlanningContractAggregate?,
        goalInput: PlanningMockScenarioGoalInput
    ) throws -> PlanningMockFlowViewState {
        let presentation: PlanningMockFlowPresentation
        switch state.route {
        case .goalInput:
            presentation = .goalInput(PlanningMockGoalInputPresentation(
                route: .goalInput,
                initialGoal: goalInput.goal,
                initialDeadline: goalInput.deadline,
                optionalContext: goalInput.optionalContext,
                canSubmit: state.status != .loading
            ))
        case .goalUnderstanding:
            guard let aggregate,
                  let snapshot = aggregate.roadmapVersions.last?.snapshot,
                  case let .array(summaryValues)? = snapshot["summaryPath"] else {
                throw PlanningMockRuntimeError.invalidPresentation
            }
            let summaries = try summaryValues.map(summaryNode)
            presentation = .goalUnderstanding(PlanningMockGoalUnderstandingPresentation(
                route: .goalUnderstanding,
                originalGoal: aggregate.goal.originalText,
                normalizedGoal: aggregate.goal.normalizedText,
                successDefinition: aggregate.goal.successDefinition,
                summaryPath: summaries,
                warnings: aggregate.roadmaps.last?.warnings ?? []
            ))
        case .stageSelection:
            guard let aggregate, !aggregate.stages.isEmpty else {
                throw PlanningMockRuntimeError.invalidPresentation
            }
            presentation = .stageSelection(PlanningMockStageSelectionPresentation(
                route: .stageSelection,
                stages: aggregate.stages.sorted(by: { $0.order < $1.order }).map {
                    PlanningMockStageOption(
                        id: $0.id, title: $0.title,
                        evidenceDescription: $0.completionEvidence.joined(separator: "；")
                    )
                },
                noneOptionLabel: "以上都不是"
            ))
        case .positionFollowUp:
            guard let aggregate,
                  let object = aggregate.aiGenerations.last,
                  case let .object(values) = object,
                  case let .string(questionId)? = values["questionId"],
                  case let .string(prompt)? = values["prompt"],
                  case let .array(optionValues)? = values["options"] else {
                throw PlanningMockRuntimeError.invalidPresentation
            }
            presentation = .positionFollowUp(PlanningMockPositionFollowUpPresentation(
                route: .positionFollowUp,
                questionId: questionId,
                prompt: prompt,
                options: try optionValues.map(choice),
                questionNumber: 1,
                maximumQuestions: 3
            ))
        case .questGeneration:
            guard let request = state.activeRequest else {
                throw PlanningMockRuntimeError.invalidPresentation
            }
            presentation = .questGeneration(PlanningMockQuestGenerationPresentation(
                route: .questGeneration,
                title: "正在生成当前关卡",
                requestId: request.requestId,
                minimumDurationMilliseconds: 3000
            ))
        case .currentQuest:
            guard let quest = aggregate?.quests.first(where: { $0.status == .active }) else {
                throw PlanningMockRuntimeError.invalidPresentation
            }
            presentation = .currentQuest(PlanningMockCurrentQuestPresentation(
                route: .currentQuest,
                quest: PlanningMockQuestDisplay(
                    id: quest.id, title: quest.title, objective: quest.objective,
                    whyNow: quest.whyNow, estimatedEffort: quest.estimatedEffort,
                    completionCriteria: quest.completionCriteria
                )
            ))
        case .milestones:
            guard let aggregate,
                  let quest = aggregate.quests.first(where: { $0.status == .active }),
                  !aggregate.milestones.isEmpty else {
                throw PlanningMockRuntimeError.invalidPresentation
            }
            presentation = .milestones(PlanningMockMilestonesPresentation(
                route: .milestones,
                questId: quest.id,
                milestones: aggregate.milestones.filter { $0.questId == quest.id }
                    .sorted(by: { $0.order < $1.order })
                    .map {
                        PlanningMockMilestoneDisplay(
                            id: $0.id, title: $0.title, objective: $0.objective,
                            completionEvidence: $0.completionEvidence
                        )
                    }
            ))
        case .steps:
            guard let aggregate,
                  let milestoneId = state.facts.openedMilestoneId else {
                throw PlanningMockRuntimeError.invalidPresentation
            }
            let steps = aggregate.steps.filter { $0.milestoneId == milestoneId }
            guard !steps.isEmpty else { throw PlanningMockRuntimeError.invalidPresentation }
            presentation = .steps(PlanningMockStepsPresentation(
                route: .steps,
                milestoneId: milestoneId,
                steps: steps.sorted(by: { $0.order < $1.order }).map {
                    PlanningMockStepDisplay(
                        id: $0.id, title: $0.title, instruction: $0.instruction,
                        completionCriterion: $0.completionCriterion,
                        estimatedMinutes: $0.estimatedMinutes, order: $0.order,
                        isRecommended: $0.isRecommended
                    )
                }
            ))
        case .todayAction:
            guard let aggregate,
                  let stepId = aggregate.todayActionLinks.last.flatMap({ jsonString($0, "stepId") }),
                  let step = aggregate.steps.first(where: { $0.id == stepId }) else {
                throw PlanningMockRuntimeError.invalidPresentation
            }
            let linkValue = aggregate.todayActionLinks.last
            let link = linkValue.flatMap { value -> PlanningMockTodayLink? in
                guard let taskItemId = jsonString(value, "taskItemId"),
                      let linkedAt = jsonString(value, "linkedAt") else { return nil }
                return PlanningMockTodayLink(taskItemId: taskItemId, linkedAt: linkedAt)
            }
            presentation = .todayAction(PlanningMockTodayActionPresentation(
                route: .todayAction,
                step: PlanningMockTodayStep(id: step.id, title: step.title),
                link: link,
                canAdd: link == nil
            ))
        }
        return PlanningMockFlowViewState(
            schemaVersion: state.schemaVersion,
            route: state.route,
            status: state.status,
            aggregateVersion: aggregate?.aggregateVersion,
            presentation: presentation,
            error: state.error
        )
    }

    private static func summaryNode(_ value: PlanningJSONValue) throws -> PlanningMockSummaryNode {
        guard case let .object(values) = value,
              case let .string(id)? = values["id"],
              case let .string(title)? = values["title"],
              case let .string(summary)? = values["summary"] else {
            throw PlanningMockRuntimeError.invalidPresentation
        }
        return PlanningMockSummaryNode(id: id, title: title, summary: summary)
    }

    private static func choice(_ value: PlanningJSONValue) throws -> PlanningMockChoice {
        guard case let .object(values) = value,
              case let .string(id)? = values["id"],
              case let .string(label)? = values["label"] else {
            throw PlanningMockRuntimeError.invalidPresentation
        }
        return PlanningMockChoice(id: id, label: label)
    }

    private static func jsonString(_ value: PlanningJSONValue, _ key: String) -> String? {
        guard case let .object(values) = value,
              case let .string(result)? = values[key] else { return nil }
        return result
    }
}
