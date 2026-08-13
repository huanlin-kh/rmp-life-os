import Foundation
import Combine

enum ApplicationAICapabilityKind: String, Sendable {
    case research
    case startingPoint
    case goalReadiness
    case goalArchitecture
    case resultClarification
    case deepDiagnosis
    case quickDirection
    case positionAnalysis
    case goalVerification
    case endpointRecommendation
    case blueprintPlan
    case planningStep
    case expeditionPlanning
    case expeditionGeneration
    case sopGeneration
}

enum ApplicationAIResultStatus: String, Sendable {
    case succeeded
    case failed
    case cancelled
}

private extension ApplicationAIResultStatus {
    var governanceStatus: GovernanceAuditResultStatus {
        switch self {
        case .succeeded: return .succeeded
        case .failed: return .failed
        case .cancelled: return .cancelled
        }
    }
}

enum ApplicationAISafeError: Error, Equatable, Sendable {
    case auditUnavailable

    var userMessage: String {
        switch self {
        case .auditUnavailable:
            return "暂时无法安全记录本次操作，请稍后再试。"
        }
    }
}

enum ApplicationAIExecutionResult<Output: Sendable>: Sendable {
    case success(Output)
    case failure(ApplicationAISafeError)
}

struct ApplicationAIAuditEvent: Identifiable, Sendable {
    let id: UUID
    let occurredAt: Date
    let source: String
    let capability: ApplicationAICapabilityKind
    let status: ApplicationAIResultStatus
}

/// Gate 1 Application boundary. It forwards to the existing implementation
/// authority without changing provider, prompt, fallback, or execution ownership.
@MainActor
final class ApplicationAICapability: ObservableObject {
    @Published private(set) var streamingText = ""
    @Published private(set) var isStreaming = false
    private(set) var auditEvents: [ApplicationAIAuditEvent] = []
    private let sopService: SOPAIService
    private let governanceAudit: any GovernanceAuditRecording

    init(
        sopService: SOPAIService,
        governanceAudit: any GovernanceAuditRecording
    ) {
        self.sopService = sopService
        self.governanceAudit = governanceAudit
        bindSOPState()
    }

    convenience init(governanceAudit: any GovernanceAuditRecording) {
        self.init(
            sopService: SOPAIService(),
            governanceAudit: governanceAudit
        )
    }

    private func bindSOPState() {
        sopService.$streamingText
            .receive(on: RunLoop.main)
            .assign(to: &$streamingText)
        sopService.$isStreaming
            .receive(on: RunLoop.main)
            .assign(to: &$isStreaming)
    }

    private func execute<Output>(
        source: String,
        capability: ApplicationAICapabilityKind,
        operation: () async throws -> Output
    ) async throws -> Output {
        do {
            let output = try await operation()
            try await record(source: source, capability: capability, status: .succeeded)
            return output
        } catch is CancellationError {
            try await record(source: source, capability: capability, status: .cancelled)
            throw CancellationError()
        } catch let error as ApplicationAISafeError {
            throw error
        } catch {
            do {
                try await record(source: source, capability: capability, status: .failed)
            } catch {
                throw ApplicationAISafeError.auditUnavailable
            }
            throw error
        }
    }

    private func executeNonThrowing<Output>(
        source: String,
        capability: ApplicationAICapabilityKind,
        operation: () async -> Output
    ) async -> ApplicationAIExecutionResult<Output> where Output: Sendable {
        let output = await operation()
        do {
            let generation = try await record(source: source, capability: capability, status: .succeeded)
            try await recordCandidate(
                source: source,
                capability: capability,
                causationId: generation.eventId
            )
            return .success(output)
        } catch {
            return .failure(.auditUnavailable)
        }
    }

