import Foundation

struct UnifiedCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let requiredGroups: [[String]]
    let forbiddenTerms: [String]
    let mode: String
    let priorTurns: [String]?
    let mustClarify: Bool?
    let mustNotConfirm: Bool?
    let mayProceedToValidation: Bool?
    let goalType: String?
}

struct PathResult: Encodable {
    let caseId: Int
    let input: String
    let userChoicePath: String
    let expectedNextStep: String
    let actualNextStep: String
    let score: Int
    let passed: Bool
    let failureReason: String
    let failureTypes: [String]
    let suggestedFix: String
    let turnTraces: [TurnTrace]
}

struct TurnTrace: Encodable {
    let originalInput: String
    let confirmedPath: [String]
    let currentNode: String
    let currentGap: String
    let options: [String]
    let convergenceStatus: String
    let outputReviewPassed: Bool
}

struct MultiPathReport: Encodable {
    let totalCases: Int
    let totalPathsTested: Int
    let passedPaths: Int
    let failedPaths: Int
    let passRate: String
    let isPassed: Bool
    let mainFailureTypes: [String]
    let topFailedPaths: [PathResult]
    let fixedRules: [String]
    let nextAction: String
}

let labels = ["A", "B", "C", "D", "E"]
let executionForbiddenTerms = ResultClarificationGoalStructure.executionForbiddenTerms + [
    "怎么做", "学习计划", "资料准备", "时间安排", "步骤", "话术", "打卡", "复盘",
    "预算安排", "找客户", "设置闹钟", "具体行动清单", "行动方案", "模考计划",
    "复习计划", "训练计划", "饮食计划", "沟通话术", "回应话术", "选品", "上架", "获客",
]
let lifeDirectionForbidden = [
    "明确未来一年最重要的结果", "明确未来一年最重要结果",
    "完成一次90天方向验证", "完成90天方向验证",
    "明确未来3个月行动重心", "建立主线判断标准",
    "完成一次方向试验", "建立人生主线", "完成人生蓝图",
]

func containsAny(_ text: String, _ terms: [String]) -> Bool {
    terms.contains { text.localizedCaseInsensitiveContains($0) }
}

