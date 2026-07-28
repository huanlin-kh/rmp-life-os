import Foundation

nonisolated enum PlanningMockFlowRoute: String, Codable, Equatable, Sendable {
    case goalInput = "goal_input"
    case goalUnderstanding = "goal_understanding"
    case stageSelection = "stage_selection"
    case positionFollowUp = "position_follow_up"
    case questGeneration = "quest_generation"
    case currentQuest = "current_quest"
    case milestones
    case steps
    case todayAction = "today_action"
}

nonisolated enum PlanningMockFlowStatus: String, Codable, Equatable, Sendable {
    case idle, loading, content, empty, failed, retrying, stale
}

nonisolated enum PlanningMockFlowErrorCode: String, Codable, Equatable, Sendable {
    case emptyResult = "EMPTY_RESULT"
    case invalidCandidate = "INVALID_CANDIDATE"
    case timedOut = "TIMED_OUT"
    case staleResponse = "STALE_RESPONSE"
    case saveFailed = "SAVE_FAILED"
    case notFound = "NOT_FOUND"
}

nonisolated struct PlanningMockFlowError: Codable, Equatable, Sendable {
    let code: PlanningMockFlowErrorCode
    let message: String
    let retryable: Bool
}

nonisolated enum PlanningMockFlowCommandType: String, Codable, Equatable, Sendable {
    case submitGoal = "submit_goal"
    case confirmGoalUnderstanding = "confirm_goal_understanding"
    case reinterpretGoal = "reinterpret_goal"
    case selectStage = "select_stage"
    case answerPositionFollowUp = "answer_position_follow_up"
    case retryActiveRequest = "retry_active_request"
    case enterCurrentQuest = "enter_current_quest"
    case openMilestone = "open_milestone"
    case addStepToToday = "add_step_to_today"
    case navigateBack = "navigate_back"
    case resume
}

nonisolated struct PlanningMockFlowCommand: Codable, Equatable, Sendable {
    let schemaVersion: String
    let commandId: String
    let goalId: String?
    let expectedAggregateVersion: Int?
    let occurredAt: String
    let type: PlanningMockFlowCommandType
    let payload: PlanningJSONValue
}

nonisolated enum PlanningMockResponsibility: String, Codable, Equatable, Sendable {
    case goalAnalysis = "goal_analysis"
    case positioning
    case currentQuest = "current_quest"
    case milestones
    case steps
}

nonisolated struct PlanningMockRequestMetadata: Codable, Equatable, Sendable {
    let requestId: String
    let requestFingerprint: String
    let responsibility: PlanningMockResponsibility
    let goalId: String
    let targetId: String?
    let issuedAt: String
}

nonisolated struct PlanningMockFlowFacts: Codable, Equatable, Sendable {
    let hasGoal: Bool?
    let hasGoalUnderstanding: Bool?
    let goalUnderstandingConfirmed: Bool?
    let hasStageSkeleton: Bool?
    let selectedStageId: String?
    let positioningStatus: String?
    let questGenerationStatus: String?
    let hasCurrentQuest: Bool?
    let hasMilestones: Bool?
    let openedMilestoneId: String?
    let hasOpenedMilestoneSteps: Bool?
    let hasTodayActionLink: Bool?
}

nonisolated struct PlanningMockFlowState: Codable, Equatable, Sendable {
    let schemaVersion: String
    let route: PlanningMockFlowRoute
    let status: PlanningMockFlowStatus
    let aggregateVersion: Int?
    let presentationBackStack: [PlanningMockFlowRoute]
    let activeRequest: PlanningMockRequestMetadata?
    let processedCommandIds: [String]
    let facts: PlanningMockFlowFacts
    let error: PlanningMockFlowError?
}

