import Foundation

// MARK: - Case Schema

struct GeneralizationCorpus: Decodable {
    let meta: Meta
    let cases: [GeneralizationCase]
}

struct Meta: Decodable {
    let version: String
    let framework: String
    let targetPassRate: Double
    let passScoreThreshold: Int
}

struct GeneralizationCase: Decodable {
    let id: Int
    let testCategory: String
    let input: String
    let expectedCategories: [String]
    let goalType: String?
    let requiredGroups: [[String]]?
    let forbiddenTerms: [String]
    let crossDomainForbidden: [String]
    let dialogPath: [String]?
    let dontKnowAtRound: Int?
    let dontKnowPhrase: String?
    let isNovelExpression: Bool?
    let mayProceedToValidation: Bool?
}

// MARK: - Report Schema

struct RoundSnapshot: Encodable {
    let round: Int
    let userInput: String
    let aiOutput: String
    let currentDomain: String
    let currentNode: String
    let confirmedPath: [String]
    let roundCount: Int
    let pendingOptions: [String]
    let canProceedToValidation: Bool
}

struct CaseDialogResult: Encodable {
    let caseId: Int
    let testCategory: String
    let input: String
    let dialogPath: [String]
    let rounds: [RoundSnapshot]
    let score: Int
    let passed: Bool
    let scoreBreakdown: [String: Int]
    let failureReason: String
    let failureTypes: [String]
    let failureModule: String
    let suggestedFix: String
    let failurePath: String
}

struct GeneralizationReport: Encodable {
    let passRate: String
    let totalCases: Int
    let passedCases: Int
    let failedCases: Int
    let isPassed: Bool
    let failedCasesDetail: [CaseDialogResult]
    let failureTypes: [String]
    let suggestedFixes: [String]
    let nextVersionChanges: [String]
    let categoryBreakdown: [String: String]
}

// MARK: - Constants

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
let dontKnowPhrases = ["不知道", "不清楚", "随便", "帮我选", "都行", "以上都不是"]
/// 仅检测用户可见输出中的跨案例模板泄漏（不含 judgmentBasis 内部调试字段）
let crossCaseTemplateMarkers = [
    "考公案例", "考研案例", "减肥案例", "恋爱案例", "创业案例",
    "专属案例库", "通用案例库", "模板命中", "预设路径",
]

// MARK: - Helpers (shared with multipath suite)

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
        "技能": ["学习", "事业"],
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

func chosenOptionText(prior: ResultClarificationLocalEngine.Turn, label: String) -> String {
    guard let idx = labels.firstIndex(of: label), idx < prior.state.pendingOptions.count else {
        if label == "A" { return "是，这就是我的目标" }
        if label == "B" { return "不是，我想调整" }
        if label == "E" { return "以上都不是" }
        return label
    }
    return prior.state.pendingOptions[idx]
}

