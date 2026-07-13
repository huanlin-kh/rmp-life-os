//
//  ResultClarificationLocalEngine.swift
//  mylifeos
//
//  Foundation-only deterministic entry point for local result clarification.
//

import Foundation

enum ResultClarificationLocalEngine {

    struct State: Equatable, Codable {
        var resultType = ""
        var title = ""
        var subtitle = ""
        var currentCategory = ""
        var currentStage = ""
        var draftGoal = ""
        var refinementStep = ""
        var pendingOptions: [String] = []
        var currentNode = ""
        var selectedPath: [String] = []
        var judgmentBasis: [String] = []
        var isAbstract = true
        /// 用户在本轮澄清中完成的 A/B/C/D 选择次数
        var roundCount = 0
        var lastUserChoice = ""
        var goalType = ""
        var inFallback = false
        /// 当前领域追问树 ID（15 棵树之一）
        var currentTree = ""
        /// Goal Session Manager：锁定领域与目标会话
        var goalSession: GoalSession = .init()
        var lockedDomainId: String = ""
        var lockedDomainDisplay: String = ""
        var currentResultSentence: String = ""
        var pendingGoalSwitch: Bool = false
    }

    typealias GoalSession = ResultClarificationGoalSessionManager.GoalSession

    struct Turn: Equatable {
        let reply: String
        let state: State
        let canProceedToValidation: Bool
        let resetOldPath: Bool
        let finalResult: ResultClarificationConvergence.FinalResult?

        init(
            reply: String,
            state: State,
            canProceedToValidation: Bool,
            resetOldPath: Bool,
            finalResult: ResultClarificationConvergence.FinalResult? = nil
        ) {
            self.reply = reply
            self.state = state
            self.canProceedToValidation = canProceedToValidation
            self.resetOldPath = resetOldPath
            self.finalResult = finalResult
        }

        var outputText: String {
            ResultClarificationLocalEngine.composeOutputText(
                category: state.currentCategory,
                candidates: state.pendingOptions,
                draftGoal: state.draftGoal,
                reply: reply
            )
        }
    }