nonisolated enum PlanningMockFlowEffect: Codable, Equatable, Sendable {
    case createGoal(requestId: String)
    case requestGoalAnalysis(requestId: String, requestFingerprint: String)
    case startPositioning(sessionId: String)
    case requestPositionResolution(requestId: String, sessionId: String)
    case requestCurrentQuest(requestId: String, requestFingerprint: String)
    case waitForMinimumTransition(milliseconds: Int)
    case requestMilestones(requestId: String, questId: String)
    case requestSteps(requestId: String, milestoneId: String)
    case linkMockTodayAction(requestId: String, stepId: String)
    case persistConfirmedAggregate(expectedStoredVersion: Int)

    private enum EffectType: String, Codable {
        case createGoal = "create_goal"
        case requestGoalAnalysis = "request_goal_analysis"
        case startPositioning = "start_positioning"
        case requestPositionResolution = "request_position_resolution"
        case requestCurrentQuest = "request_current_quest"
        case waitForMinimumTransition = "wait_for_minimum_transition"
        case requestMilestones = "request_milestones"
        case requestSteps = "request_steps"
        case linkMockTodayAction = "link_mock_today_action"
        case persistConfirmedAggregate = "persist_confirmed_aggregate"
    }

    private enum CodingKeys: String, CodingKey {
        case type, requestId, requestFingerprint, sessionId, milliseconds
        case questId, milestoneId, stepId, expectedStoredVersion
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(EffectType.self, forKey: .type) {
        case .createGoal:
            self = .createGoal(requestId: try container.decode(String.self, forKey: .requestId))
        case .requestGoalAnalysis:
            self = .requestGoalAnalysis(
                requestId: try container.decode(String.self, forKey: .requestId),
                requestFingerprint: try container.decode(String.self, forKey: .requestFingerprint)
            )
        case .startPositioning:
            self = .startPositioning(sessionId: try container.decode(String.self, forKey: .sessionId))
        case .requestPositionResolution:
            self = .requestPositionResolution(
                requestId: try container.decode(String.self, forKey: .requestId),
                sessionId: try container.decode(String.self, forKey: .sessionId)
            )
        case .requestCurrentQuest:
            self = .requestCurrentQuest(
                requestId: try container.decode(String.self, forKey: .requestId),
                requestFingerprint: try container.decode(String.self, forKey: .requestFingerprint)
            )
        case .waitForMinimumTransition:
            self = .waitForMinimumTransition(milliseconds: try container.decode(Int.self, forKey: .milliseconds))
        case .requestMilestones:
            self = .requestMilestones(
                requestId: try container.decode(String.self, forKey: .requestId),
                questId: try container.decode(String.self, forKey: .questId)
            )
        case .requestSteps:
            self = .requestSteps(
                requestId: try container.decode(String.self, forKey: .requestId),
                milestoneId: try container.decode(String.self, forKey: .milestoneId)
            )
        case .linkMockTodayAction:
            self = .linkMockTodayAction(
                requestId: try container.decode(String.self, forKey: .requestId),
                stepId: try container.decode(String.self, forKey: .stepId)
            )
        case .persistConfirmedAggregate:
            self = .persistConfirmedAggregate(
                expectedStoredVersion: try container.decode(Int.self, forKey: .expectedStoredVersion)
            )
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .createGoal(requestId):
            try container.encode(EffectType.createGoal, forKey: .type)
            try container.encode(requestId, forKey: .requestId)
        case let .requestGoalAnalysis(requestId, requestFingerprint):
            try container.encode(EffectType.requestGoalAnalysis, forKey: .type)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(requestFingerprint, forKey: .requestFingerprint)
        case let .startPositioning(sessionId):
            try container.encode(EffectType.startPositioning, forKey: .type)
            try container.encode(sessionId, forKey: .sessionId)
        case let .requestPositionResolution(requestId, sessionId):
            try container.encode(EffectType.requestPositionResolution, forKey: .type)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(sessionId, forKey: .sessionId)
        case let .requestCurrentQuest(requestId, requestFingerprint):
            try container.encode(EffectType.requestCurrentQuest, forKey: .type)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(requestFingerprint, forKey: .requestFingerprint)
        case let .waitForMinimumTransition(milliseconds):
            try container.encode(EffectType.waitForMinimumTransition, forKey: .type)
            try container.encode(milliseconds, forKey: .milliseconds)
        case let .requestMilestones(requestId, questId):
            try container.encode(EffectType.requestMilestones, forKey: .type)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(questId, forKey: .questId)
        case let .requestSteps(requestId, milestoneId):
            try container.encode(EffectType.requestSteps, forKey: .type)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(milestoneId, forKey: .milestoneId)
        case let .linkMockTodayAction(requestId, stepId):
            try container.encode(EffectType.linkMockTodayAction, forKey: .type)
            try container.encode(requestId, forKey: .requestId)
            try container.encode(stepId, forKey: .stepId)
        case let .persistConfirmedAggregate(expectedStoredVersion):
            try container.encode(EffectType.persistConfirmedAggregate, forKey: .type)
            try container.encode(expectedStoredVersion, forKey: .expectedStoredVersion)
        }
    }
}