    private func record(
        source: String,
        capability: ApplicationAICapabilityKind,
        status: ApplicationAIResultStatus
    ) async throws -> GovernanceAuditEvent {
        auditEvents.append(.init(
            id: UUID(),
            occurredAt: Date(),
            source: source,
            capability: capability,
            status: status
        ))
        let timestamp = ISO8601DateFormatter().string(from: Date())
        return try await governanceAudit.record(GovernanceAuditDraft(
            eventId: UUID().uuidString,
            eventType: .aiGeneration,
            occurredAt: timestamp,
            actorType: .ai,
            actorReference: "application-ai",
            sessionId: "application-ai-session",
            requestId: UUID().uuidString,
            correlationId: UUID().uuidString,
            causationId: nil,
            inputVersion: nil,
            outputVersion: nil,
            resultStatus: status.governanceStatus,
            reasonCode: "ai_\(status.rawValue)",
            source: source,
            metadata: [
                "capability": capability.rawValue,
                "redactionResult": "not_required",
            ]
        ))
    }

    private func recordCandidate(
        source: String,
        capability: ApplicationAICapabilityKind,
        causationId: String
    ) async throws {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let generation = GovernanceAuditDraft(
            eventId: UUID().uuidString,
            eventType: .candidateCreated,
            occurredAt: timestamp,
            actorType: .system,
            actorReference: "application-ai-boundary",
            sessionId: "application-ai-session",
            requestId: UUID().uuidString,
            correlationId: causationId,
            causationId: causationId,
            inputVersion: nil,
            outputVersion: nil,
            resultStatus: .succeeded,
            reasonCode: "candidate_created",
            source: source,
            metadata: [
                "capability": capability.rawValue,
                "redactionResult": "not_required",
            ]
        )
        _ = try await governanceAudit.record(generation)
    }

    func generateBlueprintResearchReport(
        form: BlueprintGoalResearchFormData,
        source: String
    ) async throws -> String {
        try await execute(source: source, capability: .research) {
            try await ResearchAIService.generateBlueprintResearchReport(form: form)
        }
    }

    func generateGoalSettingResearchSummary(
        form: GoalSettingFormData,
        source: String
    ) async throws -> String {
        try await execute(source: source, capability: .research) {
            try await ResearchAIService.generateGoalSettingResearchSummary(form: form)
        }
    }

    func startPositioning(
        decomposition: GoalDecomposition,
        goal: String,
        completionTime: String,
        answers: [StartingPointAnswer],
        source: String
    ) async throws -> StartingPointTurn {
        try await execute(source: source, capability: .startingPoint) {
            try await StartingPointAIService().start(
                decomposition: decomposition,
                goal: goal,
                completionTime: completionTime,
                answers: answers
            )
        }
    }

    func analyzeGoalProfile(
        goal: String,
        deadline: String,
        source: String
    ) async throws -> GoalProfilePatch {
        try await execute(source: source, capability: .goalReadiness) {
            try await GoalProfileAnalysisAIService().analyze(goal: goal, deadline: deadline)
        }
    }

    func generateGoalClarificationQuestion(
        profile: GoalReadinessProfile,
        dimension: GoalReadinessDimension,
        source: String
    ) async throws -> GoalClarificationQuestion {
        try await execute(source: source, capability: .goalReadiness) {
            try await GoalClarificationAIService().generateQuestion(profile: profile, dimension: dimension)
        }
    }

    func generateGoalArchitecture(
        profile: GoalReadinessProfile,
        repairInstructions: [String] = [],
        source: String
    ) async throws -> GoalPathArchitecture {
        try await execute(source: source, capability: .goalArchitecture) {
            try await GoalPathArchitectAIService().generate(
                profile: profile,
                repairInstructions: repairInstructions
            )
        }
    }

    func analyzePositionTurn(
        territoryName: String,
        specificGoal: String,
        endpoint: String,
        stages: [TerritoryPlanningPersonalizedStage],
        history: [ExpeditionChatMessage],
        userMessage: String,
        stageMap: PositionStageMap? = nil,
        existingEvidence: [PositionEvidence] = [],
        source: String
    ) async throws -> TerritoryPlanningPositionAnalysisAIService.AnalysisTurn {
        try await execute(source: source, capability: .positionAnalysis) {
            try await TerritoryPlanningPositionAnalysisAIService.analyzeTurn(
                territoryName: territoryName,
                specificGoal: specificGoal,
                endpoint: endpoint,
                stages: stages,
                history: history,
                userMessage: userMessage,
                stageMap: stageMap,
                existingEvidence: existingEvidence
            )
        }
    }

