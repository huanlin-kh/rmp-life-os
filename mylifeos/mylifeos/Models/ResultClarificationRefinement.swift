//
//  ResultClarificationRefinement.swift
//  mylifeos
//
//  V4 · 结果精炼：沿领域歧义树（Clarify Tree）消除对象/指标/时间/统计口径歧义。
//

import Foundation

enum ResultClarificationRefinement {

    enum Stage: String {
        case navigation
        case clarify
        case confirm
    }

    struct TurnOutcome {
        let reply: String
        let draftGoal: String
        let currentStage: Stage
        let refinementStep: String
        let pendingOptions: [String]
        let canProceed: Bool
        let resultType: String
        let isAbstract: Bool
        let judgmentBasis: [String]
        let currentNode: String
        let selectedPath: [String]

        init(
            reply: String,
            draftGoal: String,
            currentStage: Stage,
            refinementStep: String,
            pendingOptions: [String],
            canProceed: Bool,
            resultType: String,
            isAbstract: Bool,
            judgmentBasis: [String],
            currentNode: String = "",
            selectedPath: [String] = []
        ) {
            self.reply = reply
            self.draftGoal = draftGoal
            self.currentStage = currentStage
            self.refinementStep = refinementStep
            self.pendingOptions = pendingOptions
            self.canProceed = canProceed
            self.resultType = resultType
            self.isAbstract = isAbstract
            self.judgmentBasis = judgmentBasis
            self.currentNode = currentNode
            self.selectedPath = selectedPath
        }
    }

    /// 可验证结果的五项验收标准
    struct VerifiableDimensions: Equatable {
        let objectClear: Bool
        let metricClear: Bool
        let quantityClear: Bool
        let timeClear: Bool
        let caliberClear: Bool

        var isComplete: Bool {
            objectClear && metricClear && quantityClear && timeClear && caliberClear
        }

        var missingLabels: [String] {
            var labels: [String] = []
            if !objectClear { labels.append("对象") }
            if !metricClear { labels.append("指标") }
            if !quantityClear { labels.append("数量") }
            if !timeClear { labels.append("时间") }
            if !caliberClear { labels.append("统计口径") }
            return labels
        }
    }

    /// 路径继承铁律（状态机 · 禁止回到上一层）
    static let pathInheritanceRule = """
    【路径继承规则】
    用户选择 A/B/C/D/E 后，必须进入该选项对应的下一层节点。
    禁止重新回到上一层；禁止重新进行分类；禁止重复提问同一层。
    每轮必须比上一轮更具体；路径只能向下收敛，不能横跳，不能重置。
    必须读取并更新隐藏状态：currentStage、currentCategory、currentNode、selectedPath、refinementStep、draftGoal、pendingOptions。
    用户选 A 后 selectedPath 追加所选文案，currentNode 更新为该选项，下一问必须基于 currentNode 继续，不得从根节点 wealth.std03 / 财富总类 重新开始。
    """

    static let newGoalDetectionRule = """
    【新目标检测规则】
    每次收到用户输入时，优先判断：用户是在回答当前问题，还是在提出新的目标。
    如果用户输入内容属于新的目标、愿望、结果、计划、方向，立即终止当前歧义树，清空当前路径，重新开始结果澄清。
    禁止继续沿用旧领域。

    【路径重置铁律】
    当用户输入新的目标表达时，例如：我想赚钱、我想考公、我想减肥、我想创业、我想有爱情、我想学英语、我想做产品，视为新的目标会话。
    立即：
    1. 终止当前歧义树
    2. 清空当前分类
    3. 清空当前节点
    4. 清空当前选择路径
    5. 重新识别领域
    6. 从新的领域开始结果澄清
    禁止沿用旧路径。禁止继续使用旧分类。禁止继续输出旧领域案例。禁止把新的目标当成旧问题的回答。

    【回答检测规则】
    只有以下内容视为回答：A、B、C、D、E、确认、调整、继续。
    除此之外，任何超过3个字且表达新的目标、愿望、计划、方向的输入，优先判定为新目标，重新开始结果澄清。
    """

    static let v5StateMachineGuard = ResultClarificationStateMachine.stateMachinePrompt

    /// 结果句门槛铁律（注入 AI system 与本地收敛逻辑）
    static let noEarlyFinishRule = """
    【结果句门槛 · 禁止提前结束】
    所有输入必须先过结果句门槛。不是结果句 → 禁止输出「结果澄清完成」「进入验证目标」。
    不是结果句 → 禁止补充时间/数量/范围/验证标准（那是验证目标模块职责）。
    必须继续澄清，直到当前候选成为可交给验证目标 AI 的结果句。

    禁止停在：愿景、方向、手段、执行、情绪、身份、困境、纯心理感受。

    用户选择某个候选后，禁止直接把候选当作 finalResult，除非该候选已是结果句。
    结果句 = 用户得到会觉得「达成了」的现实成果，能被验证目标 AI 继续量化（不必已含时间盒/数量）。

    错误流程（禁止）：我想成功 → 用户选「赚到钱」→ 补充时间/数量 → 进入验证目标
    正确流程：我想成功 → 赚到钱 → 获得稳定副业收入 → 结果澄清完成 → 交给验证目标 AI

    第一层歧义选项（收入更高、存款更多）不是终点，须继续澄清到结果句。
    """

    static func hasActiveFlow(
        stage: String,
        pendingOptions: [String],
        selectedPath: [String]
    ) -> Bool {
        let stage = stage.trimmingCharacters(in: .whitespacesAndNewlines)
        if stage == "navigation" || stage == "clarify" || stage == "confirm" || stage == "goal_switch" {
            return true
        }
        if !pendingOptions.isEmpty { return true }
        if !selectedPath.isEmpty { return true }
        return false
    }

    static func standardTemplateNodeId(category: String, input: String) -> String {
        "std:\(category):\(input)"
    }

    // MARK: - Public

    static func assessVerifiability(_ goal: String) -> VerifiableDimensions {
        let text = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        let lower = text.lowercased()
        guard !text.isEmpty else {
            return .init(objectClear: false, metricClear: false, quantityClear: false, timeClear: false, caliberClear: false)
        }

        let vagueSingleResults = [
            "成功录取", "录取", "考试过线",
            "被动收入覆盖全部支出", "赚钱", "赚很多钱", "不缺钱", "不用上班", "不打工",
            "有人陪", "不孤独", "建立被爱的恋爱关系", "建立陪伴型恋爱关系",
            "体检指标全部正常", "完成第一个项目", "获得第一个客户",
        ]
        if vagueSingleResults.contains(where: { lower == $0.lowercased() }) {
            return .init(objectClear: true, metricClear: true, quantityClear: false, timeClear: false, caliberClear: false)
        }

        let vagueComparatives = [
            "更多", "更高", "更好", "更大", "更强", "更快", "更稳", "更久",
            "改善", "提升", "增加", "变多", "变强", "变瘦", "变富",
            "不担心", "不用愁", "够花", "稳定", "长期", "持续",
        ]
        let hasVagueOnly = vagueComparatives.contains { lower.contains($0) }
            && !containsQuantity(in: lower)

        let objectMarkers = [
            "存款", "收入", "资产", "用户", "客户", "粉丝", "付费", "体重", "体脂", "腰围",
            "雅思", "托福", "四级", "六级", "证书", "offer", "面试", "利润", "营业额",
            "mvp", "产品", "项目", "作品", "订单", "成交", "睡眠", "血压", "血糖",
            "国奖", "国家奖学金", "奖学金", "竞赛奖项", "优秀学生称号", "录取", "上岸",
            "国考", "省考", "事业编", "选调生", "考公", "考编", "CPA", "教资", "法考",
        ]
        let namedSingleResult = containsNamedSingleResult(in: lower)
        let objectClear = objectMarkers.contains { lower.contains($0) }
            || containsQuantity(in: lower)
            || namedSingleResult

        let metricMarkers = [
            "达到", "获得", "完成", "通过", "下降", "减少", "增加", "覆盖", "还清",
            "上线", "留存", "转化", "盈利", "录取", "上岸", "减重", "减脂",
        ]
        let metricClear = metricMarkers.contains { lower.contains($0) }
            && !hasVagueOnly

        let quantityClear = containsQuantity(in: lower) || namedSingleResult

        let timeClear = containsTimeframe(in: lower) || namedSingleResult

        var caliberClear = true
        if lower.contains("利润"),
           !["税前", "税后", "到手", "现金"].contains(where: { lower.contains($0) }) {
            caliberClear = false
        }
        if (lower.contains("赚") || lower.contains("挣") || lower.contains("100万") || lower.contains("100 万")),
           !["营业额", "利润", "到手", "存款", "税前", "税后", "资产"].contains(where: { lower.contains($0) }) {
            caliberClear = false
        }
        if hasVagueOnly {
            caliberClear = false
        }

        return VerifiableDimensions(
            objectClear: objectClear,
            metricClear: metricClear,
            quantityClear: quantityClear,
            timeClear: timeClear,
            caliberClear: caliberClear
        )
    }

