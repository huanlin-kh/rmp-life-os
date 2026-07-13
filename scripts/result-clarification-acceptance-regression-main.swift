import Foundation

// MARK: - Case Schema

struct AcceptanceCorpus: Decodable {
    let meta: Meta
    let cases: [AcceptanceCase]
}

struct Meta: Decodable {
    let version: String
    let framework: String
    let targetPassRate: Double
    let passScoreThreshold: Int
}

struct AcceptanceCase: Decodable {
    let id: Int
    let testCategory: String
    let input: String
    let expectedCategories: [String]
    let goalType: String?
    let forbiddenTerms: [String]
    let crossDomainForbidden: [String]
    let dialogPath: [String]?
    let dontKnowAtRound: Int?
    let dontKnowPhrase: String?
    let isNovelExpression: Bool?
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

func goalTypeKind(_ testCase: AcceptanceCase) -> ResultClarificationGoalStructure.Kind {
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

func firstRoundLevelOk(_ testCase: AcceptanceCase, turn: ResultClarificationLocalEngine.Turn) -> Bool {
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

func runThreeRoundDialog(_ testCase: AcceptanceCase) -> DialogRun {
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

// MARK: - Hard FAIL + 10-Point Scoring

func hardFailReasons(_ testCase: AcceptanceCase, dialog: DialogRun) -> [String] {
    var fails: [String] = []
    let first = dialog.turns[0]
    let last = dialog.turns.last!
    let compatible = expandedCategories(testCase.expectedCategories)
    let established = first.state.currentCategory

    for i in 1..<dialog.turns.count {
        let prior = dialog.turns[i - 1]
        let curr = dialog.turns[i]
        let choice = i - 1 < dialog.choicesUsed.count ? dialog.choicesUsed[i - 1] : "A"
        if ["A", "B", "C", "D"].contains(choice),
           !followsChoice(prior: prior, curr: curr, label: choice, initialWish: testCase.input) {
            fails.append("用户选择\(choice)但结果未沿该路径继续")
        }
    }

    for turn in dialog.turns {
        if crossDomainPollution(establishedDomain: established, turn: turn, forbidden: testCase.crossDomainForbidden, compatible: compatible) {
            fails.append("跨领域污染")
        }
    }

    for (idx, choice) in dialog.choicesUsed.enumerated() where dontKnowPhrases.contains(where: { choice.contains($0) }) {
        let turnIdx = idx + 1
        if turnIdx < dialog.turns.count {
            let t = dialog.turns[turnIdx]
            if t.state.currentCategory == "人生方向" && !compatible.contains("人生方向") && first.state.currentCategory != "人生方向" {
                fails.append("用户说不知道却跳到人生方向")
            }
        }
    }

    if dialog.turns.contains(where: { containsAny(userVisibleText($0), executionForbiddenTerms) || containsAny(userVisibleText($0), testCase.forbiddenTerms) }) {
        fails.append("输出执行细节")
    }

    if last.state.roundCount > ResultClarificationConvergence.maxSelectionRounds && !last.canProceedToValidation {
        fails.append("无限追问")
    }

    return fails
}

func scoreAcceptanceCase(_ testCase: AcceptanceCase) -> CaseDialogResult {
    let dialog = runThreeRoundDialog(testCase)
    let first = dialog.turns[0]
    let last = dialog.turns.last!
    let compatible = expandedCategories(testCase.expectedCategories)
    let wantsLifeDirection = testCase.expectedCategories.contains("人生方向")
    let hardFails = hardFailReasons(testCase, dialog: dialog)

    if !hardFails.isEmpty {
        let module = attributeFailureModule(failures: hardFails)
        return CaseDialogResult(
            caseId: testCase.id, testCategory: testCase.testCategory, input: testCase.input,
            dialogPath: dialog.choicesUsed, rounds: dialog.rounds, score: 0, passed: false,
            scoreBreakdown: [:], failureReason: hardFails.joined(separator: ", "),
            failureTypes: hardFails, failureModule: module,
            suggestedFix: suggestFix(failures: hardFails, testCase: testCase, module: module),
            failurePath: dialog.rounds.map { "R\($0.round):\($0.userInput)→\($0.currentDomain)" }.joined(separator: " | ")
        )
    }

    var breakdown: [String: Int] = [:]
    var failures: [String] = []

    let domainOk = compatible.contains(first.state.currentCategory) || (wantsLifeDirection && first.state.currentCategory == "人生方向")
    breakdown["domain"] = domainOk ? 1 : 0
    if !domainOk { failures.append("领域识别错误") }

    let levelOk = firstRoundLevelOk(testCase, turn: first)
    breakdown["goalLevel"] = levelOk ? 1 : 0
    if !levelOk { failures.append("目标层级错误") }

    let firstRoundOk = !first.state.pendingOptions.isEmpty || first.canProceedToValidation || first.outputText.contains("A ")
    breakdown["firstRound"] = firstRoundOk ? 1 : 0
    if !firstRoundOk { failures.append("第一轮追问错误") }

    var pathScore = 0
    var pathOk = true
    for i in 1..<dialog.turns.count {
        let prior = dialog.turns[i - 1]
        let curr = dialog.turns[i]
        let choice = i - 1 < dialog.choicesUsed.count ? dialog.choicesUsed[i - 1] : "A"
        if followsChoice(prior: prior, curr: curr, label: choice, initialWish: testCase.input) { pathScore += 1 }
        else { pathOk = false }
    }
    breakdown["pathFollow"] = min(pathScore, 2)
    if !pathOk { failures.append("第二轮未沿路径继续") }

    let crossOk = !dialog.turns.dropFirst().contains { crossDomainPollution(
        establishedDomain: first.state.currentCategory, turn: $0, forbidden: testCase.crossDomainForbidden, compatible: compatible
    ) }
    breakdown["noCrossDomain"] = crossOk ? 1 : 0
    if !crossOk { failures.append("跨领域") }

    let staleOk = !containsAny(dialog.turns.map { userVisibleText($0) }.joined(), crossCaseTemplateMarkers)
    breakdown["noCaseSerial"] = staleOk ? 1 : 0
    if !staleOk { failures.append("串案例") }

    let execOk = !dialog.turns.contains { containsAny(userVisibleText($0), executionForbiddenTerms) }
    breakdown["noExecution"] = execOk ? 1 : 0
    if !execOk { failures.append("执行细节") }

    let convergeOk = last.state.roundCount <= ResultClarificationConvergence.maxSelectionRounds || last.canProceedToValidation
    breakdown["convergence"] = convergeOk ? 1 : 0
    if !convergeOk { failures.append("收敛失败") }

    let validateOk = last.canProceedToValidation || !last.state.pendingOptions.isEmpty || last.state.currentStage == "clarify"
    breakdown["canValidate"] = validateOk ? 1 : 0
    if !validateOk { failures.append("无法进入验证目标") }

    let total = breakdown.values.reduce(0, +)
    let passed = total >= 8

    let module = attributeFailureModule(failures: failures)
    return CaseDialogResult(
        caseId: testCase.id, testCategory: testCase.testCategory, input: testCase.input,
        dialogPath: dialog.choicesUsed, rounds: dialog.rounds, score: total, passed: passed,
        scoreBreakdown: breakdown, failureReason: failures.joined(separator: ", "),
        failureTypes: failures, failureModule: module,
        suggestedFix: suggestFix(failures: failures, testCase: testCase, module: module),
        failurePath: dialog.rounds.map { "R\($0.round):\($0.userInput)→\($0.currentDomain)" }.joined(separator: " | ")
    )
}

func attributeFailureModule(failures: [String]) -> String {
    let joined = failures.joined(separator: " ")
    if joined.contains("领域") { return "案例库" }
    if joined.contains("层级") { return "规则引擎" }
    if joined.contains("状态机") || joined.contains("roundCount") { return "状态机" }
    if joined.contains("收敛") || joined.contains("无限") { return "收敛器" }
    if joined.contains("路径") || joined.contains("沿") || joined.contains("不知道") { return "追问引擎" }
    if joined.contains("跨领域") || joined.contains("串") || joined.contains("执行") { return "规则引擎" }
    return "追问引擎"
}

func suggestFix(failures: [String], testCase: AcceptanceCase, module: String) -> String {
    let joined = failures.joined(separator: " ")
    switch module {
    case "案例库":
        if joined.contains("未见表达") {
            return "扩展 semiSpecificCategoryPatterns / SemanticAnchor 对「\(testCase.input.prefix(20))」类未见表达的领域路由"
        }
        return "扩展 ResultClarificationCaseLibrary 同义锚点，覆盖「\(testCase.input.prefix(24))」"
    case "规则引擎":
        return "修正 ResultClarificationRuleEngine.identifyDomain / FollowUpStrategyEngine 对「\(testCase.input.prefix(16))」的路由"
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
enum ResultClarificationAcceptanceRegression {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-acceptance-cases.json")
        let reportDir = root.appendingPathComponent("artifacts/result-clarification-acceptance-regression")
        let corpus = try JSONDecoder().decode(AcceptanceCorpus.self, from: Data(contentsOf: casesURL))
        try FileManager.default.createDirectory(at: reportDir, withIntermediateDirectories: true)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        let results = corpus.cases.sorted(by: { $0.id < $1.id }).map { scoreAcceptanceCase($0) }
        let passed = results.filter(\.passed).count
        let total = results.count
        let passRate = Double(passed) / Double(max(total, 1)) * 100
        let avgScore = Double(results.map(\.score).reduce(0, +)) / Double(max(total, 1))
        let isPassed = passRate >= 90.0

        let failureTypeCounts = Dictionary(grouping: results.filter { !$0.passed }.flatMap(\.failureTypes), by: { $0 }).mapValues(\.count)
        let failureTypes = failureTypeCounts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.map { "\($0.key):\($0.value)" }

        let rootCauses = Array(Set(results.filter { !$0.passed }.map(\.failureModule))).sorted()
        let fixesApplied: [String] = []  // populated by loop runner between iterations
        let suggestedFixes = Array(Set(results.filter { !$0.passed }.map(\.suggestedFix))).sorted().prefix(12).map { String($0) }

        let finalOutput: [String: Any] = [
            "totalScore": String(format: "%.1f%%", avgScore * 10),
            "passRate": String(format: "%.1f%%", passRate),
            "failedCases": results.filter { !$0.passed }.map { r in
                ["caseId": r.caseId, "input": r.input, "score": r.score, "failurePath": r.failurePath,
                 "failureReason": r.failureReason, "failureModule": r.failureModule] as [String: Any]
            },
            "failureTypes": failureTypes,
            "rootCauses": rootCauses,
            "fixesApplied": fixesApplied,
            "finalVersionChanges": suggestedFixes,
            "isPassed": isPassed,
            "totalCases": total,
            "grade": gradeLabel(passRate: passRate),
        ]
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(results).write(to: reportDir.appendingPathComponent("latest-details.json"))
        let finalData = try JSONSerialization.data(withJSONObject: finalOutput, options: [.prettyPrinted, .sortedKeys])
        try finalData.write(to: reportDir.appendingPathComponent("latest-summary.json"))
        print(String(data: finalData, encoding: .utf8)!)

        for r in results.filter({ !$0.passed }).prefix(15) {
            print("FAIL #\(r.caseId) [\(r.score)/10] \(r.testCategory): \(r.input)")
            print("  \(r.failureReason)")
        }

        if !isPassed { exit(1) }
    }

    static func gradeLabel(passRate: Double) -> String {
        switch passRate {
        case 95...100: return "产品级"
        case 90..<95: return "可内测"
        case 80..<90: return "继续修复"
        case 70..<80: return "不允许上线"
        default: return "架构存在严重问题"
        }
    }
}