    func clarifyResultTurn(
        territoryName: String,
        initialWish: String,
        history: [ExpeditionChatMessage],
        userMessage: String,
        source: String
    ) async throws -> ResultClarificationDeepAIService.InterviewTurn {
        try await execute(source: source, capability: .resultClarification) {
            try await ResultClarificationDeepAIService.interviewTurn(
                territoryName: territoryName,
                initialWish: initialWish,
                history: history,
                userMessage: userMessage
            )
        }
    }

    func runResultClarificationConversationTurn(
        userMessage: String,
        priorResult: ResultClarificationAIService.ClarifiedResult,
        answeredQuestionIds: Set<String>,
        initialWish: String,
        userTurnCount: Int,
        source: String
    ) async -> ApplicationAIExecutionResult<ResultClarificationAIService.TurnResult> {
        await executeNonThrowing(source: source, capability: .resultClarification) {
            ResultClarificationAIService.rcoConversationTurn(
                userMessage: userMessage,
                priorResult: priorResult,
                answeredQuestionIds: answeredQuestionIds,
                initialWish: initialWish,
                userTurnCount: userTurnCount
            )
        }
    }

    func generateResultClarificationReport(
        territoryName: String,
        initialWish: String,
        history: [ExpeditionChatMessage],
        source: String
    ) async throws -> ResultClarificationDeepRecord {
        try await execute(source: source, capability: .resultClarification) {
            try await ResultClarificationDeepAIService.generateReport(
                territoryName: territoryName,
                initialWish: initialWish,
                history: history
            )
        }
    }

    func deepDiagnosisTurn(
        territoryName: String,
        vagueWish: String,
        history: [ExpeditionChatMessage],
        userMessage: String,
        priorInsights: DeepDiagnosisAIService.ExtractedInsights,
        source: String
    ) async throws -> DeepDiagnosisAIService.InterviewTurn {
        try await execute(source: source, capability: .deepDiagnosis) {
            try await DeepDiagnosisAIService.interviewTurn(
                territoryName: territoryName,
                vagueWish: vagueWish,
                history: history,
                userMessage: userMessage,
                priorInsights: priorInsights
            )
        }
    }

    func generateDeepDiagnosisReport(
        territoryName: String,
        vagueWish: String,
        history: [ExpeditionChatMessage],
        insights: DeepDiagnosisAIService.ExtractedInsights,
        source: String
    ) async throws -> DeepDiagnosisRecord {
        try await execute(source: source, capability: .deepDiagnosis) {
            try await DeepDiagnosisAIService.generateReport(
                territoryName: territoryName,
                vagueWish: vagueWish,
                history: history,
                insights: insights
            )
        }
    }

    func quickDirectionTurn(
        territoryName: String,
        endpointWish: String = "",
        history: [ExpeditionChatMessage],
        userMessage: String,
        priorInsights: QuickDirectionAIService.ExtractedInsights,
        source: String
    ) async throws -> QuickDirectionAIService.InterviewTurn {
        try await execute(source: source, capability: .quickDirection) {
            try await QuickDirectionAIService.interviewTurn(
                territoryName: territoryName,
                endpointWish: endpointWish,
                history: history,
                userMessage: userMessage,
                priorInsights: priorInsights
            )
        }
    }

    func generateQuickDirectionResult(
        territoryName: String,
        endpointWish: String = "",
        history: [ExpeditionChatMessage],
        insights: QuickDirectionAIService.ExtractedInsights,
        source: String
    ) async throws -> QuickDirectionRecord {
        try await execute(source: source, capability: .quickDirection) {
            try await QuickDirectionAIService.generateResult(
                territoryName: territoryName,
                endpointWish: endpointWish,
                history: history,
                insights: insights
            )
        }
    }