nonisolated struct PlanningMockSummaryNode: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let summary: String
}

nonisolated struct PlanningMockStageOption: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let evidenceDescription: String
}

nonisolated struct PlanningMockChoice: Codable, Equatable, Sendable {
    let id: String
    let label: String
}

nonisolated struct PlanningMockQuestDisplay: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let objective: String
    let whyNow: String
    let estimatedEffort: String
    let completionCriteria: [String]
}

nonisolated struct PlanningMockMilestoneDisplay: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let objective: String
    let completionEvidence: [String]
}

nonisolated struct PlanningMockStepDisplay: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let instruction: String
    let completionCriterion: String
    let estimatedMinutes: Int
    let order: Int
    let isRecommended: Bool
}

nonisolated struct PlanningMockGoalInputPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let initialGoal: String
    let initialDeadline: String
    let optionalContext: String?
    let canSubmit: Bool
}

nonisolated struct PlanningMockGoalUnderstandingPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let originalGoal: String
    let normalizedGoal: String
    let successDefinition: String
    let summaryPath: [PlanningMockSummaryNode]
    let warnings: [String]
}

nonisolated struct PlanningMockStageSelectionPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let stages: [PlanningMockStageOption]
    let noneOptionLabel: String
}

nonisolated struct PlanningMockPositionFollowUpPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let questionId: String
    let prompt: String
    let options: [PlanningMockChoice]
    let questionNumber: Int
    let maximumQuestions: Int
}

nonisolated struct PlanningMockQuestGenerationPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let title: String
    let requestId: String
    let minimumDurationMilliseconds: Int
}

nonisolated struct PlanningMockCurrentQuestPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let quest: PlanningMockQuestDisplay
}

nonisolated struct PlanningMockMilestonesPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let questId: String
    let milestones: [PlanningMockMilestoneDisplay]
}

nonisolated struct PlanningMockStepsPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let milestoneId: String
    let steps: [PlanningMockStepDisplay]
}

nonisolated struct PlanningMockTodayStep: Codable, Equatable, Sendable {
    let id: String
    let title: String
}

nonisolated struct PlanningMockTodayLink: Codable, Equatable, Sendable {
    let taskItemId: String
    let linkedAt: String
}

nonisolated struct PlanningMockTodayActionPresentation: Codable, Equatable, Sendable {
    let route: PlanningMockFlowRoute
    let step: PlanningMockTodayStep
    let link: PlanningMockTodayLink?
    let canAdd: Bool
}

nonisolated enum PlanningMockFlowPresentation: Codable, Equatable, Sendable {
    case goalInput(PlanningMockGoalInputPresentation)
    case goalUnderstanding(PlanningMockGoalUnderstandingPresentation)
    case stageSelection(PlanningMockStageSelectionPresentation)
    case positionFollowUp(PlanningMockPositionFollowUpPresentation)
    case questGeneration(PlanningMockQuestGenerationPresentation)
    case currentQuest(PlanningMockCurrentQuestPresentation)
    case milestones(PlanningMockMilestonesPresentation)
    case steps(PlanningMockStepsPresentation)
    case todayAction(PlanningMockTodayActionPresentation)

    var route: PlanningMockFlowRoute {
        switch self {
        case let .goalInput(value): value.route
        case let .goalUnderstanding(value): value.route
        case let .stageSelection(value): value.route
        case let .positionFollowUp(value): value.route
        case let .questGeneration(value): value.route
        case let .currentQuest(value): value.route
        case let .milestones(value): value.route
        case let .steps(value): value.route
        case let .todayAction(value): value.route
        }
    }

    private enum CodingKeys: String, CodingKey { case route }

    init(from decoder: Decoder) throws {
        let route = try decoder.container(keyedBy: CodingKeys.self).decode(PlanningMockFlowRoute.self, forKey: .route)
        switch route {
        case .goalInput: self = .goalInput(try PlanningMockGoalInputPresentation(from: decoder))
        case .goalUnderstanding: self = .goalUnderstanding(try PlanningMockGoalUnderstandingPresentation(from: decoder))
        case .stageSelection: self = .stageSelection(try PlanningMockStageSelectionPresentation(from: decoder))
        case .positionFollowUp: self = .positionFollowUp(try PlanningMockPositionFollowUpPresentation(from: decoder))
        case .questGeneration: self = .questGeneration(try PlanningMockQuestGenerationPresentation(from: decoder))
        case .currentQuest: self = .currentQuest(try PlanningMockCurrentQuestPresentation(from: decoder))
        case .milestones: self = .milestones(try PlanningMockMilestonesPresentation(from: decoder))
        case .steps: self = .steps(try PlanningMockStepsPresentation(from: decoder))
        case .todayAction: self = .todayAction(try PlanningMockTodayActionPresentation(from: decoder))
        }
    }

    func encode(to encoder: Encoder) throws {
        switch self {
        case let .goalInput(value): try value.encode(to: encoder)
        case let .goalUnderstanding(value): try value.encode(to: encoder)
        case let .stageSelection(value): try value.encode(to: encoder)
        case let .positionFollowUp(value): try value.encode(to: encoder)
        case let .questGeneration(value): try value.encode(to: encoder)
        case let .currentQuest(value): try value.encode(to: encoder)
        case let .milestones(value): try value.encode(to: encoder)
        case let .steps(value): try value.encode(to: encoder)
        case let .todayAction(value): try value.encode(to: encoder)
        }
    }
}