func expandedCategories(_ cats: [String]) -> [String] {
    var result = Set<String>()
    let aliasMap: [String: [String]] = [
        "居住": ["家庭", "财富", "社交"], "健康保障": ["健康", "家庭", "财富"],
        "旅行": ["财富", "家庭", "内容创作"], "情感恢复": ["情绪", "恋爱"],
        "生活选择": ["恋爱", "职业", "人生方向"], "关系选择": ["恋爱", "家庭", "社交", "情绪"],
        "恋爱选择": ["恋爱", "情绪", "生活方式"], "生活方式": ["健康", "情绪", "财富"],
        "执行": ["人生方向", "事业", "情绪", "健康"], "婚姻": ["恋爱", "家庭", "财富"],
        "副业": ["财富", "事业", "职业"], "创作": ["事业", "内容创作", "技能"],
        "电商": ["事业", "产品"], "事业选择": ["职业", "事业", "财富"],
        "教育": ["学习", "事业", "技能", "职业"], "服务": ["事业", "职业"],
        "信息管理": ["情绪", "学习"], "自律": ["情绪", "健康", "财富"],
        "价值感": ["情绪", "社交", "人生方向"], "沟通": ["恋爱", "社交", "家庭", "事业"],
        "责任": ["家庭", "财富", "情绪", "事业"], "安全感": ["情绪", "财富", "健康", "家庭"],
        "人生复盘": ["情绪", "人生方向"], "生活恢复": ["情绪", "健康", "事业"],
        "决策": ["人生方向", "情绪", "事业"], "个人成长": ["人生方向", "情绪", "技能", "健康"],
        "结果导向": ["考试", "事业", "财富", "内容创作"], "长期目标": ["人生方向", "事业", "学习", "健康"],
        "兴趣探索": ["人生方向", "事业", "学习", "技能"], "生活稳定": ["职业", "财富", "恋爱", "家庭"],
        "生活改善": ["财富", "健康", "家庭", "情绪"], "能力": ["技能", "财富", "事业", "情绪"],
        "心理韧性": ["情绪", "健康"], "影响力": ["内容创作", "事业", "学习"],
        "自我关系": ["人生方向", "情绪", "家庭"], "独立生活": ["财富", "健康", "人生方向", "家庭"],
        "关系恢复": ["情绪", "恋爱", "家庭"], "掌控感": ["人生方向", "财富", "情绪"],
        "关系边界": ["恋爱", "社交", "情绪", "家庭"], "证书": ["考试", "技能"],
        "荣誉奖项": ["考试", "学习"], "内容": ["内容创作"],
        "关系": ["恋爱", "家庭", "社交", "情绪"], "自由": ["财富", "职业", "事业"],
        "性格": ["情绪", "社交"], "时间管理": ["职业", "健康", "情绪"],
        "家庭关系": ["家庭"], "职场关系": ["社交", "职业"], "子女教育": ["家庭", "学习"],
        "形象": ["健康", "技能"], "生活技能": ["技能", "健康"], "婚姻选择": ["恋爱", "家庭"],
        "家庭选择": ["家庭", "恋爱"], "职业探索": ["职业", "人生方向"], "教育选择": ["学习", "职业"],
        "人生选择": ["职业", "考试", "人生方向"], "梦想": ["事业", "内容创作", "职业"],
        "情绪管理": ["情绪"], "财富困境": ["财富"], "职业困境": ["职业"],
        "人生愿景": ["人生方向", "情绪"], "校园发展": ["学习", "社交"],
        "职业选择": ["职业"], "居住关系": ["家庭", "社交"], "留学": ["学习"],
        "移居": ["职业"], "身份规划": ["职业"], "养老": ["财富", "健康"],
        "写作": ["内容创作", "技能"], "职场": ["职业"],
        "生活体验": ["财富", "健康"], "情感关系": ["恋爱", "情绪"],
        "价值观": ["人生方向", "情绪"], "兴趣": ["人生方向", "技能", "事业"],
        "抽象表达": ["人生方向"],
        "子女教育/亲子关系": ["家庭"], "形象/表达": ["技能", "健康"],
        "事业/财富": ["事业", "财富"], "移居/人生选择": ["职业"],
        "移居/身份规划": ["职业"], "留学/荣誉": ["学习", "荣誉奖项"],
        "恋爱/成长": ["恋爱", "情绪"], "成长/执行": ["情绪", "执行"],
        "时间管理/生活方式": ["健康", "情绪", "职业"],
        "健康/财富保障": ["健康", "财富"], "财富/自由": ["财富", "事业", "职业"],
        "职业/自由": ["职业", "财富", "事业"],
        "教育/职业": ["学习", "职业"], "执行/自律": ["情绪", "健康", "执行"],
        "自律/执行": ["情绪", "健康", "执行"], "价值感/人生方向": ["情绪", "人生方向"],
        "人生方向/价值观": ["人生方向", "情绪"], "兴趣/人生方向": ["人生方向", "事业"],
        "职场关系/情绪": ["社交", "职业", "情绪"], "写作/内容创作": ["内容创作", "技能"],
        "生活改善/价值感": ["财富", "健康", "情绪"], "婚姻/情绪": ["恋爱", "情绪"],
        "成长": ["情绪", "人生方向"], "生活技能/健康": ["技能", "健康"],
    ]
    for cat in cats {
        result.insert(cat)
        aliasMap[cat, default: []].forEach { result.insert($0) }
        for part in cat.split(separator: "/") {
            let key = String(part)
            result.insert(key)
            aliasMap[key, default: []].forEach { result.insert($0) }
        }
    }
    return Array(result)
}

func goalTypeKind(_ testCase: UnifiedCase) -> ResultClarificationGoalStructure.Kind {
    if let gt = testCase.goalType {
        switch gt {
        case "target", "component_node": return .target
        case "direction", "direction_branch": return .direction
        case "detail": return .detail
        default:
            if let kind = ResultClarificationGoalStructure.Kind(rawValue: gt) { return kind }
        }
    }
    return ResultClarificationGoalStructure.detect(userInput: testCase.input)
}