    func verifyGoal(
        northStar: String,
        mainLine: String,
        supplement: String = "",
        territoryName: String = "",
        resultCategory: String = "",
        source: String
    ) async -> ApplicationAIExecutionResult<VerificationGoalAIService.Result> {
        await executeNonThrowing(source: source, capability: .goalVerification) {
            await VerificationGoalAIService.generate(
                northStar: northStar,
                mainLine: mainLine,
                supplement: supplement,
                territoryName: territoryName,
                resultCategory: resultCategory
            )
        }
    }

    func handleGoalAccuracyChoice(
        choice: VerificationGoalAIService.AccuracyChoice,
        northStar: String,
        mainLine: String,
        supplement: String = "",
        current: VerificationGoalAIService.Result,
        userReply: String = "",
        territoryName: String = "",
        resultCategory: String = "",
        source: String
    ) async -> ApplicationAIExecutionResult<VerificationGoalAIService.Result> {
        await executeNonThrowing(source: source, capability: .goalVerification) {
            await VerificationGoalAIService.handleAccuracyChoice(
                choice: choice,
                northStar: northStar,
                mainLine: mainLine,
                supplement: supplement,
                current: current,
                userReply: userReply,
                territoryName: territoryName,
                resultCategory: resultCategory
            )
        }
    }

    func generateCompletionProofs(
        territoryName: String,
        specificGoal: String,
        vagueWish: String = "",
        planningContext: String = "",
        source: String
    ) async throws -> [String] {
        try await execute(source: source, capability: .endpointRecommendation) {
            try await EndpointRecommendationAIService.generateCompletionProofs(
                territoryName: territoryName,
                specificGoal: specificGoal,
                vagueWish: vagueWish,
                planningContext: planningContext
            )
        }
    }

    func generateBlueprintPlan(
        input: BlueprintPlanInput,
        requiresAI: Bool = false,
        source: String
    ) async throws -> BlueprintPlanGenerationResult {
        try await execute(source: source, capability: .blueprintPlan) {
            try await BlueprintPlanAIService.generateBlueprintPlan(input: input, requiresAI: requiresAI)
        }
    }

    func suggestGoalConfirmation(
        planningContext: String,
        territoryName: String,
        vagueWish: String,
        northStar: String = "",
        supplement: String = "",
        resultCategory: String = "",
        source: String
    ) async -> ApplicationAIExecutionResult<TerritoryPlanningStepAIService.GoalConfirmationResult> {
        await executeNonThrowing(source: source, capability: .planningStep) {
            await TerritoryPlanningStepAIService.suggestGoalConfirmation(
                planningContext: planningContext,
                territoryName: territoryName,
                vagueWish: vagueWish,
                northStar: northStar,
                supplement: supplement,
                resultCategory: resultCategory
            )
        }
    }

    func recommendObstacle(
        planningContext: String,
        candidateOptions: [TerritoryPlanningObstacleSuggestion],
        source: String
    ) async -> ApplicationAIExecutionResult<TerritoryPlanningStepAIService.ObstacleRecommendation> {
        await executeNonThrowing(source: source, capability: .planningStep) {
            await TerritoryPlanningStepAIService.recommendObstacle(
                planningContext: planningContext,
                candidateOptions: candidateOptions
            )
        }
    }

    func explainObstacleChoice(
        planningContext: String,
        candidateOptions: [TerritoryPlanningObstacleSuggestion],
        source: String
    ) async -> ApplicationAIExecutionResult<String> {
        await executeNonThrowing(source: source, capability: .planningStep) {
            await TerritoryPlanningStepAIService.explainObstacleChoice(
                planningContext: planningContext,
                candidateOptions: candidateOptions
            )
        }
    }

    func recommendActionResources(
        planningContext: String,
        source: String
    ) async -> ApplicationAIExecutionResult<TerritoryPlanningStepAIService.ActionResourcesRecommendation> {
        await executeNonThrowing(source: source, capability: .planningStep) {
            await TerritoryPlanningStepAIService.recommendActionResources(planningContext: planningContext)
        }
    }

    func generateSOP(taskName: String, source: String) async throws -> TaskSOP {
        try await execute(source: source, capability: .sopGeneration) {
            try await sopService.generateSOP(taskName: taskName)
        }
    }

