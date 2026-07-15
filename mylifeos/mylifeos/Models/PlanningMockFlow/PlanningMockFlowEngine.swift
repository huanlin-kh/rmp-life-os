import Foundation

nonisolated enum PlanningMockFlowEngineEvent: Equatable, Sendable {
    case goalAnalysisReady(requestId: String, requestFingerprint: String)
    case positionFollowUpRequired(requestId: String, requestFingerprint: String)
    case positionConfirmed(requestId: String, requestFingerprint: String, currentStageId: String)
    case currentQuestConfirmed(requestId: String, requestFingerprint: String)
    case milestonesConfirmed(requestId: String, requestFingerprint: String)
    case stepsConfirmed(requestId: String, requestFingerprint: String, milestoneId: String)
    case todayLinkConfirmed(requestId: String, stepId: String)
    case requestFailed(requestId: String, requestFingerprint: String, error: PlanningMockFlowError)
    case responseStale(requestId: String, requestFingerprint: String)
}

nonisolated struct PlanningMockFlowTransitionResult: Equatable, Sendable {
    let accepted: Bool
    let code: String
    let state: PlanningMockFlowState
    let nextRoute: PlanningMockFlowRoute?
    let effects: [PlanningMockFlowEffect]
}

nonisolated enum PlanningMockFlowEngine {
    static func transition(
        state: PlanningMockFlowState,
        command: PlanningMockFlowCommand
    ) -> PlanningMockFlowTransitionResult {
        guard command.schemaVersion == "1.0.0", !command.commandId.isEmpty else {
            return reject(state, "INVALID_COMMAND")
        }
        guard !state.processedCommandIds.contains(command.commandId) else {
            return reject(state, "DUPLICATE_COMMAND")
        }
        guard allowedRoutes(command.type).contains(state.route) else {
            return reject(state, "COMMAND_NOT_ALLOWED")
        }
        if [.loading, .retrying].contains(state.status),
           ![.retryActiveRequest, .navigateBack, .resume].contains(command.type) {
            return reject(state, "FLOW_BUSY")
        }
        if ![.submitGoal, .resume, .navigateBack, .retryActiveRequest].contains(command.type),
           command.goalId == nil {
            return reject(state, "GOAL_REQUIRED")
        }

        switch command.type {
        case .submitGoal:
            let goalId = "goal:\(command.commandId)"
            let request = makeRequest(command, .goalAnalysis, goalId, nil)
            return accept(
                state,
                replace(state, status: .loading, activeRequest: .some(request), error: .some(nil), processedCommandId: command.commandId),
                [.createGoal(requestId: request.requestId), requestEffect(request)]
            )
        case .confirmGoalUnderstanding:
            guard let goalId = command.goalId else { return reject(state, "GOAL_REQUIRED") }
            let facts = replaceFacts(
                state.facts,
                goalUnderstandingConfirmed: true,
                hasStageSkeleton: true
            )
            return accept(
                state,
                replace(
                    state,
                    route: .stageSelection,
                    status: .content,
                    activeRequest: .some(nil),
                    facts: facts,
                    error: .some(nil),
                    processedCommandId: command.commandId
                ),
                [
                    .startPositioning(sessionId: "session:\(goalId)"),
                    .persistConfirmedAggregate(expectedStoredVersion: state.aggregateVersion ?? 0),
                ]
            )
        case .reinterpretGoal:
            guard let goalId = command.goalId else { return reject(state, "GOAL_REQUIRED") }
            let request = makeRequest(command, .goalAnalysis, goalId, nil)
            return accept(
                state,
                replace(state, status: .loading, activeRequest: .some(request), error: .some(nil), processedCommandId: command.commandId),
                [requestEffect(request)]
            )
        case .selectStage:
            guard let goalId = command.goalId else { return reject(state, "GOAL_REQUIRED") }
            let stageId = command.payload.objectValue?["stageId"]?.stringValue
            let request = makeRequest(command, .positioning, goalId, stageId)
            let facts = replaceFacts(state.facts, selectedStageId: .some(stageId))
            return accept(
                state,
                replace(state, status: .loading, activeRequest: .some(request), facts: facts, error: .some(nil), processedCommandId: command.commandId),
                [.requestPositionResolution(requestId: request.requestId, sessionId: "session:\(goalId)")]
            )
        case .answerPositionFollowUp:
            guard let goalId = command.goalId else { return reject(state, "GOAL_REQUIRED") }
            let request = makeRequest(command, .positioning, goalId, state.facts.selectedStageId)
            return accept(
                state,
                replace(state, status: .loading, activeRequest: .some(request), error: .some(nil), processedCommandId: command.commandId),
                [.requestPositionResolution(requestId: request.requestId, sessionId: "session:\(goalId)")]
            )
        case .retryActiveRequest:
            return retry(state, command)
        case .enterCurrentQuest:
            guard state.facts.hasCurrentQuest == true else {
                return reject(state, "CURRENT_QUEST_REQUIRED")
            }
            guard let goalId = command.goalId,
                  let questId = command.payload.objectValue?["questId"]?.stringValue else {
                return reject(state, "INVALID_COMMAND")
            }
            let request = makeRequest(command, .milestones, goalId, questId)
            return accept(
                state,
                replace(state, status: .loading, activeRequest: .some(request), error: .some(nil), processedCommandId: command.commandId),
                [requestEffect(request)]
            )
        case .openMilestone:
            guard state.facts.hasMilestones == true else {
                return reject(state, "MILESTONES_REQUIRED")
            }
            guard let goalId = command.goalId,
                  let milestoneId = command.payload.objectValue?["milestoneId"]?.stringValue else {
                return reject(state, "INVALID_COMMAND")
            }
            let request = makeRequest(command, .steps, goalId, milestoneId)
            let facts = replaceFacts(state.facts, openedMilestoneId: .some(milestoneId))
            return accept(
                state,
                replace(state, status: .loading, activeRequest: .some(request), facts: facts, error: .some(nil), processedCommandId: command.commandId),
                [requestEffect(request)]
            )
        case .addStepToToday:
            guard state.facts.hasOpenedMilestoneSteps == true else {
                return reject(state, "STEPS_REQUIRED")
            }
            guard let stepId = command.payload.objectValue?["stepId"]?.stringValue else {
                return reject(state, "INVALID_COMMAND")
            }
            return accept(
                state,
                replace(state, status: .loading, error: .some(nil), processedCommandId: command.commandId),
                [.linkMockTodayAction(requestId: "request:\(command.commandId):today_link", stepId: stepId)]
            )
        case .navigateBack:
            guard let route = backRoute(state.route) else { return reject(state, "BACK_NOT_AVAILABLE") }
            return accept(
                state,
                replace(
                    state,
                    route: route,
                    status: .content,
                    activeRequest: .some(nil),
                    presentationBackStack: state.presentationBackStack + [state.route],
                    error: .some(nil),
                    processedCommandId: command.commandId
                ),
                []
            )
        case .resume:
            let route = resumeRoute(state.facts)
            let hasRecoveredRequest = state.activeRequest != nil
            return accept(
                state,
                replace(
                    state,
                    route: route,
                    status: hasRecoveredRequest ? .stale : .content,
                    error: .some(hasRecoveredRequest ? staleError() : nil),
                    processedCommandId: command.commandId
                ),
                []
            )
        }
    }

    static func apply(
        state: PlanningMockFlowState,
        event: PlanningMockFlowEngineEvent
    ) -> PlanningMockFlowTransitionResult {
        if case let .todayLinkConfirmed(requestId, _) = event {
            guard state.status == .loading else { return reject(state, "EVENT_NOT_ALLOWED") }
            guard let commandId = state.processedCommandIds.last,
                  requestId == "request:\(commandId):today_link" else {
                return reject(state, "STALE_EVENT")
            }
            let facts = replaceFacts(state.facts, hasTodayActionLink: true)
            return accept(
                state,
                replace(state, route: .todayAction, status: .content, activeRequest: .some(nil), facts: facts, error: .some(nil)),
                []
            )
        }

        let identity = eventIdentity(event)
        guard state.activeRequest?.requestId == identity.requestId,
              state.activeRequest?.requestFingerprint == identity.fingerprint else {
            return reject(state, "STALE_EVENT")
        }

        switch event {
        case .goalAnalysisReady:
            let facts = replaceFacts(state.facts, hasGoal: true, hasGoalUnderstanding: true, hasStageSkeleton: true)
            return accept(state, replace(state, route: .goalUnderstanding, status: .content, activeRequest: .some(nil), facts: facts, error: .some(nil)), [])
        case .positionFollowUpRequired:
            let facts = replaceFacts(state.facts, positioningStatus: "awaiting_follow_up")
            return accept(state, replace(state, route: .positionFollowUp, status: .content, activeRequest: .some(nil), facts: facts, error: .some(nil)), [])
        case let .positionConfirmed(requestId, _, currentStageId):
            guard let active = state.activeRequest else { return reject(state, "STALE_EVENT") }
            let request = PlanningMockRequestMetadata(
                requestId: "request:\(requestId):current_quest",
                requestFingerprint: fingerprint(active.goalId, state.aggregateVersion, .currentQuest, currentStageId, requestId),
                responsibility: .currentQuest,
                goalId: active.goalId,
                targetId: currentStageId,
                issuedAt: active.issuedAt
            )
            let facts = replaceFacts(
                state.facts,
                selectedStageId: .some(currentStageId),
                positioningStatus: "confirmed",
                questGenerationStatus: "running"
            )
            return accept(
                state,
                replace(state, route: .questGeneration, status: .loading, activeRequest: .some(request), facts: facts, error: .some(nil)),
                [requestEffect(request), .waitForMinimumTransition(milliseconds: 3000)]
            )
        case .currentQuestConfirmed:
            guard state.facts.positioningStatus == "confirmed" else {
                return reject(state, "POSITIONING_REQUIRED")
            }
            guard state.facts.hasCurrentQuest != true else {
                return reject(state, "CURRENT_QUEST_EXISTS")
            }
            let facts = replaceFacts(state.facts, questGenerationStatus: "confirmed", hasCurrentQuest: true)
            return accept(state, replace(state, route: .currentQuest, status: .content, activeRequest: .some(nil), facts: facts, error: .some(nil)), [])
        case .milestonesConfirmed:
            guard state.facts.hasCurrentQuest == true else {
                return reject(state, "CURRENT_QUEST_REQUIRED")
            }
            let facts = replaceFacts(state.facts, hasMilestones: true)
            return accept(state, replace(state, route: .milestones, status: .content, activeRequest: .some(nil), facts: facts, error: .some(nil)), [])
        case let .stepsConfirmed(_, _, milestoneId):
            guard state.facts.openedMilestoneId == milestoneId else {
                return reject(state, "STEP_SCOPE_MISMATCH")
            }
            let facts = replaceFacts(state.facts, openedMilestoneId: .some(milestoneId), hasOpenedMilestoneSteps: true)
            return accept(state, replace(state, route: .steps, status: .content, activeRequest: .some(nil), facts: facts, error: .some(nil)), [])
        case let .requestFailed(_, _, error):
            return accept(state, replace(state, status: .failed, error: .some(error)), [])
        case .responseStale:
            return accept(state, replace(state, status: .stale, error: .some(staleError())), [])
        case .todayLinkConfirmed:
            return reject(state, "UNREACHABLE_EVENT")
        }
    }

    private static func retry(
        _ state: PlanningMockFlowState,
        _ command: PlanningMockFlowCommand
    ) -> PlanningMockFlowTransitionResult {
        guard let active = state.activeRequest else { return reject(state, "NO_ACTIVE_REQUEST") }
        let request = PlanningMockRequestMetadata(
            requestId: "request:\(command.commandId):\(active.responsibility.rawValue)",
            requestFingerprint: fingerprint(active.goalId, state.aggregateVersion, active.responsibility, active.targetId, command.commandId),
            responsibility: active.responsibility,
            goalId: active.goalId,
            targetId: active.targetId,
            issuedAt: command.occurredAt
        )
        var effects = [requestEffect(request)]
        if request.responsibility == .currentQuest {
            effects.append(.waitForMinimumTransition(milliseconds: 3000))
        }
        return accept(
            state,
            replace(state, status: .retrying, activeRequest: .some(request), error: .some(nil), processedCommandId: command.commandId),
            effects
        )
    }

    private static func requestEffect(_ request: PlanningMockRequestMetadata) -> PlanningMockFlowEffect {
        switch request.responsibility {
        case .goalAnalysis:
            .requestGoalAnalysis(requestId: request.requestId, requestFingerprint: request.requestFingerprint)
        case .positioning:
            .requestPositionResolution(requestId: request.requestId, sessionId: "session:\(request.goalId)")
        case .currentQuest:
            .requestCurrentQuest(requestId: request.requestId, requestFingerprint: request.requestFingerprint)
        case .milestones:
            .requestMilestones(requestId: request.requestId, questId: request.targetId ?? "")
        case .steps:
            .requestSteps(requestId: request.requestId, milestoneId: request.targetId ?? "")
        }
    }

    private static func makeRequest(
        _ command: PlanningMockFlowCommand,
        _ responsibility: PlanningMockResponsibility,
        _ goalId: String,
        _ targetId: String?
    ) -> PlanningMockRequestMetadata {
        PlanningMockRequestMetadata(
            requestId: "request:\(command.commandId):\(responsibility.rawValue)",
            requestFingerprint: fingerprint(goalId, command.expectedAggregateVersion, responsibility, targetId, command.commandId),
            responsibility: responsibility,
            goalId: goalId,
            targetId: targetId,
            issuedAt: command.occurredAt
        )
    }

    private static func fingerprint(
        _ goalId: String,
        _ aggregateVersion: Int?,
        _ responsibility: PlanningMockResponsibility,
        _ targetId: String?,
        _ seed: String
    ) -> String {
        ["flow-v1", goalId, aggregateVersion.map(String.init) ?? "new", responsibility.rawValue, targetId ?? "goal", seed]
            .joined(separator: "|")
    }

    private static func replace(
        _ state: PlanningMockFlowState,
        route: PlanningMockFlowRoute? = nil,
        status: PlanningMockFlowStatus? = nil,
        activeRequest: PlanningMockRequestMetadata?? = nil,
        facts: PlanningMockFlowFacts? = nil,
        presentationBackStack: [PlanningMockFlowRoute]? = nil,
        error: PlanningMockFlowError?? = nil,
        processedCommandId: String? = nil
    ) -> PlanningMockFlowState {
        PlanningMockFlowState(
            schemaVersion: state.schemaVersion,
            route: route ?? state.route,
            status: status ?? state.status,
            aggregateVersion: state.aggregateVersion,
            presentationBackStack: presentationBackStack ?? state.presentationBackStack,
            activeRequest: activeRequest ?? state.activeRequest,
            processedCommandIds: processedCommandId.map { state.processedCommandIds + [$0] } ?? state.processedCommandIds,
            facts: facts ?? state.facts,
            error: error ?? state.error
        )
    }

    private static func replaceFacts(
        _ facts: PlanningMockFlowFacts,
        hasGoal: Bool? = nil,
        hasGoalUnderstanding: Bool? = nil,
        goalUnderstandingConfirmed: Bool? = nil,
        hasStageSkeleton: Bool? = nil,
        selectedStageId: String?? = nil,
        positioningStatus: String? = nil,
        questGenerationStatus: String? = nil,
        hasCurrentQuest: Bool? = nil,
        hasMilestones: Bool? = nil,
        openedMilestoneId: String?? = nil,
        hasOpenedMilestoneSteps: Bool? = nil,
        hasTodayActionLink: Bool? = nil
    ) -> PlanningMockFlowFacts {
        PlanningMockFlowFacts(
            hasGoal: hasGoal ?? facts.hasGoal,
            hasGoalUnderstanding: hasGoalUnderstanding ?? facts.hasGoalUnderstanding,
            goalUnderstandingConfirmed: goalUnderstandingConfirmed ?? facts.goalUnderstandingConfirmed,
            hasStageSkeleton: hasStageSkeleton ?? facts.hasStageSkeleton,
            selectedStageId: selectedStageId ?? facts.selectedStageId,
            positioningStatus: positioningStatus ?? facts.positioningStatus,
            questGenerationStatus: questGenerationStatus ?? facts.questGenerationStatus,
            hasCurrentQuest: hasCurrentQuest ?? facts.hasCurrentQuest,
            hasMilestones: hasMilestones ?? facts.hasMilestones,
            openedMilestoneId: openedMilestoneId ?? facts.openedMilestoneId,
            hasOpenedMilestoneSteps: hasOpenedMilestoneSteps ?? facts.hasOpenedMilestoneSteps,
            hasTodayActionLink: hasTodayActionLink ?? facts.hasTodayActionLink
        )
    }

    private static func accept(
        _ previous: PlanningMockFlowState,
        _ state: PlanningMockFlowState,
        _ effects: [PlanningMockFlowEffect]
    ) -> PlanningMockFlowTransitionResult {
        PlanningMockFlowTransitionResult(
            accepted: true,
            code: "OK",
            state: state,
            nextRoute: previous.route == state.route ? nil : state.route,
            effects: effects
        )
    }

    private static func reject(
        _ state: PlanningMockFlowState,
        _ code: String
    ) -> PlanningMockFlowTransitionResult {
        PlanningMockFlowTransitionResult(accepted: false, code: code, state: state, nextRoute: nil, effects: [])
    }

    private static func eventIdentity(_ event: PlanningMockFlowEngineEvent) -> (requestId: String, fingerprint: String) {
        switch event {
        case let .goalAnalysisReady(requestId, fingerprint),
             let .positionFollowUpRequired(requestId, fingerprint),
             let .positionConfirmed(requestId, fingerprint, _),
             let .currentQuestConfirmed(requestId, fingerprint),
             let .milestonesConfirmed(requestId, fingerprint),
             let .stepsConfirmed(requestId, fingerprint, _),
             let .requestFailed(requestId, fingerprint, _),
             let .responseStale(requestId, fingerprint):
            (requestId, fingerprint)
        case let .todayLinkConfirmed(requestId, _):
            (requestId, "")
        }
    }

    private static func allowedRoutes(_ type: PlanningMockFlowCommandType) -> Set<PlanningMockFlowRoute> {
        switch type {
        case .submitGoal: [.goalInput]
        case .confirmGoalUnderstanding, .reinterpretGoal: [.goalUnderstanding]
        case .selectStage: [.stageSelection]
        case .answerPositionFollowUp: [.positionFollowUp]
        case .enterCurrentQuest: [.currentQuest]
        case .openMilestone: [.milestones]
        case .addStepToToday: [.steps, .todayAction]
        case .navigateBack: [.goalUnderstanding, .stageSelection, .positionFollowUp, .questGeneration, .currentQuest, .milestones, .steps, .todayAction]
        case .retryActiveRequest, .resume: Set(PlanningMockFlowRoute.allCases)
        }
    }

    private static func backRoute(_ route: PlanningMockFlowRoute) -> PlanningMockFlowRoute? {
        switch route {
        case .goalInput: nil
        case .goalUnderstanding: .goalInput
        case .stageSelection: .goalUnderstanding
        case .positionFollowUp, .questGeneration, .currentQuest: .stageSelection
        case .milestones: .currentQuest
        case .steps: .milestones
        case .todayAction: .steps
        }
    }

    private static func resumeRoute(_ facts: PlanningMockFlowFacts) -> PlanningMockFlowRoute {
        guard facts.hasGoal == true, facts.hasGoalUnderstanding == true else { return .goalInput }
        guard facts.goalUnderstandingConfirmed == true, facts.hasStageSkeleton == true else { return .goalUnderstanding }
        guard facts.selectedStageId != nil else { return .stageSelection }
        if facts.positioningStatus == "awaiting_follow_up" { return .positionFollowUp }
        guard facts.positioningStatus == "confirmed" else { return .stageSelection }
        guard facts.questGenerationStatus == "confirmed", facts.hasCurrentQuest == true else { return .questGeneration }
        guard facts.hasMilestones == true else { return .currentQuest }
        guard facts.openedMilestoneId != nil, facts.hasOpenedMilestoneSteps == true else { return .milestones }
        return facts.hasTodayActionLink == true ? .todayAction : .steps
    }

    private static func staleError() -> PlanningMockFlowError {
        PlanningMockFlowError(code: .staleResponse, message: "请求已过期，请重试。", retryable: true)
    }
}

private extension PlanningJSONValue {
    nonisolated var objectValue: [String: PlanningJSONValue]? {
        guard case let .object(value) = self else { return nil }
        return value
    }

    nonisolated var stringValue: String? {
        guard case let .string(value) = self else { return nil }
        return value
    }
}

private extension PlanningMockFlowRoute {
    nonisolated static var allCases: [PlanningMockFlowRoute] {
        [.goalInput, .goalUnderstanding, .stageSelection, .positionFollowUp, .questGeneration, .currentQuest, .milestones, .steps, .todayAction]
    }
}