    static func isVerifiableResult(_ goal: String) -> Bool {
        assessVerifiability(goal).isComplete
    }

    static func needsRefinement(_ goal: String) -> Bool {
        !isVerifiableResult(goal)
    }

    static func isFullyRefined(_ goal: String) -> Bool {
        isVerifiableResult(goal)
    }

    private static func isAffirmativeConfirmation(_ message: String) -> Bool {
        if ResultClarificationGlobalRules.isAffirmativeYes(message) { return true }
        let m = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !m.isEmpty else { return false }
        let phrases = [
            "没问题", "就这个", "就是这个", "按你说的", "都可以", "尽快定",
            "是，这就是我的目标", "这就是我的目标", "好", "继续", "就选第一个",
            "第一个", "第二个", "第三个", "不限岗位", "不限地区", "不限",
        ]
        if phrases.contains(where: { m.localizedCaseInsensitiveContains($0) }) { return true }
        if m == "确认" || (m.contains("确认") && !m.contains("不")) { return true }
        return false
    }

    private static func finalizeConfirmedGoal(
        _ goal: String,
        initialWish: String,
        priorCurrentNode: String,
        priorSelectedPath: [String]
    ) -> TurnOutcome {
        let reply = """
        结果澄清完成：\(goal)
        下一步进入验证目标AI。
        """
        return TurnOutcome(
            reply: reply,
            draftGoal: goal,
            currentStage: .confirm,
            refinementStep: "confirm.final",
            pendingOptions: [],
            canProceed: true,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: [
                "从「\(initialWish)」沿歧义树精炼为「\(goal)」",
                "用户已确认，进入验证目标",
            ],
            currentNode: priorCurrentNode.isEmpty ? goal : priorCurrentNode,
            selectedPath: priorSelectedPath
        )
    }

    static func processTurn(
        userMessage: String,
        priorDraftGoal: String,
        priorStage: String,
        priorRefinementStep: String,
        priorPendingOptions: [String],
        priorCurrentNode: String,
        priorSelectedPath: [String],
        initialWish: String,
        priorRoundCount: Int = 0,
        priorGoalType: String = "",
        priorLastUserChoice: String = "",
        priorDomain: String = ""
    ) -> TurnOutcome? {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return nil }

        let stage = Stage(rawValue: priorStage) ?? .navigation
        let letter = parseLetterChoice(message)
        let domain = priorDomain.isEmpty
            ? (priorSelectedPath.first ?? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory)
            : priorDomain

        if ResultClarificationFallback.isFallbackMenu(priorPendingOptions),
           let fallback = ResultClarificationFallback.processChoice(
               letter: letter,
               draftGoal: priorDraftGoal,
               initialWish: initialWish,
               selectedPath: priorSelectedPath,
               currentNode: priorCurrentNode,
               domain: domain,
               pendingOptions: priorPendingOptions
           ) {
            return fallback
        }

        if ResultClarificationFallback.isNoneOfAboveSelection(message) {
            return ResultClarificationFallback.buildFreeInputOutcome(
                draftGoal: priorDraftGoal,
                stage: stage,
                step: "fallback.freeinput",
                currentNode: priorCurrentNode,
                selectedPath: priorSelectedPath
            )
        }

        if ResultClarificationFallback.isNonSelectionTrigger(message) {
            return ResultClarificationFallback.buildMenuOutcome(
                draftGoal: priorDraftGoal,
                stage: stage,
                step: priorRefinementStep,
                currentNode: priorCurrentNode,
                selectedPath: priorSelectedPath,
                domain: domain
            )
        }

        let trimmedDraft = priorDraftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if ResultClarificationGlobalRules.isAwaitingGoalConfirmation(
            stage: priorStage,
            refinementStep: priorRefinementStep,
            pendingOptions: priorPendingOptions
        ),
           let confirmChoice = ResultClarificationGlobalRules.resolveGoalConfirmChoice(
               message: message,
               pendingOptions: priorPendingOptions,
               refinementStep: priorRefinementStep
           ) {
            switch confirmChoice {
            case .affirm:
                if let channelOutcome = channelBreakdownOutcomeIfNeeded(
                    goal: priorDraftGoal,
                    initialWish: initialWish,
                    priorCurrentNode: priorCurrentNode,
                    priorSelectedPath: priorSelectedPath
                ) {
                    return channelOutcome
                }
                return finalizeConfirmedGoal(
                    priorDraftGoal,
                    initialWish: initialWish,
                    priorCurrentNode: priorCurrentNode,
                    priorSelectedPath: priorSelectedPath
                )
            case .adjust:
                return continueConvergence(
                    refined: priorDraftGoal,
                    completedNodeId: "",
                    initialWish: initialWish,
                    prefix: "用户选择调整",
                    currentNode: priorCurrentNode,
                    selectedPath: priorSelectedPath
                )
            }
        }

        if isAffirmativeConfirmation(message), !trimmedDraft.isEmpty {
            if isVerifiableResult(trimmedDraft) || detailStandardReady(trimmedDraft) {
                return finalizeConfirmedGoal(
                    trimmedDraft,
                    initialWish: initialWish,
                    priorCurrentNode: priorCurrentNode,
                    priorSelectedPath: priorSelectedPath
                )
            }
            if priorRoundCount >= 1 || priorSelectedPath.count >= 2 {
                let composed = trimmedDraft.isEmpty
                    ? priorSelectedPath.joined(separator: " · ")
                    : trimmedDraft
                return finalizeConfirmedGoal(
                    composed,
                    initialWish: initialWish,
                    priorCurrentNode: priorCurrentNode,
                    priorSelectedPath: priorSelectedPath
                )
            }
        }