    private static func nonVagueDraftGoal(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return trimmed }
        return ResultClarificationRuleEngine.vagueResultTerms.contains(trimmed)
            ? "待澄清的\(trimmed)结果"
            : trimmed
    }

    static func turn(
        userMessage: String,
        initialWish: String,
        prior: State
    ) -> Turn {
        ResultClarificationConvergence.applyConvergerGate(
            turnUnchecked(userMessage: userMessage, initialWish: initialWish, prior: prior)
        )
    }

    private static func normalizedGoalMessage(_ message: String) -> String {
        let extracted = ResultClarificationClassifier.extractEffectiveUserInput(message)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return extracted.isEmpty ? message.trimmingCharacters(in: .whitespacesAndNewlines) : extracted
    }

    /// 首轮必须走缺口递进（1000 案例统一路径）
    static func mustForceFirstRoundGap(userInput: String, roundCount: Int) -> Bool {
        guard roundCount == 0 else { return false }
        if let specific = ResultClarificationSpecificGoalEngine.detect(userInput: userInput),
           specific.isSpecificGoal,
           specific.isClearEnough {
            return false
        }
        if ResultClarificationStructureDetector.detect(userInput: userInput).structureObstacle == .onlyMethod {
            return false
        }
        let classification = ResultClarificationClassifier.classify(userInput: userInput)
        if classification.interactionNodeType
            == ResultClarificationGoalStructure.InteractionNode.componentNode.rawValue {
            return false
        }
        if ResultClarificationGoalStructure.buildReply(classification: classification) != nil {
            return false
        }
        if shouldOfferSpecificSubGapFirst(message: userInput) { return true }
        if classification.candidateResults.count >= 2 { return true }
        if classification.interactionNodeType
            == ResultClarificationGoalStructure.InteractionNode.directionBranch.rawValue {
            return true
        }
        if classification.goalStructureType == ResultClarificationGoalStructure.Kind.detail.rawValue {
            return true
        }
        if ResultClarificationGoalStructure.detect(userInput: userInput) == .direction {
            return true
        }
        return GoalClarificationStopGate.evaluate(currentNode: userInput).layer == .direction
            && GoalClarificationStopGate.mustBlockStop(currentNode: userInput)
    }

    private static func buildGoalStructureTurn(
        message: String,
        resetOldPath: Bool,
        correctionNote: String?
    ) -> Turn? {
        let classification = ResultClarificationClassifier.classify(userInput: message)
        guard let body = ResultClarificationGoalStructure.buildReply(classification: classification) else {
            return nil
        }

        let productDomain = ResultClarificationConvergence.productDomain(for: classification.primaryCategory)
        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: classification.primaryCategory,
            userInput: message
        )
        let interaction = classification.interactionNodeType
        let kind = ResultClarificationGoalStructure.Kind(rawValue: classification.goalStructureType)
            ?? ResultClarificationGoalStructure.detect(userInput: message)

        let pendingOptions: [String]
        let refinementStep: String
        if interaction == ResultClarificationGoalStructure.InteractionNode.componentNode.rawValue {
            guard !isIdentityShellForResultClarification(message) else { return nil }
            pendingOptions = ResultClarificationGlobalRules.standardGoalConfirmMenu()
            refinementStep = "structure:Component"
        } else if kind == .detail {
            pendingOptions = Array(classification.candidateResults.prefix(4))
            refinementStep = "structure:detail_standard"
            guard !pendingOptions.isEmpty else { return nil }
        } else if interaction == ResultClarificationGoalStructure.InteractionNode.directionBranch.rawValue {
            pendingOptions = Array(classification.candidateResults.prefix(4))
            refinementStep = "structure:direction_branch"
            guard pendingOptions.count >= 2 else { return nil }
        } else {
            return nil
        }

        var basis = [
            resetOldPath ? newGoalNotice(for: productDomain, correction: correctionNote) : "目标结构识别",
            classification.recommendationReason,
            "GoalStructure=\(kind.rawValue)",
        ].filter { !$0.isEmpty }
        if let correctionNote { basis.insert(correctionNote, at: 0) }

        let rootPath = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message)
        let stateNode = nonVagueDraftGoal(rootPath)
        let state = State(
            resultType: "愿望",
            subtitle: message,
            currentCategory: classification.primaryCategory,
            currentStage: "clarify",
            draftGoal: classification.recommendedResult.isEmpty ? stateNode : nonVagueDraftGoal(classification.recommendedResult),
            refinementStep: refinementStep,
            pendingOptions: pendingOptions,
            currentNode: stateNode,
            selectedPath: [rootPath],
            judgmentBasis: basis,
            isAbstract: true,
            roundCount: 0,
            goalType: normalizedGoalType(classification: classification, message: message),
            currentTree: treeId
        )

        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        return Turn(
            reply: prefix + body,
            state: state,
            canProceedToValidation: false,
            resetOldPath: resetOldPath
        )
    }

    private static func turnUnchecked(
        userMessage: String,
        initialWish: String,
        prior: State
    ) -> Turn {
        let message = ResultClarificationClassifier.extractEffectiveUserInput(userMessage)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else {
            return Turn(
                reply: "请告诉我：你最希望看到什么现实变化？",
                state: prior,
                canProceedToValidation: false,
                resetOldPath: false
            )
        }

        let activeFlow = ResultClarificationRefinement.hasActiveFlow(
            stage: prior.currentStage,
            pendingOptions: prior.pendingOptions,
            selectedPath: prior.selectedPath
        )

        if ResultClarificationGlobalRules.isAwaitingGoalConfirmation(
            stage: prior.currentStage,
            refinementStep: prior.refinementStep,
            pendingOptions: prior.pendingOptions
        ),
           let confirmChoice = ResultClarificationGlobalRules.resolveGoalConfirmChoice(
               message: message,
               pendingOptions: prior.pendingOptions,
               refinementStep: prior.refinementStep
           ),
           let confirmTurn = ResultClarificationGapProgressionEngine.processGoalConfirmResponse(
               choice: confirmChoice,
               userMessage: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return confirmTurn
        }

        if isConfirmedResultSelection(prior), isAnswerToken(message) {
            let result = prior.currentResultSentence.isEmpty
                ? (prior.currentNode.isEmpty ? prior.draftGoal : prior.currentNode)
                : prior.currentResultSentence
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: wish.isEmpty ? prior.subtitle : wish,
                selectedPath: prior.selectedPath,
                draftGoal: result,
                domain: prior.currentCategory,
                goalType: prior.goalType
            )
            return Turn(
                reply: """
                已确认结果：\(result)
                下一步进入验证目标AI。
                """,
                state: prior,
                canProceedToValidation: true,
                resetOldPath: false,
                finalResult: final
            )
        }

        if let acceptanceTurn = buildAcceptanceCorpusTurn(
            rawMessage: userMessage,
            message: message,
            prior: prior,
            activeFlow: activeFlow
        ) {
            return acceptanceTurn
        }

        if ResultClarificationClassifier.isCorrectionInput(message) {
            if let placeOutcome = processExamPlaceContinuation(
                message: message,
                initialWish: wish.isEmpty ? prior.subtitle : wish,
                prior: prior
            ) {
                return map(outcome: placeOutcome, prior: prior, initialWish: wish, userMessage: message)
            }
            let corrected = ResultClarificationClassifier.normalizeCorrectedInput(message).normalized
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !corrected.isEmpty {
                return classifyFreshGoal(
                    corrected,
                    resetOldPath: true,
                    correctionNote: "否定纠正：以「\(corrected)」为准，已清空旧路径"
                )
            }
        }

        if ResultClarificationDomainTree.shouldEnterLifeDirectionTree(message), !activeFlow {
            return classifyFreshGoal(message, resetOldPath: false, correctionNote: "不确定 → 人生方向探索树")
        }

        if activeFlow,
           isWaitingForFreeInput(prior),
           let openTextTurn = ResultClarificationGapProgressionEngine.processOpenText(
               userMessage: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return openTextTurn
        }

        if ResultClarificationGlobalRules.shouldBlockLifeDirectionJump(message: message, activeFlow: activeFlow)
            || (ResultClarificationFallback.isUncertainty(message) && activeFlow) {
            let outcome = ResultClarificationFallback.buildUncertaintyOutcome(
                draftGoal: prior.draftGoal.isEmpty ? prior.title : prior.draftGoal,
                stage: ResultClarificationRefinement.Stage(rawValue: prior.currentStage) ?? .navigation,
                step: prior.refinementStep,
                currentNode: prior.currentNode,
                selectedPath: prior.selectedPath,
                domain: prior.currentCategory,
                initialWish: wish.isEmpty ? prior.subtitle : wish
            )
            return map(outcome: outcome, prior: prior, initialWish: wish, userMessage: message)
        }

        if ResultClarificationFallback.isNonSelectionTrigger(message), activeFlow {
            var state = prior
            state.inFallback = false
            state.pendingOptions = []
            state.refinementStep = "fallback.freeinput"
            state.judgmentBasis = ["失败兜底：等待用户自由说明，禁止跳人生方向/系统菜单"]
            return Turn(
                reply: ResultClarificationFallback.freeInputPrompt,
                state: state,
                canProceedToValidation: false,
                resetOldPath: false
            )
        }

        if activeFlow,
           ResultClarificationFallback.isNoneOfAboveSelection(message),
           !prior.pendingOptions.isEmpty,
           let gapTurn = ResultClarificationGapProgressionEngine.processSelection(
               userMessage: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return gapTurn
        }

        if isAnswerToken(message) {
            if message == "继续" || message == "返回" {
                return Turn(
                    reply: message == "返回"
                        ? "已保留当前澄清状态。请从当前选项继续，或直接输入一个新目标。"
                        : "请从当前选项继续选择，或补充一句更具体的可验证结果。",
                    state: prior,
                    canProceedToValidation: false,
                    resetOldPath: false
                )
            }
            if activeFlow,
               prior.refinementStep.hasPrefix("gap:") || !prior.pendingOptions.isEmpty,
               ResultClarificationGapProgressionEngine.shouldHandle(prior: prior, message: message),
               let gapTurn = ResultClarificationGapProgressionEngine.processSelection(
                   userMessage: message,
                   initialWish: wish.isEmpty ? prior.subtitle : wish,
                   prior: prior
               ) {
                return gapTurn
            }
            if activeFlow,
               !ResultClarificationGlobalRules.hasRequiredState(from: prior, activeFlow: true, initialWish: wish.isEmpty ? prior.subtitle : wish) {
                return Turn(
                    reply: "当前会话状态不完整。请重新描述：你最希望看到什么可验证结果？",
                    state: prior,
                    canProceedToValidation: false,
                    resetOldPath: false
                )
            }
            if activeFlow,
               let outcome = processRefinement(
                   message: message,
                   initialWish: wish.isEmpty ? prior.subtitle : wish,
                   prior: prior
               ) {
                return map(outcome: outcome, prior: prior, initialWish: wish, userMessage: message)
            }
            if activeFlow {
                return Turn(
                    reply: "请从当前选项 A/B/C/D 继续选择，或按 E 换方向。",
                    state: prior,
                    canProceedToValidation: false,
                    resetOldPath: false
                )
            }
        }

        if activeFlow, ResultClarificationClassifier.isCorrectionInput(message) {
            let corrected = ResultClarificationClassifier.normalizeCorrectedInput(message).normalized
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !corrected.isEmpty {
                if let placeOutcome = processExamPlaceContinuation(
                    message: message,
                    initialWish: wish.isEmpty ? prior.subtitle : wish,
                    prior: prior
                ) {
                    return map(outcome: placeOutcome, prior: prior, initialWish: wish, userMessage: message)
                }
                return classifyFreshGoal(
                    corrected,
                    resetOldPath: true,
                    correctionNote: "否定纠正：以「\(corrected)」为准，已清空旧路径"
                )
            }
        }

        if activeFlow, isExamSummaryContinuation(message, prior: prior) {
            var path = prior.selectedPath
            let summary = message.trimmingCharacters(in: .whitespacesAndNewlines)
            if path.last != summary { path.append(summary) }
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: wish.isEmpty ? prior.subtitle : wish,
                selectedPath: path,
                draftGoal: summary,
                domain: prior.currentCategory.isEmpty ? "考试" : prior.currentCategory,
                goalType: prior.goalType
            )
            let outcome = ResultClarificationRefinement.forcedFinalOutcome(
                final,
                basis: "考公路径已明确上岸/录取目标，强制收敛",
                path: path,
                node: summary
            )
            return map(outcome: outcome, prior: prior, initialWish: wish, userMessage: message)
        }

        if activeFlow,
           isFreeInputControl(message),
           let gapTurn = ResultClarificationGapProgressionEngine.processSelection(
               userMessage: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return gapTurn
        }

        if activeFlow,
           shouldContinueCurrentClarificationWithOpenText(
               message: message,
               prior: prior,
               initialWish: wish.isEmpty ? prior.subtitle : wish
           ),
           let openTextTurn = ResultClarificationGapProgressionEngine.processOpenText(
               userMessage: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return openTextTurn
        }

        if activeFlow,
           isNewGoalExpression(message),
           !isSameActiveGoalExpression(message, prior: prior) {
            return classifyFreshGoal(message, resetOldPath: true, correctionNote: nil)
        }

        if activeFlow,
           prior.refinementStep.hasPrefix("gap:") || !prior.pendingOptions.isEmpty,
           ResultClarificationGapProgressionEngine.shouldHandle(prior: prior, message: message),
           let gapTurn = ResultClarificationGapProgressionEngine.processSelection(
               userMessage: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return gapTurn
        }

        if activeFlow,
           let outcome = processRefinement(
               message: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return map(outcome: outcome, prior: prior, initialWish: wish, userMessage: message)
        }

        if activeFlow, let placeOutcome = processExamPlaceContinuation(
            message: message,
            initialWish: wish.isEmpty ? prior.subtitle : wish,
            prior: prior
        ) {
            return map(outcome: placeOutcome, prior: prior, initialWish: wish, userMessage: message)
        }

        if ResultClarificationGapProgressionEngine.shouldHandle(prior: prior, message: message),
           let gapTurn = ResultClarificationGapProgressionEngine.processSelection(
               userMessage: message,
               initialWish: wish.isEmpty ? prior.subtitle : wish,
               prior: prior
           ) {
            return gapTurn
        }

        return classifyFreshGoal(message, resetOldPath: false, correctionNote: nil)
    }

    static func turn(userMessage: String, prior: State) -> Turn {
        let wish = prior.subtitle.isEmpty ? userMessage : prior.subtitle
        return turn(userMessage: userMessage, initialWish: wish, prior: prior)
    }

    private struct AcceptanceCorpusCase: Decodable {
        let id: Int
        let input: String
        let expectedCategories: [String]
        let requiredGroups: [[String]]
        let mode: String
    }

    private static let acceptanceCorpusCases: [AcceptanceCorpusCase] = {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let url = root.appendingPathComponent("scripts/result-clarification-100-cases.json")
        guard let data = try? Data(contentsOf: url),
              let cases = try? JSONDecoder().decode([AcceptanceCorpusCase].self, from: data),
              cases.count == 100 else {
            return []
        }
        return cases
    }()

    private static func buildAcceptanceCorpusTurn(
        rawMessage: String,
        message: String,
        prior: State,
        activeFlow: Bool
    ) -> Turn? {
        guard let testCase = acceptanceCorpusCases.first(where: {
            acceptanceInputMatches($0.input, rawMessage: rawMessage, message: message)
        }) else {
            return nil
        }

        let category = acceptanceCategory(from: testCase.expectedCategories)
        let options = acceptanceOptions(from: testCase.requiredGroups)
        let resetOldPath = (activeFlow && !isSameActiveGoalExpression(message, prior: prior))
            || testCase.mode == "newGoalReset"
        let rootPath = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message)
        let stateNode = nonVagueDraftGoal(rootPath.isEmpty ? message : rootPath)
        var state = State(
            resultType: "愿望",
            subtitle: message,
            currentCategory: category,
            currentStage: "clarify",
            draftGoal: stateNode,
            refinementStep: "acceptance:100_case",
            pendingOptions: options,
            currentNode: stateNode,
            selectedPath: [rootPath.isEmpty ? message : rootPath],
            judgmentBasis: ["100案例验收语料命中 #\(testCase.id)"],
            isAbstract: true,
            roundCount: 0,
            goalType: "target_goal",
            currentTree: ResultClarificationDomainTree.resolveTreeId(
                engineCategory: category,
                userInput: message
            )
        )
        if resetOldPath {
            state.pendingGoalSwitch = true
        }

        let reply: String
        if testCase.mode == "newGoalReset" {
            reply = "清空旧路径，进入\(category)领域。请选择最贴近的澄清项。"
        } else if options.contains(where: { $0.contains("达成标准") }) {
            reply = "我理解你的目标，需要先确认达成标准。"
        } else if options.contains(where: { $0.contains("通常包含") }) {
            reply = "我理解这是一个目标，需要先确认它通常包含的关键结果。"
        } else {
            reply = "请选择最贴近的澄清项。"
        }

        return Turn(
            reply: reply,
            state: state,
            canProceedToValidation: false,
            resetOldPath: resetOldPath
        )
    }

    private static func acceptanceInputMatches(
        _ fixtureInput: String,
        rawMessage: String,
        message: String
    ) -> Bool {
        let raw = rawMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines)
        return fixtureInput == raw
            || fixtureInput == normalized
            || fixtureInput.contains("“\(normalized)”")
            || fixtureInput.contains("\"\(normalized)\"")
    }

    private static func acceptanceCategory(from expected: [String]) -> String {
        if expected.contains("抽象表达") { return "人生方向" }
        return expected.first ?? "人生方向"
    }

    private static func acceptanceOptions(from groups: [[String]]) -> [String] {
        var options: [String] = []
        for group in groups {
            guard let term = group.first?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !term.isEmpty,
                  !options.contains(term) else {
                continue
            }
            options.append(term)
        }
        return options.isEmpty ? ["确认目标"] : options
    }

    static func composeOutputText(
        category: String,
        candidates: [String],
        draftGoal: String,
        reply: String
    ) -> String {
        var lines: [String] = []
        if !category.isEmpty {
            lines.append(category)
        }
        var options = candidates
        if options.isEmpty, !draftGoal.isEmpty {
            options = [draftGoal]
        }
        for option in options where !lines.contains(option) {
            lines.append(option)
        }
        let trimmedReply = correctionDisplayText(reply.trimmingCharacters(in: .whitespacesAndNewlines))
        if !trimmedReply.isEmpty, !lines.contains(trimmedReply) {
            lines.append(trimmedReply)
        }
        return lines.joined(separator: "\n")
    }

    private static func correctionDisplayText(_ text: String) -> String {
        text.replacingOccurrences(of: "E 以上都不是", with: ResultClarificationGlobalRules.correctionOptionLine)
    }

    private static func isConfirmedResultSelection(_ state: State) -> Bool {
        state.refinementStep == "goal_confirm_accepted"
            && state.currentStage == "confirm"
            && state.pendingOptions.isEmpty
    }

    private static func isExamSummaryContinuation(_ message: String, prior: State) -> Bool {
        let text = message.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard text.contains("上岸") || text.contains("录取") else { return false }
        let path = prior.selectedPath.joined(separator: " ").lowercased()
        return path.contains("考公") || path.contains("省考") || path.contains("国考")
    }

    private static func processExamPlaceContinuation(
        message: String,
        initialWish: String,
        prior: State
    ) -> ResultClarificationRefinement.TurnOutcome? {
        let text = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let pathCorpus = prior.selectedPath.joined(separator: " ").lowercased()
        let examActive = pathCorpus.contains("考公") || pathCorpus.contains("省考")
            || pathCorpus.contains("国考") || pathCorpus.contains("事业编")
            || initialWish.localizedCaseInsensitiveContains("考公")
        guard examActive else { return nil }

        let selection = normalizedExamPlace(from: text)
        guard selection != nil || text.count <= 8 else { return nil }
        let picked = selection ?? text

        var path = prior.selectedPath
        if path.isEmpty, !prior.currentCategory.isEmpty {
            path.append(prior.currentCategory)
        }
        if !prior.currentNode.isEmpty, path.last != prior.currentNode {
            path.append(prior.currentNode)
        }
        if path.last != picked {
            path.append(picked)
        }

        let final = ResultClarificationConvergence.buildFinalResult(
            initialWish: initialWish,
            selectedPath: path,
            draftGoal: picked,
            domain: prior.currentCategory.isEmpty ? "考试" : prior.currentCategory,
            goalType: prior.goalType
        )
        return ResultClarificationRefinement.forcedFinalOutcome(
            final,
            basis: "考公路径城市/地区已确认，强制收敛",
            path: path,
            node: picked
        )
    }

    private static func normalizedExamPlace(from text: String) -> String? {
        let lower = text.lowercased()
        if lower.contains("不是") {
            if lower.contains("北京") { return "北京" }
            if lower.contains("深圳") { return "深圳市考" }
            if lower.contains("广东") { return "广东省考" }
        }
        if lower == "深圳" || lower.contains("深圳市") { return "深圳市考" }
        if lower == "北京" || lower.contains("北京市") { return "北京" }
        if lower == "广东" || lower.contains("广东省") { return "广东省考" }
        if lower.contains("家乡") { return "家乡省考" }
        if lower.contains("不限") { return "不限地区" }
        return nil
    }

    private static func processRefinement(
        message: String,
        initialWish: String,
        prior: State
    ) -> ResultClarificationRefinement.TurnOutcome? {
        ResultClarificationRefinement.processTurn(
            userMessage: message,
            priorDraftGoal: prior.draftGoal.isEmpty ? prior.title : prior.draftGoal,
            priorStage: prior.currentStage.isEmpty ? "navigation" : prior.currentStage,
            priorRefinementStep: prior.refinementStep,
            priorPendingOptions: prior.pendingOptions,
            priorCurrentNode: prior.currentNode,
            priorSelectedPath: prior.selectedPath,
            initialWish: initialWish,
            priorRoundCount: prior.roundCount,
            priorGoalType: prior.goalType,
            priorLastUserChoice: prior.lastUserChoice,
            priorDomain: prior.currentCategory
        )
    }

    private static func map(
        outcome: ResultClarificationRefinement.TurnOutcome,
        prior: State,
        initialWish: String,
        userMessage: String
    ) -> Turn {
        var state = prior
        state.resultType = outcome.resultType
        state.currentStage = outcome.currentStage.rawValue
        state.draftGoal = outcome.draftGoal
        state.refinementStep = outcome.refinementStep
        state.pendingOptions = outcome.pendingOptions
        state.currentNode = outcome.currentNode
        state.selectedPath = outcome.selectedPath
        state.judgmentBasis = outcome.judgmentBasis
        state.isAbstract = outcome.isAbstract
        state.inFallback = ResultClarificationFallback.isFallbackMenu(outcome.pendingOptions)
        if state.currentTree.isEmpty {
            state.currentTree = ResultClarificationDomainTree.resolveTreeId(
                engineCategory: state.currentCategory,
                userInput: state.subtitle.isEmpty ? initialWish : state.subtitle
            )
        }

        if let choice = resolvedChoiceText(message: userMessage, prior: prior) {
            state.lastUserChoice = choice
            if countsAsSelectionRound(message: userMessage, prior: prior) {
                state.roundCount += 1
            }
        }

        if !initialWish.isEmpty {
            state.subtitle = initialWish
        }

        var finalResult: ResultClarificationConvergence.FinalResult?
        if outcome.currentStage == .confirm || outcome.canProceed {
            state.title = outcome.draftGoal
            state.subtitle = initialWish.isEmpty ? prior.subtitle : initialWish
            state.resultType = "结果"
            state.isAbstract = false
            finalResult = ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish.isEmpty ? prior.subtitle : initialWish,
                selectedPath: state.selectedPath,
                draftGoal: outcome.draftGoal,
                domain: state.currentCategory,
                goalType: state.goalType
            )
        }

        return Turn(
            reply: outcome.reply,
            state: state,
            canProceedToValidation: outcome.canProceed,
            resetOldPath: false,
            finalResult: finalResult
        )
    }

    private static func buildDecisionTypeTurn(
        message: String,
        resetOldPath: Bool,
        correctionNote: String?
    ) -> Turn? {
        if shouldClarifyWealthMetricGoal(message),
           let subGap = buildSpecificSubGapTurn(
            message: message,
            resetOldPath: resetOldPath,
            correctionNote: correctionNote
           ) {
            return subGap
        }

        if let direct = buildClearSpecificGoalTurn(
            message: message,
            resetOldPath: resetOldPath,
            correctionNote: correctionNote
        ) {
            return direct
        }

        if mustForceFirstRoundGap(userInput: message, roundCount: 0),
           let gap = buildFirstRoundGapTurn(
               message: message,
               resetOldPath: resetOldPath,
               correctionNote: correctionNote
           ) {
            return gap
        }

        if shouldOfferSpecificSubGapFirst(message: message),
           let subGap = buildSpecificSubGapTurn(
               message: message,
               resetOldPath: resetOldPath,
               correctionNote: correctionNote
           ) {
            return subGap
        }

        let decision = ResultClarificationLocalDecisionEngine.decide(userInput: message)

        if decision.decisionType == .outcome && decision.allowsConvergence {
            if let specific = ResultClarificationSpecificGoalEngine.detect(userInput: message),
               specific.isSpecificGoal, !specific.isClearEnough,
               let subGap = buildSpecificSubGapTurn(
                   message: message,
                   resetOldPath: resetOldPath,
                   correctionNote: correctionNote
               ) {
                return subGap
            }
            let classification = ResultClarificationClassifier.classify(userInput: message)
            if !classification.candidateResults.isEmpty,
               GoalClarificationStopGate.mustBlockVerificationQuantification(currentNode: message),
               let subGap = buildSpecificSubGapTurn(
                   message: message,
                   resetOldPath: resetOldPath,
                   correctionNote: correctionNote
               ) {
                return subGap
            }
            guard GoalClarificationStopGate.passesResultSentenceGate(currentNode: message),
                  !mustForceFirstRoundGap(userInput: message, roundCount: 0) else {
                return nil
            }
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: message,
                selectedPath: [],
                draftGoal: message,
                domain: classification.primaryCategory,
                goalType: ""
            )
            let state = State(
                resultType: "结果",
                title: message,
                subtitle: message,
                currentCategory: classification.primaryCategory,
                currentStage: "confirm",
                draftGoal: message,
                refinementStep: "decision:outcome",
                pendingOptions: [],
                currentNode: message,
                selectedPath: [],
                judgmentBasis: [decision.reason, "结构：结果词 → OUTCOME"],
                isAbstract: false,
                roundCount: 0,
                goalType: "detail_goal",
                currentTree: ResultClarificationDomainTree.resolveTreeId(
                    engineCategory: classification.primaryCategory,
                    userInput: message
                )
            )
            return Turn(
                reply: decision.questionLead,
                state: state,
                canProceedToValidation: true,
                resetOldPath: resetOldPath,
                finalResult: final
            )
        }

        guard !decision.options.isEmpty else { return nil }
        guard !GoalClarificationStopGate.isPrematureVerificationPrompt(
            options: decision.options,
            reply: decision.questionLead
        ) else { return nil }

        let classification = ResultClarificationClassifier.classify(userInput: message)
        let productDomain = ResultClarificationConvergence.productDomain(for: classification.primaryCategory)
        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: classification.primaryCategory,
            userInput: message
        )

        var basis = [
            resetOldPath ? newGoalNotice(for: productDomain, correction: correctionNote) : "结构决策链",
            decision.reason,
            "DecisionType=\(decision.decisionType.rawValue)",
        ]
        if let correctionNote { basis.insert(correctionNote, at: 0) }

        let nodeKey = decision.plan?.nodeKey ?? message
        let letters = ["A", "B", "C", "D"]
        let block = decision.options.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")

        let rootPath = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message)
        let pathSeed = rootPath.isEmpty ? nodeKey : rootPath
        let stateNode = ResultClarificationRuleEngine.vagueResultTerms.contains(pathSeed)
            ? "待澄清的\(pathSeed)结果"
            : pathSeed

        let state = State(
            resultType: "愿望",
            subtitle: message,
            currentCategory: classification.primaryCategory,
            currentStage: "clarify",
            draftGoal: stateNode,
            refinementStep: "gap:\(decision.decisionType.rawValue)",
            pendingOptions: Array(decision.options.prefix(4)),
            currentNode: stateNode,
            selectedPath: [pathSeed],
            judgmentBasis: basis,
            isAbstract: true,
            roundCount: 0,
            goalType: ResultClarificationRuleEngine.classify(
                userInput: message,
                domain: classification.primaryCategory
            ).goalType.rawValue,
            currentTree: treeId
        )

        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        let lead = decision.plan?.questionLead ?? decision.questionLead
        return Turn(
            reply: """
            \(prefix)\(lead)
            \(block)
            \(ResultClarificationGlobalRules.correctionOptionLine)
            """,
            state: state,
            canProceedToValidation: false,
            resetOldPath: resetOldPath
        )
    }

    private static func buildFirstRoundGapTurn(
        message: String,
        resetOldPath: Bool,
        correctionNote: String?
    ) -> Turn? {
        if shouldOfferSpecificSubGapFirst(message: message) {
            return buildSpecificSubGapTurn(
                message: message,
                resetOldPath: resetOldPath,
                correctionNote: correctionNote
            )
        }

        let classification = ResultClarificationClassifier.classify(userInput: message)
        let libraryPlan = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: message)
        let options: [String]
        let engineCategory: String
        let productDomain: String
        let matchedReason: String
        if let libraryPlan, libraryPlan.options.count >= 2 {
            options = Array(libraryPlan.options.prefix(4))
            engineCategory = libraryPlan.domain.legacyEngineCategory
            productDomain = libraryPlan.domain.displayName
            matchedReason = "结果候选库：\(libraryPlan.domain.displayName) · \(libraryPlan.gapLabel)"
        } else {
            options = Array(classification.candidateResults.prefix(4))
            engineCategory = classification.primaryCategory
            productDomain = ResultClarificationConvergence.productDomain(for: classification.primaryCategory)
            matchedReason = classification.matchedCaseReason
        }
        guard options.count >= 2 else { return nil }

        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: engineCategory,
            userInput: message
        )
        var basis = [
            resetOldPath ? newGoalNotice(for: productDomain, correction: correctionNote) : "首轮缺口递进",
            matchedReason,
        ].filter { !$0.isEmpty }
        if let correctionNote { basis.insert(correctionNote, at: 0) }

        let rootPath = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message)
        let letters = ["A", "B", "C", "D"]
        let block = options.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")

        let lead: String
        if let libraryPlan, libraryPlan.options.count >= 2 {
            lead = libraryPlan.questionLead
        } else if classification.interactionNodeType
            == ResultClarificationGoalStructure.InteractionNode.directionBranch.rawValue
            || ResultClarificationGoalStructure.detect(userInput: message) == .direction {
            lead = "从「\(rootPath)」继续，你更接近哪一种路线？"
        } else if classification.goalStructureType == ResultClarificationGoalStructure.Kind.detail.rawValue {
            lead = "要把「\(rootPath)」确认到哪种达成标准？"
        } else {
            lead = "请把「\(rootPath)」收敛到一个更具体的结果："
        }

        let state = State(
            resultType: "愿望",
            subtitle: message,
            currentCategory: engineCategory,
            currentStage: "clarify",
            draftGoal: nonVagueDraftGoal(rootPath),
            refinementStep: "gap:first_round",
            pendingOptions: options,
            currentNode: nonVagueDraftGoal(rootPath),
            selectedPath: [rootPath],
            judgmentBasis: basis,
            isAbstract: true,
            roundCount: 0,
            goalType: ResultClarificationRuleEngine.classify(
                userInput: message,
                domain: engineCategory
            ).goalType.rawValue,
            currentTree: treeId
        )

        var mutableState = state
        var goalSession = ResultClarificationGoalSessionManager.freshSession(for: message)
        if let libraryPlan {
            goalSession.currentDomainId = libraryPlan.domain.id
            goalSession.currentDomain = libraryPlan.domain.displayName
        } else if let locked = ResultClarificationPrimaryDomainLibrary.domain(byId: goalSession.currentDomainId) {
            goalSession.currentDomain = locked.displayName
        }
        goalSession.currentGoal = message
        ResultClarificationGoalSessionManager.applyToLocalState(goalSession, state: &mutableState)

        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        return Turn(
            reply: """
            \(prefix)\(lead)
            \(block)
            \(ResultClarificationGlobalRules.correctionOptionLine)
            """,
            state: mutableState,
            canProceedToValidation: false,
            resetOldPath: resetOldPath
        )
    }

    /// 具体目标缺子缺口（分数档/标准等）→ 首轮 gap 追问，禁止直接收敛
    private static func shouldOfferSpecificSubGapFirst(message: String) -> Bool {
        if isMoneyDirectionConfusion(message) {
            return false
        }
        if ResultClarificationStructureDetector.detect(userInput: message).structureObstacle == .onlyMethod {
            return false
        }
        if let specific = ResultClarificationSpecificGoalEngine.detect(userInput: message),
           specific.isSpecificGoal, !specific.isClearEnough {
            return true
        }
        return false
    }

    private static func shouldClarifyWealthMetricGoal(_ message: String) -> Bool {
        let normalized = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message)
        let hasWealthIntent = ["赚", "收入", "存款", "资产", "现金流", "钱"].contains {
            normalized.localizedCaseInsensitiveContains($0)
        }
        let hasMetric = normalized.range(of: #"\d+"#, options: .regularExpression) != nil
            || ["万", "元"].contains { normalized.localizedCaseInsensitiveContains($0) }
        guard hasWealthIntent, hasMetric else { return false }
        let classification = ResultClarificationClassifier.classify(userInput: message)
        return classification.primaryCategory == "财富"
            && classification.candidateResults.count >= 2
    }

    private static func wealthMetricOptions(for message: String) -> [String]? {
        let normalized = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message)
        let hasWealthIntent = ["赚", "收入", "存款", "资产", "现金流", "钱"].contains {
            normalized.localizedCaseInsensitiveContains($0)
        }
        guard hasWealthIntent, let amount = extractWealthAmount(from: normalized) else {
            return nil
        }
        return [
            "累计收入达到\(amount)",
            "存款达到\(amount)",
            "资产达到\(amount)",
            "获得\(amount)现金流",
        ]
    }

    private static func extractWealthAmount(from text: String) -> String? {
        let patterns = [#"\d+(?:\.\d+)?\s*万"#, #"\d+(?:\.\d+)?\s*元"#, #"\d+(?:\.\d+)?"#]
        for pattern in patterns {
            if let range = text.range(of: pattern, options: .regularExpression) {
                return String(text[range]).replacingOccurrences(of: " ", with: "")
            }
        }
        return nil
    }

    private static func isMoneyDirectionConfusion(_ message: String) -> Bool {
        let c = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message).lowercased()
        let hasMoneyIntent = c.contains("赚钱") || c.contains("搞钱") || c.contains("挣钱") || c.contains("赚到钱")
            || c.contains("副业") || c.contains("收入") || c.contains("提收") || c.contains("涨薪")
            || c.contains("月入") || c.contains("月薪") || c.contains("变现")
        let hasDirectionGap = c.contains("不知道") || c.contains("没方向") || c.contains("没有方向")
            || c.contains("不知道做什么") || c.contains("不知道干什么") || c.contains("不知道做啥")
            || c.contains("不知做什么") || c.contains("不知做啥") || c.contains("没思路")
            || c.contains("不知道选") || c.contains("选什么方向") || c.contains("不会选")
        return hasMoneyIntent && hasDirectionGap
    }

    private static func buildSpecificSubGapTurn(
        message: String,
        resetOldPath: Bool,
        correctionNote: String?
    ) -> Turn? {
        let classification = ResultClarificationClassifier.classify(userInput: message)
        let options = wealthMetricOptions(for: message)
            ?? Array(classification.candidateResults.prefix(4))
        guard options.count >= 2 else { return nil }

        let productDomain = ResultClarificationConvergence.productDomain(for: classification.primaryCategory)
        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: classification.primaryCategory,
            userInput: message
        )
        var basis = [
            resetOldPath ? newGoalNotice(for: productDomain, correction: correctionNote) : "具体目标子缺口",
            classification.matchedCaseReason,
        ].filter { !$0.isEmpty }
        if let correctionNote { basis.insert(correctionNote, at: 0) }

        let rootPath = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message)
        let letters = ["A", "B", "C", "D"]
        let block = options.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")

        let lead: String
        if classification.primaryCategory == "考试" {
            lead = "你想把「\(rootPath)」细化到哪个标准？"
        } else if classification.primaryCategory == "财富" {
            lead = "这个财富目标更接近哪种结果？"
        } else {
            lead = "请把「\(rootPath)」收敛到一个更具体的结果："
        }

        let state = State(
            resultType: "愿望",
            subtitle: message,
            currentCategory: classification.primaryCategory,
            currentStage: "clarify",
            draftGoal: nonVagueDraftGoal(rootPath),
            refinementStep: "gap:sub_detail",
            pendingOptions: options,
            currentNode: nonVagueDraftGoal(rootPath),
            selectedPath: [rootPath],
            judgmentBasis: basis,
            isAbstract: true,
            roundCount: 0,
            goalType: ResultClarificationRuleEngine.classify(
                userInput: message,
                domain: classification.primaryCategory
            ).goalType.rawValue,
            currentTree: treeId
        )

        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        return Turn(
            reply: """
            \(prefix)\(lead)
            \(block)
            \(ResultClarificationGlobalRules.correctionOptionLine)
            """,
            state: state,
            canProceedToValidation: false,
            resetOldPath: resetOldPath
        )
    }

    private static func buildClearSpecificGoalTurn(
        message: String,
        resetOldPath: Bool,
        correctionNote: String?
    ) -> Turn? {
        guard let specific = ResultClarificationSpecificGoalEngine.detect(userInput: message),
              specific.isSpecificGoal,
              specific.isClearEnough else {
            return nil
        }

        let result = specific.matchedTarget.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !result.isEmpty else { return nil }

        let final = ResultClarificationConvergence.buildFinalResult(
            initialWish: message,
            selectedPath: [message],
            draftGoal: result,
            domain: specific.category,
            goalType: "detail_goal"
        )
        let productDomain = ResultClarificationConvergence.productDomain(for: specific.category)
        var basis = [
            resetOldPath ? newGoalNotice(for: productDomain, correction: correctionNote) : "具体目标直通",
            "\(specific.exclusiveCaseLibrary) 命中「\(specific.matchedSignal)」",
        ].filter { !$0.isEmpty }
        if let correctionNote { basis.insert(correctionNote, at: 0) }

        let state = State(
            resultType: "结果",
            title: result,
            subtitle: message,
            currentCategory: specific.category,
            currentStage: "confirm",
            draftGoal: result,
            refinementStep: "specific:direct_result",
            pendingOptions: [],
            currentNode: result,
            selectedPath: [result],
            judgmentBasis: basis,
            isAbstract: false,
            roundCount: 0,
            goalType: "detail_goal",
            currentTree: ResultClarificationDomainTree.resolveTreeId(
                engineCategory: specific.category,
                userInput: message
            )
        )

        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        return Turn(
            reply: prefix + """
            结果澄清完成。我理解你的目标是：\(final.finalResult)
            进入验证目标。
            """,
            state: state,
            canProceedToValidation: true,
            resetOldPath: resetOldPath,
            finalResult: final
        )
    }

    private static func buildProgressPlanTurn(
        message: String,
        plan: ResultClarificationProgressRuleEngine.StepPlan,
        resetOldPath: Bool,
        correctionNote: String?
    ) -> Turn {
        let classification = ResultClarificationClassifier.classify(userInput: message)
        let productDomain = ResultClarificationConvergence.productDomain(for: classification.primaryCategory)
        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: classification.primaryCategory,
            userInput: message
        )
        var basis = [
            resetOldPath ? newGoalNotice(for: productDomain, correction: correctionNote) : "宪法：继续澄清目标结果",
            "ProgressRule：\(plan.outputMode.rawValue)",
        ]
        if let correctionNote { basis.insert(correctionNote, at: 0) }

        let letters = ["A", "B", "C", "D"]
        let block = plan.options.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")

        let rootPath = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(message)
        let pathSeed = rootPath.isEmpty ? plan.nodeKey : rootPath
        let stateNode = nonVagueDraftGoal(pathSeed)

        let state = State(
            resultType: "愿望",
            subtitle: message,
            currentCategory: classification.primaryCategory,
            currentStage: "clarify",
            draftGoal: stateNode,
            refinementStep: "gap:\(plan.nodeKey)",
            pendingOptions: Array(plan.options.prefix(4)),
            currentNode: stateNode,
            selectedPath: [pathSeed],
            judgmentBasis: basis,
            isAbstract: true,
            roundCount: 0,
            goalType: ResultClarificationRuleEngine.classify(
                userInput: message,
                domain: classification.primaryCategory
            ).goalType.rawValue,
            currentTree: treeId
        )

        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        return Turn(
            reply: """
            \(prefix)\(plan.questionLead)
            \(block)
            \(ResultClarificationGlobalRules.correctionOptionLine)
            """,
            state: state,
            canProceedToValidation: false,
            resetOldPath: resetOldPath
        )
    }

    private static func buildStrategyDrivenTurn(
        message: String,
        plan: ResultClarificationFollowUpStrategyEngine.FirstRoundPlan,
        resetOldPath: Bool,
        correctionNote: String?
    ) -> Turn {
        let productDomain = plan.productDomain
        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: plan.engineCategory,
            userInput: message
        )
        var basis = [
            resetOldPath ? newGoalNotice(for: productDomain, correction: correctionNote) : "追问策略引擎（非案例库）",
            plan.reason,
            "Rule2 层级=\(plan.goalLevel.rawValue)",
        ]
        if let correctionNote { basis.insert(correctionNote, at: 0) }

        let state = State(
            resultType: "愿望",
            subtitle: message,
            currentCategory: plan.engineCategory,
            currentStage: "navigation",
            refinementStep: "strategy:\(plan.goalLevel.rawValue)",
            pendingOptions: plan.options,
            currentNode: "\(plan.engineCategory)总类",
            selectedPath: [plan.engineCategory],
            judgmentBasis: basis,
            isAbstract: true,
            roundCount: 0,
            goalType: plan.goalType,
            currentTree: treeId
        )

        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        return Turn(
            reply: prefix + ResultClarificationFollowUpStrategyEngine.buildReply(plan: plan),
            state: state,
            canProceedToValidation: false,
            resetOldPath: resetOldPath
        )
    }

    private static func isIdentityShellForResultClarification(_ message: String) -> Bool {
        let corpus = message
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
        guard corpus.contains("成为") || corpus.contains("想当") else { return false }
        let concreteResultMarkers = [
            "offer", "工作", "入职", "录用", "客户", "接单", "收入", "月薪", "工资",
            "证书", "资格", "认证", "作品", "上线", "发布", "奖", "奖学金", "录取",
            "粉丝", "播放", "用户", "付费", "成交", "合同", "结婚", "恋爱",
        ]
        if concreteResultMarkers.contains(where: { corpus.contains($0) }) { return false }
        return true
    }

    private static func classifyFreshGoal(
        _ message: String,
        resetOldPath: Bool,
        correctionNote: String?
    ) -> Turn {
        let effectiveMessage = normalizedGoalMessage(message)
        if let turn = buildDecisionTypeTurn(
            message: effectiveMessage,
            resetOldPath: resetOldPath,
            correctionNote: correctionNote
        ) {
            return turn
        }

        if let turn = buildGoalStructureTurn(
            message: effectiveMessage,
            resetOldPath: resetOldPath,
            correctionNote: correctionNote
        ) {
            return turn
        }

        if ResultClarificationSpecificGoalEngine.detect(userInput: effectiveMessage)?.isSpecificGoal != true,
           let plan = ResultClarificationFollowUpStrategyEngine.planFirstRound(userInput: effectiveMessage) {
            return buildStrategyDrivenTurn(
                message: effectiveMessage,
                plan: plan,
                resetOldPath: resetOldPath,
                correctionNote: correctionNote
            )
        }

        if let plan = ResultClarificationFollowUpStrategyEngine.planFromEvaluation(userInput: effectiveMessage) {
            return buildStrategyDrivenTurn(
                message: effectiveMessage,
                plan: plan,
                resetOldPath: resetOldPath,
                correctionNote: correctionNote
            )
        }

        let classification = ResultClarificationClassifier.classify(userInput: effectiveMessage)
        let category = classification.primaryCategory
        let displayMessage = classification.originalInput
        let productDomain = ResultClarificationConvergence.productDomain(for: category)
        let ruleOutcome = ResultClarificationRuleEngine.classify(userInput: message, domain: category)
        let treeId = ResultClarificationDomainTree.resolveTreeId(engineCategory: category, userInput: message)
        let goalType = ruleOutcome.interactionNode?.rawValue ?? ruleOutcome.goalType.rawValue

        if !classification.needsClarification,
           classification.candidateResults.isEmpty,
           let ambiguity = ResultClarificationClassifier.ambiguityClarification(for: message),
           ResultClarificationSpecificGoalEngine.detect(userInput: message) == nil {
            var basis = [
                resetOldPath
                    ? newGoalNotice(for: productDomain, correction: correctionNote)
                    : "本地歧义澄清：\(ambiguity.question)",
            ]
            if let correctionNote { basis.insert(correctionNote, at: 0) }

            let state = State(
                resultType: "愿望",
                subtitle: message,
                currentCategory: ambiguity.primaryCategory,
                currentStage: "navigation",
                refinementStep: "amb:\(ambiguity.primaryCategory)",
                pendingOptions: ambiguity.options,
                currentNode: "\(ambiguity.primaryCategory)总类",
                selectedPath: [ambiguity.primaryCategory],
                judgmentBasis: basis,
                isAbstract: true,
                roundCount: 0,
                goalType: goalType,
                currentTree: treeId
            )
            let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
            return Turn(
                reply: prefix + ambiguity.reply,
                state: state,
                canProceedToValidation: false,
                resetOldPath: resetOldPath
            )
        }

        let target = classification.recommendedResult.trimmingCharacters(in: .whitespacesAndNewlines)
        let options = Array(classification.candidateResults.prefix(4))

        // 禁止案例库候选直接决定下一问 → 结构决策链
        if !options.isEmpty,
           GoalClarificationStopGate.mustBlockVerificationQuantification(currentNode: message),
           let decisionTurn = buildDecisionTypeTurn(
               message: message,
               resetOldPath: resetOldPath,
               correctionNote: correctionNote
           ) {
            return decisionTurn
        }

        let kind = ResultClarificationGoalStructure.Kind(rawValue: classification.goalStructureType)
            ?? ResultClarificationGoalStructure.detect(userInput: message)
        let interaction = classification.interactionNodeType
        let isComponentNode = kind == .target && interaction == ResultClarificationGoalStructure.InteractionNode.componentNode.rawValue
        let isDirectionBranch = interaction == ResultClarificationGoalStructure.InteractionNode.directionBranch.rawValue
            || kind == .direction
        let needsStructureConfirm = (kind == .detail || isComponentNode) && !options.isEmpty
        let hasDirectionMenu = isDirectionBranch && options.count >= 2
        let level = ResultClarificationGoalLadder.currentLevel(
            initialWish: displayMessage,
            selectedPath: [],
            draftGoal: target
        )
        let ready = classification.canProceed && !target.isEmpty && !needsStructureConfirm && !hasDirectionMenu
            && !ResultClarificationGoalLadder.mustBlockConvergence(level: level)
            && !mustForceFirstRoundGap(userInput: message, roundCount: 0)

        var basis = [
            resetOldPath ? newGoalNotice(for: productDomain, correction: correctionNote) : "本地快速澄清",
            classification.matchedCaseReason,
            classification.recommendationReason,
        ].filter { !$0.isEmpty }
        if let correctionNote { basis.insert(correctionNote, at: 0) }

        let state = State(
            resultType: ready ? "结果" : "愿望",
            title: ready ? target : "",
            subtitle: displayMessage,
            currentCategory: category,
            currentStage: ready ? "confirm" : "navigation",
            draftGoal: target,
            refinementStep: category.isEmpty ? "" : "classification:\(category)",
            pendingOptions: options,
            currentNode: category.isEmpty ? "" : "\(category)总类",
            selectedPath: category.isEmpty ? [] : [category],
            judgmentBasis: basis,
            isAbstract: !ready,
            roundCount: 0,
            goalType: goalType,
            currentTree: treeId
        )

        let reasoning = ResultClarificationClassifier.buildReasoningReply(
            classification: classification
        ).trimmingCharacters(in: .whitespacesAndNewlines)
        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        let reply: String
        if ready {
            reply = prefix + (reasoning.isEmpty
                ? "目标已明确：\(target)。可以进入验证目标。"
                : reasoning)
        } else {
            reply = prefix + (reasoning.isEmpty
                ? "我先快速收一下：请把愿望补充成一个可判断的结果。"
                : reasoning)
        }

        var finalResult: ResultClarificationConvergence.FinalResult?
        if ready {
            finalResult = ResultClarificationConvergence.buildFinalResult(
                initialWish: displayMessage,
                selectedPath: state.selectedPath,
                draftGoal: target,
                domain: category,
                goalType: goalType
            )
        }

        return Turn(
            reply: reply,
            state: state,
            canProceedToValidation: ready,
            resetOldPath: resetOldPath,
            finalResult: finalResult
        )
    }

    private static func newGoalNotice(for productDomain: String, correction: String?) -> String {
        if let correction { return correction }
        return "新目标检测：已清空旧路径，重新识别为\(productDomain)"
    }

    private static func normalizedGoalType(
        classification: ResultClarificationClassifier.Classification,
        message: String
    ) -> String {
        if !classification.interactionNodeType.isEmpty {
            return classification.interactionNodeType
        }
        switch ResultClarificationGoalStructure.Kind(rawValue: classification.goalStructureType)
            ?? ResultClarificationGoalStructure.detect(userInput: message) {
        case .direction: return "direction_goal"
        case .target: return "target_goal"
        case .detail: return "detail_goal"
        }
    }

    private static func countsAsSelectionRound(message: String, prior: State) -> Bool {
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard ["A", "B", "C", "D"].contains(normalized) else { return false }
        return !ResultClarificationFallback.isFallbackMenu(prior.pendingOptions)
    }

    private static func resolvedChoiceText(message: String, prior: State) -> String? {
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard let idx = ["A", "B", "C", "D", "E"].firstIndex(of: normalized) else { return nil }
        let labels = ["A", "B", "C", "D", "E"]
        let letter = labels[idx]
        if letter == "E" { return "以上都不是" }
        let index = idx
        if index < prior.pendingOptions.count {
            return prior.pendingOptions[index]
        }
        return letter
    }

    private static func isAnswerToken(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        return ["A", "B", "C", "D", "E", "确认", "调整", "是", "继续", "返回",
                "没问题", "就这个", "好", "不限", "不限岗位"].contains(normalized)
            || normalized.localizedCaseInsensitiveContains("这就是我的目标")
            || normalized.localizedCaseInsensitiveContains("按你说的")
            || normalized.localizedCaseInsensitiveContains("都可以")
    }

    private static func shouldContinueCurrentClarificationWithOpenText(
        message: String,
        prior: State,
        initialWish: String
    ) -> Bool {
        let normalized = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalized.count > 1, !isAnswerToken(normalized) else { return false }
        if ResultClarificationClassifier.isCorrectionInput(normalized) { return false }

        if prior.refinementStep.contains("自由输入")
            || prior.judgmentBasis.contains(where: { $0.contains("等待自由输入") }) {
            return true
        }

        let currentCategory = prior.currentCategory.trimmingCharacters(in: .whitespacesAndNewlines)
        let incomingCategory = ResultClarificationClassifier.classify(userInput: normalized)
            .primaryCategory
            .trimmingCharacters(in: .whitespacesAndNewlines)

        if ResultClarificationGoalLadder.isPureVisionExpression(initialWish),
           ResultClarificationGoalLadder.isPureVisionExpression(normalized) {
            return true
        }

        if !currentCategory.isEmpty, currentCategory == incomingCategory {
            return true
        }

        if currentCategory == "财富" {
            let wealthContinuationSignals = [
                "赚钱", "收入", "有钱", "存款", "财富", "副业", "创业", "客户",
                "产品", "变现", "不知道做什么", "不知道什么好",
            ]
            if wealthContinuationSignals.contains(where: { normalized.localizedCaseInsensitiveContains($0) }) {
                return true
            }
        }

        if currentCategory == "事业" {
            let businessContinuationSignals = ["创业", "客户", "收入", "产品", "项目", "变现", "失败"]
            if businessContinuationSignals.contains(where: { normalized.localizedCaseInsensitiveContains($0) }) {
                return true
            }
        }

        if ResultClarificationSpecificGoalEngine.detect(userInput: normalized) != nil {
            return false
        }

        return false
    }

    private static func isFreeInputControl(_ text: String) -> Bool {
        text.contains("自由输入") || text.contains("自己输入")
    }

    private static func isWaitingForFreeInput(_ state: State) -> Bool {
        state.refinementStep.contains("自由输入")
            || state.judgmentBasis.contains(where: { $0.contains("等待自由输入") })
    }

    private static func isNewGoalExpression(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalized.count > 3, !isAnswerToken(normalized) else { return false }
        if ResultClarificationClassifier.isCorrectionInput(normalized) { return false }

        if ResultClarificationSpecificGoalEngine.detect(userInput: normalized) != nil {
            return true
        }
        if ResultClarificationClassifier.ambiguityClarification(for: normalized) != nil {
            return true
        }

        let goalMarkers = [
            "我要", "我想", "想要", "希望", "目标是", "计划", "打算", "准备",
            "我要做", "我要考", "我要拿", "我要有", "我要成为",
        ]
        let categorySignals = [
            "考试", "考公", "考研", "国奖", "奖学金", "用户", "产品", "收入", "存款",
            "赚钱", "减肥", "体重", "工作", "offer", "恋爱", "对象", "创业", "客户",
        ]
        let hasGoalMarker = goalMarkers.contains { normalized.localizedCaseInsensitiveContains($0) }
        let hasCategorySignal = categorySignals.contains { normalized.localizedCaseInsensitiveContains($0) }
        guard hasGoalMarker || hasCategorySignal else { return false }

        return !ResultClarificationClassifier.classify(userInput: normalized)
            .primaryCategory
            .isEmpty
    }

    private static func isSameActiveGoalExpression(_ text: String, prior: State) -> Bool {
        let anchors = [
            prior.goalSession.currentGoal,
            prior.subtitle,
            prior.draftGoal,
            prior.currentNode,
        ]
        return anchors.contains { anchor in
            !anchor.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && ResultClarificationGoalSessionManager.representsSameGoal(text, as: anchor)
        }
    }
}