nonisolated struct PlanningMockFlowViewState: Codable, Equatable, Sendable {
    let schemaVersion: String
    let route: PlanningMockFlowRoute
    let status: PlanningMockFlowStatus
    let aggregateVersion: Int?
    let presentation: PlanningMockFlowPresentation
    let error: PlanningMockFlowError?
}

nonisolated struct PlanningMockStageCandidate: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let summary: String
    let stateBefore: String
    let stateAfter: String
    let goalContribution: String
    let entryEvidence: [String]
    let completionEvidence: [String]
    let dependencyIds: [String]
    let parallelStageIds: [String]
    let order: Int
}

nonisolated struct PlanningMockSummaryCandidate: Codable, Equatable, Sendable {
    let id: String
    let title: String
    let summary: String
    let sourceStageIds: [String]
    let order: Int
}

nonisolated struct PlanningMockGoalAnalysisCandidate: Codable, Equatable, Sendable {
    let originalText: String
    let normalizedText: String
    let successDefinition: String
    let domain: String
    let pathType: PlanningPathType
    let confidence: Double
    let warnings: [String]
    let stages: [PlanningMockStageCandidate]
    let summaryPath: [PlanningMockSummaryCandidate]
}

nonisolated struct PlanningMockPositionOption: Codable, Equatable, Sendable {
    let id: String
    let label: String
    let evidence: String
}

nonisolated struct PlanningMockPositionQuestion: Codable, Equatable, Sendable {
    let id: String
    let prompt: String
    let options: [PlanningMockPositionOption]
}

nonisolated struct PlanningMockPositioningCandidate: Codable, Equatable, Sendable {
    let completedStageIds: [String]
    let currentStageId: String
    let upcomingStageIds: [String]
    let confidence: Double
    let followUpReason: String?
    let questions: [PlanningMockPositionQuestion]
}

nonisolated struct PlanningMockQuestCandidateValue: Codable, Equatable, Sendable {
    let id: String
    let stageId: String
    let title: String
    let objective: String
    let whyNow: String
    let estimatedEffort: String
    let completionCriteria: [String]
}

nonisolated struct PlanningMockQuestCandidate: Codable, Equatable, Sendable {
    let quest: PlanningMockQuestCandidateValue
}

nonisolated struct PlanningMockMilestoneCandidateValue: Codable, Equatable, Sendable {
    let id: String
    let questId: String
    let title: String
    let objective: String
    let completionEvidence: [String]
    let dependencyIds: [String]
    let order: Int
}

nonisolated struct PlanningMockMilestoneCandidate: Codable, Equatable, Sendable {
    let milestones: [PlanningMockMilestoneCandidateValue]
}

nonisolated struct PlanningMockStepCandidateValue: Codable, Equatable, Sendable {
    let id: String
    let milestoneId: String
    let title: String
    let instruction: String
    let completionCriterion: String
    let estimatedMinutes: Int
    let order: Int
    let isRecommended: Bool
}

nonisolated struct PlanningMockStepCandidate: Codable, Equatable, Sendable {
    let steps: [PlanningMockStepCandidateValue]
}

