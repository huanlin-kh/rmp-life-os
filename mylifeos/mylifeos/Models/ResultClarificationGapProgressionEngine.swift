//
//  ResultClarificationGapProgressionEngine.swift
//  mylifeos
//
//  V1 多轮缺口递进：用户选择 → 合成 currentNode → 重新诊断 → 结果候选 → 继续问 / 收敛。
//  1000 案例统一路径：每一轮 A/B/C/D 选择后都必须走本引擎（除兜底/已收敛）。
//

import Foundation

enum ResultClarificationGapProgressionEngine {

    static func isAwaitingFreeInput(_ state: ResultClarificationLocalEngine.State) -> Bool {
        state.refinementStep.contains("自由输入")
            || state.judgmentBasis.contains(where: { $0.contains("等待自由输入") })
    }

    struct TurnPayload: Equatable, Codable {
        let originalInput: String
        let confirmedPath: [String]
        let currentNode: String
        let currentGap: String
        let question: String
        let options: [String]
        let canConverge: Bool
        let nextAction: String

        func jsonString() -> String {
            let payload: [String: Any] = [
                "originalInput": originalInput,
                "confirmedPath": confirmedPath,
                "currentNode": currentNode,
                "currentGap": currentGap,
                "question": question,
                "options": options,
                "canConverge": canConverge,
                "nextAction": nextAction,
            ]
            guard JSONSerialization.isValidJSONObject(payload),
                  let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys]),
                  let text = String(data: data, encoding: .utf8)
            else { return "" }
            return text
        }
    }

    // MARK: - Public

    static func shouldHandle(prior: ResultClarificationLocalEngine.State, message: String) -> Bool {
        if isConvergedState(prior), prior.pendingOptions.isEmpty {
            return isAnswerToken(message)
        }
        let active = ResultClarificationRefinement.hasActiveFlow(
            stage: prior.currentStage,
            pendingOptions: prior.pendingOptions,
            selectedPath: prior.selectedPath
        )
        guard active, !prior.pendingOptions.isEmpty else { return false }
        if ResultClarificationFallback.isFallbackMenu(prior.pendingOptions) { return false }
        if isGapFallbackMenu(prior.pendingOptions) { return true }
        return resolveChoice(message: message, prior: prior) != nil
    }

    static func processGoalConfirmResponse(
        choice: ResultClarificationGlobalRules.GoalConfirmChoice,
        userMessage: String,
        initialWish: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn? {
        let original = initialWish.isEmpty ? prior.subtitle : initialWish
        switch choice {
        case .adjust:
            return buildGoalAdjustTurn(
                original: original,
                prior: prior,
                choice: userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        case .affirm:
            let result = prior.currentResultSentence.isEmpty
                ? (prior.currentNode.isEmpty ? prior.draftGoal : prior.currentNode)
                : prior.currentResultSentence
            guard !result.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
            if let plan = ResultClarificationResultCandidateGenerator.startupChannelBreakdownPlan(
                resultSentence: result,
                initialWish: original,
                confirmedPath: prior.selectedPath
            ) {
                return buildQuestionTurn(
                    payload: TurnPayload(
                        originalInput: original,
                        confirmedPath: prior.selectedPath,
                        currentNode: result,
                        currentGap: plan.gapLabel,
                        question: plan.questionLead,
                        options: plan.options,
                        canConverge: false,
                        nextAction: plan.nextAction
                    ),
                    prior: prior,
                    choice: userMessage.trimmingCharacters(in: .whitespacesAndNewlines),
                    domainOverride: ResultClarificationPrimaryDomainLibrary.domain(byId: "startup_career")
                )
            }
            return acceptConfirmedGoalTurn(
                originalInput: original,
                result: result,
                prior: prior,
                choice: userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
    }

    static func processSelection(
        userMessage: String,
        initialWish: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn? {
        let original = initialWish.isEmpty ? prior.subtitle : initialWish
        guard !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }

        if isConvergedState(prior), prior.pendingOptions.isEmpty, isAnswerToken(userMessage) {
            return idempotentConvergedTurn(originalInput: original, prior: prior)
        }

        if isGapFallbackMenu(prior.pendingOptions),
           let choice = resolveChoice(message: userMessage, prior: prior) {
            return handleGapFallbackChoice(choice: choice, original: original, prior: prior)
        }

        guard let choice = resolveChoice(message: userMessage, prior: prior) else { return nil }

        if choice == "E" || choice.localizedCaseInsensitiveContains("以上都不是") {
            return buildFreeInputTurn(choice: choice, original: original, prior: prior)
        }

        if shouldConfirmVisionResultSelection(original: original, prior: prior) {
            return confirmVisionResultSelectionTurn(
                originalInput: original,
                confirmedResult: choice,
                prior: prior
            )
        }

        if choice.contains("自由输入") || choice.contains("自己输入") {
            return buildFreeInputTurn(choice: choice, original: original, prior: prior)
        }

        if isComponentConfirmRound(prior) {
            return handleComponentConfirm(choice: choice, original: original, prior: prior)
        }

        if isMetaChoice(choice), !isComponentConfirmRound(prior) {
            return handleMetaConfirm(choice: choice, original: original, prior: prior)
        }

        return advanceAfterSelection(
            choice: choice,
            original: original,
            prior: prior,
            confirmedPath: nil,
            currentNode: nil
        )
    }

    static func processOpenText(
        userMessage: String,
        initialWish: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn? {
        let original = initialWish.isEmpty ? prior.subtitle : initialWish
        guard !original.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }

        let choice = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(userMessage)
        guard !choice.isEmpty, !isAnswerToken(choice) else { return nil }

        return advanceAfterSelection(
            choice: choice,
            original: original,
            prior: prior,
            confirmedPath: nil,
            currentNode: nil
        )
    }

    // MARK: - Core progression

    private static func advanceAfterSelection(
        choice: String,
        original: String,
        prior: ResultClarificationLocalEngine.State,
        confirmedPath: [String]?,
        currentNode: String?
    ) -> ResultClarificationLocalEngine.Turn? {
        let path = confirmedPath ?? ResultClarificationCurrentNodeSynthesizer.appendSelection(
            confirmedPath: prior.selectedPath,
            originalInput: original,
            selection: choice
        )
        let node = currentNode ?? ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: original,
            confirmedPath: path
        )

        if shouldDrillDownGenericWealthResult(original: original, currentNode: node) {
            return planNextTurn(
                original: original,
                confirmedPath: path,
                currentNode: node,
                choice: choice,
                prior: prior
            )
        }

        if let shellTurn = buildAbstractShellQuestionIfNeeded(
            original: original,
            confirmedPath: path,
            currentNode: node,
            choice: choice,
            prior: prior
        ) {
            return shellTurn
        }

        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: node) {
            if let plan = ResultClarificationResultCandidateGenerator.startupChannelBreakdownPlan(
                resultSentence: node,
                initialWish: original,
                confirmedPath: path
            ) {
                return buildQuestionTurn(
                    payload: TurnPayload(
                        originalInput: original,
                        confirmedPath: path,
                        currentNode: node,
                        currentGap: plan.gapLabel,
                        question: plan.questionLead,
                        options: plan.options,
                        canConverge: false,
                        nextAction: plan.nextAction
                    ),
                    prior: prior,
                    choice: choice,
                    domainOverride: ResultClarificationPrimaryDomainLibrary.domain(byId: "startup_career")
                )
            }
            return convergeTurn(
                originalInput: original,
                confirmedPath: path,
                currentNode: node,
                prior: prior,
                choice: choice
            )
        }

        if prior.roundCount >= ResultClarificationConvergence.maxSelectionRounds {
            return forceConvergeTurn(
                originalInput: original,
                confirmedPath: path,
                currentNode: node,
                prior: prior,
                choice: choice
            )
        }

        return planNextTurn(
            original: original,
            confirmedPath: path,
            currentNode: node,
            choice: choice,
            prior: prior
        )
    }

    private static func shouldDrillDownGenericWealthResult(original: String, currentNode: String) -> Bool {
        let root = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(original).lowercased()
        let node = currentNode.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let isVagueWealthRoot = root.contains("有钱") || root == "赚钱" || root == "搞钱"
            || root == "挣钱" || root == "财富" || root == "发财"
        guard isVagueWealthRoot else { return false }
        let genericIncomeNodes = [
            "获得副业收入",
            "增加月收入",
            "获得第一桶金",
            "获得稳定现金流",
            "获得收入",
            "获得稳定收入",
        ]
        return genericIncomeNodes.contains { node == $0.lowercased() }
    }

    private static func buildAbstractShellQuestionIfNeeded(
        original: String,
        confirmedPath: [String],
        currentNode: String,
        choice: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn? {
        let context = ResultClarificationNextStepMap.FollowUpContext(
            currentDomain: prior.currentCategory,
            currentNode: currentNode,
            confirmedPath: confirmedPath,
            lastUserChoice: choice,
            lastOptions: prior.pendingOptions,
            initialWish: original,
            lastSelection: choice
        )
        guard let candidate = ResultClarificationResultCandidateGenerator.generate(
            currentNode: currentNode,
            context: context
        ), candidate.patternId == "abstract_outcome_shell_open_clarification"
            || candidate.patternId == "long_term_dream_open_clarification"
        else {
            return nil
        }

        return buildQuestionTurn(
            payload: TurnPayload(
                originalInput: original,
                confirmedPath: confirmedPath,
                currentNode: currentNode,
                currentGap: candidate.gapLabel,
                question: candidate.questionLead,
                options: candidate.options,
                canConverge: false,
                nextAction: candidate.nextAction
            ),
            prior: prior,
            choice: choice
        )
    }

    private static func planNextTurn(
        original: String,
        confirmedPath: [String],
        currentNode: String,
        choice: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn? {
        let context = ResultClarificationNextStepMap.FollowUpContext(
            currentDomain: prior.currentCategory,
            currentNode: currentNode,
            confirmedPath: confirmedPath,
            lastUserChoice: choice,
            lastOptions: prior.pendingOptions,
            initialWish: original,
            lastSelection: choice
        )

        let alternateSet = prior.refinementStep.contains("alternate:") ? 1 : 0

        if let candidate = ResultClarificationResultCandidateGenerator.generate(
            currentNode: currentNode,
            context: context,
            alternateSet: alternateSet
        ) {
            return buildQuestionTurn(
                payload: TurnPayload(
                    originalInput: original,
                    confirmedPath: confirmedPath,
                    currentNode: currentNode,
                    currentGap: candidate.gapLabel,
                    question: candidate.questionLead,
                    options: candidate.options,
                    canConverge: false,
                    nextAction: candidate.nextAction
                ),
                prior: prior,
                choice: choice
            )
        }

        if let subPlan = ResultClarificationProgressRuleEngine.planForSynthesizedNode(
            currentNode: currentNode,
            context: context
        ) {
            return buildQuestionTurn(
                payload: TurnPayload(
                    originalInput: original,
                    confirmedPath: confirmedPath,
                    currentNode: currentNode,
                    currentGap: subPlan.gapLabel,
                    question: subPlan.questionLead,
                    options: subPlan.options,
                    canConverge: false,
                    nextAction: subPlan.nextAction
                ),
                prior: prior,
                choice: choice
            )
        }

        if let stepPlan = ResultClarificationProgressRuleEngine.planStep(context: context) {
            return buildQuestionTurn(
                payload: TurnPayload(
                    originalInput: original,
                    confirmedPath: confirmedPath,
                    currentNode: currentNode,
                    currentGap: stepPlan.outputMode.rawValue,
                    question: stepPlan.questionLead,
                    options: stepPlan.options,
                    canConverge: false,
                    nextAction: stepPlan.outputMode.rawValue
                ),
                prior: prior,
                choice: choice
            )
        }

        let plan = ResultClarificationTurnPlanner.plan(
            userInput: currentNode,
            context: context
        )

        if plan.diagnosis.canStop,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: currentNode) {
            return convergeTurn(
                originalInput: original,
                confirmedPath: confirmedPath,
                currentNode: currentNode,
                prior: prior,
                choice: choice
            )
        }

        let options = ResultClarificationResultCandidateGenerator.sanitizeOptions(plan.question.options)
        guard !options.isEmpty else {
            return forceConvergeTurn(
                originalInput: original,
                confirmedPath: confirmedPath,
                currentNode: currentNode,
                prior: prior,
                choice: choice
            )
        }

        return buildQuestionTurn(
            payload: TurnPayload(
                originalInput: original,
                confirmedPath: confirmedPath,
                currentNode: currentNode,
                currentGap: plan.diagnosis.currentGap,
                question: plan.question.question,
                options: options,
                canConverge: false,
                nextAction: plan.diagnosis.nextQuestionGoal
            ),
            prior: prior,
            choice: choice
        )
    }

    // MARK: - Component / meta confirm

    private static func buildGoalAdjustTurn(
        original: String,
        prior: ResultClarificationLocalEngine.State,
        choice: String
    ) -> ResultClarificationLocalEngine.Turn {
        buildQuestionTurn(
            payload: TurnPayload(
                originalInput: original,
                confirmedPath: prior.selectedPath,
                currentNode: prior.currentNode.isEmpty ? original : prior.currentNode,
                currentGap: "调整目标",
                question: "好的，你想怎么调整这个目标？",
                options: ["补充目标表述", "缩小目标范围", "重新描述目标", "换一个同领域方向"],
                canConverge: false,
                nextAction: "目标调整"
            ),
            prior: prior,
            choice: choice
        )
    }

    private static func acceptConfirmedGoalTurn(
        originalInput: String,
        result: String,
        prior: ResultClarificationLocalEngine.State,
        choice: String
    ) -> ResultClarificationLocalEngine.Turn {
        let trimmed = result.trimmingCharacters(in: .whitespacesAndNewlines)
        var state = prior
        state.currentNode = trimmed
        state.draftGoal = trimmed
        state.title = trimmed
        state.subtitle = originalInput
        state.currentStage = "confirm"
        state.resultType = "结果"
        state.isAbstract = false
        state.pendingOptions = []
        state.lastUserChoice = choice
        state.roundCount = prior.roundCount + 1
        state.refinementStep = "goal_confirm_accepted"
        state.currentResultSentence = trimmed
        syncLockedDomain(for: trimmed, state: &state)
        state.judgmentBasis = [
            "用户已确认目标结果",
            "currentResult=\(trimmed)",
        ]

        let final = ResultClarificationConvergence.buildFinalResult(
            initialWish: originalInput,
            selectedPath: prior.selectedPath,
            draftGoal: trimmed,
            domain: prior.currentCategory,
            goalType: prior.goalType
        )

        return ResultClarificationLocalEngine.Turn(
            reply: """
            已确认结果：\(trimmed)
            下一步进入验证目标AI。
            """,
            state: state,
            canProceedToValidation: true,
            resetOldPath: false,
            finalResult: final
        )
    }

    private static func handleComponentConfirm(
        choice: String,
        original: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn? {
        let lower = choice.lowercased()
        if lower.contains("不是") || lower.contains("调整") {
            return buildGoalAdjustTurn(original: original, prior: prior, choice: choice)
        }

        guard lower.contains("是") else { return nil }

        let currentNode = !prior.draftGoal.isEmpty
            ? prior.draftGoal
            : (ResultClarificationProgressRuleEngine.componentAnchorKey(from: original)
                ?? ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(original))
        let path = prior.selectedPath.isEmpty
            ? [currentNode]
            : prior.selectedPath

        let components = ResultClarificationGoalStructure.componentItems(for: original)
        if components.count >= 2 {
            return buildQuestionTurn(
                payload: TurnPayload(
                    originalInput: original,
                    confirmedPath: path,
                    currentNode: currentNode,
                    currentGap: "组成聚焦",
                    question: "你想先聚焦哪一部分？",
                    options: Array(components.prefix(4)),
                    canConverge: false,
                    nextAction: "聚焦目标组成部分"
                ),
                prior: prior,
                choice: choice
            )
        }

        return advanceAfterSelection(
            choice: choice,
            original: original,
            prior: prior,
            confirmedPath: path,
            currentNode: currentNode
        )
    }

    private static func handleMetaConfirm(
        choice: String,
        original: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn? {
        if let resolved = ResultClarificationGlobalRules.resolveGoalConfirmChoice(
            message: choice,
            pendingOptions: prior.pendingOptions,
            refinementStep: prior.refinementStep
        ) {
            switch resolved {
            case .adjust:
                return buildGoalAdjustTurn(original: original, prior: prior, choice: choice)
            case .affirm:
                break
            }
        } else if choice.lowercased().contains("不是") || choice.lowercased().contains("调整") {
            return buildGoalAdjustTurn(original: original, prior: prior, choice: choice)
        }

        let node = prior.currentNode.isEmpty ? prior.draftGoal : prior.currentNode
        guard !node.isEmpty else { return nil }
        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: node) {
            if let plan = ResultClarificationResultCandidateGenerator.startupChannelBreakdownPlan(
                resultSentence: node,
                initialWish: original,
                confirmedPath: prior.selectedPath
            ) {
                return buildQuestionTurn(
                    payload: TurnPayload(
                        originalInput: original,
                        confirmedPath: prior.selectedPath,
                        currentNode: node,
                        currentGap: plan.gapLabel,
                        question: plan.questionLead,
                        options: plan.options,
                        canConverge: false,
                        nextAction: plan.nextAction
                    ),
                    prior: prior,
                    choice: choice,
                    domainOverride: ResultClarificationPrimaryDomainLibrary.domain(byId: "startup_career")
                )
            }
            return convergeTurn(
                originalInput: original,
                confirmedPath: prior.selectedPath,
                currentNode: node,
                prior: prior,
                choice: choice
            )
        }
        return advanceAfterSelection(
            choice: choice,
            original: original,
            prior: prior,
            confirmedPath: prior.selectedPath,
            currentNode: node
        )
    }

    // MARK: - Gap fallback (E / 以上都不是)

    private static func buildGapFallbackTurn(
        original: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn {
        let node = prior.currentNode.isEmpty ? prior.draftGoal : prior.currentNode
        let lead = node.isEmpty
            ? "没关系，我们换个方式继续。请选择："
            : "没关系，我们先围绕「\(node)」继续。请选择："

        return buildQuestionTurn(
            payload: TurnPayload(
                originalInput: original,
                confirmedPath: prior.selectedPath,
                currentNode: node,
                currentGap: "候选不匹配",
                question: lead,
                options: ResultClarificationResultCandidateGenerator.gapFallbackOptions,
                canConverge: false,
                nextAction: "缺口递进兜底"
            ),
            prior: prior,
            choice: "E"
        )
    }

    private static func handleGapFallbackChoice(
        choice: String,
        original: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn? {
        let lower = choice.lowercased()
        let node = prior.currentNode.isEmpty ? prior.draftGoal : prior.currentNode

        if lower.contains("自由输入") || lower.contains("自己输入") {
            return buildFreeInputTurn(choice: choice, original: original, prior: prior)
        }

        if lower.contains("换一组") {
            var nextPrior = prior
            nextPrior.refinementStep = "gap:alternate:\(node)"
            return planNextTurn(
                original: original,
                confirmedPath: prior.selectedPath,
                currentNode: node,
                choice: choice,
                prior: nextPrior
            ) ?? buildGapFallbackTurn(original: original, prior: prior)
        }

        if lower.contains("回到上一步") {
            var path = prior.selectedPath
            if path.count > 1 { path.removeLast() }
            let rebuilt = ResultClarificationCurrentNodeSynthesizer.synthesize(
                originalInput: original,
                confirmedPath: path
            )
            var nextPrior = prior
            nextPrior.selectedPath = path
            nextPrior.currentNode = rebuilt
            nextPrior.draftGoal = rebuilt
            return planNextTurn(
                original: original,
                confirmedPath: path,
                currentNode: rebuilt,
                choice: choice,
                prior: nextPrior
            ) ?? buildGapFallbackTurn(original: original, prior: nextPrior)
        }

        if lower.contains("暂时使用") || lower.contains("当前结果") {
            let fallbackNode = node.isEmpty ? original : node
            return forceConvergeTurn(
                originalInput: original,
                confirmedPath: prior.selectedPath,
                currentNode: fallbackNode,
                prior: prior,
                choice: choice
            )
        }

        return nil
    }

    private static func buildFreeInputTurn(
        choice: String,
        original: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn {
        let node = prior.currentNode.isEmpty ? prior.draftGoal : prior.currentNode
        return buildQuestionTurn(
            payload: TurnPayload(
                originalInput: original,
                confirmedPath: prior.selectedPath,
                currentNode: node,
                currentGap: "自由输入",
                question: ResultClarificationFallback.freeInputPrompt,
                options: [],
                canConverge: false,
                nextAction: "等待自由输入"
            ),
            prior: prior,
            choice: choice
        )
    }

    private static func isGapFallbackMenu(_ options: [String]) -> Bool {
        guard options.count == ResultClarificationResultCandidateGenerator.gapFallbackOptions.count else {
            return false
        }
        return zip(options, ResultClarificationResultCandidateGenerator.gapFallbackOptions)
            .allSatisfy { actual, expected in
                actual.localizedCaseInsensitiveContains(expected.prefix(4))
                    || expected.localizedCaseInsensitiveContains(actual.prefix(4))
            }
    }

    // MARK: - Force converge

    private static func forceConvergeTurn(
        originalInput: String,
        confirmedPath: [String],
        currentNode: String,
        prior: ResultClarificationLocalEngine.State,
        choice: String
    ) -> ResultClarificationLocalEngine.Turn {
        let node = currentNode.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? originalInput
            : currentNode
        let replyPrefix = """
        我已经把你的目标澄清到当前最清晰的结果句：
        \(node)
        下一步交给验证目标AI继续量化。
        """

        if GoalClarificationStopGate.passesResultSentenceGate(currentNode: node) {
            let turn = convergeTurn(
                originalInput: originalInput,
                confirmedPath: confirmedPath,
                currentNode: node,
                prior: prior,
                choice: choice
            )
            return ResultClarificationLocalEngine.Turn(
                reply: replyPrefix,
                state: turn.state,
                canProceedToValidation: true,
                resetOldPath: false,
                finalResult: turn.finalResult
            )
        }

        var state = prior
        state.selectedPath = confirmedPath
        state.currentNode = node
        state.draftGoal = node
        state.title = node
        state.subtitle = originalInput
        state.currentStage = "confirm"
        state.resultType = "结果"
        state.isAbstract = false
        state.pendingOptions = []
        state.lastUserChoice = choice
        state.roundCount = prior.roundCount + 1
        state.refinementStep = "gap:max_rounds"
        state.judgmentBasis = [
            "已达最大追问轮数，输出当前最清晰结果句",
            "currentNode=\(node)",
        ]

        let final = ResultClarificationConvergence.buildFinalResult(
            initialWish: originalInput,
            selectedPath: confirmedPath,
            draftGoal: node,
            domain: prior.currentCategory,
            goalType: prior.goalType
        )

        return ResultClarificationLocalEngine.Turn(
            reply: replyPrefix,
            state: state,
            canProceedToValidation: true,
            resetOldPath: false,
            finalResult: final
        )
    }

    // MARK: - Vision result selection

    private static func shouldConfirmVisionResultSelection(
        original: String,
        prior: ResultClarificationLocalEngine.State
    ) -> Bool {
        let normalizedOriginal = original.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalizedOriginal.contains("财富自由") || normalizedOriginal.contains("财务自由") else {
            return false
        }
        return prior.refinementStep == "gap:first_round"
            && prior.roundCount == 0
            && !prior.pendingOptions.isEmpty
    }

    private static func confirmVisionResultSelectionTurn(
        originalInput: String,
        confirmedResult: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn {
        let result = confirmedResult.trimmingCharacters(in: .whitespacesAndNewlines)
        let path = ResultClarificationCurrentNodeSynthesizer.appendSelection(
            confirmedPath: prior.selectedPath,
            originalInput: originalInput,
            selection: result
        )

        var state = prior
        state.selectedPath = path
        state.currentNode = result
        state.draftGoal = result
        state.title = result
        state.subtitle = originalInput
        state.currentStage = "confirm"
        state.resultType = "结果"
        state.isAbstract = false
        state.pendingOptions = []
        state.lastUserChoice = result
        state.roundCount = prior.roundCount + 1
        state.refinementStep = "gap:result_selected"
        state.currentResultSentence = result
        state.judgmentBasis = [
            "结果选择层已确认，状态从 RESULT_SELECTING 推进到 RESULT_CONFIRMED",
            "currentResult=\(result)",
            "confirmedPath=\(path.joined(separator: " → "))",
        ]

        var goalSession = ResultClarificationGoalSessionManager.syncFromLocalState(state)
        goalSession.currentResult = result
        goalSession.currentStage = "confirm"
        goalSession.status = .confirming
        ResultClarificationGoalSessionManager.applyToLocalState(goalSession, state: &state)

        let final = ResultClarificationConvergence.buildFinalResult(
            initialWish: originalInput,
            selectedPath: path,
            draftGoal: result,
            domain: prior.currentCategory,
            goalType: prior.goalType
        )

        return ResultClarificationLocalEngine.Turn(
            reply: """
            已确认结果：\(result)
            下一步进入验证目标AI。
            """,
            state: state,
            canProceedToValidation: true,
            resetOldPath: false,
            finalResult: final
        )
    }

    // MARK: - Private helpers

    private static func isConvergedState(_ prior: ResultClarificationLocalEngine.State) -> Bool {
        if prior.refinementStep.contains("converge"), prior.pendingOptions.isEmpty {
            return true
        }
        if prior.currentStage == "confirm", prior.pendingOptions.isEmpty {
            let node = prior.currentNode.isEmpty ? prior.draftGoal : prior.currentNode
            return !node.isEmpty
                && GoalClarificationStopGate.passesResultSentenceGate(currentNode: node)
        }
        return false
    }

    private static func isComponentConfirmRound(_ prior: ResultClarificationLocalEngine.State) -> Bool {
        if prior.refinementStep.contains("Component") || prior.refinementStep.contains("component") {
            return true
        }
        return ResultClarificationGlobalRules.isConfirmYesAdjustMenu(prior.pendingOptions)
    }

    private static func isMetaChoice(_ text: String) -> Bool {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return ResultClarificationGlobalRules.resolveGoalConfirmChoice(
            message: text,
            pendingOptions: ResultClarificationGlobalRules.standardGoalConfirmMenu()
        ) != nil
            || t == "是"
            || t == "调整"
    }

    private static func isAnswerToken(_ message: String) -> Bool {
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return ["A", "B", "C", "D", "E", "确认", "调整", "是", "继续", "返回"].contains(normalized)
    }

    private static func realignDomainForSelection(
        choice: String,
        state: inout ResultClarificationLocalEngine.State
    ) {
        let trimmed = choice.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        for domain in ResultClarificationPrimaryDomainLibrary.domains {
            guard domain.candidates.contains(trimmed) else { continue }
            state.lockedDomainId = domain.id
            state.lockedDomainDisplay = domain.displayName
            state.currentCategory = domain.legacyEngineCategory
            var goalSession = state.goalSession
            goalSession.currentDomainId = domain.id
            goalSession.currentDomain = domain.displayName
            state.goalSession = goalSession
            break
        }
    }

    private static func resolveChoice(
        message: String,
        prior: ResultClarificationLocalEngine.State
    ) -> String? {
        let trimmed = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let letter = trimmed.uppercased()
        if ["A", "B", "C", "D", "E"].contains(letter) {
            let letters = ["A", "B", "C", "D", "E"]
            if let idx = letters.firstIndex(of: letter), idx < prior.pendingOptions.count {
                return prior.pendingOptions[idx].trimmingCharacters(in: .whitespacesAndNewlines)
            }
            if letter == "E" { return "E" }
            return nil
        }

        for option in prior.pendingOptions {
            let opt = option.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed == opt || trimmed.localizedCaseInsensitiveContains(opt) || opt.localizedCaseInsensitiveContains(trimmed) {
                return opt
            }
        }
        return nil
    }

    private static func idempotentConvergedTurn(
        originalInput: String,
        prior: ResultClarificationLocalEngine.State
    ) -> ResultClarificationLocalEngine.Turn {
        let node = prior.currentNode.isEmpty ? prior.draftGoal : prior.currentNode
        let final = prior.finalResultIfNeeded(original: originalInput, node: node)
        return ResultClarificationLocalEngine.Turn(
            reply: final.map { ResultClarificationConvergence.finalizeReply(for: $0) }
                ?? "结果澄清完成。\(node.isEmpty ? originalInput : node)",
            state: prior,
            canProceedToValidation: true,
            resetOldPath: false,
            finalResult: final
        )
    }

    private static func buildQuestionTurn(
        payload: TurnPayload,
        prior: ResultClarificationLocalEngine.State,
        choice: String,
        domainOverride: ResultClarificationPrimaryDomainLibrary.Domain? = nil
    ) -> ResultClarificationLocalEngine.Turn {
        let sanitized = ResultClarificationResultCandidateGenerator.sanitizeOptions(payload.options)
        let letters = ["A", "B", "C", "D"]
        let block = sanitized.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")

        var state = prior
        state.selectedPath = payload.confirmedPath
        state.currentNode = payload.currentNode
        state.draftGoal = payload.currentNode
        state.subtitle = payload.originalInput
        state.currentStage = "clarify"
        state.resultType = "愿望"
        state.isAbstract = true
        state.pendingOptions = sanitized.isEmpty
            ? Array(payload.options.prefix(4))
            : Array(sanitized.prefix(4))
        state.lastUserChoice = choice
        state.roundCount = prior.roundCount + 1
        state.refinementStep = "gap:\(payload.currentGap)"
        if let domainOverride {
            state.lockedDomainId = domainOverride.id
            state.lockedDomainDisplay = domainOverride.displayName
            state.currentCategory = domainOverride.legacyEngineCategory
            var goalSession = state.goalSession
            goalSession.currentDomainId = domainOverride.id
            goalSession.currentDomain = domainOverride.displayName
            state.goalSession = goalSession
        }
        state.judgmentBasis = [
            "缺口递进：\(payload.currentGap)",
            "currentNode=\(payload.currentNode)",
            "confirmedPath=\(payload.confirmedPath.joined(separator: " → "))",
            payload.nextAction,
            payload.jsonString(),
        ]

        let lead = payload.question.trimmingCharacters(in: .whitespacesAndNewlines)
        let reply: String
        if block.isEmpty {
            reply = lead
        } else if lead.isEmpty {
            reply = "\(block)\nE 以上都不是"
        } else {
            reply = "\(lead)\n\(block)\nE 以上都不是"
        }

        return ResultClarificationLocalEngine.Turn(
            reply: reply,
            state: state,
            canProceedToValidation: false,
            resetOldPath: false
        )
    }

    private static func syncLockedDomain(
        for resultNode: String,
        state: inout ResultClarificationLocalEngine.State
    ) {
        let domain = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: resultNode)
        state.lockedDomainId = domain.id
        state.lockedDomainDisplay = domain.displayName
        state.currentCategory = domain.legacyEngineCategory
        var goalSession = state.goalSession
        goalSession.currentDomainId = domain.id
        goalSession.currentDomain = domain.displayName
        goalSession.currentResult = resultNode
        goalSession.currentStage = "confirm"
        goalSession.status = .confirming
        state.goalSession = goalSession
    }

    private static func convergeTurn(
        originalInput: String,
        confirmedPath: [String],
        currentNode: String,
        prior: ResultClarificationLocalEngine.State,
        choice: String
    ) -> ResultClarificationLocalEngine.Turn {
        let final = ResultClarificationConvergence.buildFinalResult(
            initialWish: originalInput,
            selectedPath: confirmedPath,
            draftGoal: currentNode,
            domain: prior.currentCategory,
            goalType: prior.goalType
        )

        var state = prior
        state.selectedPath = confirmedPath
        state.currentNode = currentNode
        state.draftGoal = currentNode
        state.title = currentNode
        state.subtitle = originalInput
        state.currentStage = "confirm"
        state.resultType = "结果"
        state.isAbstract = false
        state.pendingOptions = ResultClarificationGlobalRules.standardGoalConfirmMenu()
        state.lastUserChoice = choice
        state.roundCount = prior.roundCount + 1
        state.refinementStep = "awaiting_goal_confirm"
        state.currentResultSentence = currentNode
        syncLockedDomain(for: currentNode, state: &state)
        state.judgmentBasis = [
            "缺口递进收敛：currentNode 已过结果句门槛，等待用户确认",
            "currentNode=\(currentNode)",
        ]

        return ResultClarificationLocalEngine.Turn(
            reply: ResultClarificationConvergence.finalizeReply(for: final),
            state: state,
            canProceedToValidation: false,
            resetOldPath: false,
            finalResult: final
        )
    }
}

private extension ResultClarificationLocalEngine.State {
    func finalResultIfNeeded(original: String, node: String) -> ResultClarificationConvergence.FinalResult? {
        guard !node.isEmpty else { return nil }
        return ResultClarificationConvergence.buildFinalResult(
            initialWish: original,
            selectedPath: selectedPath,
            draftGoal: node,
            domain: currentCategory,
            goalType: goalType
        )
    }
}