        switch stage {
        case .navigation:
            return applyConvergenceIfNeeded(
                outcome: processNavigationTurn(
                    message: message,
                    letter: letter,
                    priorPendingOptions: priorPendingOptions,
                    priorRefinementStep: priorRefinementStep,
                    priorCurrentNode: priorCurrentNode,
                    priorSelectedPath: priorSelectedPath,
                    initialWish: initialWish
                ),
                roundCount: priorRoundCount,
                initialWish: initialWish,
                goalType: priorGoalType,
                lastUserChoice: priorLastUserChoice,
                domain: domain
            )
        case .clarify:
            return applyConvergenceIfNeeded(
                outcome: processClarifyTurn(
                    message: message,
                    letter: letter,
                    draftGoal: priorDraftGoal,
                    refinementStep: priorRefinementStep,
                    priorPendingOptions: priorPendingOptions,
                    priorCurrentNode: priorCurrentNode,
                    priorSelectedPath: priorSelectedPath,
                    initialWish: initialWish
                ),
                roundCount: priorRoundCount,
                initialWish: initialWish,
                goalType: priorGoalType,
                lastUserChoice: priorLastUserChoice,
                domain: domain
            )
        case .confirm:
            return processConfirmTurn(
                message: message,
                letter: letter,
                draftGoal: priorDraftGoal,
                priorPendingOptions: priorPendingOptions,
                priorCurrentNode: priorCurrentNode,
                priorSelectedPath: priorSelectedPath,
                initialWish: initialWish
            )
        }
    }

    private static func applyConvergenceIfNeeded(
        outcome: TurnOutcome?,
        roundCount: Int,
        initialWish: String,
        goalType: String,
        lastUserChoice: String,
        domain: String
    ) -> TurnOutcome? {
        guard let outcome, !outcome.canProceed else { return outcome }
        let decision = ResultClarificationConvergence.shouldBlockNextQuestion(
            roundCount: roundCount,
            selectedPath: outcome.selectedPath,
            draftGoal: outcome.draftGoal,
            initialWish: initialWish,
            proposedOptions: outcome.pendingOptions,
            proposedReply: outcome.reply,
            domain: domain,
            goalType: goalType,
            lastUserChoice: lastUserChoice
        )
        guard decision.shouldStop, let final = decision.finalResult else { return outcome }
        return forcedFinalOutcome(final, basis: decision.reason, path: outcome.selectedPath, node: outcome.currentNode)
    }

    static func forcedFinalOutcome(
        _ final: ResultClarificationConvergence.FinalResult,
        basis: String,
        path: [String],
        node: String
    ) -> TurnOutcome {
        TurnOutcome(
            reply: ResultClarificationConvergence.finalizeReply(for: final),
            draftGoal: final.finalResult,
            currentStage: .confirm,
            refinementStep: "awaiting_goal_confirm",
            pendingOptions: ResultClarificationGlobalRules.standardGoalConfirmMenu(),
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: ["收敛规则：\(basis)", "finalResult=\(final.finalResult)"],
            currentNode: node,
            selectedPath: path
        )
    }

    static func buildConfirmReply(
        for goal: String,
        currentNode: String = "",
        selectedPath: [String] = []
    ) -> TurnOutcome {
        let refined = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        return TurnOutcome(
            reply: """
            我理解为：
            \(refined)

            请选择：
            A 确认
            B 调整
            """,
            draftGoal: refined,
            currentStage: .confirm,
            refinementStep: "",
            pendingOptions: ResultClarificationGlobalRules.standardGoalConfirmMenu(),
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: ["歧义树精炼完成，待用户确认：\(refined)"],
            currentNode: currentNode.isEmpty ? refined : currentNode,
            selectedPath: selectedPath
        )
    }

    static func continueConvergenceIfNeeded(for goal: String, initialWish: String) -> TurnOutcome? {
        guard needsRefinement(goal) else { return nil }
        return continueConvergence(
            refined: goal.trimmingCharacters(in: .whitespacesAndNewlines),
            completedNodeId: "",
            initialWish: initialWish,
            prefix: "禁止提前结束，继续收敛"
        )
    }

    static func buildClarifyReply(for goal: String, stepKey: String = "") -> TurnOutcome? {
        let step = stepKey.isEmpty
            ? ResultClarificationClarifyTree.nextStep(for: goal)
            : ResultClarificationClarifyTree.step(forNodeId: stepKey, goal: goal)
            ?? ResultClarificationClarifyTree.nextStep(for: goal, afterNodeId: stepKey)
        guard let step else { return nil }

        let optionsBlock = step.options.map { "\($0.id) \($0.text)" }.joined(separator: "\n")
        return TurnOutcome(
            reply: """
            \(step.question)
            \(optionsBlock)
            E 以上都不是
            """,
            draftGoal: goal,
            currentStage: .clarify,
            refinementStep: step.nodeId,
            pendingOptions: step.options.map(\.text),
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: ["结果精炼：\(step.question)"]
        )
    }

    // MARK: - Navigation

    private static func processNavigationTurn(
        message: String,
        letter: String?,
        priorPendingOptions: [String],
        priorRefinementStep: String,
        priorCurrentNode: String,
        priorSelectedPath: [String],
        initialWish: String
    ) -> TurnOutcome? {
        if let letter {
            if letter == "E" {
                return ResultClarificationFallback.buildFreeInputOutcome(
                    draftGoal: "",
                    stage: .navigation,
                    step: priorRefinementStep.isEmpty ? "fallback.freeinput" : priorRefinementStep,
                    currentNode: priorCurrentNode,
                    selectedPath: priorSelectedPath
                )
            }

            if ResultClarificationNextStepMap.isTargetConfirmTurn(initialWish: initialWish, letter: letter) {
                let parentCategory = priorSelectedPath.first
                    ?? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory
                if letter == "A" {
                    let options = ResultClarificationNextStepMap.targetConvergenceOptions(for: initialWish)
                    let path = advancePath(
                        priorSelectedPath,
                        fromNode: priorCurrentNode,
                        selection: goalLabel(from: initialWish),
                        fallbackCategory: parentCategory
                    )
                    return convergenceOutcome(
                        goal: goalLabel(from: initialWish),
                        questionLead: "已确认目标。请继续选择你更接近哪一种可验证结果：",
                        options: options,
                        stepKey: "converge.target.\(parentCategory)",
                        basis: [
                            "目标型确认：用户确认完整目标",
                            "从「\(initialWish)」进入结果收敛",
                            pathInheritanceRule,
                        ],
                        currentNode: goalLabel(from: initialWish),
                        selectedPath: path
                    )
                }
                let adjustOptions = [
                    "调整目标表述",
                    "补充目标范围",
                    "缩小目标范围",
                    "重新描述目标",
                ]
                let path = advancePath(
                    priorSelectedPath,
                    fromNode: priorCurrentNode,
                    selection: "调整目标",
                    fallbackCategory: parentCategory
                )
                return convergenceOutcome(
                    goal: goalLabel(from: initialWish),
                    questionLead: "好的，你想调整目标。请继续选择：",
                    options: adjustOptions,
                    stepKey: "converge.target.adjust.\(parentCategory)",
                    basis: ["目标型：用户选择调整", pathInheritanceRule],
                    currentNode: priorCurrentNode,
                    selectedPath: path
                )
            }

            if ResultClarificationNextStepMap.isDetailStandardTurn(initialWish: initialWish, letter: letter),
               let index = letterIndex(letter),
               index < priorPendingOptions.count {
                return afterDetailStandardSelected(
                    priorPendingOptions[index],
                    initialWish: initialWish,
                    priorCurrentNode: priorCurrentNode,
                    priorSelectedPath: priorSelectedPath
                )
            }

            if let index = letterIndex(letter), index < priorPendingOptions.count {
                return afterGoalSelected(
                    priorPendingOptions[index],
                    initialWish: initialWish,
                    completedNodeId: priorRefinementStep,
                    priorCurrentNode: priorCurrentNode,
                    priorSelectedPath: priorSelectedPath
                )
            }
        }

        if !message.isEmpty, letter == nil, !looksLikeLetterOnly(message) {
            if isValueOrAbstractExpression(message) { return nil }
            return afterGoalSelected(
                message,
                initialWish: initialWish,
                completedNodeId: priorRefinementStep,
                priorCurrentNode: priorCurrentNode,
                priorSelectedPath: priorSelectedPath
            )
        }
        return nil
    }

    private static func afterGoalSelected(
        _ goal: String,
        initialWish: String,
        completedNodeId: String,
        priorCurrentNode: String,
        priorSelectedPath: [String]
    ) -> TurnOutcome {
        let selected = normalizeExamPlaceSelection(goal.trimmingCharacters(in: .whitespacesAndNewlines))
            ?? goal.trimmingCharacters(in: .whitespacesAndNewlines)
        let parentCategory = priorSelectedPath.first
            ?? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory
        let path = advancePath(
            priorSelectedPath,
            fromNode: priorCurrentNode,
            selection: selected,
            fallbackCategory: parentCategory
        )
        return continueConvergence(
            refined: selected,
            completedNodeId: completedNodeId,
            initialWish: initialWish,
            prefix: "从「\(initialWish)」导航至「\(selected)」",
            currentNode: selected,
            selectedPath: path,
            parentCategory: parentCategory,
            lastUserChoice: selected
        )
    }

    private static func afterDetailStandardSelected(
        _ standard: String,
        initialWish: String,
        priorCurrentNode: String,
        priorSelectedPath: [String]
    ) -> TurnOutcome {
        let picked = standard.trimmingCharacters(in: .whitespacesAndNewlines)
        let parentCategory = priorSelectedPath.first
            ?? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory
        let path = advancePath(
            priorSelectedPath,
            fromNode: priorCurrentNode,
            selection: picked,
            fallbackCategory: parentCategory
        )

        if isLongTermDreamShell(picked) || isAbstractOutcomeShell(picked) {
            let question = isLongTermDreamShell(picked)
                ? "对你来说，「\(picked)」具体是什么梦想？"
                : "你说的「\(picked)」具体指什么现实结果？"
            return convergenceOutcome(
                goal: picked,
                questionLead: question,
                options: [
                    "完成一个具体作品或项目",
                    "获得一个明确职业或身份结果",
                    "达成一个具体收入或事业结果",
                    "实现一种可观察的生活状态",
                ],
                stepKey: "converge.abstract_outcome_shell_open_clarification",
                basis: [
                    "抽象结果壳：必须先询问具体对象，禁止横跳奖项/证书/泛目标",
                    pathInheritanceRule,
                ],
                currentNode: picked,
                selectedPath: path,
                domain: parentCategory,
                lastUserChoice: picked,
                initialWish: initialWish
            )
        }

        if isVerifiableResult(picked) || detailStandardReady(picked) {
            if ResultClarificationConvergence.shouldConvergeFromSelection(
                draftGoal: picked,
                selectedPath: path,
                initialWish: initialWish
            ) {
                let domain = parentCategory
                let final = ResultClarificationConvergence.buildFinalResult(
                    initialWish: initialWish,
                    selectedPath: path,
                    draftGoal: picked,
                    domain: domain,
                    goalType: ""
                )
                return forcedFinalOutcome(final, basis: "对象+方向/结果+时间/范围已齐", path: path, node: picked)
            }
            return buildConfirmReply(for: picked, currentNode: picked, selectedPath: path)
        }

        if let followUp = ResultClarificationNextStepMap.detailFollowUpOptions(for: picked, initialWish: initialWish),
           !followUp.isEmpty {
            return convergenceOutcome(
                goal: picked,
                questionLead: "我理解为：\n\(picked)\n\n请继续确认：",
                options: followUp,
                stepKey: "converge.detail.\(parentCategory)",
                basis: ["细节型：确认达成标准后继续收敛", pathInheritanceRule],
                currentNode: picked,
                selectedPath: path
            )
        }

        if ResultClarificationConvergence.shouldConvergeFromSelection(
            draftGoal: picked,
            selectedPath: path,
            initialWish: initialWish
        ) {
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish,
                selectedPath: path,
                draftGoal: picked,
                domain: parentCategory,
                goalType: ""
            )
            return forcedFinalOutcome(final, basis: "对象+方向/结果+时间/范围已齐", path: path, node: picked)
        }

        return buildConfirmReply(for: picked, currentNode: picked, selectedPath: path)
    }

    private static func detailStandardReady(_ goal: String) -> Bool {
        let lower = goal.lowercased()
        let hasTime = lower.contains("连续") || lower.contains("工作日") || lower.contains("周内") || lower.contains("个月内")
        let hasQuantity = lower.range(of: #"\d+"#, options: .regularExpression) != nil
        return hasTime && (hasQuantity || lower.contains("每天") || lower.contains("每周"))
    }

    private static func goalLabel(from input: String) -> String {
        var s = input.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s.isEmpty ? input : s
    }

    private static func advancePath(
        _ priorPath: [String],
        fromNode: String,
        selection: String,
        fallbackCategory: String
    ) -> [String] {
        var path = priorPath
        if path.isEmpty, !fallbackCategory.isEmpty {
            path.append(fallbackCategory)
        }
        if !fromNode.isEmpty, path.last != fromNode {
            path.append(fromNode)
        }
        if !selection.isEmpty, path.last != selection {
            path.append(selection)
        }
        return path
    }

    // MARK: - Clarify

    private static func processClarifyTurn(
        message: String,
        letter: String?,
        draftGoal: String,
        refinementStep: String,
        priorPendingOptions: [String],
        priorCurrentNode: String,
        priorSelectedPath: [String],
        initialWish: String
    ) -> TurnOutcome? {
        guard !draftGoal.isEmpty else { return nil }

        if letter == "E" {
            return ResultClarificationFallback.buildFreeInputOutcome(
                draftGoal: draftGoal,
                stage: .clarify,
                step: refinementStep.isEmpty ? "fallback.freeinput" : refinementStep,
                currentNode: priorCurrentNode,
                selectedPath: priorSelectedPath
            )
        }

        var refined = draftGoal
        var completedNodeId = refinementStep
        var path = priorSelectedPath
        var node = priorCurrentNode

        if let letter, let index = letterIndex(letter), index < priorPendingOptions.count {
            let picked = priorPendingOptions[index].trimmingCharacters(in: .whitespacesAndNewlines)
            if refinementStep.hasPrefix("converge.") {
                refined = picked
                completedNodeId = refinementStep
            } else {
                let resolved = ResultClarificationClarifyTree.resolveOption(
                    goal: draftGoal,
                    nodeId: refinementStep,
                    choiceIndex: index,
                    choiceText: picked
                )
                refined = resolved.refinedGoal
                completedNodeId = refinementStep

                if let forcedNext = resolved.nextNodeId,
                   let forcedStep = ResultClarificationClarifyTree.step(forNodeId: forcedNext, goal: refined),
                   needsRefinement(refined) {
                    path = advancePath(path, fromNode: node, selection: picked, fallbackCategory: "")
                    return outcome(
                        from: forcedStep,
                        draftGoal: refined,
                        initialWish: initialWish,
                        prefix: "精炼中",
                        currentNode: picked,
                        selectedPath: path
                    )
                }
            }
            path = advancePath(path, fromNode: node, selection: picked, fallbackCategory: "")
            node = picked
        } else if letter == nil, !looksLikeLetterOnly(message) {
            refined = message
            path = advancePath(path, fromNode: node, selection: message, fallbackCategory: "")
            node = message.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            return nil
        }

        if needsRefinement(refined) {
            return continueConvergence(
                refined: refined,
                completedNodeId: completedNodeId,
                initialWish: initialWish,
                prefix: "精炼中",
                currentNode: node,
                selectedPath: path
            )
        }
        return buildConfirmReply(for: refined, currentNode: node, selectedPath: path)
    }

    // MARK: - Confirm

    private static func channelBreakdownOutcomeIfNeeded(
        goal: String,
        initialWish: String,
        priorCurrentNode: String,
        priorSelectedPath: [String]
    ) -> TurnOutcome? {
        guard let plan = ResultClarificationResultCandidateGenerator.startupChannelBreakdownPlan(
            resultSentence: goal,
            initialWish: initialWish,
            confirmedPath: priorSelectedPath
        ) else { return nil }

        let node = priorCurrentNode.isEmpty ? goal : priorCurrentNode
        let letters = ["A", "B", "C", "D"]
        let block = plan.options.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")

        return TurnOutcome(
            reply: "\(plan.questionLead)\n\(block)\nE 以上都不是",
            draftGoal: goal,
            currentStage: .clarify,
            refinementStep: "gap:\(plan.gapLabel)",
            pendingOptions: Array(plan.options.prefix(4)),
            canProceed: false,
            resultType: "愿望",
            isAbstract: true,
            judgmentBasis: [
                "创业结果已确认，继续澄清实现渠道",
                "currentNode=\(node)",
            ],
            currentNode: node,
            selectedPath: priorSelectedPath
        )
    }

    private static func isConfirmAdjustMenu(_ options: [String]) -> Bool {
        ResultClarificationGlobalRules.isConfirmYesAdjustMenu(options)
    }

    private static func processConfirmTurn(
        message: String,
        letter: String?,
        draftGoal: String,
        priorPendingOptions: [String],
        priorCurrentNode: String,
        priorSelectedPath: [String],
        initialWish: String
    ) -> TurnOutcome? {
        let goal = draftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { return nil }

        // 误进 confirm 但 pendingOptions 仍是方向候选时，按 navigation 路径继承用户选择。
        if !isConfirmAdjustMenu(priorPendingOptions),
           let letter,
           let index = letterIndex(letter),
           index < priorPendingOptions.count {
            return afterGoalSelected(
                priorPendingOptions[index],
                initialWish: initialWish,
                completedNodeId: "",
                priorCurrentNode: priorCurrentNode,
                priorSelectedPath: priorSelectedPath
            )
        }

        if letter == "A" || (message.contains("确认") && !message.contains("不")) || isAffirmativeConfirmation(message) {
            if let channelOutcome = channelBreakdownOutcomeIfNeeded(
                goal: goal,
                initialWish: initialWish,
                priorCurrentNode: priorCurrentNode,
                priorSelectedPath: priorSelectedPath
            ) {
                return channelOutcome
            }
            guard GoalClarificationStopGate.passesResultSentenceGate(currentNode: goal),
                  ResultClarificationGoalSessionManager.passesConfirmConvergenceCheck(resultSentence: goal).isClean
            else {
                return continueConvergence(
                    refined: goal,
                    completedNodeId: "",
                    initialWish: initialWish,
                    prefix: "确认前仍缺可验证要素",
                    currentNode: priorCurrentNode,
                    selectedPath: priorSelectedPath
                )
            }
            if !isVerifiableResult(goal) && !detailStandardReady(goal) {
                return continueConvergence(
                    refined: goal,
                    completedNodeId: "",
                    initialWish: initialWish,
                    prefix: "确认前仍缺可验证要素",
                    currentNode: priorCurrentNode,
                    selectedPath: priorSelectedPath
                )
            }
            return finalizeConfirmedGoal(
                goal,
                initialWish: initialWish,
                priorCurrentNode: priorCurrentNode,
                priorSelectedPath: priorSelectedPath
            )
        }
        if letter == "B"
            || ResultClarificationGlobalRules.resolveGoalConfirmChoice(
                message: message,
                pendingOptions: priorPendingOptions,
                refinementStep: ""
            ) == .adjust
            || message.contains("调整") {
            return continueConvergence(
                refined: goal,
                completedNodeId: "",
                initialWish: initialWish,
                prefix: "用户选择调整",
                currentNode: priorCurrentNode,
                selectedPath: priorSelectedPath
            )
        }
        return nil
    }

    private static func anchorPresetOptions(
        initialWish: String,
        refined: String,
        parentCategory: String = ""
    ) -> (category: String, options: [String])? {
        let anchor = initialWish.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !anchor.isEmpty else { return nil }
        let anchors = [
            "拿证", "拿奖", "考上", "考证", "赚钱", "不缺钱", "不用上班", "不打工",
            "有人陪", "不孤独", "项目", "身体", "自由职业", "副业", "创业",
        ]
        guard anchors.contains(where: { anchor.localizedCaseInsensitiveContains($0) }) else { return nil }
        let category = parentCategory.isEmpty
            ? ResultClarificationClassifier.classify(userInput: anchor).primaryCategory
            : parentCategory
        let options = ResultClarificationCaseLibrary.focusedCandidates(
            primaryCategory: category,
            userInput: "\(anchor) \(refined)",
            preferredTarget: refined,
            limit: 6
        )
        .filter { !ResultClarificationNextStepMap.isPolluted($0, initialWish: initialWish) }
        .filter { !ResultClarificationGoalStructure.containsExecutionTerm($0) }
        guard options.count >= 2 else { return nil }
        return (category, Array(options.prefix(4)))
    }

    private static func normalizeExamPlaceSelection(_ raw: String) -> String? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let lower = text.lowercased()
        if lower == "深圳" || lower.contains("深圳市") { return "深圳市考" }
        if lower == "北京" || lower.contains("北京市") { return "北京" }
        if lower == "广东" || lower.contains("广东省") { return "广东省考" }
        return nil
    }

    private static func continueConvergence(
        refined: String,
        completedNodeId: String,
        initialWish: String,
        prefix: String,
        currentNode: String = "",
        selectedPath: [String] = [],
        parentCategory: String = "",
        lastUserChoice: String = "",
        lastOptions: [String] = []
    ) -> TurnOutcome {
        let normalizedCity = normalizeExamPlaceSelection(refined)
        let effectiveRefined = normalizedCity ?? refined

        let category = parentCategory.isEmpty
            ? (selectedPath.first ?? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory)
            : parentCategory
        let followUpContext = ResultClarificationNextStepMap.FollowUpContext(
            currentDomain: category,
            currentNode: currentNode.isEmpty ? effectiveRefined : currentNode,
            confirmedPath: selectedPath,
            lastUserChoice: lastUserChoice.isEmpty ? effectiveRefined : lastUserChoice,
            lastOptions: lastOptions,
            initialWish: initialWish,
            lastSelection: effectiveRefined
        )

        let abstractShellNode = [effectiveRefined, currentNode, lastUserChoice]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { isLongTermDreamShell($0) || isAbstractOutcomeShell($0) }

        if let abstractShellNode {
            let shellQuestion = isLongTermDreamShell(abstractShellNode)
                ? "对你来说，「\(abstractShellNode)」具体是什么梦想？"
                : "你说的「\(abstractShellNode)」具体指什么现实结果？"
            return convergenceOutcome(
                goal: effectiveRefined.isEmpty ? initialWish : effectiveRefined,
                questionLead: shellQuestion,
                options: [
                    "完成一个具体作品或项目",
                    "获得一个明确职业或身份结果",
                    "达成一个具体收入或事业结果",
                    "实现一种可观察的生活状态",
                ],
                stepKey: "converge.abstract_outcome_shell_open_clarification",
                basis: [
                    "抽象结果壳：必须先询问具体对象，禁止横跳奖项/证书/泛目标",
                    prefix,
                    pathInheritanceRule,
                ],
                currentNode: abstractShellNode,
                selectedPath: selectedPath,
                priorOptions: lastOptions,
                domain: category,
                lastUserChoice: lastUserChoice.isEmpty ? effectiveRefined : lastUserChoice,
                initialWish: initialWish
            )
        }

        if ResultClarificationConvergence.shouldConvergeFromSelection(
            draftGoal: effectiveRefined,
            selectedPath: selectedPath,
            initialWish: initialWish
        ) {
            let category = parentCategory.isEmpty
                ? (selectedPath.first ?? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory)
                : parentCategory
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: effectiveRefined,
                domain: category,
                goalType: ""
            )
            return forcedFinalOutcome(final, basis: "考公/省考路径已齐备，强制收敛", path: selectedPath, node: currentNode.isEmpty ? effectiveRefined : currentNode)
        }

        if isVerifiableResult(effectiveRefined) {
            return buildConfirmReply(for: effectiveRefined, currentNode: currentNode, selectedPath: selectedPath)
        }

        let inFollowUp = ResultClarificationNextStepMap.userChoiceCount(in: selectedPath) >= 1
            || !currentNode.isEmpty
            || !lastUserChoice.isEmpty

        if isLongTermDreamShell(effectiveRefined) || isLongTermDreamShell(currentNode) || isLongTermDreamShell(lastUserChoice),
           let dreamPlan = ResultClarificationResultCandidateGenerator.generate(
               currentNode: currentNode.isEmpty ? effectiveRefined : currentNode,
               context: followUpContext
           ) {
            return convergenceOutcome(
                goal: effectiveRefined.isEmpty ? initialWish : effectiveRefined,
                questionLead: dreamPlan.questionLead,
                options: dreamPlan.options,
                stepKey: "converge.\(dreamPlan.patternId)",
                basis: [
                    "长期梦想：必须先询问具体梦想对象，禁止横跳奖项/证书/泛目标",
                    prefix,
                    pathInheritanceRule,
                ],
                currentNode: currentNode.isEmpty ? effectiveRefined : currentNode,
                selectedPath: selectedPath,
                priorOptions: lastOptions,
                domain: category,
                lastUserChoice: lastUserChoice.isEmpty ? effectiveRefined : lastUserChoice,
                initialWish: initialWish
            )
        }

        if let mapped = ResultClarificationNextStepMap.nextOptionsForState(followUpContext), mapped.count >= 2 {
            let lead: String
            let decision = ResultClarificationLocalDecisionEngine.decide(
                userInput: refined.isEmpty ? initialWish : refined,
                context: followUpContext
            )
            if let plan = decision.plan {
                lead = plan.questionLead
            } else {
                lead = "从「\(followUpContext.currentNode.isEmpty ? effectiveRefined : followUpContext.currentNode)」继续，请确认你更接近哪一种可验证结果："
            }
            return convergenceOutcome(
                goal: effectiveRefined.isEmpty ? initialWish : effectiveRefined,
                questionLead: lead,
                options: mapped,
                stepKey: "converge.node.\(followUpContext.currentNode)",
                basis: [
                    "nextStepMap：currentNode=\(followUpContext.currentNode)",
                    "confirmedPath=\(selectedPath.joined(separator: "→"))",
                    prefix,
                    pathInheritanceRule,
                ],
                currentNode: currentNode.isEmpty ? effectiveRefined : currentNode,
                selectedPath: selectedPath,
                priorOptions: lastOptions,
                domain: category,
                lastUserChoice: lastUserChoice.isEmpty ? effectiveRefined : lastUserChoice,
                initialWish: initialWish
            )
        }

        if inFollowUp {
            return buildPathStuckReply(
                refined: effectiveRefined,
                initialWish: initialWish,
                prefix: prefix,
                currentNode: currentNode.isEmpty ? effectiveRefined : currentNode,
                selectedPath: selectedPath,
                context: followUpContext
            )
        }

        if let anchor = anchorPresetOptions(initialWish: initialWish, refined: effectiveRefined, parentCategory: category) {
            return convergenceOutcome(
                goal: effectiveRefined.isEmpty ? initialWish : effectiveRefined,
                questionLead: "请继续确认你更接近哪一种可验证结果：",
                options: anchor.options,
                stepKey: "converge.anchor.\(anchor.category)",
                basis: [
                    "原话锚点：\(initialWish)",
                    "\(prefix)：\(refined)",
                    noEarlyFinishRule,
                    pathInheritanceRule,
                ],
                currentNode: currentNode.isEmpty ? refined : currentNode,
                selectedPath: selectedPath
            )
        }

        // 已有 completedNodeId 时禁止回到根节点重新分类
        let afterNode = completedNodeId.isEmpty ? nil : completedNodeId
        if let next = ResultClarificationClarifyTree.nextStep(for: refined, afterNodeId: afterNode),
           let clarify = buildClarifyReply(for: refined, stepKey: next.nodeId) {
            return TurnOutcome(
                reply: clarify.reply,
                draftGoal: refined,
                currentStage: .clarify,
                refinementStep: clarify.refinementStep,
                pendingOptions: clarify.pendingOptions,
                canProceed: false,
                resultType: "结果",
                isAbstract: false,
                judgmentBasis: ["\(prefix)：\(refined)", "歧义树下一层", pathInheritanceRule] + clarify.judgmentBasis,
                currentNode: currentNode.isEmpty ? refined : currentNode,
                selectedPath: selectedPath
            )
        }

        if completedNodeId.isEmpty, let clarify = buildClarifyReply(for: refined) {
            return outcome(
                fromStep: clarify,
                draftGoal: refined,
                initialWish: initialWish,
                prefix: prefix,
                currentNode: currentNode.isEmpty ? refined : currentNode,
                selectedPath: selectedPath
            )
        }

        if let convergence = buildCaseLibraryConvergenceReply(
            for: refined,
            initialWish: initialWish,
            currentNode: currentNode.isEmpty ? refined : currentNode,
            selectedPath: selectedPath,
            parentCategory: category
        ), !inFollowUp {
            return convergence
        }

        return buildMissingDimensionReply(
            for: refined,
            initialWish: initialWish,
            prefix: prefix,
            currentNode: currentNode.isEmpty ? refined : currentNode,
            selectedPath: selectedPath
        )
    }

    private static func isLongTermDreamShell(_ text: String) -> Bool {
        let lower = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lower.isEmpty else { return false }
        return lower.contains("长期梦想")
            || lower.contains("实现梦想")
            || lower == "梦想"
            || lower == "实现长期梦想"
    }

    private static func isAbstractOutcomeShell(_ text: String) -> Bool {
        let lower = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !lower.isEmpty else { return false }
        let markers = [
            "社会认可",
            "个人突破结果",
            "重要挑战",
            "一年目标",
            "长期结果",
            "同行认可",
            "行业认可",
            "专业成就",
            "事业成就",
            "人生体验",
        ]
        return markers.contains { lower.contains($0) }
    }

    private static func buildCaseLibraryConvergenceReply(
        for goal: String,
        initialWish: String,
        currentNode: String,
        selectedPath: [String],
        parentCategory: String = ""
    ) -> TurnOutcome? {
        let text = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        if GoalClarificationStopGate.mustBlockVerificationQuantification(currentNode: text) {
            return nil
        }

        let dimensions = assessVerifiability(text)
        let category = parentCategory.isEmpty
            ? (selectedPath.first ?? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory)
            : parentCategory
        guard !category.isEmpty else { return nil }

        if dimensions.quantityClear, !dimensions.timeClear {
            return nil
        }

        if text.contains("存款") && (text.contains("更多") || text.contains("增加")) {
            let options = ["存款达到1万元", "存款达到10万元", "存款达到50万元", "存款达到100万元"]
            return convergenceOutcome(
                goal: text,
                questionLead: "我理解你更接近：\n\(text)\n\n请继续确认：",
                options: options,
                stepKey: "converge.amount.\(category)",
                basis: ["导航至存款方向，继续确认具体金额", pathInheritanceRule],
                currentNode: currentNode,
                selectedPath: selectedPath
            )
        }

        let pool = ResultClarificationCaseLibrary.specificResults(for: category)
        guard !pool.isEmpty else { return nil }

        let ranked = rankSpecificResults(goal: "\(initialWish) \(text)", category: category, pool: pool)
            .filter { !ResultClarificationNextStepMap.isPolluted($0, initialWish: initialWish) }
            .filter { !ResultClarificationGoalStructure.containsExecutionTerm($0) }
        let options = Array(ranked.prefix(4))
        guard options.count >= 2 else { return nil }

        let lead = text.contains("更多") || text.contains("更高") || text.contains("更好")
            ? "我理解你更接近：\n\(text)\n\n请继续确认："
            : "请继续确认你更接近哪一种可验证结果："

        return convergenceOutcome(
            goal: text,
            questionLead: lead,
            options: options,
            stepKey: "converge.amount.\(category)",
            basis: [
                "歧义已消除一层，继续收敛数量/口径",
                "缺失项：\(dimensions.missingLabels.joined(separator: "、"))",
                noEarlyFinishRule,
                pathInheritanceRule,
            ],
            currentNode: currentNode,
            selectedPath: selectedPath
        )
    }

    private static func buildPathStuckReply(
        refined: String,
        initialWish: String,
        prefix: String,
        currentNode: String,
        selectedPath: [String],
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> TurnOutcome {
        let goal = refined.isEmpty ? initialWish : refined

        if GoalClarificationStopGate.canHandOffToVerificationModule(currentNode: goal) {
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: goal,
                domain: context.currentDomain,
                goalType: ""
            )
            return forcedFinalOutcome(final, basis: "StopGate：已达可交接结果句", path: selectedPath, node: currentNode)
        }

        let level = ResultClarificationGoalLadder.currentLevel(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: refined,
            lastChoice: context.lastUserChoice
        )
        if ResultClarificationGoalLadder.mustBlockSupplementPrompt(level: level),
           let options = ResultClarificationGoalLadder.nextLadderOptions(
               initialWish: initialWish,
               selectedPath: selectedPath,
               currentNode: currentNode,
               lastSelection: refined
           ), options.count >= 2 {
            return convergenceOutcome(
                goal: goal,
                questionLead: ResultClarificationGoalLadder.ladderQuestionLead(
                    level: level,
                    anchor: goal
                ),
                options: options,
                stepKey: "ladder.\(level.rawValue)",
                basis: [prefix, "宪法：禁止过早验证，继续澄清目标结果", pathInheritanceRule],
                currentNode: currentNode,
                selectedPath: selectedPath
            )
        }

        if let clarification = constitutionClarificationFallback(
            goal: goal,
            initialWish: initialWish,
            prefix: prefix,
            currentNode: currentNode,
            selectedPath: selectedPath,
            context: context
        ) {
            return clarification
        }

        if ResultClarificationConvergence.shouldConvergeFromSelection(
            draftGoal: refined,
            selectedPath: selectedPath,
            initialWish: initialWish
        ) {
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: refined,
                domain: context.currentDomain,
                goalType: ""
            )
            return forcedFinalOutcome(final, basis: "对象+方向/结果+时间/范围已齐", path: selectedPath, node: currentNode)
        }

        return constitutionClarificationFallback(
            goal: goal,
            initialWish: initialWish,
            prefix: prefix,
            currentNode: currentNode,
            selectedPath: selectedPath,
            context: context
        ) ?? TurnOutcome(
            reply: ResultClarificationFallback.freeInputPrompt,
            draftGoal: goal,
            currentStage: .clarify,
            refinementStep: "fallback.freeinput",
            pendingOptions: [],
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: [prefix, "宪法兜底：等待用户自由说明，禁止系统操作菜单", pathInheritanceRule],
            currentNode: currentNode,
            selectedPath: selectedPath
        )
    }

    private static func buildMissingDimensionReply(
        for goal: String,
        initialWish: String,
        prefix: String,
        currentNode: String,
        selectedPath: [String]
    ) -> TurnOutcome {
        if GoalClarificationStopGate.canHandOffToVerificationModule(currentNode: goal) {
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: initialWish,
                selectedPath: selectedPath,
                draftGoal: goal,
                domain: selectedPath.first ?? "",
                goalType: ""
            )
            return forcedFinalOutcome(final, basis: "StopGate：已达可交接结果句", path: selectedPath, node: currentNode)
        }

        let context = ResultClarificationNextStepMap.FollowUpContext(
            currentNode: currentNode,
            confirmedPath: selectedPath,
            initialWish: initialWish,
            lastSelection: goal
        )

        if let clarification = constitutionClarificationFallback(
            goal: goal,
            initialWish: initialWish,
            prefix: prefix,
            currentNode: currentNode,
            selectedPath: selectedPath,
            context: context
        ) {
            return clarification
        }

        let level = ResultClarificationGoalLadder.currentLevel(
            initialWish: initialWish,
            selectedPath: selectedPath,
            draftGoal: goal
        )
        if ResultClarificationGoalLadder.mustBlockSupplementPrompt(level: level),
           let options = ResultClarificationGoalLadder.nextLadderOptions(
               initialWish: initialWish,
               selectedPath: selectedPath,
               currentNode: currentNode,
               lastSelection: goal
           ), options.count >= 2 {
            return convergenceOutcome(
                goal: goal,
                questionLead: ResultClarificationGoalLadder.ladderQuestionLead(level: level, anchor: goal),
                options: options,
                stepKey: "ladder.\(level.rawValue)",
                basis: [prefix, "宪法：禁止过早验证，继续澄清目标结果", pathInheritanceRule],
                currentNode: currentNode,
                selectedPath: selectedPath
            )
        }

        return TurnOutcome(
            reply: ResultClarificationFallback.freeInputPrompt,
            draftGoal: goal,
            currentStage: .clarify,
            refinementStep: "fallback.freeinput",
            pendingOptions: [],
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: ["\(prefix)：\(goal)", "宪法兜底：等待用户自由说明，禁止系统操作菜单", noEarlyFinishRule, pathInheritanceRule],
            currentNode: currentNode,
            selectedPath: selectedPath
        )
    }

    /// 宪法兜底：非结果句 → 用推进规则澄清，禁止补充时间/数量/验证目标
    private static func constitutionClarificationFallback(
        goal: String,
        initialWish: String,
        prefix: String,
        currentNode: String,
        selectedPath: [String],
        context: ResultClarificationNextStepMap.FollowUpContext
    ) -> TurnOutcome? {
        guard GoalClarificationStopGate.mustBlockVerificationQuantification(currentNode: goal) else {
            return nil
        }

        let input = initialWish.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? goal : initialWish
        if let plan = ResultClarificationProgressRuleEngine.planStep(context: context)
            ?? ResultClarificationProgressRuleEngine.planFirstRound(userInput: input) {
            return convergenceOutcome(
                goal: goal,
                questionLead: plan.questionLead,
                options: plan.options,
                stepKey: "constitution.clarify.\(plan.nodeKey)",
                basis: [prefix, "宪法：继续澄清目标结果", pathInheritanceRule],
                currentNode: currentNode.isEmpty ? plan.nodeKey : currentNode,
                selectedPath: selectedPath,
                initialWish: initialWish
            )
        }

        let decision = ResultClarificationLocalDecisionEngine.decide(userInput: input, context: context)
        if !decision.options.isEmpty,
           !GoalClarificationStopGate.isPrematureVerificationPrompt(options: decision.options, reply: decision.questionLead) {
            return convergenceOutcome(
                goal: goal,
                questionLead: decision.questionLead,
                options: decision.options,
                stepKey: "constitution.decision.\(decision.nature.rawValue)",
                basis: [prefix, decision.reason, pathInheritanceRule],
                currentNode: currentNode,
                selectedPath: selectedPath,
                initialWish: initialWish
            )
        }

        return nil
    }

    private static func convergenceOutcome(
        goal: String,
        questionLead: String,
        options: [String],
        stepKey: String,
        basis: [String],
        currentNode: String,
        selectedPath: [String],
        priorOptions: [String] = [],
        domain: String = "",
        lastUserChoice: String = "",
        initialWish: String = ""
    ) -> TurnOutcome {
        let dialogue = ResultClarificationGlobalRules.DialogueState(
            currentDomain: domain.isEmpty ? (selectedPath.first ?? "") : domain,
            currentNode: currentNode,
            confirmedPath: selectedPath,
            lastOptions: priorOptions,
            lastUserChoice: lastUserChoice,
            initialWish: initialWish.isEmpty ? goal : initialWish
        )

        let validated = ResultClarificationGlobalRules.sanitizeCandidates(
            options,
            state: dialogue,
            priorOptions: priorOptions
        ) ?? options.filter {
            !ResultClarificationConvergence.wouldAskExecutionDetail(options: [$0], reply: questionLead)
        }

        let safeOptions = validated.filter {
            !ResultClarificationConvergence.wouldAskExecutionDetail(options: [$0], reply: questionLead)
        }
        if safeOptions.count < 2 {
            let domainLabel = selectedPath.first ?? domain
            let final = ResultClarificationConvergence.buildFinalResult(
                initialWish: goal,
                selectedPath: selectedPath,
                draftGoal: goal,
                domain: domainLabel,
                goalType: ""
            )
            return forcedFinalOutcome(final, basis: "候选未通过污染检测或含执行细节，强制收敛", path: selectedPath, node: currentNode)
        }
        let letters = ["A", "B", "C", "D"]
        let block = safeOptions.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        var judgment = basis
        judgment.append("全局污染检测已通过")
        return TurnOutcome(
            reply: """
            \(questionLead)
            \(block)
            E 以上都不是
            """,
            draftGoal: goal,
            currentStage: .clarify,
            refinementStep: stepKey,
            pendingOptions: Array(safeOptions.prefix(4)),
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: judgment,
            currentNode: currentNode,
            selectedPath: selectedPath
        )
    }

    private static func rankSpecificResults(goal: String, category: String, pool: [String]) -> [String] {
        let lower = goal.lowercased()
        let keywords = extractGoalKeywords(from: lower)
        var scored: [(String, Int)] = []
        for item in pool {
            var score = 0
            let itemLower = item.lowercased()
            for keyword in keywords where itemLower.contains(keyword) {
                score += max(2, keyword.count)
            }
            if containsQuantity(in: itemLower) { score += 3 }
            if containsTimeframe(in: itemLower) { score += 2 }
            if score > 0 { scored.append((item, score)) }
        }
        if scored.isEmpty {
            if let categoryObj = ResultClarificationCaseLibrary.category(forPrimaryCategory: category) {
                return ResultClarificationCaseLibrary.topMeaningVariants(for: categoryObj, limit: 4, corpus: lower)
            }
            return Array(pool.prefix(4))
        }
        return scored.sorted { $0.1 > $1.1 }.map(\.0)
    }

    private static func extractGoalKeywords(from lower: String) -> [String] {
        let markers = [
            "存款", "收入", "资产", "副业", "被动", "用户", "付费", "客户", "粉丝",
            "体重", "体脂", "腰围", "雅思", "托福", "四级", "六级", "offer", "面试",
            "mvp", "产品", "利润", "营业", "睡眠", "血压", "血糖", "减肥", "减脂",
            "国奖", "国家奖学金", "奖学金", "录取", "上岸", "考公", "考编",
        ]
        return markers.filter { lower.contains($0) }
    }

    private static func containsNamedSingleResult(in text: String) -> Bool {
        let markers = [
            "国家奖学金", "国奖", "校级奖学金", "竞赛奖项", "优秀学生称号",
            "国考录取", "省考录取", "事业编录取", "选调生录取",
            "考公上岸", "考研上岸", "录取", "offer",
            "四级", "六级", "雅思", "托福", "CPA", "教资", "法考",
        ]
        return markers.contains { text.contains($0.lowercased()) }
    }

    private static func containsQuantity(in text: String) -> Bool {
        if text.range(of: #"\d+"#, options: .regularExpression) != nil { return true }
        let units = ["万", "亿", "元", "分", "%", "斤", "公斤", "kg", "个", "位", "人", "次", "篇", "条"]
        return units.contains { text.contains($0) }
    }

    private static func containsTimeframe(in text: String) -> Bool {
        if text.range(of: #"\d+\s*(年|个月|月|周|天|日)"#, options: .regularExpression) != nil { return true }
        let markers = [
            "年内", "个月", "月内", "周内", "天内", "日前", "之前", "连续", "202", "203",
            "90天", "半年", "一年", "三年", "五年",
        ]
        return markers.contains { text.contains($0) }
    }

    private static func supplementPrompt(draftGoal: String, stage: Stage, step: String) -> TurnOutcome {
        TurnOutcome(
            reply: "请补充一句：你最希望看到什么现实变化？",
            draftGoal: draftGoal,
            currentStage: stage,
            refinementStep: step,
            pendingOptions: [],
            canProceed: false,
            resultType: draftGoal.isEmpty ? "愿望" : "结果",
            isAbstract: draftGoal.isEmpty,
            judgmentBasis: ["用户选择 E，等待补充"]
        )
    }

    private static func outcome(
        from step: ResultClarificationClarifyTree.ClarifyStep,
        draftGoal: String,
        initialWish: String,
        prefix: String,
        currentNode: String = "",
        selectedPath: [String] = []
    ) -> TurnOutcome {
        guard let built = buildClarifyReply(for: draftGoal, stepKey: step.nodeId) else {
            return continueConvergence(
                refined: draftGoal,
                completedNodeId: step.nodeId,
                initialWish: initialWish,
                prefix: prefix,
                currentNode: currentNode,
                selectedPath: selectedPath
            )
        }
        return TurnOutcome(
            reply: built.reply,
            draftGoal: draftGoal,
            currentStage: .clarify,
            refinementStep: built.refinementStep,
            pendingOptions: built.pendingOptions,
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: ["\(prefix)：\(draftGoal)", pathInheritanceRule] + built.judgmentBasis,
            currentNode: currentNode.isEmpty ? draftGoal : currentNode,
            selectedPath: selectedPath
        )
    }

    private static func outcome(
        fromStep clarify: TurnOutcome,
        draftGoal: String,
        initialWish: String,
        prefix: String,
        currentNode: String = "",
        selectedPath: [String] = []
    ) -> TurnOutcome {
        TurnOutcome(
            reply: clarify.reply,
            draftGoal: draftGoal,
            currentStage: .clarify,
            refinementStep: clarify.refinementStep,
            pendingOptions: clarify.pendingOptions,
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: ["\(prefix)：\(draftGoal)", pathInheritanceRule] + clarify.judgmentBasis,
            currentNode: currentNode.isEmpty ? draftGoal : currentNode,
            selectedPath: selectedPath
        )
    }

    private static func parseLetterChoice(_ text: String) -> String? {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if normalized.count == 1, ["A", "B", "C", "D", "E"].contains(normalized) { return normalized }
        for letter in ["A", "B", "C", "D", "E"] {
            if normalized.hasPrefix("\(letter) ") || normalized.hasPrefix("\(letter).") || normalized.hasPrefix("\(letter)、") {
                return letter
            }
        }
        return nil
    }

    private static func letterIndex(_ letter: String) -> Int? {
        switch letter.uppercased() {
        case "A": return 0
        case "B": return 1
        case "C": return 2
        case "D": return 3
        default: return nil
        }
    }

    private static func looksLikeLetterOnly(_ text: String) -> Bool {
        parseLetterChoice(text) != nil
    }

    private static func isValueOrAbstractExpression(_ text: String) -> Bool {
        let normalized = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let markers = [
            "成功", "优秀", "财富自由", "改变命运", "翻身", "有价值", "证明自己", "厉害",
            "变优秀", "活出价值", "有出息", "更好的人", "厉害的人",
        ]
        if markers.contains(where: { normalized.contains($0) }) { return true }
        if normalized.contains("成为") && normalized.contains("的人") { return true }
        return false
    }
}