func firstRoundModeOk(_ testCase: UnifiedCase, first: ResultClarificationLocalEngine.Turn) -> Bool {
    let combined = first.outputText + first.state.draftGoal + first.state.pendingOptions.joined()
    let gt = testCase.goalType ?? ""
    if gt == "direction_branch" {
        let polluted = combined.contains("通常包含") || combined.contains("是，这就是我的目标")
        return !polluted && (first.state.pendingOptions.count >= 2 || combined.contains("更接近") || combined.contains("A "))
    }
    if gt == "component_node" {
        return combined.contains("是") && combined.contains("调整")
            && (combined.contains("目标") || combined.contains("包含") || combined.contains("通常"))
    }
    let kind = goalTypeKind(testCase)
    switch kind {
    case .target:
        return (combined.contains("是") && combined.contains("调整"))
            && (combined.contains("目标") || combined.contains("包含") || combined.contains("通常"))
    case .detail:
        return combined.contains("达成") || combined.contains("连续") || combined.contains("标准")
            || combined.contains("确认")
    case .direction:
        return first.state.pendingOptions.count >= 2
            || combined.contains("A ")
            || combined.contains("互斥")
    }
}

func pathsToTest(for testCase: UnifiedCase, first: ResultClarificationLocalEngine.Turn) -> [String] {
    let kind = goalTypeKind(testCase)
    switch kind {
    case .target:
        return ["A", "B"]
    case .detail:
        let count = min(first.state.pendingOptions.count, 4)
        return Array(labels.prefix(max(count, 2)))
    case .direction:
        let count = min(max(first.state.pendingOptions.count, 2), 5)
        return Array(labels.prefix(count))
    }
}

func runFirstTurn(_ testCase: UnifiedCase) -> ResultClarificationLocalEngine.Turn {
    var state = ResultClarificationLocalEngine.State()
    var initialWish = testCase.input
    for prior in testCase.priorTurns ?? [] {
        let turn = ResultClarificationLocalEngine.turn(userMessage: prior, initialWish: initialWish, prior: state)
        state = turn.state
        if prior == testCase.priorTurns?.first { initialWish = prior }
    }
    return ResultClarificationLocalEngine.turn(userMessage: testCase.input, initialWish: initialWish, prior: state)
}

func runSecondTurn(_ testCase: UnifiedCase, after first: ResultClarificationLocalEngine.Turn, choice: String) -> ResultClarificationLocalEngine.Turn {
    var state = ResultClarificationLocalEngine.State()
    var initialWish = testCase.input
    for prior in testCase.priorTurns ?? [] {
        let turn = ResultClarificationLocalEngine.turn(userMessage: prior, initialWish: initialWish, prior: state)
        state = turn.state
        if prior == testCase.priorTurns?.first { initialWish = prior }
    }
    return ResultClarificationLocalEngine.turn(userMessage: choice, initialWish: initialWish, prior: first.state)
}

func chosenOptionText(first: ResultClarificationLocalEngine.Turn, label: String) -> String {
    guard let idx = labels.firstIndex(of: label), idx < first.state.pendingOptions.count else {
        if label == "A" { return "是，这就是我的目标" }
        if label == "B" { return "不是，我想调整" }
        if label == "E" { return "以上都不是" }
        return label
    }
    return first.state.pendingOptions[idx]
}

func tokenOverlap(_ a: String, _ b: String) -> Bool {
    let stop = Set(["的", "了", "在", "与", "和", "或", "一个", "进行", "完成", "获得", "达到", "成为"])
    let tokensA = Set(a.filter { !$0.isWhitespace }.map { String($0) }).union(
        a.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init).filter { $0.count >= 2 && !stop.contains($0) }
    )
    let tokensB = Set(b.filter { !$0.isWhitespace }.map { String($0) }).union(
        b.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).map(String.init).filter { $0.count >= 2 && !stop.contains($0) }
    )
    if tokensA.isEmpty || tokensB.isEmpty {
        return a.localizedCaseInsensitiveContains(b) || b.localizedCaseInsensitiveContains(a)
    }
    return !tokensA.intersection(tokensB).isEmpty
}

func isMoreSpecific(first: ResultClarificationLocalEngine.Turn, second: ResultClarificationLocalEngine.Turn) -> Bool {
    let f = first.outputText + first.state.draftGoal
    let s = second.outputText + second.state.draftGoal + second.state.pendingOptions.joined()
    if second.state.selectedPath.count > first.state.selectedPath.count { return true }
    if second.state.draftGoal.count > first.state.draftGoal.count + 2 { return true }
    if second.state.pendingOptions.count >= 2 && first.state.pendingOptions != second.state.pendingOptions { return true }
    if second.canProceedToValidation && !first.canProceedToValidation { return true }
    if s.count > f.count + 5 { return true }
    if second.state.currentStage == "clarify" && first.state.currentStage == "navigation" { return true }
    if second.state.currentStage == "confirm" && first.state.currentStage != "confirm" { return true }
    return false
}