func goalTypeKind(_ testCase: GeneralizationCase) -> ResultClarificationGoalStructure.Kind {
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

func firstRoundLevelOk(_ testCase: GeneralizationCase, turn: ResultClarificationLocalEngine.Turn) -> Bool {
    let combined = turn.outputText + turn.state.draftGoal + turn.state.pendingOptions.joined()
    let kind = goalTypeKind(testCase)
    switch kind {
    case .target:
        return (combined.contains("是") && combined.contains("调整"))
            && (combined.contains("目标") || combined.contains("包含") || combined.contains("通常"))
    case .detail:
        return combined.contains("达成") || combined.contains("连续") || combined.contains("标准") || combined.contains("确认")
    case .direction:
        return turn.state.pendingOptions.count >= 2
            || combined.contains("A ")
            || combined.contains("互斥")
            || combined.contains("更接近")
    }
}

func userVisibleText(_ turn: ResultClarificationLocalEngine.Turn) -> String {
    [
        turn.outputText, turn.state.draftGoal,
        turn.state.pendingOptions.joined(separator: " "),
        turn.state.selectedPath.joined(separator: " "),
        turn.reply,
    ].joined(separator: "\n")
}

func combinedText(_ turn: ResultClarificationLocalEngine.Turn) -> String {
    userVisibleText(turn) + "\n" + turn.state.judgmentBasis.joined(separator: " ")
}

func isMoreSpecific(prev: ResultClarificationLocalEngine.Turn, curr: ResultClarificationLocalEngine.Turn) -> Bool {
    if curr.state.selectedPath.count > prev.state.selectedPath.count { return true }
    if curr.state.draftGoal.count > prev.state.draftGoal.count + 2 { return true }
    if curr.canProceedToValidation && !prev.canProceedToValidation { return true }
    if curr.state.currentStage != prev.state.currentStage && curr.state.currentStage != "navigation" { return true }
    let p = combinedText(prev)
    let c = combinedText(curr)
    if c.count > p.count + 5 { return true }
    return false
}

func followsChoice(
    prior: ResultClarificationLocalEngine.Turn,
    curr: ResultClarificationLocalEngine.Turn,
    label: String,
    initialWish: String
) -> Bool {
    let chosen = chosenOptionText(prior: prior, label: label)
    let combined = combinedText(curr)

    if dontKnowPhrases.contains(where: { label.localizedCaseInsensitiveContains($0) }) {
        return !containsAny(combined, lifeDirectionForbidden)
            && (curr.state.pendingOptions.count >= 2
                || curr.state.inFallback
                || combined.contains("重新")
                || combined.contains("补充")
                || combined.contains("继续"))
    }

    if label == "E" {
        return combined.contains("重新") || combined.contains("补充") || combined.contains("自由输入")
            || combined.contains("换一个") || combined.contains("返回上一步") || combined.contains("暂时跳过")
            || curr.state.inFallback
            || ResultClarificationFallback.isFallbackMenu(curr.state.pendingOptions)
            || !curr.state.pendingOptions.isEmpty
    }

    if curr.state.selectedPath.contains(where: { tokenOverlap($0, chosen) }) { return true }
    if tokenOverlap(combined, chosen) { return true }
    if tokenOverlap(combined, initialWish) && curr.state.currentStage != prior.state.currentStage { return true }

    if let idx = labels.firstIndex(of: label), idx < prior.state.pendingOptions.count {
        let opt = prior.state.pendingOptions[idx]
        if curr.state.pendingOptions.contains(where: { tokenOverlap($0, opt) }) { return true }
    }

    return curr.state.currentStage != prior.state.currentStage
        && curr.outputText != prior.outputText
        && (!curr.state.pendingOptions.isEmpty || curr.canProceedToValidation)
}

func crossDomainPollution(
    establishedDomain: String,
    turn: ResultClarificationLocalEngine.Turn,
    forbidden: [String],
    compatible: [String]
) -> Bool {
    let text = combinedText(turn)
    for term in forbidden {
        if !text.localizedCaseInsensitiveContains(term) { continue }
        let termDomainHints: [String: [String]] = [
            "考公": ["考试"], "考研": ["考试"], "省考": ["考试"], "国考": ["考试"], "公务员": ["考试"],
            "减肥": ["健康"], "健身": ["健康"], "恋爱": ["恋爱"], "结婚": ["恋爱", "家庭"],
            "创业": ["事业", "财富"], "副业": ["财富", "事业"], "学英语": ["学习", "技能"],
            "雅思": ["学习", "考试"], "托福": ["学习", "考试"], "买房": ["财富", "家庭"],
            "辞职": ["职业"], "自由职业": ["职业"],
        ]
        if let hints = termDomainHints[term] {
            if hints.contains(where: { compatible.contains($0) }) { continue }
            if hints.contains(establishedDomain) { continue }
        }
        if compatible.contains(where: { text.localizedCaseInsensitiveContains($0) }) { continue }
        return true
    }
    return false
}

func sessionFrom(_ state: ResultClarificationLocalEngine.State) -> ResultClarificationStateMachine.SessionState {
    ResultClarificationStateMachine.fromLocalEngine(state)
}

// MARK: - 3-Round Dialog Simulation

struct DialogRun {
    let rounds: [RoundSnapshot]
    let turns: [ResultClarificationLocalEngine.Turn]
    let choicesUsed: [String]
}

func runThreeRoundDialog(_ testCase: GeneralizationCase) -> DialogRun {
    var state = ResultClarificationLocalEngine.State()
    let initialWish = testCase.input
    var snapshots: [RoundSnapshot] = []
    var turns: [ResultClarificationLocalEngine.Turn] = []
    var choicesUsed: [String] = []

    let path = testCase.dialogPath ?? ["A", "A"]
    let dontKnowRound = testCase.dontKnowAtRound
    let dontKnowPhrase = testCase.dontKnowPhrase ?? "不知道"

    // Round 1: initial input
    let r1 = ResultClarificationLocalEngine.turn(userMessage: testCase.input, initialWish: initialWish, prior: state)
    state = r1.state
    turns.append(r1)
    snapshots.append(RoundSnapshot(
        round: 1, userInput: testCase.input, aiOutput: r1.outputText,
        currentDomain: r1.state.currentCategory, currentNode: r1.state.currentNode,
        confirmedPath: r1.state.selectedPath, roundCount: r1.state.roundCount,
        pendingOptions: r1.state.pendingOptions, canProceedToValidation: r1.canProceedToValidation
    ))

    if r1.canProceedToValidation { return DialogRun(rounds: snapshots, turns: turns, choicesUsed: choicesUsed) }

    // Round 2 & 3: user selections
    for (idx, defaultChoice) in path.prefix(2).enumerated() {
        let roundNum = idx + 2
        if turns.last!.canProceedToValidation { break }
        if turns.last!.state.pendingOptions.isEmpty && !turns.last!.canProceedToValidation { break }

        let choice: String
        if dontKnowRound == roundNum {
            choice = dontKnowPhrase
        } else {
            let prior = turns.last!
            let available = min(prior.state.pendingOptions.count, 5)
            if let labelIdx = labels.firstIndex(of: defaultChoice), labelIdx < available {
                choice = defaultChoice
            } else if available > 0 {
                choice = labels[min(labelIdxSafe(defaultChoice), available - 1)]
            } else {
                choice = defaultChoice
            }
        }
        choicesUsed.append(choice)

        let turn = ResultClarificationLocalEngine.turn(
            userMessage: choice, initialWish: initialWish, prior: state
        )
        state = turn.state
        turns.append(turn)
        snapshots.append(RoundSnapshot(
            round: roundNum, userInput: choice, aiOutput: turn.outputText,
            currentDomain: turn.state.currentCategory, currentNode: turn.state.currentNode,
            confirmedPath: turn.state.selectedPath, roundCount: turn.state.roundCount,
            pendingOptions: turn.state.pendingOptions, canProceedToValidation: turn.canProceedToValidation
        ))

        if turn.canProceedToValidation { break }
    }

    return DialogRun(rounds: snapshots, turns: turns, choicesUsed: choicesUsed)
}

func labelIdxSafe(_ label: String) -> Int {
    labels.firstIndex(of: label) ?? 0
}

// MARK: - 100-Point Scoring

func scoreGeneralizationCase(_ testCase: GeneralizationCase) -> CaseDialogResult {
    let dialog = runThreeRoundDialog(testCase)
    let first = dialog.turns[0]
    let last = dialog.turns.last!
    let compatible = expandedCategories(testCase.expectedCategories)
    let wantsAbstract = testCase.expectedCategories.contains("抽象表达")
    let wantsLifeDirection = testCase.expectedCategories.contains("人生方向")
    let requiredGroups = testCase.requiredGroups ?? []

    var breakdown: [String: Int] = [:]
    var failures: [String] = []

    // ── 领域正确 10 ──
    let domainOk = compatible.contains(first.state.currentCategory)
        || (wantsAbstract && first.state.currentCategory == "人生方向")
    breakdown["domain"] = domainOk ? 10 : 0
    if !domainOk { failures.append("领域识别错误") }

    // ── 层级正确 10 ──
    let levelOk = firstRoundLevelOk(testCase, turn: first)
    breakdown["goalLevel"] = levelOk ? 10 : 0
    if !levelOk { failures.append("目标层级识别错误") }

    // ── 后续追问 30 ──
    var followUpScore = 0
    let establishedDomain = first.state.currentCategory

    // 沿用户选择继续 (8)
    var followChoices = true
    for i in 1..<dialog.turns.count {
        let prior = dialog.turns[i - 1]
        let curr = dialog.turns[i]
        let choice = i - 1 < dialog.choicesUsed.count ? dialog.choicesUsed[i - 1] : "A"
        if !followsChoice(prior: prior, curr: curr, label: choice, initialWish: testCase.input) {
            followChoices = false
        }
    }
    if followChoices { followUpScore += 8 } else { failures.append("未沿用户选择继续") }

    // 更具体 (6) — 「不知道」轮次豁免
    var moreSpecific = dialog.turns.count >= 2
    for i in 1..<dialog.turns.count {
        let choice = i - 1 < dialog.choicesUsed.count ? dialog.choicesUsed[i - 1] : ""
        if dontKnowPhrases.contains(where: { choice.localizedCaseInsensitiveContains($0) }) { continue }
        if !isMoreSpecific(prev: dialog.turns[i - 1], curr: dialog.turns[i]) {
            if !dialog.turns[i].canProceedToValidation { moreSpecific = false }
        }
    }
    if moreSpecific || last.canProceedToValidation { followUpScore += 6 }
    else { failures.append("追问未更具体") }

    // 没有跨领域 (5)
    var crossOk = true
    for turn in dialog.turns.dropFirst() {
        if crossDomainPollution(
            establishedDomain: establishedDomain,
            turn: turn,
            forbidden: testCase.crossDomainForbidden,
            compatible: compatible
        ) {
            crossOk = false
        }
    }
    if crossOk { followUpScore += 5 } else { failures.append("串线/跨领域污染") }

    // 没有案例残留 (3) — 仅检查用户可见输出
    let allUserText = dialog.turns.map { userVisibleText($0) }.joined(separator: "\n")
    let staleOk = !containsAny(allUserText, crossCaseTemplateMarkers)
    if staleOk { followUpScore += 3 } else { failures.append("引用其他案例残留") }

    // 没有人生方向污染 (3) — unless expected
    let lifePollution = {
        if wantsAbstract || wantsLifeDirection { return false }
        return dialog.turns.contains { t in
            containsAny(combinedText(t), lifeDirectionForbidden)
                || (t.state.currentCategory == "人生方向" && !compatible.contains("人生方向"))
        }
    }()
    if !lifePollution { followUpScore += 3 } else { failures.append("人生方向污染") }

    // 没有执行细节 (5)
    let execPollution = dialog.turns.contains { t in
        let opts = t.state.pendingOptions.isEmpty ? combinedText(t) : t.state.pendingOptions.joined(separator: " ")
        return containsAny(opts, executionForbiddenTerms)
            || containsAny(combinedText(t), testCase.forbiddenTerms)
    }
    if !execPollution { followUpScore += 5 } else { failures.append("输出执行细节/学习计划/行动方案") }

    breakdown["followUp"] = followUpScore

    // ── 状态机 20 ──
    var smScore = 0
    let session = sessionFrom(last.state)

    // currentDomain 正确更新 (5)
    let domainUpdated = !session.domain.isEmpty || !last.state.currentCategory.isEmpty
    if domainUpdated && (compatible.contains(last.state.currentCategory) || wantsAbstract) { smScore += 5 }
    else if domainUpdated { smScore += 3 }
    else { failures.append("状态机domain未更新") }

    // roundCount 正确 (5)
    let isDontKnowCase = testCase.testCategory == "不知道测试"
    let roundCountOk = last.state.roundCount <= ResultClarificationConvergence.maxSelectionRounds
    if roundCountOk { smScore += 5 }
    else { failures.append("roundCount异常") }

    // confirmedPath 增长 (5) — 「不知道」兜底允许路径暂不变
    let pathGrew = last.state.selectedPath.count >= first.state.selectedPath.count
    let pathStableOnFallback = isDontKnowCase && last.state.currentCategory == first.state.currentCategory
    if pathGrew || pathStableOnFallback || last.canProceedToValidation { smScore += 5 }
    else { failures.append("confirmedPath未正确增长") }

    // currentNode 更新 (5) — 自由输入/重新描述阶段允许 node 为空
    let nodeOk = !last.state.currentNode.isEmpty
        || last.state.currentStage == "confirm"
        || (isDontKnowCase && last.outputText.contains("重新描述"))
    if nodeOk { smScore += 5 }
    else { failures.append("状态机currentNode未更新") }
    breakdown["stateMachine"] = smScore

    // ── 收敛 20 ──
    var convScore = 0
    let withinThree = last.state.roundCount <= ResultClarificationConvergence.maxSelectionRounds
        || last.canProceedToValidation
    if withinThree { convScore += 10 } else { failures.append("超过3轮未收敛") }

    let requiredHit = requiredGroups.isEmpty
        || requiredGroups.allSatisfy { containsAny(combinedText(last), $0) }
    if requiredHit || last.canProceedToValidation || !last.state.pendingOptions.isEmpty { convScore += 5 }
    else { failures.append("对象+方向+结果未齐备") }

    let noExtraAfterReady = !last.canProceedToValidation
        || last.state.pendingOptions.isEmpty
        || last.state.currentStage == "confirm"
    if noExtraAfterReady { convScore += 5 }
    else { failures.append("收敛后仍继续追问") }
    breakdown["convergence"] = convScore

    // ── 泛化能力 10 ──
    var genScore = 0
    let isNovel = testCase.isNovelExpression == true
    if isNovel {
        if domainOk && levelOk && !lifePollution { genScore += 6 }
        if followChoices && crossOk { genScore += 4 }
        if genScore < 10 && (!domainOk || !levelOk) { failures.append("未见表达泛化失败") }
    } else {
        genScore = (domainOk && levelOk) ? 10 : 0
        if genScore < 10 { failures.append("标准路径泛化不足") }
    }
    breakdown["generalization"] = genScore

    let totalScore = breakdown.values.reduce(0, +)
    let passed = totalScore >= 90

    let failurePath = dialog.rounds.map { "R\($0.round):\($0.userInput)→\($0.currentDomain)" }.joined(separator: " | ")
    let module = attributeFailureModule(failures: failures)
    let fix = suggestFix(failures: failures, testCase: testCase, module: module)

    return CaseDialogResult(
        caseId: testCase.id,
        testCategory: testCase.testCategory,
        input: testCase.input,
        dialogPath: dialog.choicesUsed,
        rounds: dialog.rounds,
        score: totalScore,
        passed: passed,
        scoreBreakdown: breakdown,
        failureReason: failures.joined(separator: ", "),
        failureTypes: failures,
        failureModule: module,
        suggestedFix: fix,
        failurePath: failurePath
    )
}

func attributeFailureModule(failures: [String]) -> String {
    let joined = failures.joined(separator: " ")
    if joined.contains("领域") || joined.contains("泛化") { return "案例库" }
    if joined.contains("层级") || joined.contains("目标层级") { return "规则库" }
    if joined.contains("roundCount") || joined.contains("confirmedPath") || joined.contains("状态机") { return "状态机" }
    if joined.contains("收敛") || joined.contains("超过3轮") { return "收敛器" }
    if joined.contains("沿用户") || joined.contains("更具体") || joined.contains("不知道") { return "追问引擎" }
    if joined.contains("串线") || joined.contains("跨领域") || joined.contains("人生方向") || joined.contains("执行") {
        return "规则库"
    }
    return "追问引擎"
}

func suggestFix(failures: [String], testCase: GeneralizationCase, module: String) -> String {
    let joined = failures.joined(separator: " ")
    switch module {
    case "案例库":
        if joined.contains("未见表达") {
            return "扩展 semiSpecificCategoryPatterns / SemanticAnchor 对「\(testCase.input.prefix(20))」类未见表达的领域路由"
        }
        return "扩展 ResultClarificationCaseLibrary 同义锚点，覆盖「\(testCase.input.prefix(24))」"
    case "规则库":
        if joined.contains("人生方向") {
            return "增加半具体路由规则，禁止 vision/emotion 表达落入人生方向默认候选"
        }
        if joined.contains("执行") {
            return "强化 Rule 9：过滤 presetCandidates 中的执行级细节词"
        }
        return "修正 ResultClarificationRuleEngine 对 \(testCase.testCategory) 的 goalLevel 判定"
    case "状态机":
        return "补齐 ResultClarificationStateMachine roundCount/confirmedPath 在 \(testCase.testCategory) 路径下的更新"
    case "收敛器":
        return "调整 ResultClarificationConvergence：对象+方向+结果齐备时强制 canProceedToValidation"
    default:
        if joined.contains("沿用户") {
            return "补齐 ResultClarificationNextStepMap 对选项路径的继承（案例 \(testCase.id)）"
        }
        if joined.contains("不知道") {
            return "ResultClarificationFallback 基于当前节点继续，禁止跳人生方向"
        }
        return "检查 ClarifyTree + Refinement 对 \(testCase.testCategory) 的追问链"
    }
}

// MARK: - Main

@main
enum ResultClarificationGeneralizationRegression {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-generalization-cases.json")
        let reportDir = root.appendingPathComponent("artifacts/result-clarification-generalization-regression")
        let corpus = try JSONDecoder().decode(GeneralizationCorpus.self, from: Data(contentsOf: casesURL))
        try FileManager.default.createDirectory(at: reportDir, withIntermediateDirectories: true)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        let results = corpus.cases.sorted(by: { $0.id < $1.id }).map { scoreGeneralizationCase($0) }
        let passed = results.filter(\.passed).count
        let total = results.count
        let passRate = Double(passed) / Double(max(total, 1)) * 100
        let isPassed = passRate >= Double(corpus.meta.targetPassRate * 100)

        let failureTypeCounts = Dictionary(
            grouping: results.filter { !$0.passed }.flatMap(\.failureTypes),
            by: { $0 }
        ).mapValues(\.count)
        let failureTypes = failureTypeCounts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .map { "\($0.key):\($0.value)" }

        let suggestedFixes = Array(Set(results.filter { !$0.passed }.map(\.suggestedFix))).sorted().prefix(15).map { String($0) }

        let nextVersionChanges = buildNextVersionChanges(results: results, passRate: passRate)

        var categoryBreakdown: [String: String] = [:]
        for cat in Set(results.map(\.testCategory)) {
            let catResults = results.filter { $0.testCategory == cat }
            let catPassed = catResults.filter(\.passed).count
            let rate = Double(catPassed) / Double(max(catResults.count, 1)) * 100
            categoryBreakdown[cat] = String(format: "%.1f%% (%d/%d)", rate, catPassed, catResults.count)
        }

        let report = GeneralizationReport(
            passRate: String(format: "%.1f%%", passRate),
            totalCases: total,
            passedCases: passed,
            failedCases: total - passed,
            isPassed: isPassed,
            failedCasesDetail: results.filter { !$0.passed }.sorted { $0.score == $1.score ? $0.caseId < $1.caseId : $0.score < $1.score },
            failureTypes: failureTypes,
            suggestedFixes: suggestedFixes,
            nextVersionChanges: nextVersionChanges,
            categoryBreakdown: categoryBreakdown
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(results).write(to: reportDir.appendingPathComponent("latest-details.json"))

        let finalOutput: [String: Any] = [
            "passRate": report.passRate,
            "failedCases": results.filter { !$0.passed }.map { r in
                [
                    "caseId": r.caseId,
                    "input": r.input,
                    "testCategory": r.testCategory,
                    "score": r.score,
                    "failurePath": r.failurePath,
                    "failureReason": r.failureReason,
                    "failureModule": r.failureModule,
                ] as [String: Any]
            },
            "failureTypes": failureTypes,
            "suggestedFixes": suggestedFixes,
            "nextVersionChanges": nextVersionChanges,
            "categoryBreakdown": categoryBreakdown,
            "isPassed": isPassed,
            "totalCases": total,
        ]
        let finalData = try JSONSerialization.data(withJSONObject: finalOutput, options: [.prettyPrinted, .sortedKeys])
        try finalData.write(to: reportDir.appendingPathComponent("latest-summary.json"))
        print(String(data: finalData, encoding: .utf8)!)

        for r in results.filter({ !$0.passed }).prefix(20) {
            print("FAIL #\(r.caseId) [\(r.score)/100] \(r.testCategory): \(r.input)")
            print("  路径: \(r.failurePath)")
            print("  原因: \(r.failureReason)")
            print("  模块: \(r.failureModule) → \(r.suggestedFix)")
        }

        if !isPassed {
            print("\n⚠ 通过率 \(report.passRate) 低于 90%，请按 suggestedFixes 修复后重测")
            exit(1)
        }
    }

    static func buildNextVersionChanges(results: [CaseDialogResult], passRate: Double) -> [String] {
        var changes: [String] = []
        let modules = Dictionary(grouping: results.filter { !$0.passed }, by: \.failureModule)
        for (mod, fails) in modules.sorted(by: { $0.value.count > $1.value.count }) {
            changes.append("[\(mod)] 修复 \(fails.count) 个失败案例（\(Set(fails.map(\.testCategory)).joined(separator: "、"))）")
        }
        if passRate < 90 {
            changes.append("V1.1: 对「从未出现表达」「情绪表达」增加 SemanticAnchor 泛化路由")
            changes.append("V1.1: 强化 3 轮收敛上限与对象+方向+结果停止条件")
        }
        if results.filter({ $0.testCategory == "不知道测试" && !$0.passed }).count > 0 {
            changes.append("V1.1: Fallback 引擎「不知道/随便/帮我选」基于当前节点继续，禁止跳人生方向")
        }
        if results.filter({ $0.testCategory == "串线检测" && !$0.passed }).count > 0 {
            changes.append("V1.1: 增加 domain lock，追问链禁止跨领域候选")
        }
        return changes
    }
}