    func streamSolution(
        taskName: String,
        stageName: String,
        stepContent: String,
        problemInput: String,
        source: String
    ) async -> ApplicationAIExecutionResult<String> {
        await executeNonThrowing(source: source, capability: .sopGeneration) {
            await sopService.streamSolution(
                taskName: taskName,
                stageName: stageName,
                stepContent: stepContent,
                problemInput: problemInput
            )
        }
    }

    func expeditionPlanningReply(
        userLine: String,
        history: [ExpeditionChatMessage],
        source: String
    ) async -> ApplicationAIExecutionResult<String> {
        await executeNonThrowing(source: source, capability: .expeditionPlanning) {
            await sopService.expeditionPlanningReply(userLine: userLine, history: history)
        }
    }

    func summarizeStrategicDiagnosisIfNeeded(
        _ assistantReply: String
    ) -> (displayText: String, diagnosisJSON: String?) {
        sopService.summarizeStrategicDiagnosisIfNeeded(assistantReply)
    }

    func expeditionExtractPlan(
        history: [ExpeditionChatMessage],
        source: String
    ) async -> ApplicationAIExecutionResult<(ultimate: String, milestones: [String])> {
        await executeNonThrowing(source: source, capability: .expeditionPlanning) {
            await sopService.expeditionExtractPlan(history: history)
        }
    }

    func expeditionGeneratePrimaryLevels(
        territoryTheme: String,
        ultimateGoal: String,
        pathMilestones: [String],
        userFeedbackSignals: [String] = [],
        chatHistory: [ExpeditionChatMessage] = [],
        quickDirectionJSON: String? = nil,
        strategicDiagnosisJSON: String? = nil,
        source: String
    ) async -> ApplicationAIExecutionResult<[ExpeditionGeneratedLevel]> {
        await executeNonThrowing(source: source, capability: .expeditionGeneration) {
            await sopService.expeditionGeneratePrimaryLevels(
                territoryTheme: territoryTheme,
                ultimateGoal: ultimateGoal,
                pathMilestones: pathMilestones,
                userFeedbackSignals: userFeedbackSignals,
                chatHistory: chatHistory,
                quickDirectionJSON: quickDirectionJSON,
                strategicDiagnosisJSON: strategicDiagnosisJSON
            )
        }
    }

    func expeditionGenerateLevels(
        territoryTheme: String,
        ultimateGoal: String,
        pathMilestones: [String],
        userFeedbackSignals: [String] = [],
        chatHistory: [ExpeditionChatMessage] = [],
        quickDirectionJSON: String? = nil,
        strategicDiagnosisJSON: String? = nil,
        onAuditLog: ((ExpeditionRouteGenerationAuditLog) -> Void)? = nil,
        source: String
    ) async -> ApplicationAIExecutionResult<[ExpeditionGeneratedLevel]> {
        await executeNonThrowing(source: source, capability: .expeditionGeneration) {
            await sopService.expeditionGenerateLevels(
                territoryTheme: territoryTheme,
                ultimateGoal: ultimateGoal,
                pathMilestones: pathMilestones,
                userFeedbackSignals: userFeedbackSignals,
                chatHistory: chatHistory,
                quickDirectionJSON: quickDirectionJSON,
                strategicDiagnosisJSON: strategicDiagnosisJSON,
                onAuditLog: onAuditLog
            )
        }
    }

    func expeditionGenerateLevelMilestones(
        territoryTheme: String,
        ultimateGoal: String,
        pathMilestones: [String],
        levelTitle: String,
        levelDetail: String,
        estimatedMinutes: Int,
        source: String
    ) async -> ApplicationAIExecutionResult<[String]> {
        await executeNonThrowing(source: source, capability: .expeditionGeneration) {
            await sopService.expeditionGenerateLevelMilestones(
                territoryTheme: territoryTheme,
                ultimateGoal: ultimateGoal,
                pathMilestones: pathMilestones,
                levelTitle: levelTitle,
                levelDetail: levelDetail,
                estimatedMinutes: estimatedMinutes
            )
        }
    }
}