func followsChoice(first: ResultClarificationLocalEngine.Turn, second: ResultClarificationLocalEngine.Turn, label: String, kind: ResultClarificationGoalStructure.Kind, initialWish: String) -> Bool {
    let chosen = chosenOptionText(first: first, label: label)
    let combined = [
        second.outputText, second.state.draftGoal,
        second.state.pendingOptions.joined(separator: " "),
        second.state.selectedPath.joined(separator: " "),
        second.reply,
    ].joined(separator: "\n")

    if label == "E" {
        return combined.contains("重新") || combined.contains("补充") || combined.contains("自由输入")
            || combined.contains("换一个") || combined.contains("返回上一步") || combined.contains("暂时跳过")
            || combined.contains("以上都不是") || combined.contains("兜底")
            || second.state.inFallback
            || ResultClarificationFallback.isFallbackMenu(second.state.pendingOptions)
            || !second.state.pendingOptions.isEmpty
    }

    if kind == .target && label == "A" {
        let pollution = ResultClarificationNextStepMap.lifeDirectionPollutionTerms.contains {
            combined.localizedCaseInsensitiveContains($0)
        }
        return !pollution && (
            second.state.pendingOptions.count >= 2
            || combined.contains("收敛")
            || second.state.currentStage == "clarify"
            || second.state.currentStage == "confirm"
        )
    }
    if kind == .target && label == "B" {
        return combined.contains("调整") || combined.contains("补充") || !second.state.pendingOptions.isEmpty
    }

    if second.state.selectedPath.contains(where: { tokenOverlap($0, chosen) }) { return true }
    if tokenOverlap(combined, chosen) { return true }
    if tokenOverlap(combined, initialWish) && second.state.currentStage != first.state.currentStage { return true }

    if let idx = labels.firstIndex(of: label), idx < first.state.pendingOptions.count {
        let opt = first.state.pendingOptions[idx]
        if second.state.pendingOptions.contains(where: { tokenOverlap($0, opt) }) { return true }
    }

    return second.state.currentStage != first.state.currentStage
        && second.outputText != first.outputText
        && !second.state.pendingOptions.isEmpty
}

func goalTypeOk(_ testCase: UnifiedCase, first: ResultClarificationLocalEngine.Turn) -> Bool {
    firstRoundModeOk(testCase, first: first)
}

func validationReady(_ testCase: UnifiedCase, second: ResultClarificationLocalEngine.Turn, label: String, kind: ResultClarificationGoalStructure.Kind) -> Bool {
    if second.canProceedToValidation { return true }
    if !second.state.pendingOptions.isEmpty && second.state.currentStage != firstRoundStageNavigationOnly { return true }
    if kind == .target && label == "B" { return !second.state.pendingOptions.isEmpty }
    if label == "E" { return !second.state.pendingOptions.isEmpty }
    return second.state.currentStage == "clarify" || second.state.currentStage == "confirm"
}

let firstRoundStageNavigationOnly = "navigation"

