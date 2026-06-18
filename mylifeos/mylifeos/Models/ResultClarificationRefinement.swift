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

    static let v5StateMachineGuard = """
    【V5 状态机总规则】
    最高优先级：具体目标优先识别引擎（SPECIFIC_GOAL = TRUE 时覆盖一切）。
    分类优先级：具体目标 > 半具体目标 > 抽象表达。
    数字/城市/学校/考试名称/证书名称/奖项名称 → 优先级高于一级分类、歧义树、抽象表达库、人生方向。
    每轮先判断是否 NEW_GOAL；只有 A/B/C/D/E、确认、调整、继续、返回视为回答。
    命中国奖、考公、考研、雅思、收入、存款、减肥、产品时，必须先按对应具体领域处理。
    自检必须确认：没有错误进入人生方向领域，没有重复上一轮问题，当前问题比上一轮更具体。
    """

    /// 歧义节点 / 结果精炼铁律（注入 AI system 与本地收敛逻辑）
    static let noEarlyFinishRule = """
    【禁止提前结束】
    用户选择某个候选结果后，禁止直接把该候选结果作为 finalResult 或进入 confirm。
    必须先判断该结果是否同时满足：
    1. 对象明确
    2. 指标明确
    3. 数量明确
    4. 时间明确
    5. 统计口径明确
    任意一项缺失 → currentStage 必须保持 clarify，继续调用该领域歧义树，继续提问，继续收敛。
    直到对象+指标+数量+时间+统计口径均明确 → 才允许 currentStage=confirm。

    错误流程（禁止）：我想有钱 → 用户选 A 存款更多 → 最终结果：存款更多 → 结束
    正确流程：找到最接近答案 → 继续消除歧义 → 继续消除歧义 → 直到可验证 → 才进入确认

    示例——用户选「存款更多」后禁止结束，必须继续：
    我理解你更接近：存款增加
    A 存款达到1万元 / B 存款达到10万元 / C 存款达到50万元 / D 存款达到100万元 / E 以上都不是
    → 用户选 C → 继续问时间 → 最终「1年内存款达到50万元」→ 才 confirm

    领域收敛链（歧义树须逐层走完，第一层不是终点）：
    · 财富：有钱 → 收入 → 月收入 → 月收入1万 → 持续6个月 → 确认
    · 学习：学好英语 → 考试 → 雅思 → 7分 → 2027年6月前 → 确认
    · 产品：做好RMP → 获得用户 → 付费用户 → 100个付费用户 → 2027年内 → 确认

    「存款更多」「收入更高」「有人使用」等仅消了一层歧义，仍缺数量或时间 → 禁止 confirm。
    第一层歧义选项只是歧义树第一层，不是最终结果。
    """

    static func hasActiveFlow(
        stage: String,
        pendingOptions: [String],
        selectedPath: [String]
    ) -> Bool {
        let stage = stage.trimmingCharacters(in: .whitespacesAndNewlines)
        if stage == "navigation" || stage == "clarify" { return true }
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

    static func processTurn(
        userMessage: String,
        priorDraftGoal: String,
        priorStage: String,
        priorRefinementStep: String,
        priorPendingOptions: [String],
        priorCurrentNode: String,
        priorSelectedPath: [String],
        initialWish: String
    ) -> TurnOutcome? {
        let message = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else { return nil }

        let stage = Stage(rawValue: priorStage) ?? .navigation
        let letter = parseLetterChoice(message)

        switch stage {
        case .navigation:
            return processNavigationTurn(
                message: message,
                letter: letter,
                priorPendingOptions: priorPendingOptions,
                priorRefinementStep: priorRefinementStep,
                priorCurrentNode: priorCurrentNode,
                priorSelectedPath: priorSelectedPath,
                initialWish: initialWish
            )
        case .clarify:
            return processClarifyTurn(
                message: message,
                letter: letter,
                draftGoal: priorDraftGoal,
                refinementStep: priorRefinementStep,
                priorPendingOptions: priorPendingOptions,
                priorCurrentNode: priorCurrentNode,
                priorSelectedPath: priorSelectedPath,
                initialWish: initialWish
            )
        case .confirm:
            return processConfirmTurn(
                message: message,
                letter: letter,
                draftGoal: priorDraftGoal,
                priorCurrentNode: priorCurrentNode,
                priorSelectedPath: priorSelectedPath,
                initialWish: initialWish
            )
        }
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
            pendingOptions: ["确认", "调整"],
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
                return supplementPrompt(draftGoal: "", stage: .navigation, step: priorRefinementStep)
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
        let selected = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        let path = advancePath(
            priorSelectedPath,
            fromNode: priorCurrentNode,
            selection: selected,
            fallbackCategory: ResultClarificationClarifyTree.detectCategory(for: selected)
                ?? ResultClarificationClassifier.classify(userInput: initialWish).primaryCategory
        )
        return continueConvergence(
            refined: selected,
            completedNodeId: completedNodeId,
            initialWish: initialWish,
            prefix: "从「\(initialWish)」导航至「\(selected)」",
            currentNode: selected,
            selectedPath: path
        )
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
            return supplementPrompt(draftGoal: draftGoal, stage: .clarify, step: refinementStep)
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

    private static func processConfirmTurn(
        message: String,
        letter: String?,
        draftGoal: String,
        priorCurrentNode: String,
        priorSelectedPath: [String],
        initialWish: String
    ) -> TurnOutcome? {
        let goal = draftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !goal.isEmpty else { return nil }

        if letter == "A" || message.contains("确认") && !message.contains("不") {
            if !isVerifiableResult(goal) {
                return continueConvergence(
                    refined: goal,
                    completedNodeId: "",
                    initialWish: initialWish,
                    prefix: "确认前仍缺可验证要素",
                    currentNode: priorCurrentNode,
                    selectedPath: priorSelectedPath
                )
            }
            return TurnOutcome(
                reply: "结果澄清完成。最终结果：\(goal)。进入验证目标。",
                draftGoal: goal,
                currentStage: .confirm,
                refinementStep: "",
                pendingOptions: [],
                canProceed: true,
                resultType: "结果",
                isAbstract: false,
                judgmentBasis: [
                    "从「\(initialWish)」沿歧义树精炼为「\(goal)」",
                    "用户已确认",
                ],
                currentNode: priorCurrentNode,
                selectedPath: priorSelectedPath
            )
        }
        if letter == "B" || message.contains("调整") {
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

    private static func continueConvergence(
        refined: String,
        completedNodeId: String,
        initialWish: String,
        prefix: String,
        currentNode: String = "",
        selectedPath: [String] = []
    ) -> TurnOutcome {
        if isVerifiableResult(refined) {
            return buildConfirmReply(for: refined, currentNode: currentNode, selectedPath: selectedPath)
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
            selectedPath: selectedPath
        ) {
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

    private static func buildCaseLibraryConvergenceReply(
        for goal: String,
        initialWish: String,
        currentNode: String,
        selectedPath: [String]
    ) -> TurnOutcome? {
        let text = goal.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let dimensions = assessVerifiability(text)
        let category = ResultClarificationClarifyTree.detectCategory(for: text)
            ?? ResultClarificationClassifier.classify(userInput: text).primaryCategory
        guard !category.isEmpty else { return nil }

        if dimensions.quantityClear, !dimensions.timeClear {
            let options = ["1年内\(text)", "3年内\(text)", "5年内\(text)", "自定义时间"]
            return convergenceOutcome(
                goal: text,
                questionLead: "我理解为：\n\(text)\n\n请继续确认：",
                options: options,
                stepKey: "converge.time.\(category)",
                basis: ["数量已明确，继续确认时间范围", noEarlyFinishRule, pathInheritanceRule],
                currentNode: currentNode,
                selectedPath: selectedPath
            )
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

        let ranked = rankSpecificResults(goal: text, category: category, pool: pool)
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

    private static func buildMissingDimensionReply(
        for goal: String,
        initialWish: String,
        prefix: String,
        currentNode: String,
        selectedPath: [String]
    ) -> TurnOutcome {
        let dimensions = assessVerifiability(goal)
        let missing = dimensions.missingLabels.joined(separator: "、")
        return TurnOutcome(
            reply: """
            我暂时理解为：
            \(goal)

            还需要继续确认：\(missing.isEmpty ? "数量与时间" : missing)。
            请补充一句可验证结果（需含对象、数量、时间），或从 A/B/C/D 选择：
            A 补充数量（如具体金额/人数/分数）
            B 补充时间（如1年内/6个月内/2027年前）
            C 补充统计口径（如到手/税前/营业额）
            D 以上都需要补充
            E 以上都不是
            """,
            draftGoal: goal,
            currentStage: .clarify,
            refinementStep: "converge.manual",
            pendingOptions: [
                "补充数量（如具体金额/人数/分数）",
                "补充时间（如1年内/6个月内/2027年前）",
                "补充统计口径（如到手/税前/营业额）",
                "以上都需要补充",
            ],
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: ["\(prefix)：\(goal)", "禁止提前结束，缺失：\(missing)", noEarlyFinishRule, pathInheritanceRule],
            currentNode: currentNode,
            selectedPath: selectedPath
        )
    }

    private static func convergenceOutcome(
        goal: String,
        questionLead: String,
        options: [String],
        stepKey: String,
        basis: [String],
        currentNode: String,
        selectedPath: [String]
    ) -> TurnOutcome {
        let letters = ["A", "B", "C", "D"]
        let block = options.prefix(letters.count).enumerated()
            .map { "\(letters[$0.offset]) \($0.element)" }
            .joined(separator: "\n")
        return TurnOutcome(
            reply: """
            \(questionLead)
            \(block)
            E 以上都不是
            """,
            draftGoal: goal,
            currentStage: .clarify,
            refinementStep: stepKey,
            pendingOptions: Array(options.prefix(4)),
            canProceed: false,
            resultType: "结果",
            isAbstract: false,
            judgmentBasis: basis,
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
