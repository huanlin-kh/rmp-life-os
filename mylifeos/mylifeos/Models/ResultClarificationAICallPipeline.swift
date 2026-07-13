//
//  ResultClarificationRemoteTurnPipeline.swift
//  mylifeos
//
//  结果澄清页面 · AI 调用架构
//  层 1–3 可走远程 AI；层 4–5 永远本地硬门禁，不信任模型判停。
//

import Foundation

enum ResultClarificationRemoteTurnPipeline {

    enum CallStage: String, Equatable {
        case uncertaintyDiagnosis = "uncertainty_diagnosis"
        case structureDetector = "structure_detector"
        case decisionEngine = "decision_engine"
        case questionEngine = "question_engine"
        case stateMachine = "state_machine"
        case convergence = "convergence"
    }

  struct StagePayload: Encodable {
        struct Message: Encodable {
            let role: String
            let content: String
        }

        let model: String
        let temperature: Double
        let messages: [Message]
        let response_format: [String: String]
        let max_tokens: Int
    }

    private struct ChatResponse: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }

            let message: Message
        }

        let choices: [Choice]
    }

    // MARK: - Public

    /// 页面主入口：本地五层优先；层 1–3 仅在无活跃路径且本地选项弱时尝试远程
    nonisolated static func orchestratedTurn(
        territoryName: String,
        userMessage: String,
        initialWish: String,
        priorResult: ResultClarificationAIService.ClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int
    ) async -> ResultClarificationAIService.TurnResult {
        let priorLocal = NativeResultClarificationOrchestrator.localState(from: priorResult)
        let localOutcome = NativeResultClarificationOrchestrator.turn(
            userMessage: userMessage,
            initialWish: initialWish,
            priorLocal: priorLocal
        )

        let activeFlow = ResultClarificationRefinement.hasActiveFlow(
            stage: priorResult.currentStage,
            pendingOptions: priorResult.pendingOptions,
            selectedPath: priorResult.selectedPath
        )

        let localWeak = localOutcome.reply.isEmpty
            || localOutcome.localState.pendingOptions.isEmpty
            && !localOutcome.canProceedToValidation
            && !activeFlow

        if !localWeak || !hasRemoteAPI {
            return mapToTurnResult(
                outcome: localOutcome,
                prior: priorResult,
                answeredQuestionIds: answeredQuestionIds,
                userTurnCount: userTurnCount
            )
        }

        if let aiEnriched = await enrichLayersOneToThree(
            territoryName: territoryName,
            userMessage: userMessage,
            initialWish: initialWish,
            priorResult: priorResult,
            localBaseline: localOutcome
        ) {
            return aiEnriched
        }

        return mapToTurnResult(
            outcome: localOutcome,
            prior: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount
        )
    }

    /// 同步本地五层（页面快速回复路径）
    nonisolated static func localOrchestratedTurn(
        userMessage: String,
        initialWish: String,
        priorResult: ResultClarificationAIService.ClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int
    ) -> ResultClarificationAIService.TurnResult {
        let priorLocal = NativeResultClarificationOrchestrator.localState(from: priorResult)
        let outcome = NativeResultClarificationOrchestrator.turn(
            userMessage: userMessage,
            initialWish: initialWish,
            priorLocal: priorLocal
        )
        return mapToTurnResult(
            outcome: outcome,
            prior: priorResult,
            answeredQuestionIds: answeredQuestionIds,
            userTurnCount: userTurnCount,
            userMessage: userMessage,
            priorPendingOptions: priorLocal.pendingOptions
        )
    }

    // MARK: - AI layers 1–3

    private static var hasRemoteAPI: Bool {
        guard let key = APIConfig.resolvedAPIKey(for: .blueprint) else { return false }
        return !key.isEmpty
    }

    private static func enrichLayersOneToThree(
        territoryName: String,
        userMessage: String,
        initialWish: String,
        priorResult: ResultClarificationAIService.ClarifiedResult,
        localBaseline: NativeResultClarificationOrchestrator.TurnOutcome
    ) async -> ResultClarificationAIService.TurnResult? {
        guard let diagnosisJSON = await remoteJSON(
            stage: .uncertaintyDiagnosis,
            system: ResultClarificationUncertaintyDiagnosisEngine.uncertaintyDiagnosisPrompt,
            user: userPayload(territoryName: territoryName, userMessage: userMessage, initialWish: initialWish, prior: priorResult)
        ) else { return nil }

        let diagnosis = ResultClarificationUncertaintyDiagnosisEngine.decode(
            from: diagnosisJSON,
            fallbackInput: userMessage
        )
        let detection = diagnosis.structureDetection()

        let navigationUser = """
        currentGap=\(diagnosis.currentGap)
        missingInformation=\(diagnosis.missingInformation)
        nextQuestionGoal=\(diagnosis.nextQuestionGoal)
        canStop=\(diagnosis.canStop)
        reason=\(diagnosis.reason)
        structureObstacle=\(detection.structureObstacle.rawValue)
        userInput=\(userMessage)
        initialWish=\(initialWish)
        path=\(priorResult.selectedPath.joined(separator: " → "))
        """
        guard let navigationJSON = await remoteJSON(
            stage: .decisionEngine,
            system: ResultClarificationDecisionModeEngine.goalNavigationEnginePrompt,
            user: navigationUser
        ) else { return nil }

        guard let navigation = ResultClarificationDecisionModeEngine.decodeNavigation(
            from: navigationJSON,
            fallbackInput: userMessage
        ) else { return nil }

        if navigation.isOutcomeReady {
            let reGated = NativeResultClarificationOrchestrator.turn(
                userMessage: userMessage,
                initialWish: initialWish,
                priorLocal: localBaseline.localState
            )
            let mergedOutcome = adoptReplyIfReviewed(
                candidateReply: navigation.question,
                candidateState: reGated.localState,
                baseline: reGated,
                userMessage: userMessage,
                initialWish: initialWish
            )
            return mapToTurnResult(
                outcome: mergedOutcome,
                prior: priorResult,
                answeredQuestionIds: [],
                userTurnCount: priorResult.roundCount + 1
            )
        }

        if GoalClarificationStopGate.isPrematureVerificationPrompt(
            options: navigation.options,
            reply: navigation.question
        ) {
            return nil
        }

        var state = localBaseline.localState
        state.pendingOptions = stripRemoteOptionLabels(navigation.options).prefix(4).map { $0 }
        state.currentStage = "clarify"
        state.isAbstract = true
        state.resultType = "愿望"
        state.judgmentBasis = [
            "AI 缺口诊断：\(diagnosis.currentGap) · \(diagnosis.missingInformation)",
            "追问目标：\(diagnosis.nextQuestionGoal)",
            "Goal Navigation：\(navigation.nodeType.rawValue)",
            navigation.forbiddenCheck,
        ]

        let letters = ["A", "B", "C", "D"]
        let block = navigation.options.prefix(letters.count).joined(separator: "\n")
        let lead = navigation.question.trimmingCharacters(in: .whitespacesAndNewlines)
        let reply: String
        if block.isEmpty {
            reply = lead
        } else if lead.isEmpty {
            reply = block
        } else {
            reply = "\(lead)\n\(block)"
        }

        let reGated = NativeResultClarificationOrchestrator.turn(
            userMessage: userMessage,
            initialWish: initialWish,
            priorLocal: state
        )

        let mergedState = reGated.localState.pendingOptions.isEmpty ? state : reGated.localState
        let mergedOutcome = adoptReplyIfReviewed(
            candidateReply: reply.isEmpty ? reGated.reply : reply,
            candidateState: mergedState,
            baseline: reGated,
            userMessage: userMessage,
            initialWish: initialWish
        )

        return mapToTurnResult(
            outcome: mergedOutcome,
            prior: priorResult,
            answeredQuestionIds: [],
            userTurnCount: priorResult.roundCount + 1
        )
    }

    private static func remoteJSON(
        stage: CallStage,
        system: String,
        user: String
    ) async -> String? {
        guard hasRemoteAPI,
              let url = URL(string: APIConfig.chatCompletionsURL(for: .blueprint))
        else { return nil }

        let payload = StagePayload(
            model: APIConfig.chatModel(for: .blueprint),
            temperature: 0.2,
            messages: [
                .init(role: "system", content: system),
                .init(role: "user", content: user),
            ],
            response_format: ["type": "json_object"],
            max_tokens: stage == .questionEngine ? 320 : 180
        )

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(APIConfig.resolvedAPIKey(for: .blueprint) ?? "")", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONEncoder().encode(payload)
        request.timeoutInterval = 4

        do {
            let (data, response) = try await APIConfig.aiURLSession.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  (200 ..< 300).contains(http.statusCode),
                  let content = try? JSONDecoder().decode(ChatResponse.self, from: data).choices.first?.message.content
            else { return nil }
            return normalizedJSONText(content)
        } catch {
            return nil
        }
    }

  // MARK: - Decode helpers

    private static func userPayload(
        territoryName: String,
        userMessage: String,
        initialWish: String,
        prior: ResultClarificationAIService.ClarifiedResult
    ) -> String {
        """
        领地：\(territoryName.isEmpty ? "未命名" : territoryName)
        表层愿望：\(initialWish.isEmpty ? "（无）" : initialWish)
        当前阶段：\(prior.currentStage)
        已选路径：\(prior.selectedPath.joined(separator: " → "))
        用户输入：\(userMessage)
        """
    }

    private static func stripRemoteOptionLabels(_ options: [String]) -> [String] {
        options.map { option in
            let trimmed = option.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.count >= 2, ["A", "B", "C", "D", "E", "F"].contains(String(trimmed.prefix(1))),
               trimmed.dropFirst().first == " " || trimmed.dropFirst().first == "." {
                return String(trimmed.dropFirst(2)).trimmingCharacters(in: .whitespacesAndNewlines)
            }
            return trimmed
        }
    }

    private static func normalizedJSONText(_ raw: String) -> String {
        var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("```") {
            text = text
                .replacingOccurrences(of: "```json", with: "")
                .replacingOccurrences(of: "```", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    private static func mapToTurnResult(
        outcome: NativeResultClarificationOrchestrator.TurnOutcome,
        prior: ResultClarificationAIService.ClarifiedResult,
        answeredQuestionIds: Set<String>,
        userTurnCount: Int,
        userMessage: String = "",
        priorPendingOptions: [String] = []
    ) -> ResultClarificationAIService.TurnResult {
        let clarified = NativeResultClarificationOrchestrator.clarifiedResult(
            from: outcome.localState,
            prior: prior,
            finalResult: outcome.finalResult
        )
        var resolved = clarified
        if outcome.canProceedToValidation {
            resolved.isUserConfirmed = true
        }
        let reply = outcome.reply.trimmingCharacters(in: .whitespacesAndNewlines)
        let reviewPassed = outcome.trace.outputReviewPassed && !reply.isEmpty
        let resolvedReply: String
        if reviewPassed {
            resolvedReply = reply
        } else if !reply.isEmpty {
            resolvedReply = reply
        } else {
            resolvedReply = ResultClarificationAIService.recoveryReply(
                for: clarified,
                userMessage: userMessage,
                priorPendingOptions: priorPendingOptions
            )
        }
        let canEmitReply = !resolvedReply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        return ResultClarificationAIService.TurnResult(
            reply: canEmitReply ? resolvedReply : "",
            clarifiedResult: resolved,
            activeQuestionId: nil,
            questionRound: userTurnCount,
            canConfirm: canEmitReply && reviewPassed && outcome.canProceedToValidation,
            answeredQuestionIds: answeredQuestionIds,
            outputReviewPassed: canEmitReply,
            outputReviewFailures: outcome.trace.outputReviewFailures
        )
    }

    /// 远程 AI 合并回复后，必须过输出审查器；不合格则回退到已审查的本地结果。
    private static func adoptReplyIfReviewed(
        candidateReply: String,
        candidateState: ResultClarificationLocalEngine.State,
        baseline: NativeResultClarificationOrchestrator.TurnOutcome,
        userMessage: String,
        initialWish: String
    ) -> NativeResultClarificationOrchestrator.TurnOutcome {
        let trimmed = candidateReply.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != baseline.reply else { return baseline }

        let context = ResultClarificationNextStepMap.FollowUpContext(
            currentDomain: candidateState.currentCategory,
            currentNode: candidateState.currentNode,
            confirmedPath: candidateState.selectedPath,
            lastUserChoice: candidateState.lastUserChoice,
            lastOptions: candidateState.pendingOptions,
            initialWish: initialWish,
            lastSelection: candidateState.lastUserChoice
        )
        let pipeline = ResultClarificationTurnPlanner.plan(
            userInput: userMessage,
            context: context
        )
        let draft = candidateState.draftGoal.isEmpty ? candidateState.title : candidateState.draftGoal
        let reviewContext = ResultClarificationOutputReviewEngine.context(
            userMessage: userMessage,
            pipeline: pipeline,
            reply: trimmed,
            options: candidateState.pendingOptions,
            canProceedToValidation: baseline.canProceedToValidation,
            draftGoal: draft,
            localState: candidateState,
            initialWish: initialWish,
            priorPendingOptions: baseline.localState.pendingOptions
        )
        guard ResultClarificationOutputReviewEngine.review(reviewContext).passed else {
            return baseline
        }

        var trace = baseline.trace
        return NativeResultClarificationOrchestrator.TurnOutcome(
            reply: trimmed,
            localState: candidateState,
            session: baseline.session,
            canProceedToValidation: baseline.canProceedToValidation,
            resetOldPath: baseline.resetOldPath,
            finalResult: baseline.finalResult,
            trace: NativeResultClarificationOrchestrator.LayerTrace(
                uncertainty: trace.uncertainty,
                navigationNode: trace.navigationNode,
                question: trace.question,
                options: candidateState.pendingOptions,
                sessionSnapshot: trace.sessionSnapshot,
                convergenceReason: trace.convergenceReason,
                blockedPrematureStop: trace.blockedPrematureStop,
                outputReviewPassed: true,
                outputReviewFailures: []
            )
        )
    }
}

extension NativeResultClarificationOrchestrator {

    static func localState(from clarified: ResultClarificationAIService.ClarifiedResult) -> ResultClarificationLocalEngine.State {
        var state = ResultClarificationLocalEngine.State(
            resultType: clarified.resultType,
            title: clarified.title,
            subtitle: clarified.subtitle,
            currentCategory: clarified.currentCategory,
            currentStage: clarified.currentStage,
            draftGoal: clarified.draftGoal,
            refinementStep: clarified.refinementStep,
            pendingOptions: clarified.pendingOptions,
            currentNode: clarified.currentNode,
            selectedPath: clarified.selectedPath,
            judgmentBasis: clarified.judgmentBasis,
            isAbstract: clarified.isAbstract,
            roundCount: clarified.roundCount,
            lastUserChoice: clarified.lastUserChoice,
            goalType: clarified.goalType,
            inFallback: false,
            currentTree: clarified.currentTree,
            goalSession: clarified.goalSession,
            pendingGoalSwitch: clarified.pendingGoalSwitch
        )
        if state.goalSession.currentDomainId.isEmpty,
           !clarified.goalSession.currentDomain.isEmpty {
            state.lockedDomainId = clarified.goalSession.currentDomainId
            state.lockedDomainDisplay = clarified.goalSession.currentDomain
        } else if !state.goalSession.currentDomainId.isEmpty {
            state.lockedDomainId = state.goalSession.currentDomainId
            state.lockedDomainDisplay = state.goalSession.currentDomain
        }
        if let result = state.goalSession.currentResult, !result.isEmpty {
            state.currentResultSentence = result
        }
        return state
    }

    static func clarifiedResult(
        from state: ResultClarificationLocalEngine.State,
        prior: ResultClarificationAIService.ClarifiedResult,
        finalResult: ResultClarificationConvergence.FinalResult?
    ) -> ResultClarificationAIService.ClarifiedResult {
        var clarified = prior
        let mergedTitle = state.title.isEmpty ? prior.title : state.title
        let titleChanged = !state.title.isEmpty && state.title != prior.title
        clarified.resultType = state.resultType.isEmpty ? prior.resultType : state.resultType
        clarified.title = mergedTitle
        if titleChanged {
            clarified.subtitle = state.subtitle
            clarified.motivation = ""
            clarified.judgmentBasis = state.judgmentBasis
        } else {
            clarified.subtitle = state.subtitle.isEmpty ? prior.subtitle : state.subtitle
            clarified.judgmentBasis = state.judgmentBasis.isEmpty ? prior.judgmentBasis : state.judgmentBasis
        }
        clarified.currentCategory = state.currentCategory.isEmpty ? prior.currentCategory : state.currentCategory
        clarified.currentStage = state.currentStage
        clarified.draftGoal = state.draftGoal
        clarified.refinementStep = state.refinementStep
        clarified.pendingOptions = state.pendingOptions
        clarified.currentNode = state.currentNode
        clarified.selectedPath = state.selectedPath
        clarified.isAbstract = state.isAbstract
        clarified.roundCount = state.roundCount
        clarified.lastUserChoice = state.lastUserChoice
        clarified.goalType = state.goalType
        clarified.currentTree = state.currentTree
        clarified.goalSession = state.goalSession
        clarified.pendingGoalSwitch = state.pendingGoalSwitch
        if state.title.isEmpty, !state.draftGoal.isEmpty {
            clarified.title = state.draftGoal
            clarified.draftGoal = state.draftGoal
        }
        if finalResult != nil || state.resultType == "结果" {
            clarified.isAbstract = false
        }
        return ResultClarificationAIService.syncPresentationFields(clarified)
    }
}