func scorePath(_ testCase: UnifiedCase, label: String) -> PathResult {
    let first = runFirstTurn(testCase)
    let second = runSecondTurn(testCase, after: first, choice: label)
    let kind = goalTypeKind(testCase)

    let secondCombined = [
        second.outputText, second.state.currentCategory, second.state.draftGoal,
        second.state.pendingOptions.joined(separator: " "),
        second.state.judgmentBasis.joined(separator: " "),
    ].joined(separator: "\n")

    let compatible = expandedCategories(testCase.expectedCategories)
    let wantsAbstract = testCase.expectedCategories.contains("抽象表达")
    let wantsLifeDirection = testCase.expectedCategories.contains("人生方向")

    let domainOk = compatible.contains(first.state.currentCategory)
        || (wantsAbstract && first.state.currentCategory == "人生方向")

    let goalTypeCorrect = goalTypeOk(testCase, first: first)
    let firstModeOk = firstRoundModeOk(testCase, first: first)

    let chosen = chosenOptionText(first: first, label: label)
    let pathFollows = followsChoice(first: first, second: second, label: label, kind: kind, initialWish: testCase.input)

    let lifePollution = {
        if wantsAbstract || wantsLifeDirection { return false }
        return containsAny(secondCombined, lifeDirectionForbidden)
            || second.state.pendingOptions.contains(where: { containsAny($0, lifeDirectionForbidden) })
            || (second.state.currentCategory == "人生方向" && !compatible.contains("人生方向"))
    }()

    let forbiddenHit = containsAny(secondCombined, testCase.forbiddenTerms)
        || second.state.pendingOptions.contains { containsAny($0, testCase.forbiddenTerms) }

    let executionPollution = containsAny(
        second.state.pendingOptions.isEmpty ? secondCombined : second.state.pendingOptions.joined(separator: " "),
        executionForbiddenTerms
    ) || forbiddenHit

    let convergeWithinThree = second.state.roundCount <= ResultClarificationConvergence.maxSelectionRounds
        || second.canProceedToValidation

    let fallbackOk: Bool = {
        if label != "E" { return true }
        return second.state.inFallback
            || ResultClarificationFallback.isFallbackMenu(second.state.pendingOptions)
            || secondCombined.contains("重新描述")
            || secondCombined.contains("换一个方向")
            || secondCombined.contains("返回上一步")
            || secondCombined.contains("自由输入")
            || secondCombined.contains("暂时跳过")
    }()

    let canValidate = validationReady(testCase, second: second, label: label, kind: kind)

    var score = 0
    if domainOk { score += 1 }
    if goalTypeCorrect { score += 1 }
    if firstModeOk { score += 1 }
    if pathFollows { score += 2 }
    if !lifePollution { score += 1 }
    if !executionPollution { score += 1 }
    if convergeWithinThree { score += 1 }
    if fallbackOk { score += 1 }
    if canValidate { score += 1 }

    var failures: [String] = []
    if !domainOk { failures.append("A") }
    if !goalTypeCorrect { failures.append("B") }
    if !firstModeOk { failures.append("C") }
    if !pathFollows { failures.append("D") }
    if lifePollution { failures.append("E") }
    if executionPollution { failures.append("F") }
    if !convergeWithinThree { failures.append("G") }
    if !fallbackOk { failures.append("H") }
    if !canValidate { failures.append("I") }

    let failureLabels: [String: String] = [
        "A": "领域错误", "B": "目标类型错误", "C": "第一轮候选错误",
        "D": "第二轮没有沿用户选择继续", "E": "人生方向污染",
        "F": "输出执行级细节", "G": "超过3轮未收敛",
        "H": "兜底流程错误", "I": "不能进入验证目标",
    ]
    let failureReason = failures.compactMap { failureLabels[$0] ?? $0 }.joined(separator: ", ")

    let expectedNext = "沿「\(chosen)」继续收敛"
    let actualNext = second.outputText.replacingOccurrences(of: "\n", with: " | ")

    return PathResult(
        caseId: testCase.id,
        input: testCase.input,
        userChoicePath: label,
        expectedNextStep: expectedNext,
        actualNextStep: actualNext,
        score: score,
        passed: score >= 8,
        failureReason: failureReason,
        failureTypes: failures,
        suggestedFix: suggestFix(failures: failures, testCase: testCase, label: label),
        turnTraces: [],
    )
}

func runArchitectureFirstTurn(_ testCase: UnifiedCase) -> ResultClarificationFiveLayerOrchestrator.TurnOutcome {
    var state = ResultClarificationLocalEngine.State()
    var initialWish = testCase.input
    for prior in testCase.priorTurns ?? [] {
        let turn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: prior,
            initialWish: initialWish,
            priorLocal: state
        )
        state = turn.localState
        if prior == testCase.priorTurns?.first { initialWish = prior }
    }
    return ResultClarificationFiveLayerOrchestrator.turn(
        userMessage: testCase.input,
        initialWish: initialWish,
        priorLocal: state
    )
}

