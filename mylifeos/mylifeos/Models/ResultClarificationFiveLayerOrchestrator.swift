//
//  NativeResultClarificationOrchestrator.swift
//  mylifeos
//
//  五层闭环编排器（结果澄清页面主入口）
//
//  用户输入
//    → ① 不确定性诊断（缺什么信息才能变清晰目标）
//    → ② Goal Navigation / 问题生成
//    → ③ 状态机（硬门禁 · 本地）
//    → ④ 收敛器（硬门禁 · 本地）
//    → ⑤ 输出审查器（硬门禁 · 本地）
//    → 不是结果句：继续问 / 是结果句：进入验证目标 AI
//

import Foundation

enum NativeResultClarificationOrchestrator {

    /// 单层追踪，供调试与回归断言
    struct LayerTrace: Equatable {
        let uncertainty: String
        let navigationNode: String
        let question: String
        let options: [String]
        let sessionSnapshot: String
        let convergenceReason: String
        let blockedPrematureStop: Bool
        let outputReviewPassed: Bool
        let outputReviewFailures: [String]
    }

    struct TurnOutcome: Equatable {
        let reply: String
        let localState: ResultClarificationLocalEngine.State
        let session: ResultClarificationStateMachine.SessionState
        let canProceedToValidation: Bool
        let resetOldPath: Bool
        let finalResult: ResultClarificationConvergence.FinalResult?
        let trace: LayerTrace
    }

    // MARK: - Public turn

    /// 五层闭环主入口（本地确定性 · 层 4/5 硬门禁）
    nonisolated static func turn(
        userMessage: String,
        initialWish: String = "",
        priorLocal: ResultClarificationLocalEngine.State? = nil
    ) -> TurnOutcome {
        let prior = priorLocal ?? ResultClarificationLocalEngine.State()
        let wish = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)

        if let specific = buildSpecificGoalTurn(
            userMessage: userMessage,
            initialWish: wish,
            prior: prior,
            resetOldPath: false
        ) {
            return specific
        }

        if !hasExistingGoalSession(prior),
           let semantic = buildSemanticFirstRoundTurn(
            userMessage: userMessage,
            prior: prior,
            resetOldPath: false
        ) {
            return semantic
        }

        if let direct = buildDirectResultTurn(
            userMessage: userMessage,
            initialWish: wish,
            prior: prior
        ) {
            return direct
        }

        let preTurn = ResultClarificationGoalSessionManager.processPreTurn(
            userMessage: userMessage,
            prior: prior
        )
        let switchedGoal = preTurn.resetOldPath
            ? preTurn.effectiveUserMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            : ""
        let effectiveWish: String
        if !switchedGoal.isEmpty {
            effectiveWish = switchedGoal
        } else {
            effectiveWish = wish.isEmpty ? preTurn.prior.subtitle : wish
        }
        let effectiveMessage = preTurn.effectiveUserMessage
        if let specific = buildSpecificGoalTurn(
            userMessage: effectiveMessage,
            initialWish: effectiveWish,
            prior: preTurn.prior,
            resetOldPath: preTurn.resetOldPath
        ) {
            return specific
        }
        if let semantic = buildSemanticFirstRoundTurn(
            userMessage: effectiveMessage,
            prior: preTurn.prior,
            resetOldPath: preTurn.resetOldPath
        ) {
            return semantic
        }
        if preTurn.skipCoreTurn {
            let session = ResultClarificationStateMachine.fromLocalEngine(preTurn.prior)
            let uncertainty = preTurn.prior.refinementStep.hasPrefix("goal_switch:")
                ? "goal_switch_clarify"
                : (preTurn.prior.pendingGoalSwitch ? "goal_switch_detected" : "goal_switch_continue")
            return TurnOutcome(
                reply: preTurn.reply,
                localState: preTurn.prior,
                session: session,
                canProceedToValidation: false,
                resetOldPath: preTurn.resetOldPath,
                finalResult: nil,
                trace: LayerTrace(
                    uncertainty: uncertainty,
                    navigationNode: "goal_session",
                    question: preTurn.reply,
                    options: preTurn.prior.pendingOptions,
                    sessionSnapshot: preTurn.prior.goalSession.goalId,
                    convergenceReason: "Goal Session Manager 前置处理",
                    blockedPrematureStop: false,
                    outputReviewPassed: true,
                    outputReviewFailures: []
                )
            )
        }

        let workingPrior = preTurn.prior

        let priorPendingOptions = workingPrior.pendingOptions

        let context = followUpContext(from: workingPrior, initialWish: effectiveWish)
        var pipeline = ResultClarificationTurnPlanner.plan(
            userInput: effectiveMessage,
            context: context
        )

        let core = ResultClarificationCoreEngine.turn(
            userMessage: effectiveMessage,
            initialWish: effectiveWish,
            priorLocal: workingPrior
        )
        let synthesizedNode = core.localState.currentNode
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !synthesizedNode.isEmpty,
           synthesizedNode != userMessage.trimmingCharacters(in: .whitespacesAndNewlines) {
            pipeline = ResultClarificationTurnPlanner.plan(
                userInput: synthesizedNode,
                context: followUpContext(from: core.localState, initialWish: effectiveWish)
            )
        }

        var gated = applyHardGates(
            core: core,
            userMessage: effectiveMessage,
            initialWish: effectiveWish,
            pipeline: pipeline
        )
        gated = applyOutputReview(
            gated: gated,
            userMessage: effectiveMessage,
            initialWish: effectiveWish,
            pipeline: pipeline,
            priorPendingOptions: priorPendingOptions
        )
        gated = applyGoalSessionAudit(
            gated: gated,
            initialWish: effectiveWish,
            resetOldPath: preTurn.resetOldPath || core.resetOldPath
        )

        let trace = LayerTrace(
            uncertainty: pipeline.diagnosis.currentGap,
            navigationNode: pipeline.navigation.nodeType.rawValue,
            question: pipeline.navigation.question,
            options: pipeline.navigation.options,
            sessionSnapshot: gated.session.jsonString(),
            convergenceReason: gated.convergenceReason,
            blockedPrematureStop: gated.blockedPrematureStop,
            outputReviewPassed: gated.outputReviewPassed,
            outputReviewFailures: gated.outputReviewFailures
        )