nonisolated enum PlanningMockCandidate: Equatable, Sendable {
    case goalAnalysis(PlanningMockGoalAnalysisCandidate)
    case positioning(PlanningMockPositioningCandidate)
    case currentQuest(PlanningMockQuestCandidate)
    case milestones(PlanningMockMilestoneCandidate)
    case steps(PlanningMockStepCandidate)
}

nonisolated struct PlanningMockGenerationAudit: Codable, Equatable, Sendable {
    let knowledgeVersion: String
    let promptVersion: String
    let outputSchemaVersion: String
    let modelIdentifier: String
    let providerRequestId: String?
    let startedAt: String
    let completedAt: String
    let latencyMilliseconds: Int
    let rawResponse: String
    let validationSucceeded: Bool
    let validationErrors: [String]
}

nonisolated struct PlanningMockCandidateEnvelope: Codable, Equatable, Sendable {
    let requestId: String
    let requestFingerprint: String
    let responsibility: PlanningMockResponsibility
    let candidate: PlanningMockCandidate
    let generationAudit: PlanningMockGenerationAudit?

    private enum CodingKeys: String, CodingKey {
        case requestId, requestFingerprint, responsibility, candidate, generationAudit
    }

    init(
        requestId: String,
        requestFingerprint: String,
        responsibility: PlanningMockResponsibility,
        candidate: PlanningMockCandidate,
        generationAudit: PlanningMockGenerationAudit? = nil
    ) {
        self.requestId = requestId
        self.requestFingerprint = requestFingerprint
        self.responsibility = responsibility
        self.candidate = candidate
        self.generationAudit = generationAudit
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        requestId = try container.decode(String.self, forKey: .requestId)
        requestFingerprint = try container.decode(String.self, forKey: .requestFingerprint)
        responsibility = try container.decode(PlanningMockResponsibility.self, forKey: .responsibility)
        generationAudit = try container.decodeIfPresent(
            PlanningMockGenerationAudit.self, forKey: .generationAudit
        )
        switch responsibility {
        case .goalAnalysis: candidate = .goalAnalysis(try container.decode(PlanningMockGoalAnalysisCandidate.self, forKey: .candidate))
        case .positioning: candidate = .positioning(try container.decode(PlanningMockPositioningCandidate.self, forKey: .candidate))
        case .currentQuest: candidate = .currentQuest(try container.decode(PlanningMockQuestCandidate.self, forKey: .candidate))
        case .milestones: candidate = .milestones(try container.decode(PlanningMockMilestoneCandidate.self, forKey: .candidate))
        case .steps: candidate = .steps(try container.decode(PlanningMockStepCandidate.self, forKey: .candidate))
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(requestId, forKey: .requestId)
        try container.encode(requestFingerprint, forKey: .requestFingerprint)
        try container.encode(responsibility, forKey: .responsibility)
        try container.encodeIfPresent(generationAudit, forKey: .generationAudit)
        switch candidate {
        case let .goalAnalysis(value): try container.encode(value, forKey: .candidate)
        case let .positioning(value): try container.encode(value, forKey: .candidate)
        case let .currentQuest(value): try container.encode(value, forKey: .candidate)
        case let .milestones(value): try container.encode(value, forKey: .candidate)
        case let .steps(value): try container.encode(value, forKey: .candidate)
        }
    }
}

nonisolated struct PlanningMockScenarioExchange: Codable, Equatable, Sendable {
    let request: PlanningMockRequestMetadata
    let response: PlanningMockCandidateEnvelope
}

nonisolated struct PlanningMockScenarioGoalInput: Codable, Equatable, Sendable {
    let goal: String
    let deadline: String
    let optionalContext: String?
}

nonisolated struct PlanningMockExpectedTodayLink: Codable, Equatable, Sendable {
    let stepId: String
    let taskItemId: String
}

nonisolated struct PlanningMockResumeExpectation: Codable, Equatable, Sendable {
    let goalId: String
    let aggregateVersion: Int
    let expectedRoute: PlanningMockFlowRoute
}

nonisolated struct PlanningMockScenario: Codable, Equatable, Sendable {
    let scenarioId: String
    let scenarioVersion: String
    let goalInput: PlanningMockScenarioGoalInput
    let exchanges: [PlanningMockScenarioExchange]
    let checkpoints: [PlanningMockFlowViewState]
    let expectedTodayLink: PlanningMockExpectedTodayLink?
    let resume: PlanningMockResumeExpectation?
}