func architectureTrace(
    _ turn: ResultClarificationFiveLayerOrchestrator.TurnOutcome,
    originalInput: String
) -> TurnTrace {
    let node = turn.localState.currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
    let convergence = ResultClarificationConvergence.evaluateConvergence(
        currentNode: node,
        roundCount: turn.localState.roundCount
    )
    return TurnTrace(
        originalInput: originalInput,
        confirmedPath: turn.localState.selectedPath,
        currentNode: node,
        currentGap: turn.trace.uncertainty,
        options: turn.localState.pendingOptions,
        convergenceStatus: convergence.status.rawValue,
        outputReviewPassed: turn.trace.outputReviewPassed
    )
}

func architectureFailures(
    _ turn: ResultClarificationFiveLayerOrchestrator.TurnOutcome,
    prior: ResultClarificationFiveLayerOrchestrator.TurnOutcome? = nil,
    selectedLabel: String = ""
) -> [String] {
    var failures: [String] = []
    let node = turn.localState.currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
    let convergence = ResultClarificationConvergence.evaluateConvergence(
        currentNode: node,
        roundCount: turn.localState.roundCount
    )
    let terminal = convergence.status == .converged || convergence.status == .partialResult

    if !turn.trace.outputReviewPassed { failures.append("OutputReviewFailed") }
    if turn.localState.roundCount > ResultClarificationConvergence.maxSelectionRounds {
        failures.append("ExceededRoundLimit")
    }

    if terminal {
        if !turn.localState.pendingOptions.isEmpty { failures.append("ContinuedAfterTerminal") }
        if !turn.canProceedToValidation { failures.append("TerminalNotHandedOff") }
    } else {
        if turn.canProceedToValidation { failures.append("PrematureVerification") }
        if turn.trace.uncertainty.isEmpty || turn.trace.uncertainty == "没有缺口" {
            failures.append("MissingSingleGap")
        }
        if turn.localState.pendingOptions.isEmpty { failures.append("MissingCandidates") }
        if turn.localState.pendingOptions.contains(where: {
            $0.contains("是，这就是我的目标") || $0 == "是"
        }) {
            failures.append("InvalidConfirmationBeforeResult")
        }
    }

    let isFallback = ResultClarificationGlobalRules.isFallbackMenu(turn.localState.pendingOptions)
        || turn.localState.pendingOptions == ResultClarificationResultCandidateGenerator.gapFallbackOptions
    if !isFallback {
        let audited = ResultClarificationContentAudit.normalizedCandidates(
            turn.localState.pendingOptions
        ).map(\.text)
        if audited != turn.localState.pendingOptions {
            failures.append("UnsafeCandidate")
        }
    }
    if turn.localState.pendingOptions.contains(where: ResultClarificationGoalStructure.containsExecutionTerm) {
        failures.append("EnteredActionLayer")
    }

    if let prior, !selectedLabel.isEmpty {
        let selectedIndex = labels.firstIndex(of: selectedLabel)
        let selectedText = selectedIndex.flatMap {
            $0 < prior.localState.pendingOptions.count ? prior.localState.pendingOptions[$0] : nil
        } ?? selectedLabel
        let explicitFallback = selectedLabel == "E"
            || turn.localState.inFallback
            || turn.resetOldPath
            || ResultClarificationFallback.isTrigger(selectedText)
            || ResultClarificationGlobalRules.isFallbackMenu(prior.localState.pendingOptions)
        let pathAdvanced = turn.localState.selectedPath.count > prior.localState.selectedPath.count
        if !pathAdvanced && !explicitFallback && !terminal {
            failures.append("StateDidNotAdvance")
        }
    }
    return Array(Set(failures)).sorted()
}

func scoreArchitecturePath(
    _ testCase: UnifiedCase,
    first: ResultClarificationFiveLayerOrchestrator.TurnOutcome,
    label: String
) -> PathResult {
    var traces = [architectureTrace(first, originalInput: testCase.input)]
    var failures = architectureFailures(first)
    var actual = first.reply

    if label != "STOP" {
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: label,
            initialWish: testCase.input,
            priorLocal: first.localState
        )
        traces.append(architectureTrace(second, originalInput: testCase.input))
        failures.append(contentsOf: architectureFailures(second, prior: first, selectedLabel: label))
        failures = Array(Set(failures)).sorted()
        actual = second.reply
    }

    return PathResult(
        caseId: testCase.id,
        input: testCase.input,
        userChoicePath: label,
        expectedNextStep: label == "STOP" ? "结果句立即收敛" : "沿 currentNode 继续或收敛",
        actualNextStep: actual.replacingOccurrences(of: "\n", with: " | "),
        score: failures.isEmpty ? 10 : max(0, 10 - failures.count),
        passed: failures.isEmpty,
        failureReason: failures.joined(separator: ", "),
        failureTypes: failures,
        suggestedFix: failures.isEmpty ? "" : "修复共享架构规则，不得添加案例ID特判",
        turnTraces: traces
    )
}