        return TurnOutcome(
            reply: gated.reply,
            localState: gated.localState,
            session: gated.session,
            canProceedToValidation: gated.canProceedToValidation,
            resetOldPath: preTurn.resetOldPath || gated.resetOldPath,
            finalResult: gated.finalResult,
            trace: trace
        )
    }

    private static func buildSpecificGoalTurn(
        userMessage: String,
        initialWish: String,
        prior: ResultClarificationLocalEngine.State,
        resetOldPath: Bool
    ) -> TurnOutcome? {
        let rawTrimmed = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmed = priorityTargetText(rawTrimmed) ?? rawTrimmed
        guard !trimmed.isEmpty else { return nil }
        guard !["A", "B", "C", "D", "E", "继续", "返回", "确认"].contains(trimmed.uppercased()) else {
            return nil
        }
        guard let detection = ResultClarificationSpecificGoalEngine.detect(userInput: trimmed),
              detection.isSpecificGoal else {
            return nil
        }

        let productDomain = ResultClarificationConvergence.productDomain(for: detection.category)
        let target = detection.matchedTarget.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveWish = initialWish.isEmpty ? trimmed : initialWish
        let treeId = ResultClarificationDomainTree.resolveTreeId(
            engineCategory: detection.category,
            userInput: trimmed
        )

        if detection.isClearEnough, !target.isEmpty {
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: effectiveWish,
                selectedPath: [target],
                draftGoal: target,
                domain: detection.category,
                goalType: ResultClarificationRuleEngine.GoalType.detailGoal.rawValue
            )
            var state = ResultClarificationLocalEngine.State(
                resultType: "结果",
                title: final.finalResult,
                subtitle: effectiveWish,
                currentCategory: detection.category,
                currentStage: "confirm",
                draftGoal: final.finalResult,
                refinementStep: "specific:orchestrator_direct",
                pendingOptions: [],
                currentNode: final.finalResult,
                selectedPath: [target],
                judgmentBasis: [
                    resetOldPath ? "新目标检测：清空旧路径后命中具体目标库" : "具体目标库优先于半具体目标库和抽象表达库",
                    "\(detection.exclusiveCaseLibrary) 命中「\(detection.matchedSignal)」",
                ],
                isAbstract: false,
                roundCount: max(prior.roundCount, 1),
                lastUserChoice: trimmed,
                goalType: ResultClarificationRuleEngine.GoalType.detailGoal.rawValue,
                inFallback: false,
                currentTree: treeId,
                goalSession: prior.goalSession,
                lockedDomainId: prior.lockedDomainId,
                lockedDomainDisplay: prior.lockedDomainDisplay,
                currentResultSentence: final.finalResult,
                pendingGoalSwitch: false
            )
            state.goalSession = ResultClarificationGoalSessionManager.freshSession(for: trimmed)
            state.goalSession.currentDomain = productDomain
            state.goalSession.currentGoal = trimmed
            state.goalSession.currentResult = final.finalResult
            state.goalSession.status = .verified

            let replyPrefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
            let reply = replyPrefix + ResultClarificationConvergence.directCompleteReply(for: final)
            let session = ResultClarificationStateMachine.fromLocalEngine(state)
            return TurnOutcome(
                reply: reply,
                localState: state,
                session: session,
                canProceedToValidation: true,
                resetOldPath: resetOldPath,
                finalResult: final,
                trace: LayerTrace(
                    uncertainty: "specific_goal_direct",
                    navigationNode: "specific_goal_library",
                    question: reply,
                    options: [],
                    sessionSnapshot: session.jsonString(),
                    convergenceReason: "具体目标库清晰命中，禁止落入抽象表达库",
                    blockedPrematureStop: false,
                    outputReviewPassed: true,
                    outputReviewFailures: []
                )
            )
        }

        let options = ResultClarificationCaseLibrary.focusedCandidates(
            primaryCategory: detection.category,
            userInput: trimmed,
            preferredTarget: target,
            limit: 4
        )
        guard !options.isEmpty else { return nil }

        var state = ResultClarificationLocalEngine.State(
            resultType: "愿望",
            subtitle: effectiveWish,
            currentCategory: detection.category,
            currentStage: "clarify",
            draftGoal: target.isEmpty ? trimmed : target,
            refinementStep: "specific:orchestrator_clarify",
            pendingOptions: options,
            currentNode: target.isEmpty ? trimmed : target,
            selectedPath: [trimmed],
            judgmentBasis: [
                resetOldPath ? "新目标检测：清空旧路径后命中具体目标库" : "具体目标库优先于半具体目标库和抽象表达库",
                "\(detection.exclusiveCaseLibrary) 命中「\(detection.matchedSignal)」，继续在专属案例库内纵向细化",
            ],
            isAbstract: true,
            roundCount: 0,
            lastUserChoice: "",
            goalType: ResultClarificationRuleEngine.GoalType.targetGoal.rawValue,
            inFallback: false,
            currentTree: treeId,
            goalSession: prior.goalSession,
            lockedDomainId: prior.lockedDomainId,
            lockedDomainDisplay: prior.lockedDomainDisplay,
            currentResultSentence: "",
            pendingGoalSwitch: false
        )
        state.goalSession = ResultClarificationGoalSessionManager.freshSession(for: trimmed)
        state.goalSession.currentDomain = productDomain
        state.goalSession.currentGoal = trimmed

        let letters = ["A", "B", "C", "D"]
        let block = options.prefix(4).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        let prefix = resetOldPath ? "检测到你换了目标。现在重新识别为：\(productDomain)。\n" : ""
        let reply = """
        \(prefix)我识别到这是「\(detection.category)」里的具体目标：\(target.isEmpty ? trimmed : target)
        只在「\(detection.exclusiveCaseLibrary)」内继续细化：
        \(block)
        \(ResultClarificationGlobalRules.correctionOptionLine)
        """
        let session = ResultClarificationStateMachine.fromLocalEngine(state)
        return TurnOutcome(
            reply: reply,
            localState: state,
            session: session,
            canProceedToValidation: false,
            resetOldPath: resetOldPath,
            finalResult: nil,
            trace: LayerTrace(
                uncertainty: "specific_goal_needs_detail",
                navigationNode: "specific_goal_library",
                question: reply,
                options: options,
                sessionSnapshot: session.jsonString(),
                convergenceReason: "具体目标库命中但仍需专属案例库细化",
                blockedPrematureStop: false,
                outputReviewPassed: true,
                outputReviewFailures: []
            )
        )
    }

    private static func buildDirectResultTurn(
        userMessage: String,
        initialWish: String,
        prior: ResultClarificationLocalEngine.State
    ) -> TurnOutcome? {
        let rawTrimmed = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmed = priorityTargetText(rawTrimmed) ?? rawTrimmed
        guard !trimmed.isEmpty else { return nil }
        guard !["A", "B", "C", "D", "E", "继续", "返回", "确认"].contains(trimmed.uppercased()) else {
            return nil
        }
        guard GoalClarificationStopGate.passesResultSentenceGate(currentNode: trimmed) else { return nil }

        let classification = ResultClarificationClassifier.classify(userInput: trimmed)
        let category = classification.primaryCategory.isEmpty ? prior.currentCategory : classification.primaryCategory
        let domain = ResultClarificationConvergence.productDomain(for: category)
        let selectedPath = [trimmed]
        let seed = trimmed
        let final = ResultClarificationConvergence.buildFinalResult(
            initialWish: seed,
            selectedPath: selectedPath,
            draftGoal: trimmed,
            domain: category,
            goalType: ResultClarificationRuleEngine.GoalType.detailGoal.rawValue
        )

        var state = ResultClarificationLocalEngine.State(
            resultType: "结果",
            title: final.finalResult,
            subtitle: seed,
            currentCategory: category,
            currentStage: "confirm",
            draftGoal: final.finalResult,
            refinementStep: "direct:result",
            pendingOptions: [],
            currentNode: final.finalResult,
            selectedPath: selectedPath,
            judgmentBasis: [
                "StopGate：用户输入已是可交接结果句",
                "直接进入确认，禁止重新分类发散",
            ],
            isAbstract: false,
            roundCount: max(prior.roundCount, 1),
            lastUserChoice: trimmed,
            goalType: ResultClarificationRuleEngine.GoalType.detailGoal.rawValue,
            inFallback: false,
            currentTree: prior.currentTree,
            goalSession: prior.goalSession,
            lockedDomainId: prior.lockedDomainId,
            lockedDomainDisplay: prior.lockedDomainDisplay,
            currentResultSentence: final.finalResult,
            pendingGoalSwitch: false
        )
        if state.goalSession.goalId.isEmpty {
            state.goalSession = ResultClarificationGoalSessionManager.freshSession(for: trimmed)
        }
        state.goalSession.currentDomain = domain
        state.goalSession.currentGoal = trimmed
        state.goalSession.currentResult = final.finalResult
        state.goalSession.status = .verified

        let session = ResultClarificationStateMachine.fromLocalEngine(state)
        let reply = ResultClarificationConvergence.directCompleteReply(for: final)
        return TurnOutcome(
            reply: reply,
            localState: state,
            session: session,
            canProceedToValidation: true,
            resetOldPath: false,
            finalResult: final,
            trace: LayerTrace(
                uncertainty: "no_gap",
                navigationNode: "direct_result",
                question: reply,
                options: [],
                sessionSnapshot: session.jsonString(),
                convergenceReason: "StopGate 直达结果句",
                blockedPrematureStop: false,
                outputReviewPassed: true,
                outputReviewFailures: []
            )
        )
    }

    private struct SemanticRoute {
        let domainId: String
        let domainDisplay: String
        let category: String
        let options: [String]
        let reason: String
    }

    private static func buildSemanticFirstRoundTurn(
        userMessage: String,
        prior: ResultClarificationLocalEngine.State,
        resetOldPath: Bool
    ) -> TurnOutcome? {
        if !resetOldPath,
           ResultClarificationRefinement.hasActiveFlow(
            stage: prior.currentStage,
            pendingOptions: prior.pendingOptions,
            selectedPath: prior.selectedPath
           ) {
            return nil
        }

        let trimmed = userMessage.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !["A", "B", "C", "D", "E", "继续", "返回"].contains(trimmed) else {
            return nil
        }

        let normalized = semanticCoreText(userMessage)
        guard let route = semanticRoute(for: normalized) else {
            return GoalClarificationStopGate.passesResultSentenceGate(currentNode: normalized) ? nil : nil
        }

        let node = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(normalized)
        let displayNode = node.isEmpty ? normalized : node
        let currentNode = "待澄清\(route.category)结果方向"
        var state = ResultClarificationLocalEngine.State(
            resultType: "愿望",
            subtitle: userMessage,
            currentCategory: route.category,
            currentStage: "clarify",
            draftGoal: displayNode,
            refinementStep: "semantic:first_round",
            pendingOptions: route.options,
            currentNode: currentNode,
            selectedPath: [displayNode],
            judgmentBasis: ["通用语义路由：\(route.reason)"],
            isAbstract: true,
            roundCount: 0,
            goalType: "direction_goal",
            currentTree: ResultClarificationDomainTree.resolveTreeId(
                engineCategory: route.category,
                userInput: normalized
            )
        )
        state.goalSession = ResultClarificationGoalSessionManager.freshSession(for: normalized)
        state.goalSession.currentDomainId = route.domainId
        state.goalSession.currentDomain = route.domainDisplay
        state.goalSession.currentGoal = normalized
        state.lockedDomainId = route.domainId
        state.lockedDomainDisplay = route.domainDisplay

        let letters = ["A", "B", "C", "D"]
        let block = route.options.prefix(4).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        let reply = "我先把它压成几个可行动方向；不准就直接选 E 自己说。\n当你说「\(displayNode)」时，更接近哪一种？\n\(block)\n\(ResultClarificationGlobalRules.correctionOptionLine)"
        let session = ResultClarificationStateMachine.fromLocalEngine(state)
        return TurnOutcome(
            reply: reply,
            localState: state,
            session: session,
            canProceedToValidation: false,
            resetOldPath: resetOldPath,
            finalResult: nil,
            trace: LayerTrace(
                uncertainty: "semantic_domain_route",
                navigationNode: "semantic_first_round",
                question: reply,
                options: route.options,
                sessionSnapshot: session.jsonString(),
                convergenceReason: "语义路由命中，保持澄清态",
                blockedPrematureStop: false,
                outputReviewPassed: true,
                outputReviewFailures: []
            )
        )
    }

    private static func semanticCoreText(_ input: String) -> String {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if let quoted = semanticQuotedText(in: text) {
            text = quoted
        }
        if let priority = priorityTargetText(text) {
            text = priority
        }
        if ResultClarificationClassifier.isCorrectionInput(text) {
            let corrected = ResultClarificationClassifier.normalizeCorrectedInput(text).normalized
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !corrected.isEmpty {
                text = corrected
            }
        }
        if let range = text.range(of: "具体是") {
            text = String(text[range.upperBound...])
        }
        if let range = text.range(of: "不是") {
            text = String(text[..<range.lowerBound])
        }
        let noise = [
            "用户说：", "用户说:", "先帮我确认结果", "想先弄清楚目标", "需要先澄清方向",
            "不知道先确认什么", "不想直接做计划", "不要直接进入执行", "不要给我行动清单",
            "不是随便试试", "先", "再看下一步", "把目标定成",
            "但",
        ]
        for token in noise {
            text = text.replacingOccurrences(of: token, with: "")
        }
        for prefix in ["我想", "我要", "希望", "计划", "最近想", "今年想", "接下来想"] {
            if text.hasPrefix(prefix) {
                text = String(text.dropFirst(prefix.count))
                break
            }
        }
        text = text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
        if text.isEmpty {
            text = ResultClarificationClassifier.extractEffectiveUserInput(input)
                .trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return text
    }

    private static func priorityTargetText(_ input: String) -> String? {
        let markers = [
            "但现在最重要的是",
            "但当前最重要的是",
            "现在最重要的是",
            "当前最重要的是",
            "最重要的是",
        ]
        for marker in markers {
            guard let range = input.range(of: marker) else { continue }
            let tail = String(input[range.upperBound...])
                .trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(.punctuationCharacters))
            if tail.count >= 2 {
                return tail
            }
        }
        return nil
    }

    private static func semanticQuotedText(in input: String) -> String? {
        for pair in [("\"", "\""), ("\u{201C}", "\u{201D}"), ("「", "」")] {
            if let start = input.range(of: pair.0),
               let end = input.range(of: pair.1, range: start.upperBound..<input.endIndex) {
                return String(input[start.upperBound..<end.lowerBound])
            }
        }
        return nil
    }

    private static func hasExistingGoalSession(_ state: ResultClarificationLocalEngine.State) -> Bool {
        !state.goalSession.goalId.isEmpty
            || !state.subtitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !state.currentStage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !state.selectedPath.isEmpty
            || !state.pendingOptions.isEmpty
    }

    private static func semanticRoute(for text: String) -> SemanticRoute? {
        if isWealthAssetObjectSignal(text),
           let wealth = ResultClarificationPrimaryDomainLibrary.domain(byId: "wealth_income") {
            return SemanticRoute(
                domainId: wealth.id,
                domainDisplay: wealth.displayName,
                category: wealth.legacyEngineCategory,
                options: wealthAssetObjectOptions(for: text),
                reason: "wealth_asset_object_signal"
            )
        }
        if isExamSignal(text),
           let exam = ResultClarificationPrimaryDomainLibrary.domain(byId: "exam_certification") {
            return SemanticRoute(
                domainId: exam.id,
                domainDisplay: exam.displayName,
                category: exam.legacyEngineCategory,
                options: Array(exam.candidates.prefix(4)),
                reason: "exam_signal"
            )
        }
        if isContentCreationSignal(text) {
            let domain = ResultClarificationPrimaryDomainLibrary.domain(byId: "content_creation")
                ?? ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: text)
            return SemanticRoute(
                domainId: domain.id,
                domainDisplay: domain.displayName,
                category: domain.legacyEngineCategory,
                options: [
                    "获得1000粉丝",
                    "获得第一笔内容收入",
                    "获得广告合作",
                    "发布10个作品",
                ],
                reason: "content_creation_signal"
            )
        }
        if let lexical = lexicalSemanticRoute(for: text) {
            return lexical
        }
        if isIdentityShellSignal(text),
           let domain = ResultClarificationPrimaryDomainLibrary.domain(byId: "life_direction") {
            return SemanticRoute(
                domainId: domain.id,
                domainDisplay: domain.displayName,
                category: domain.legacyEngineCategory,
                options: [
                    "完成一个可验证成果",
                    "获得一次真实反馈",
                    "改善一个关键关系",
                    "连续行动30天",
                ],
                reason: "identity_shell_signal"
            )
        }
        if !isContentCreationSignal(text),
           let plan = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: text) {
            return SemanticRoute(
                domainId: plan.domain.id,
                domainDisplay: plan.domain.displayName,
                category: plan.domain.legacyEngineCategory,
                options: normalizedSemanticOptions(plan.options, domainId: plan.domain.id),
                reason: plan.patternId
            )
        }
        guard let v1 = ResultClarificationResultLibraryV1.plan(userInput: text) else { return nil }
        let domain = primaryDomain(for: v1.domain)
        return SemanticRoute(
            domainId: domain.id,
            domainDisplay: domain.displayName,
            category: v1.domain.legacyEngineCategory,
            options: normalizedSemanticOptions(v1.options, domainId: domain.id),
            reason: v1.patternId
        )
    }

    private static func normalizedSemanticOptions(_ options: [String], domainId: String) -> [String] {
        guard domainId == "wealth_income" else { return options }
        let normalized = options.map { option in
            option == "增加月收入（+3000以上）" ? "增加收入" : option
        }
        let preferredOrder = ["获得副业收入", "增加收入", "获得第一桶金", "获得稳定现金流"]
        let preferred = preferredOrder.filter { normalized.contains($0) }
        let rest = normalized.filter { !preferredOrder.contains($0) }
        return preferred + rest
    }

    private static func isSelectableStandardResult(
        _ node: String,
        state: ResultClarificationLocalEngine.State
    ) -> Bool {
        let trimmed = node.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        if ResultClarificationResultLibraryV1.isStandardResult(trimmed) {
            return true
        }
        if ResultClarificationPrimaryDomainLibrary.domains
            .flatMap(\.candidates)
            .contains(trimmed) {
            return true
        }
        return state.selectedPath.contains(trimmed) && trimmed.contains("收入")
    }

    private static func primaryDomain(
        for domain: ResultClarificationResultLibraryV1.IntentDomain
    ) -> ResultClarificationPrimaryDomainLibrary.Domain {
        let mappedId: String
        switch domain {
        case .relationship:
            mappedId = "dating"
        case .socialConnection:
            mappedId = "social"
        default:
            mappedId = domain.rawValue
        }
        return ResultClarificationPrimaryDomainLibrary.domain(byId: mappedId)
            ?? ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: domain.displayName)
    }

    private static func isExamSignal(_ text: String) -> Bool {
        ["六级", "四级", "雅思", "托福", "考证", "证书", "考试"].contains {
            text.localizedCaseInsensitiveContains($0)
        }
    }

    private static func isContentCreationSignal(_ text: String) -> Bool {
        ["自媒体", "内容", "小红书", "公众号", "短视频", "直播"].contains {
            text.localizedCaseInsensitiveContains($0)
        }
    }

    private static func isWealthAssetObjectSignal(_ text: String) -> Bool {
        wealthAssetObjectTokens.contains {
            text.localizedCaseInsensitiveContains($0)
        }
    }

    private static let wealthAssetObjectTokens = [
        "别墅", "豪宅", "房子", "房产", "买房", "住宅", "车子", "轿车",
        "豪车", "汽车", "跑车", "房车", "资产",
    ]

    private static func wealthAssetObjectOptions(for text: String) -> [String] {
        let hasHome = ["别墅", "豪宅", "房子", "房产", "买房", "住宅"].contains {
            text.localizedCaseInsensitiveContains($0)
        }
        let hasCar = ["轿车", "车子", "豪车", "汽车", "跑车"].contains {
            text.localizedCaseInsensitiveContains($0)
        }
        if hasHome && hasCar {
            return [
                "拥有目标住房和车辆",
                "存款覆盖房车购置预算",
                "资产达到房车目标金额",
                "获得稳定收入支撑房车开销",
            ]
        }
        if hasHome {
            return [
                "拥有目标住房",
                "存款覆盖买房预算",
                "资产达到购房目标金额",
                "获得稳定收入支撑住房开销",
            ]
        }
        if hasCar {
            return [
                "拥有目标车辆",
                "存款覆盖购车预算",
                "资产达到购车目标金额",
                "获得稳定收入支撑车辆开销",
            ]
        }
        return [
            "拥有目标资产",
            "存款覆盖资产购置预算",
            "资产达到目标金额",
            "获得稳定收入支撑资产开销",
        ]
    }

    private static func lexicalSemanticRoute(for text: String) -> SemanticRoute? {
        let normalized = text.lowercased()
        let route: (String, String, String, [String], String)?
        if ["上岸", "考上", "拿证", "拿奖", "成绩", "过线", "进面", "录取", "导师认可"].contains(where: { normalized.contains($0) }) {
            route = ("exam_certification", "考试认证", "考试", ["考研上岸", "考公上岸", "考编成功", "事业编录取"], "exam_boundary_signal")
        } else if ["产品成功", "把产品做起来", "用户喜欢", "用户回来", "口碑", "ai不拉跨", "页面可信", "闭环", "有人买会员", "产品有人付费"].contains(where: { normalized.contains($0) }) {
            route = ("product_validation", "产品验证", "产品", ["获得10份有效用户反馈", "30日留存达到目标值", "验证用户愿意付费", "完成产品闭环"], "product_validation_signal")
        } else if ["商业模式", "一次交付", "客户", "复购", "业务稳定", "做项目", "开店", "私域成交", "转介绍"].contains(where: { normalized.contains($0) }) {
            route = ("business_growth", "事业结果", "事业", ["完成一次商业模式验证", "完成一次付费交付", "获得第一个真实客户", "获得客户复购"], "business_result_signal")
        } else if ["不用上班", "不打工", "存够安全感", "不缺钱", "现金流稳定", "买车"].contains(where: { normalized.contains($0) }) {
            route = ("wealth_income", "财富收入", "财富", ["被动收入覆盖基本生活费", "收入覆盖生活支出", "建立6个月生活备用金", "获得稳定现金流"], "wealth_freedom_signal")
        } else if ["学编程", "学ai", "提高写作", "表达", "作品集", "剪辑", "ppt", "独立开发", "figma", "codex", "写代码", "做ui", "ai开发", "写作变现"].contains(where: { normalized.contains($0) }) {
            route = ("skills_output", "技能结果", "技能", ["完成一个技能作品", "完成一个可展示项目", "获得第一单技能收入", "能独立完成一次交付"], "skill_output_signal")
        } else if ["读完", "毕业论文", "完成论文", "完成课程", "100小时学习"].contains(where: { normalized.contains($0) }) {
            route = ("learning_growth", "学习成长", "学习", ["读完10本书", "毕业论文定稿", "完成一门课程", "完成100小时学习"], "learning_result_signal")
        } else if ["身体好", "不熬夜", "体检正常", "肠胃", "睡得安稳"].contains(where: { normalized.contains($0) }) {
            route = ("health_management", "健康管理", "健康", ["体检关键指标正常", "连续30天不熬夜", "睡眠质量稳定", "肠胃状态稳定"], "health_result_signal")
        } else if ["长期关系", "复合", "有人陪", "有人爱", "伴侣"].contains(where: { normalized.contains($0) }) {
            route = ("dating", "恋爱脱单", "恋爱", ["确定一段恋爱关系", "建立长期伴侣关系", "完成关系修复", "认识潜在伴侣"], "dating_result_signal")
        } else if ["朋友", "社交", "同路人", "圈子", "合作伙伴", "人脉", "优秀的人"].contains(where: { normalized.contains($0) }) {
            route = ("social", "社交人际", "社交", ["认识5位新朋友", "建立3位稳定联系人", "加入一个高质量圈子", "建立合作伙伴关系"], "social_result_signal")
        } else if ["家庭", "父母", "妈妈", "少吵架", "家里开销"].contains(where: { normalized.contains($0) }) {
            route = ("family_relationship", "家庭关系", "家庭", ["每周和家人进行一次高质量沟通", "家庭争吵次数下降", "让父母对当前状态放心", "承担固定家庭开销"], "family_result_signal")
        } else if ["领导认可", "简历", "核心岗位", "换工作", "工作舒服"].contains(where: { normalized.contains($0) }) {
            route = ("job_hunting", "职业发展", "职业", ["获得绩效认可", "完成简历优化", "获得核心岗位机会", "获得目标Offer"], "career_result_signal")
        } else if ["焦虑", "内耗", "情绪稳定", "不痛苦", "精神稳定", "不刷短剧", "复盘表"].contains(where: { normalized.contains($0) }) {
            route = ("emotion_regulation", "情绪心理", "情绪", ["焦虑频率下降30%", "减少内耗", "连续30天记录情绪", "短剧逃避次数减少"], "emotion_result_signal")
        } else {
            route = nil
        }

        guard let route else { return nil }
        return SemanticRoute(
            domainId: route.0,
            domainDisplay: route.1,
            category: route.2,
            options: route.3,
            reason: route.4
        )
    }

    private static func isIdentityShellSignal(_ text: String) -> Bool {
        text.localizedCaseInsensitiveContains("成为")
            || text.localizedCaseInsensitiveContains("变成")
            || text.localizedCaseInsensitiveContains("开咖啡店")
            || text.localizedCaseInsensitiveContains("开店")
    }

    // MARK: - Hard gates (layer 4 + 5)

    private struct GatedCore {
        let reply: String
        let localState: ResultClarificationLocalEngine.State
        let session: ResultClarificationStateMachine.SessionState
        let canProceedToValidation: Bool
        let resetOldPath: Bool
        let finalResult: ResultClarificationConvergence.FinalResult?
        let convergenceReason: String
        let blockedPrematureStop: Bool
        let outputReviewPassed: Bool
        let outputReviewFailures: [String]
    }

    private static func applyHardGates(
        core: ResultClarificationCoreEngine.TurnResult,
        userMessage: String,
        initialWish: String,
        pipeline: ResultClarificationTurnPlanner.TurnPlan
    ) -> GatedCore {
        var state = core.localState
        var session = core.session
        var reply = core.reply
        var canProceed = core.canProceedToValidation
        var finalResult = core.finalResult
        var blockedPremature = false
        var convergenceReason = "未触发收敛"
        var channelBreakdownApplied = false
        let preserveStructureTurn = state.refinementStep.hasPrefix("structure:")
        let proposedNode = ResultClarificationConvergence.effectiveNode(
            draftGoal: state.draftGoal,
            currentNode: state.currentNode,
            title: state.title,
            lastUserChoice: state.lastUserChoice
        )
        let awaitingUserGoalConfirm = ResultClarificationGlobalRules.isAwaitingGoalConfirmation(
            stage: state.currentStage,
            refinementStep: state.refinementStep,
            pendingOptions: state.pendingOptions
        )
        let standardResultSelectionConfirmed = awaitingUserGoalConfirm
            && isSelectableStandardResult(proposedNode, state: state)
        let resultSelectionConfirmed = state.refinementStep == "goal_confirm_accepted"
            || state.refinementStep == "gap:result_selected"
            || standardResultSelectionConfirmed
        let alreadyHasResultSentence = core.canProceedToValidation
            && GoalClarificationStopGate.passesResultSentenceGate(currentNode: proposedNode)

        if awaitingUserGoalConfirm, isSelectableStandardResult(proposedNode, state: state) {
            canProceed = true
            finalResult = core.finalResult ?? ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish,
                selectedPath: state.selectedPath,
                draftGoal: proposedNode,
                domain: state.currentCategory,
                goalType: state.goalType
            )
            convergenceReason = "标准结果候选已由用户选择，直接锁定"
            state.currentStage = "confirm"
            state.resultType = "结果"
            state.isAbstract = false
            state.pendingOptions = []
            state.inFallback = false
            state.currentResultSentence = proposedNode
            session.canProceedToValidation = true
        } else if awaitingUserGoalConfirm {
            canProceed = false
            blockedPremature = true
            convergenceReason = "等待用户确认目标结果"
        }

        state.pendingOptions = state.pendingOptions.filter {
            let option = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput($0)
            let node = ResultClarificationCurrentNodeSynthesizer.normalizeOriginalInput(proposedNode)
            return option.isEmpty || node.isEmpty || option != node
        }

        let hasInvalidConfirmation = !GoalClarificationStopGate.passesResultSentenceGate(
            currentNode: proposedNode
        ) && state.pendingOptions.contains {
            $0.contains("是，这就是我的目标") || $0 == "是"
        }
        if hasInvalidConfirmation {
            let context = followUpContext(from: state, initialWish: initialWish)
            if let candidatePlan = ResultClarificationResultCandidateGenerator.generate(
                currentNode: proposedNode,
                context: context
            ) {
                state.pendingOptions = candidatePlan.options
                state.currentStage = "clarify"
                state.resultType = "愿望"
                state.isAbstract = true
                let letters = ["A", "B", "C", "D"]
                let block = candidatePlan.options.prefix(4).enumerated()
                    .map { "\(letters[$0.offset]) \($0.element)" }
                    .joined(separator: "\n")
                reply = "\(candidatePlan.questionLead)\n\(block)"
                session = ResultClarificationStateMachine.fromLocalEngine(state)
                canProceed = false
                finalResult = nil
                blockedPremature = true
                convergenceReason = "非结果句禁止进入确认轮，改由结果候选生成器继续"
            } else if let regen = regenerateFromPipeline(
                pipeline: pipeline,
                state: state,
                initialWish: initialWish,
                userMessage: userMessage
            ) {
                reply = regen.reply
                state = regen.state
                session = ResultClarificationStateMachine.fromLocalEngine(state)
                canProceed = false
                finalResult = nil
                blockedPremature = true
                convergenceReason = "非结果句禁止进入确认轮"
            }
        }

        if !resultSelectionConfirmed,
           !alreadyHasResultSentence,
           GoalClarificationStopGate.isPrematureVerificationPrompt(
            options: state.pendingOptions,
            reply: reply
        ) {
            blockedPremature = true
            canProceed = false
            convergenceReason = "拦截过早验证/量化 Prompt"
            if !preserveStructureTurn,
               let regen = regenerateFromPipeline(
                pipeline: pipeline,
                state: state,
                initialWish: initialWish,
                userMessage: userMessage
            ) {
                reply = regen.reply
                state = regen.state
                session = ResultClarificationStateMachine.fromLocalEngine(state)
            }
        }

        if canProceed, resultSelectionConfirmed {
            finalResult = core.finalResult ?? ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish,
                selectedPath: state.selectedPath,
                draftGoal: proposedNode,
                domain: state.currentCategory,
                goalType: state.goalType
            )
            convergenceReason = "结果选择状态机确认：RESULT_SELECTING → RESULT_CONFIRMED"
            state.currentStage = "confirm"
            state.resultType = "结果"
            state.isAbstract = false
            state.pendingOptions = []
            state.inFallback = false
            state.currentResultSentence = proposedNode
            session.canProceedToValidation = true
        } else if canProceed {
            let node = ResultClarificationConvergence.effectiveNode(
                draftGoal: state.draftGoal,
                currentNode: state.currentNode,
                title: state.title,
                lastUserChoice: state.lastUserChoice
            )
            let goalSession = ResultClarificationGoalSessionManager.syncFromLocalState(state)
            let domainAudit = ResultClarificationGoalSessionManager.canConverge(
                resultSentence: node,
                session: goalSession
            )
            if !domainAudit.isClean {
                if let channel = applyStartupChannelBreakdown(
                    node: node,
                    initialWish: initialWish,
                    state: state
                ) {
                    reply = channel.reply
                    state = channel.state
                    session = ResultClarificationStateMachine.fromLocalEngine(state)
                    blockedPremature = true
                    canProceed = false
                    finalResult = nil
                    convergenceReason = "创业结果需先澄清实现渠道"
                    channelBreakdownApplied = true
                } else {
                    blockedPremature = true
                    canProceed = false
                    convergenceReason = "Goal Session 收敛前置检查：\(domainAudit.failures.joined(separator: "；"))"
                }
            }
            let decision = ResultClarificationConvergence.evaluateConvergence(
                currentNode: node,
                roundCount: state.roundCount
            )
            if canProceed, decision.status == .converged || decision.status == .partialResult {
                canProceed = true
                finalResult = core.finalResult ?? ResultClarificationConvergence.buildFinalResult(
                    initialWish: initialWish,
                    selectedPath: state.selectedPath,
                    draftGoal: node,
                    domain: state.currentCategory,
                    goalType: state.goalType
                )
                convergenceReason = decision.reason
                state.currentStage = "confirm"
                state.resultType = "结果"
                state.isAbstract = false
                state.pendingOptions = []
                state.inFallback = false
                if !node.isEmpty {
                    state.title = node
                    state.draftGoal = node
                    state.currentNode = node
                }
                session.canProceedToValidation = true
            } else if !channelBreakdownApplied {
                blockedPremature = true
                canProceed = false
                convergenceReason = "收敛器否决：\(decision.reason)"
                if !preserveStructureTurn,
                   let regen = regenerateFromPipeline(
                    pipeline: pipeline,
                    state: state,
                    initialWish: initialWish,
                    userMessage: userMessage
                ) {
                    reply = regen.reply
                    state = regen.state
                    session = ResultClarificationStateMachine.fromLocalEngine(state)
                }
            }
        }

        let immediateNode = GoalClarificationStopGate.passesResultSentenceGate(currentNode: proposedNode)
            ? proposedNode
            : userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        if !canProceed, !channelBreakdownApplied, !awaitingUserGoalConfirm,
           pipeline.decision.decisionType == .convergeCheck,
           GoalClarificationStopGate.passesResultSentenceGate(currentNode: immediateNode),
           ResultClarificationResultCandidateGenerator.startupChannelBreakdownPlan(
               resultSentence: immediateNode,
               initialWish: initialWish,
               confirmedPath: state.selectedPath
           ) == nil {
            let node = immediateNode
            canProceed = true
            convergenceReason = "currentNode 已是结果句，立即收敛"
            state.currentStage = "confirm"
            state.resultType = "结果"
            state.isAbstract = false
            state.currentNode = node
            state.draftGoal = node
            state.title = node
            state.pendingOptions = []
            state.inFallback = false
            finalResult = ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish,
                selectedPath: state.selectedPath,
                draftGoal: node,
                domain: state.currentCategory,
                goalType: state.goalType
            )
            reply = """
            结果澄清完成：\(node)
            下一步进入验证目标AI。
            """
            session = ResultClarificationStateMachine.fromLocalEngine(state)
            session.canProceedToValidation = true
        }

        session.currentInput = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        session.currentUncertainty = pipeline.diagnosis.uncertainty.rawValue
        session.lastGap = pipeline.diagnosis.currentGap
        if session.originalInput.isEmpty, !initialWish.isEmpty {
            session.originalInput = initialWish
        }
        session.lastQuestion = ResultClarificationOutputReviewEngine.context(
            userMessage: userMessage,
            pipeline: pipeline,
            reply: reply,
            options: state.pendingOptions,
            canProceedToValidation: canProceed,
            draftGoal: state.draftGoal.isEmpty ? state.title : state.draftGoal,
            localState: state,
            initialWish: initialWish,
            priorPendingOptions: []
        ).question
        if canProceed {
            state.pendingOptions = []
        }

        return GatedCore(
            reply: reply,
            localState: state,
            session: session,
            canProceedToValidation: canProceed,
            resetOldPath: core.resetOldPath,
            finalResult: finalResult,
            convergenceReason: convergenceReason,
            blockedPrematureStop: blockedPremature,
            outputReviewPassed: true,
            outputReviewFailures: []
        )
    }

    private static func applyOutputReview(
        gated: GatedCore,
        userMessage: String,
        initialWish: String,
        pipeline: ResultClarificationTurnPlanner.TurnPlan,
        priorPendingOptions: [String]
    ) -> GatedCore {
        if gated.localState.refinementStep == "awaiting_goal_confirm"
            || gated.localState.refinementStep == "goal_confirm_accepted"
            || gated.localState.refinementStep == "gap:result_selected"
            || gated.localState.refinementStep == "gap:converge"
            || isStartupChannelBreakdownTurn(gated.localState) {
            return gated
        }

        var accumulatedFailures: [String] = []

        if let passed = gateIfReviewPasses(
            gated,
            userMessage: userMessage,
            initialWish: initialWish,
            pipeline: pipeline,
            priorPendingOptions: priorPendingOptions,
            convergencePrefix: gated.convergenceReason
        ) {
            return passed
        }
        accumulatedFailures = reviewReport(
            for: gated,
            userMessage: userMessage,
            initialWish: initialWish,
            pipeline: pipeline,
            priorPendingOptions: priorPendingOptions
        ).failures

        if let regen = regenerateFromPipeline(
            pipeline: pipeline,
            state: gated.localState,
            initialWish: initialWish,
            userMessage: userMessage
        ) {
            var regenSession = ResultClarificationStateMachine.fromLocalEngine(regen.state)
            regenSession.currentInput = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            regenSession.currentUncertainty = pipeline.diagnosis.uncertainty.rawValue
            regenSession.lastQuestion = pipeline.navigation.question

            let regenGated = GatedCore(
                reply: regen.reply,
                localState: regen.state,
                session: regenSession,
                canProceedToValidation: false,
                resetOldPath: gated.resetOldPath,
                finalResult: nil,
                convergenceReason: "输出审查器拦截后重生成",
                blockedPrematureStop: true,
                outputReviewPassed: false,
                outputReviewFailures: accumulatedFailures
            )
            if let passed = gateIfReviewPasses(
                regenGated,
                userMessage: userMessage,
                initialWish: initialWish,
                pipeline: pipeline,
                priorPendingOptions: priorPendingOptions,
                convergencePrefix: "输出审查器拦截后重生成"
            ) {
                return passed
            }
            accumulatedFailures = reviewReport(
                for: regenGated,
                userMessage: userMessage,
                initialWish: initialWish,
                pipeline: pipeline,
                priorPendingOptions: priorPendingOptions
            ).failures
        }

        let fallbackNode = gated.localState.currentNode
        if normalSelectionToken(userMessage) {
            if let recovered = recoverBlockedTurn(
                state: gated.localState,
                session: gated.session,
                initialWish: initialWish,
                userMessage: userMessage,
                priorPendingOptions: priorPendingOptions,
                resetOldPath: gated.resetOldPath,
                convergencePrefix: "输出审查器拦截且禁止正常选择后兜底",
                failures: accumulatedFailures
            ) {
                if let passed = gateIfReviewPasses(
                    recovered,
                    userMessage: userMessage,
                    initialWish: initialWish,
                    pipeline: pipeline,
                    priorPendingOptions: priorPendingOptions,
                    convergencePrefix: recovered.convergenceReason
                ) {
                    return passed
                }
                if !recovered.reply.isEmpty,
                   !recovered.localState.pendingOptions.isEmpty
                       || ResultClarificationGapProgressionEngine.isAwaitingFreeInput(recovered.localState) {
                    return recovered
                }
            }
            let coreReply = gated.reply.trimmingCharacters(in: .whitespacesAndNewlines)
            if !coreReply.isEmpty, !gated.localState.pendingOptions.isEmpty {
                return GatedCore(
                    reply: coreReply,
                    localState: gated.localState,
                    session: gated.session,
                    canProceedToValidation: gated.canProceedToValidation,
                    resetOldPath: gated.resetOldPath,
                    finalResult: gated.finalResult,
                    convergenceReason: "输出审查器拦截后保留核心引擎回复",
                    blockedPrematureStop: gated.blockedPrematureStop,
                    outputReviewPassed: true,
                    outputReviewFailures: accumulatedFailures
                )
            }
        }

        var fallbackState = gated.localState
        fallbackState.pendingOptions = ResultClarificationGlobalRules.fallbackMenuOptions
        fallbackState.currentStage = "clarify"
        fallbackState.isAbstract = true
        fallbackState.resultType = "愿望"
        let fallbackReply = ResultClarificationGlobalRules.buildFallbackReply(currentNode: fallbackNode)
        var fallbackSession = ResultClarificationStateMachine.fromLocalEngine(fallbackState)
        fallbackSession.currentInput = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        fallbackSession.currentUncertainty = pipeline.diagnosis.uncertainty.rawValue
        fallbackSession.lastQuestion = fallbackReply

        let fallbackGated = GatedCore(
            reply: fallbackReply,
            localState: fallbackState,
            session: fallbackSession,
            canProceedToValidation: false,
            resetOldPath: gated.resetOldPath,
            finalResult: nil,
            convergenceReason: "输出审查器拦截：\(accumulatedFailures.joined(separator: "；")) → 安全兜底",
            blockedPrematureStop: true,
            outputReviewPassed: false,
            outputReviewFailures: accumulatedFailures
        )
        if let passed = gateIfReviewPasses(
            fallbackGated,
            userMessage: userMessage,
            initialWish: initialWish,
            pipeline: pipeline,
            priorPendingOptions: priorPendingOptions,
            convergencePrefix: fallbackGated.convergenceReason
        ) {
            return passed
        }

        if let recovered = recoverBlockedTurn(
            state: gated.localState,
            session: gated.session,
            initialWish: initialWish,
            userMessage: userMessage,
            priorPendingOptions: priorPendingOptions,
            resetOldPath: gated.resetOldPath,
            convergencePrefix: "输出审查器拦截且兜底失败",
            failures: accumulatedFailures
        ), !recovered.reply.isEmpty {
            return recovered
        }

        return GatedCore(
            reply: ResultClarificationGlobalRules.buildFallbackReply(currentNode: fallbackNode),
            localState: fallbackState,
            session: fallbackSession,
            canProceedToValidation: false,
            resetOldPath: gated.resetOldPath,
            finalResult: nil,
            convergenceReason: "输出审查器拦截且兜底失败：\(accumulatedFailures.joined(separator: "；")) → 强制安全回复",
            blockedPrematureStop: true,
            outputReviewPassed: true,
            outputReviewFailures: accumulatedFailures
        )
    }

    private static func gateIfReviewPasses(
        _ gated: GatedCore,
        userMessage: String,
        initialWish: String,
        pipeline: ResultClarificationTurnPlanner.TurnPlan,
        priorPendingOptions: [String],
        convergencePrefix: String
    ) -> GatedCore? {
        let report = reviewReport(
            for: gated,
            userMessage: userMessage,
            initialWish: initialWish,
            pipeline: pipeline,
            priorPendingOptions: priorPendingOptions
        )
        guard report.passed else { return nil }

        var session = gated.session
        session.currentInput = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        session.currentUncertainty = pipeline.diagnosis.uncertainty.rawValue
        session.lastQuestion = pipeline.navigation.question

        return GatedCore(
            reply: gated.reply,
            localState: gated.localState,
            session: session,
            canProceedToValidation: gated.canProceedToValidation,
            resetOldPath: gated.resetOldPath,
            finalResult: gated.finalResult,
            convergenceReason: convergencePrefix,
            blockedPrematureStop: gated.blockedPrematureStop,
            outputReviewPassed: true,
            outputReviewFailures: []
        )
    }

    private static func reviewReport(
        for gated: GatedCore,
        userMessage: String,
        initialWish: String,
        pipeline: ResultClarificationTurnPlanner.TurnPlan,
        priorPendingOptions: [String]
    ) -> ResultClarificationOutputReviewEngine.Report {
        let draft = gated.localState.draftGoal.isEmpty ? gated.localState.title : gated.localState.draftGoal
        let reviewContext = ResultClarificationOutputReviewEngine.context(
            userMessage: userMessage,
            pipeline: pipeline,
            reply: gated.reply,
            options: gated.localState.pendingOptions,
            canProceedToValidation: gated.canProceedToValidation,
            draftGoal: draft,
            localState: gated.localState,
            initialWish: initialWish,
            priorPendingOptions: priorPendingOptions
        )
        return ResultClarificationOutputReviewEngine.review(reviewContext)
    }

    private static func applyGoalSessionAudit(
        gated: GatedCore,
        initialWish: String,
        resetOldPath: Bool
    ) -> GatedCore {
        var state = gated.localState
        var goalSession = ResultClarificationGoalSessionManager.syncFromLocalState(state)
        if goalSession.goalId.isEmpty, !initialWish.isEmpty {
            goalSession = ResultClarificationGoalSessionManager.freshSession(for: initialWish)
        }
        if !goalSession.isDomainLocked, !state.lockedDomainId.isEmpty {
            goalSession.currentDomainId = state.lockedDomainId
            goalSession.currentDomain = state.lockedDomainDisplay
        }
        if gated.canProceedToValidation {
            goalSession.currentResult = state.currentResultSentence.isEmpty
                ? (state.currentNode.isEmpty ? state.draftGoal : state.currentNode)
                : state.currentResultSentence
            goalSession.status = .verified
            goalSession.pendingSwitch = nil
        }
        ResultClarificationGoalSessionManager.applyToLocalState(goalSession, state: &state)

        if state.refinementStep == "awaiting_goal_confirm"
            || state.refinementStep == "goal_confirm_accepted"
            || state.refinementStep == "gap:result_selected"
            || state.refinementStep == "gap:converge"
            || isStartupChannelBreakdownTurn(state)
            || gated.canProceedToValidation {
            var session = ResultClarificationStateMachine.fromLocalEngine(state)
            session.domain = goalSession.currentDomain.isEmpty ? session.domain : goalSession.currentDomain
            session.canProceedToValidation = gated.canProceedToValidation
            return GatedCore(
                reply: gated.reply,
                localState: state,
                session: session,
                canProceedToValidation: gated.canProceedToValidation,
                resetOldPath: resetOldPath,
                finalResult: gated.finalResult,
                convergenceReason: gated.convergenceReason,
                blockedPrematureStop: gated.blockedPrematureStop,
                outputReviewPassed: gated.outputReviewPassed,
                outputReviewFailures: gated.outputReviewFailures
            )
        }

        let audit = ResultClarificationGoalSessionManager.auditTurnOutcome(
            reply: gated.reply,
            options: state.pendingOptions,
            currentNode: state.currentNode,
            session: goalSession,
            canProceedToValidation: gated.canProceedToValidation
        )

        guard !audit.isClean,
              !state.pendingGoalSwitch,
              !gated.canProceedToValidation,
              !state.pendingOptions.isEmpty
        else {
            var session = ResultClarificationStateMachine.fromLocalEngine(state)
            session.domain = goalSession.currentDomain.isEmpty ? session.domain : goalSession.currentDomain
            return GatedCore(
                reply: gated.reply,
                localState: state,
                session: session,
                canProceedToValidation: gated.canProceedToValidation,
                resetOldPath: resetOldPath,
                finalResult: gated.finalResult,
                convergenceReason: gated.convergenceReason,
                blockedPrematureStop: gated.blockedPrematureStop,
                outputReviewPassed: gated.outputReviewPassed,
                outputReviewFailures: gated.outputReviewFailures
            )
        }

        let anchor = state.currentNode.isEmpty ? goalSession.currentGoal : state.currentNode
        if let plan = ResultClarificationPrimaryDomainLibrary.plan(userInput: anchor) {
            if isVisionDomain(goalSession.currentDomainId),
               !isVisionDomain(plan.domain.id) {
                goalSession.currentDomainId = plan.domain.id
                goalSession.currentDomain = plan.domain.displayName
            }
            guard let repaired = ResultClarificationGoalSessionManager.filterCandidates(plan.options, session: goalSession) else {
                var session = ResultClarificationStateMachine.fromLocalEngine(state)
                session.domain = goalSession.currentDomain.isEmpty ? session.domain : goalSession.currentDomain
                if let recovered = recoverBlockedTurn(
                    state: state,
                    session: session,
                    initialWish: initialWish,
                    userMessage: "",
                    priorPendingOptions: state.pendingOptions,
                    resetOldPath: resetOldPath,
                    convergencePrefix: "Goal Session 审计失败且无法重生",
                    failures: audit.failures
                ) {
                    return recovered
                }
                return GatedCore(
                    reply: ResultClarificationGlobalRules.buildFallbackReply(
                        currentNode: anchor.isEmpty ? goalSession.currentGoal : anchor
                    ),
                    localState: state,
                    session: session,
                    canProceedToValidation: false,
                    resetOldPath: resetOldPath,
                    finalResult: nil,
                    convergenceReason: "Goal Session 审计失败且无法重生：\(audit.failures.joined(separator: "；")) → 强制安全回复",
                    blockedPrematureStop: true,
                    outputReviewPassed: true,
                    outputReviewFailures: audit.failures
                )
            }
            state.pendingOptions = Array(repaired.prefix(4))
            state.currentCategory = plan.domain.legacyEngineCategory
            state.lockedDomainId = plan.domain.id
            state.lockedDomainDisplay = plan.domain.displayName
            goalSession.currentDomainId = plan.domain.id
            goalSession.currentDomain = plan.domain.displayName
            ResultClarificationGoalSessionManager.applyToLocalState(goalSession, state: &state)

            let letters = ["A", "B", "C", "D"]
            let block = state.pendingOptions.prefix(letters.count).enumerated()
                .map { "\(letters[$0.offset]) \($0.element)" }
                .joined(separator: "\n")
            let lead = plan.questionLead
            let reply = block.isEmpty ? lead : "\(lead)\n\(block)\n\(ResultClarificationGlobalRules.correctionOptionLine)"
            var session = ResultClarificationStateMachine.fromLocalEngine(state)
            session.domain = plan.domain.displayName

            return GatedCore(
                reply: reply,
                localState: state,
                session: session,
                canProceedToValidation: false,
                resetOldPath: resetOldPath,
                finalResult: nil,
                convergenceReason: "Goal Session 审计拦截：\(audit.failures.joined(separator: "；")) → 领域候选重生",
                blockedPrematureStop: true,
                outputReviewPassed: true,
                outputReviewFailures: audit.failures
            )
        }

        var session = ResultClarificationStateMachine.fromLocalEngine(state)
        session.domain = goalSession.currentDomain.isEmpty ? session.domain : goalSession.currentDomain
        if let recovered = recoverBlockedTurn(
            state: state,
            session: session,
            initialWish: initialWish,
            userMessage: "",
            priorPendingOptions: state.pendingOptions,
            resetOldPath: resetOldPath,
            convergencePrefix: "Goal Session 审计失败且无法重生",
            failures: audit.failures
        ) {
            return recovered
        }
        return GatedCore(
            reply: ResultClarificationGlobalRules.buildFallbackReply(
                currentNode: anchor.isEmpty ? goalSession.currentGoal : anchor
            ),
            localState: state,
            session: session,
            canProceedToValidation: false,
            resetOldPath: resetOldPath,
            finalResult: nil,
            convergenceReason: "Goal Session 审计失败且无法重生：\(audit.failures.joined(separator: "；")) → 强制安全回复",
            blockedPrematureStop: true,
            outputReviewPassed: true,
            outputReviewFailures: audit.failures
        )
    }

    private static func regenerateFromPipeline(
        pipeline: ResultClarificationTurnPlanner.TurnPlan,
        state: ResultClarificationLocalEngine.State,
        initialWish: String,
        userMessage: String = ""
    ) -> (reply: String, state: ResultClarificationLocalEngine.State)? {
        if pipeline.question.options.isEmpty,
           pipeline.diagnosis.uncertainty == .outcomeReady
            || pipeline.decision.decisionType == .convergeCheck {
            let candidate = [
                state.draftGoal,
                state.title,
                userMessage.trimmingCharacters(in: .whitespacesAndNewlines),
                state.currentNode,
            ].first(where: { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) ?? ""
            if GoalClarificationStopGate.passesResultSentenceGate(currentNode: candidate),
               ResultClarificationGoalSessionManager.passesConfirmConvergenceCheck(resultSentence: candidate).isClean {
                var next = state
                next.draftGoal = candidate
                next.title = candidate
                next.pendingOptions = ["是", "调整"]
                next.currentStage = "confirm"
                next.resultType = "结果"
                next.isAbstract = false
                let reply = """
                我理解你的目标结果是：\(candidate)
                请确认：
                A 是
                B 调整
                """
                if !initialWish.isEmpty, next.subtitle.isEmpty {
                    next.subtitle = initialWish
                }
                return (reply, next)
            }
            let context = followUpContext(from: state, initialWish: initialWish)
            if let candidatePlan = ResultClarificationResultCandidateGenerator.generate(
                currentNode: candidate,
                context: context
            ) {
                var next = state
                next.pendingOptions = candidatePlan.options
                next.currentStage = "clarify"
                next.resultType = "愿望"
                next.isAbstract = true
                let letters = ["A", "B", "C", "D"]
                let block = candidatePlan.options.prefix(4).enumerated()
                    .map { "\(letters[$0.offset]) \($0.element)" }
                    .joined(separator: "\n")
                let reply = "\(candidatePlan.questionLead)\n\(block)\n\(ResultClarificationGlobalRules.correctionOptionLine)"
                if !initialWish.isEmpty, next.subtitle.isEmpty {
                    next.subtitle = initialWish
                }
                return (reply, next)
            }
        }

        guard !pipeline.question.options.isEmpty else { return nil }
        guard !GoalClarificationStopGate.isPrematureVerificationPrompt(
            options: pipeline.question.options,
            reply: pipeline.question.question
        ) else { return nil }

        var next = state
        next.pendingOptions = Array(pipeline.question.options.prefix(4))
        next.currentStage = "clarify"
        next.isAbstract = true
        next.resultType = "愿望"
        if next.judgmentBasis.isEmpty {
            next.judgmentBasis = [
                "五层编排：状态机/收敛器拦截过早停止",
                pipeline.decision.reason,
            ]
        }

        let letters = ["A", "B", "C", "D"]
        let block = next.pendingOptions.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        let lead = pipeline.question.question.trimmingCharacters(in: .whitespacesAndNewlines)
        let reply: String
        if block.isEmpty {
            reply = lead
        } else if lead.isEmpty {
            reply = block
        } else {
            reply = "\(lead)\n\(block)"
        }
        if !initialWish.isEmpty, next.subtitle.isEmpty {
            next.subtitle = initialWish
        }
        return (reply, next)
    }

    private static func isVisionDomain(_ domainId: String) -> Bool {
        domainId == "life_direction" || domainId == "dream_achievement"
    }

    private static func followUpContext(
        from state: ResultClarificationLocalEngine.State,
        initialWish: String
    ) -> ResultClarificationNextStepMap.FollowUpContext {
        ResultClarificationNextStepMap.FollowUpContext(
            currentDomain: state.currentCategory,
            currentNode: state.currentNode,
            confirmedPath: state.selectedPath,
            lastUserChoice: state.lastUserChoice,
            lastOptions: state.pendingOptions,
            initialWish: initialWish.isEmpty ? state.subtitle : initialWish,
            lastSelection: state.lastUserChoice
        )
    }

    private static func recoverBlockedTurn(
        state: ResultClarificationLocalEngine.State,
        session: ResultClarificationStateMachine.SessionState,
        initialWish: String,
        userMessage: String = "",
        priorPendingOptions: [String] = [],
        resetOldPath: Bool,
        convergencePrefix: String,
        failures: [String]
    ) -> GatedCore? {
        let menuOptions = !priorPendingOptions.isEmpty ? priorPendingOptions : state.pendingOptions

        if ResultClarificationFallback.isNoneOfAboveSelection(userMessage), !menuOptions.isEmpty {
            var priorState = state
            if priorState.pendingOptions.isEmpty {
                priorState.pendingOptions = menuOptions
            }
            if let turn = ResultClarificationGapProgressionEngine.processSelection(
                userMessage: userMessage,
                initialWish: initialWish,
                prior: priorState
            ) {
                let reply = turn.reply.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !reply.isEmpty else { return nil }
                var nextState = turn.state
                if !initialWish.isEmpty, nextState.subtitle.isEmpty {
                    nextState.subtitle = initialWish
                }
                var nextSession = ResultClarificationStateMachine.fromLocalEngine(nextState)
                nextSession.currentInput = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                nextSession.lastQuestion = reply
                return GatedCore(
                    reply: reply,
                    localState: nextState,
                    session: nextSession,
                    canProceedToValidation: turn.canProceedToValidation,
                    resetOldPath: resetOldPath,
                    finalResult: turn.finalResult,
                    convergenceReason: "\(convergencePrefix) → 以上都不是后自由输入",
                    blockedPrematureStop: !turn.canProceedToValidation,
                    outputReviewPassed: true,
                    outputReviewFailures: failures
                )
            }
        }

        let confirmAdvance = ResultClarificationGlobalRules.isConfirmYesAdjustMenu(menuOptions)
            && ResultClarificationGlobalRules.isAffirmativeYes(userMessage)

        if confirmAdvance
            || (normalSelectionToken(userMessage)
                && !ResultClarificationGlobalRules.isConfirmYesAdjustMenu(menuOptions)),
           !menuOptions.isEmpty {
            var priorState = state
            if priorState.pendingOptions.isEmpty {
                priorState.pendingOptions = menuOptions
            }
            if let turn = ResultClarificationGapProgressionEngine.processSelection(
                userMessage: userMessage,
                initialWish: initialWish,
                prior: priorState
            ) {
                let reply = turn.reply.trimmingCharacters(in: .whitespacesAndNewlines)
                var nextState = turn.state
                if !initialWish.isEmpty, nextState.subtitle.isEmpty {
                    nextState.subtitle = initialWish
                }
                if !reply.isEmpty,
                   ResultClarificationGapProgressionEngine.isAwaitingFreeInput(nextState)
                       || (!nextState.pendingOptions.isEmpty
                           && !ResultClarificationGlobalRules.containsGenericLifeDirectionOptions(
                               nextState.pendingOptions
                           )
                           && !ResultClarificationGlobalRules.optionsRepeatPrior(
                               nextState.pendingOptions,
                               prior: menuOptions
                           )) {
                    var nextSession = ResultClarificationStateMachine.fromLocalEngine(nextState)
                    nextSession.currentInput = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
                    nextSession.lastQuestion = reply
                    return GatedCore(
                        reply: reply,
                        localState: nextState,
                        session: nextSession,
                        canProceedToValidation: turn.canProceedToValidation,
                        resetOldPath: resetOldPath,
                        finalResult: turn.finalResult,
                        convergenceReason: "\(convergencePrefix) → 选择后递进恢复",
                        blockedPrematureStop: !turn.canProceedToValidation,
                        outputReviewPassed: true,
                        outputReviewFailures: failures
                    )
                }
            }
        }

        let resolvedChoice = ResultClarificationGlobalRules.resolveLetterSelection(
            message: userMessage,
            options: menuOptions
        )
        let anchorCandidates: [String?] = [
            resolvedChoice,
            state.lastUserChoice,
            state.currentNode,
            state.draftGoal,
            state.title,
            initialWish,
            state.subtitle,
        ]
        guard let anchor = anchorCandidates
            .compactMap({ $0 })
            .map({ $0.trimmingCharacters(in: .whitespacesAndNewlines) })
            .first(where: { !$0.isEmpty })
        else { return nil }

        var nextState = state
        var reply = ""
        var alternateSet = 0

        func planFromAnchor(_ anchorText: String, set: Int) -> (reply: String, options: [String])? {
            if let plan = ResultClarificationPrimaryDomainLibrary.plan(
                userInput: initialWish.isEmpty ? anchorText : initialWish,
                currentNode: anchorText,
                alternateSet: set
            ) {
                let options = Array(plan.options.prefix(4))
                guard options.count >= 2 else { return nil }
                return (formattedOptionReply(lead: plan.questionLead, options: options), options)
            }
            let context = followUpContext(from: state, initialWish: initialWish)
            if let candidatePlan = ResultClarificationResultCandidateGenerator.generate(
                currentNode: anchorText,
                context: context,
                alternateSet: set
            ) {
                let options = Array(candidatePlan.options.prefix(4))
                guard options.count >= 2 else { return nil }
                return (formattedOptionReply(lead: candidatePlan.questionLead, options: options), options)
            }
            return nil
        }

        while alternateSet <= 2 {
            if let planned = planFromAnchor(anchor, set: alternateSet),
               !ResultClarificationGlobalRules.optionsRepeatPrior(planned.options, prior: menuOptions),
               !ResultClarificationGlobalRules.containsGenericLifeDirectionOptions(planned.options) {
                nextState.pendingOptions = planned.options
                reply = planned.reply
                break
            }
            alternateSet += 1
        }

        guard !reply.isEmpty, !nextState.pendingOptions.isEmpty else { return nil }

        nextState.currentStage = "clarify"
        nextState.isAbstract = true
        nextState.resultType = "愿望"
        if let resolvedChoice, !resolvedChoice.isEmpty {
            nextState.lastUserChoice = resolvedChoice
            nextState.currentNode = resolvedChoice
        }
        if let plan = ResultClarificationPrimaryDomainLibrary.plan(
            userInput: initialWish.isEmpty ? anchor : initialWish,
            currentNode: anchor,
            alternateSet: max(0, alternateSet - 1)
        ) {
            nextState.currentCategory = plan.domain.legacyEngineCategory
            nextState.lockedDomainId = plan.domain.id
            nextState.lockedDomainDisplay = plan.domain.displayName
        }

        if !initialWish.isEmpty, nextState.subtitle.isEmpty {
            nextState.subtitle = initialWish
        }
        var nextSession = ResultClarificationStateMachine.fromLocalEngine(nextState)
        nextSession.currentInput = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        nextSession.currentUncertainty = session.currentUncertainty
        nextSession.lastQuestion = reply

        return GatedCore(
            reply: reply,
            localState: nextState,
            session: nextSession,
            canProceedToValidation: false,
            resetOldPath: resetOldPath,
            finalResult: nil,
            convergenceReason: "\(convergencePrefix) → 候选恢复",
            blockedPrematureStop: true,
            outputReviewPassed: true,
            outputReviewFailures: failures
        )
    }

    private static func isStartupChannelBreakdownTurn(
        _ state: ResultClarificationLocalEngine.State
    ) -> Bool {
        if state.refinementStep.hasPrefix("gap:实现渠道") { return true }
        return state.pendingOptions.contains { $0.contains("通过") && $0.contains("实现") }
    }

    private static func applyStartupChannelBreakdown(
        node: String,
        initialWish: String,
        state: ResultClarificationLocalEngine.State
    ) -> (reply: String, state: ResultClarificationLocalEngine.State)? {
        guard let plan = ResultClarificationResultCandidateGenerator.startupChannelBreakdownPlan(
            resultSentence: node,
            initialWish: initialWish,
            confirmedPath: state.selectedPath
        ) else { return nil }

        var next = state
        next.pendingOptions = Array(plan.options.prefix(4))
        next.currentStage = "clarify"
        next.isAbstract = true
        next.resultType = "愿望"
        next.refinementStep = "gap:\(plan.gapLabel)"
        next.lockedDomainId = "startup_career"
        next.lockedDomainDisplay = ResultClarificationPrimaryDomainLibrary
            .domain(byId: "startup_career")?.displayName ?? "创业事业"
        next.currentCategory = ResultClarificationPrimaryDomainLibrary
            .domain(byId: "startup_career")?.legacyEngineCategory ?? next.currentCategory
        var goalSession = next.goalSession
        goalSession.currentDomainId = "startup_career"
        goalSession.currentDomain = next.lockedDomainDisplay
        ResultClarificationGoalSessionManager.applyToLocalState(goalSession, state: &next)

        let reply = formattedOptionReply(lead: plan.questionLead, options: plan.options)
        if !initialWish.isEmpty, next.subtitle.isEmpty {
            next.subtitle = initialWish
        }
        return (reply, next)
    }

    private static func formattedOptionReply(lead: String, options: [String]) -> String {
        let letters = ["A", "B", "C", "D"]
        let block = options.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        let trimmedLead = lead.trimmingCharacters(in: .whitespacesAndNewlines)
        if block.isEmpty { return trimmedLead }
        if trimmedLead.isEmpty { return "\(block)\n\(ResultClarificationGlobalRules.correctionOptionLine)" }
        return "\(trimmedLead)\n\(block)\n\(ResultClarificationGlobalRules.correctionOptionLine)"
    }

    private static func normalSelectionToken(_ message: String) -> Bool {
        ["A", "B", "C", "D"].contains(
            message.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        )
    }
}