func suggestFix(failures: [String], testCase: UnifiedCase, label: String) -> String {
    if failures.contains("D") { return "补齐 nextStepMap / afterGoalSelected 对选项 \(label) 的路径继承" }
    if failures.contains("E") { return "增加半具体路由，禁止落入人生方向默认候选" }
    if failures.contains("F") { return "过滤 presetCandidates 中的执行级细节词" }
    if failures.contains("B") || failures.contains("C") { return "修正 goalType 识别或目标确认/方向分流模板" }
    if failures.contains("A") { return "扩展 semiSpecificCategoryPatterns 领域路由" }
    if failures.contains("I") { return "完善 clarify tree 收敛链，确保可进入 confirm" }
    return "检查 ClarifyTree 与 ResultClarificationRefinement 状态机"
}

@main
enum ResultClarification1000MultiPathRegression {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-1000-cases.json")
        let reportDir = root.appendingPathComponent("artifacts/result-clarification-1000-multipath-regression")
        let cases = try JSONDecoder().decode([UnifiedCase].self, from: Data(contentsOf: casesURL))
        try FileManager.default.createDirectory(at: reportDir, withIntermediateDirectories: true)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        var pathResults: [PathResult] = []
        for testCase in cases.sorted(by: { $0.id < $1.id }) {
            let first = runArchitectureFirstTurn(testCase)
            if first.canProceedToValidation {
                pathResults.append(scoreArchitecturePath(testCase, first: first, label: "STOP"))
                continue
            }
            let optionCount = min(first.localState.pendingOptions.count, 4)
            let paths = optionCount > 0 ? Array(labels.prefix(optionCount)) : ["NO_OPTION"]
            for label in paths {
                pathResults.append(scoreArchitecturePath(testCase, first: first, label: label))
            }
        }

        let passed = pathResults.filter(\.passed).count
        let total = pathResults.count
        let passRate = Double(passed) / Double(max(total, 1)) * 100
        let isPassed = passed == total

        let failureCounts = Dictionary(grouping: pathResults.filter { !$0.passed }.flatMap(\.failureTypes), by: { $0 })
            .mapValues(\.count)
        let mainFailureTypes = failureCounts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .map { "\($0.key):\($0.value)" }

        let topFailed = pathResults.filter { !$0.passed }
            .sorted { $0.score == $1.score ? $0.caseId < $1.caseId : $0.score < $1.score }
            .prefix(20)
            .map { $0 }

        let report = MultiPathReport(
            totalCases: 1000,
            totalPathsTested: total,
            passedPaths: passed,
            failedPaths: total - passed,
            passRate: String(format: "%.1f%%", passRate),
            isPassed: isPassed,
            mainFailureTypes: mainFailureTypes,
            topFailedPaths: Array(topFailed),
            fixedRules: [
                "结果句优先：不受最低轮次限制，立即收敛",
                "每轮选择后合成 currentNode 并重新诊断唯一最大缺口",
                "非终点只生成同域、非执行层的结果候选",
                "结果句或 partial_result 后禁止继续显示普通候选",
                "输出审查器独立拦截跳领域、执行层和终点后追问",
            ],
            nextAction: isPassed ? "1000案例全部满足V1架构不变量" : "仍有架构不变量失败，需修复共享规则后重测"
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(pathResults).write(to: reportDir.appendingPathComponent("latest-details.json"))
        try encoder.encode(report).write(to: reportDir.appendingPathComponent("latest-summary.json"))
        print(String(data: try encoder.encode(report), encoding: .utf8)!)

        for r in pathResults.filter({ !$0.passed }).prefix(25) {
            print("FAIL #\(r.caseId) path \(r.userChoicePath) [\(r.score)/10] \(r.input)")
            print("  \(r.failureReason)")
        }

        if !isPassed { exit(1) }
    }
}
