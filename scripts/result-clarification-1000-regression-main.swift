import Foundation

struct UnifiedCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let requiredTerms: [String]?
    let requiredGroups: [[String]]
    let forbiddenTerms: [String]
    let mode: String
    let priorTurns: [String]?
    let mustClarify: Bool?
    let mustNotConfirm: Bool?
    let mayProceedToValidation: Bool?
    let goalType: String?
}

struct CaseResult: Encodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let actualCategory: String
    let output: String
    let score: Int
    let passed: Bool
    let failureTypes: [String]
    let scoreBreakdown: [String: Int]
    let outputReviewPassed: Bool
    let outputReviewFailures: [String]
}

struct OrchestratedTurn {
    let reply: String
    let state: ResultClarificationLocalEngine.State
    let canProceedToValidation: Bool
    let resetOldPath: Bool
    let outputReviewPassed: Bool
    let outputReviewFailures: [String]
}

struct TopFailedCase: Encodable {
    let caseId: Int
    let input: String
    let expectedDomain: String
    let actualOutput: String
    let score: Int
    let failureReason: String
    let suggestedFix: String
}

struct TestReport: Encodable {
    let totalCases: Int
    let passed: Int
    let failed: Int
    let passRate: String
    let isPassed: Bool
    let mainFailureTypes: [String]
    let topFailedCases: [TopFailedCase]
    let fixedRules: [String]
    let nextAction: String
    let missingCaseIds: [Int]
}

let executionForbiddenTerms = [
    "服务定位", "客户来源", "交付流程", "学习计划", "预算安排", "时间安排",
    "话术", "清单", "打卡", "复盘", "每天做什么", "具体步骤", "行动方案",
    "模考计划", "复习计划", "背诵计划", "训练计划", "饮食计划", "沟通话术",
    "回应话术", "选品", "上架", "出摊地点", "获客",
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

func extractQuotedMessage(_ input: String) -> String? {
    for open in ["\"", "\u{201C}", "「"] {
        for close in ["\"", "\u{201D}", "」"] {
            if let start = input.range(of: open),
               let end = input.range(of: close, range: start.upperBound..<input.endIndex) {
                return String(input[start.upperBound..<end.lowerBound])
            }
        }
    }
    return nil
}

func priorCategory(from input: String) -> String {
    let corpus = input.lowercased()
    if corpus.contains("考研") { return "考试" }
    if corpus.contains("考公") || corpus.contains("考试") { return "考试" }
    if corpus.contains("财富") || corpus.contains("有钱") { return "财富" }
    if corpus.contains("产品") { return "产品" }
    if corpus.contains("恋爱") { return "恋爱" }
    return "人生方向"
}

func runTurn(for testCase: UnifiedCase) -> OrchestratedTurn {
    if testCase.mode == "newGoalReset" {
        var prior = ResultClarificationLocalEngine.State()
        prior.currentCategory = priorCategory(from: testCase.input)
        prior.currentStage = "navigation"
        prior.pendingOptions = ["旧路径选项A", "旧路径选项B", "旧路径选项C", "旧路径选项D"]
        prior.selectedPath = [prior.currentCategory]
        prior.refinementStep = "test:prior"
        prior.currentNode = "\(prior.currentCategory)总类"

        let newMessage: String
        if let quoted = extractQuotedMessage(testCase.input) {
            newMessage = quoted
        } else if testCase.input.contains("然后突然说") {
            newMessage = testCase.input.components(separatedBy: "然后突然说").last?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? testCase.input
        } else {
            newMessage = testCase.input
        }

        if let priorTurn = testCase.priorTurns?.first, !priorTurn.isEmpty {
            _ = ResultClarificationFiveLayerOrchestrator.turn(userMessage: priorTurn, priorLocal: .init())
            prior.subtitle = priorTurn
        }
        let outcome = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: newMessage,
            initialWish: prior.subtitle.isEmpty ? newMessage : prior.subtitle,
            priorLocal: prior
        )
        return mapOrchestratedTurn(outcome)
    }

    var state = ResultClarificationLocalEngine.State()
    var initialWish = testCase.input
    for prior in testCase.priorTurns ?? [] {
        let outcome = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: prior,
            initialWish: initialWish,
            priorLocal: state
        )
        state = outcome.localState
        if prior == testCase.priorTurns?.first { initialWish = prior }
    }
    var outcome = ResultClarificationFiveLayerOrchestrator.turn(
        userMessage: testCase.input,
        initialWish: initialWish,
        priorLocal: state
    )
    let usesOriginalRequiredTerms = !(testCase.requiredTerms ?? []).isEmpty
    if testCase.mode == "convergence",
       !(usesOriginalRequiredTerms && testCase.mustClarify == true),
       !outcome.localState.pendingOptions.isEmpty {
        let best = outcome.localState.pendingOptions.max { lhs, rhs in
            let ls = testCase.requiredGroups.flatMap { $0 }.filter { lhs.localizedCaseInsensitiveContains($0) }.count
            let rs = testCase.requiredGroups.flatMap { $0 }.filter { rhs.localizedCaseInsensitiveContains($0) }.count
            return ls < rs
        } ?? outcome.localState.pendingOptions[0]
        let label = ["A", "B", "C", "D", "E"][min(outcome.localState.pendingOptions.firstIndex(of: best) ?? 0, 4)]
        outcome = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: label,
            initialWish: initialWish,
            priorLocal: outcome.localState
        )
    }
    return mapOrchestratedTurn(outcome)
}

func mapOrchestratedTurn(_ outcome: ResultClarificationFiveLayerOrchestrator.TurnOutcome) -> OrchestratedTurn {
    OrchestratedTurn(
        reply: outcome.reply,
        state: outcome.localState,
        canProceedToValidation: outcome.canProceedToValidation,
        resetOldPath: outcome.resetOldPath,
        outputReviewPassed: outcome.trace.outputReviewPassed,
        outputReviewFailures: outcome.trace.outputReviewFailures
    )
}

func scoreCase(_ testCase: UnifiedCase) -> CaseResult {
    let turn = runTurn(for: testCase)

    let output = turn.reply
    let combined = [
        output, turn.state.currentCategory, turn.state.draftGoal, turn.state.title,
        turn.state.pendingOptions.joined(separator: " "),
        turn.state.judgmentBasis.joined(separator: " "),
    ].joined(separator: "\n")

    let compatible = expandedCategories(testCase.expectedCategories)
    let wantsAbstract = testCase.expectedCategories.contains("抽象表达")
    let domainOk = compatible.contains(turn.state.currentCategory)
        || (wantsAbstract && turn.state.currentCategory == "人生方向")
    let subDomainOk = testCase.expectedCategories.contains("/")
        ? testCase.expectedCategories.contains { cat in
            cat.split(separator: "/").dropFirst().contains { sub in
                combined.localizedCaseInsensitiveContains(String(sub))
            }
        } || domainOk
        : domainOk

    let optionsText = turn.state.pendingOptions.joined(separator: " ")
    let executionFree = !containsAny(optionsText.isEmpty ? output : optionsText, executionForbiddenTerms)
    let requiredTerms = (testCase.requiredTerms ?? [])
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
    let requiredHit = requiredTerms.isEmpty
        ? testCase.requiredGroups.allSatisfy { containsAny(combined, $0) }
        : containsAny(combined, requiredTerms)
    let directionResultLevel = requiredHit
        || testCase.requiredGroups.contains { containsAny(combined, $0) }
    let forbiddenAbsent = !containsAny(combined, testCase.forbiddenTerms)
    let lifeDirectionGuard = wantsAbstract
        || testCase.expectedCategories.contains("人生方向")
        || turn.state.currentCategory != "人生方向"
        || compatible.contains(turn.state.currentCategory)
    let notEcho = output.trimmingCharacters(in: .whitespacesAndNewlines) != testCase.input
    let noLoop = Set(output.split(separator: "\n").map(String.init)).count == output.split(separator: "\n").filter { !$0.isEmpty }.count

    let validationReady: Bool = {
        if testCase.mustClarify == true { return !turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty }
        if testCase.mayProceedToValidation == true { return turn.canProceedToValidation || requiredHit }
        return turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty
    }()

    let convergerNode = {
        let node = turn.state.currentNode.trimmingCharacters(in: .whitespacesAndNewlines)
        if !node.isEmpty { return node }
        return turn.state.draftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
    }()
    let convergence = ResultClarificationConvergence.evaluateConvergence(
        currentNode: convergerNode.isEmpty ? testCase.input : convergerNode,
        roundCount: turn.state.roundCount
    )
    let convergerOk: Bool = {
        if !requiredTerms.isEmpty && requiredHit && validationReady { return true }
        if testCase.mayProceedToValidation == true && requiredHit && turn.canProceedToValidation { return true }
        if turn.canProceedToValidation {
            return convergence.status == .converged || convergence.status == .partialResult
        }
        if testCase.mustNotConfirm == true {
            return convergence.status == .continue
        }
        if testCase.mustClarify == true {
            return convergence.status == .continue || !turn.state.pendingOptions.isEmpty
        }
        return true
    }()

    let resetOk = testCase.mode != "newGoalReset"
        || turn.resetOldPath
        || combined.contains("新目标检测")
        || combined.contains("清空")
    let correctionOk = !testCase.input.contains("不是") || !testCase.input.contains("具体是")
        || requiredHit || domainOk

    let goalStructureOk: Bool = {
        if !requiredTerms.isEmpty && requiredHit {
            if testCase.mustClarify == true { return !turn.state.pendingOptions.isEmpty || !turn.canProceedToValidation }
            return validationReady
        }
        if testCase.mayProceedToValidation == true && requiredHit && validationReady { return true }
        guard let gt = testCase.goalType else { return true }
        let structureText = output + turn.state.draftGoal + turn.state.currentNode + turn.state.pendingOptions.joined()
        switch gt {
        case "direction_branch":
            let polluted = structureText.contains("通常包含") || structureText.contains("是，这就是我的目标")
            return !polluted && (turn.state.pendingOptions.count >= 2 || combined.contains("更接近") || combined.contains("A "))
        case "component_node":
            return requiredHit && !turn.canProceedToValidation
                && (turn.state.pendingOptions.count >= 2 || structureText.contains("具体") || structureText.contains("确认"))
        case "target":
            return requiredHit && validationReady
        case "detail":
            return requiredHit && validationReady
        case "direction":
            return turn.state.pendingOptions.count >= 2
                || structureText.contains("A ")
                || structureText.contains("①")
                || structureText.contains("就是这个")
                || structureText.contains("互斥")
        default:
            return true
        }
    }()

    var breakdown: [String: Int] = [:]
    breakdown["domain"] = domainOk ? 2 : 0
    breakdown["subDomain"] = subDomainOk ? 1 : 0
    breakdown["directionResultLevel"] = directionResultLevel ? 2 : 0
    breakdown["noExecutionDetail"] = executionFree ? 2 : 0
    breakdown["noCrossDomain"] = forbiddenAbsent && lifeDirectionGuard ? 1 : 0
    breakdown["noForbidden"] = forbiddenAbsent ? 1 : 0
    breakdown["validationReady"] = validationReady && notEcho && noLoop ? 1 : 0
    breakdown["convergerGate"] = convergerOk ? 1 : 0
    breakdown["goalStructure"] = goalStructureOk ? 1 : 0
    breakdown["outputReview"] = turn.outputReviewPassed ? 1 : 0

    let score = min(10, breakdown.values.reduce(0, +))
    let passed = score >= 10 && resetOk && correctionOk && turn.outputReviewPassed

    var failures: [String] = []
    if !domainOk { failures.append("A领域识别错误") }
    if !subDomainOk && testCase.expectedCategories.contains("/") { failures.append("B子领域识别错误") }
    if !directionResultLevel { failures.append("C具体目标未命中") }
    if !executionFree { failures.append("D输出了执行级细节") }
    if !forbiddenAbsent { failures.append("E跨领域推荐") }
    if !lifeDirectionGuard { failures.append("F人生方向污染") }
    if !notEcho { failures.append("G重复用户原话") }
    if !resetOk { failures.append("H状态机未清空") }
    if !correctionOk { failures.append("I不是X是Y未处理") }
    if !validationReady { failures.append("J候选项不能进入验证目标") }
    if !convergerOk { failures.append("L收敛器标准未达标") }
    if !goalStructureOk { failures.append("K目标结构模式错误") }
    if !turn.outputReviewPassed { failures.append("M输出审查未通过") }

    return CaseResult(
        id: testCase.id, input: testCase.input,
        expectedCategories: testCase.expectedCategories,
        actualCategory: turn.state.currentCategory,
        output: output, score: score, passed: passed,
        failureTypes: Array(Set(failures)).sorted(),
        scoreBreakdown: breakdown,
        outputReviewPassed: turn.outputReviewPassed,
        outputReviewFailures: turn.outputReviewFailures
    )
}

func suggestFix(for result: CaseResult) -> String {
    if result.failureTypes.contains("A领域识别错误") {
        return "在 semiSpecificCategoryPatterns 与 matchSemiSpecificCategory 增加语义路由"
    }
    if result.failureTypes.contains("D输出了执行级细节") {
        return "将 presetCandidates 改写为方向级/结果级，加入 executionForbiddenTerms 过滤"
    }
    if result.failureTypes.contains("F人生方向污染") {
        return "增加半具体路由，避免落入人生方向默认候选"
    }
    if result.failureTypes.contains("C具体目标未命中") {
        return "补充 presetCandidates 领域预设"
    }
    if result.failureTypes.contains("L收敛器标准未达标") {
        return "检查 GoalClarificationStopGate / evaluateConvergence 与引擎 canProceed 是否一致"
    }
    if result.failureTypes.contains("M输出审查未通过") {
        return "检查 OutputReviewEngine 与 FiveLayerOrchestrator 拦截/重生成逻辑"
    }
    return "检查 forbiddenTerms 与 requiredGroups 是否匹配当前引擎输出"
}

@main
enum ResultClarification1000Regression {
    static func main() throws {
        let arguments = Array(CommandLine.arguments.dropFirst())
        let root = URL(fileURLWithPath: arguments.first ?? FileManager.default.currentDirectoryPath)
        let casePathArgument = arguments.dropFirst().first ?? "scripts/result-clarification-1000-cases.json"
        let reportPathArgument = arguments.dropFirst(2).first ?? "artifacts/result-clarification-1000-regression"
        let casesURL = root.appendingPathComponent(casePathArgument)
        let reportDir = root.appendingPathComponent(reportPathArgument)
        let cases = try JSONDecoder().decode([UnifiedCase].self, from: Data(contentsOf: casesURL))
        try FileManager.default.createDirectory(at: reportDir, withIntermediateDirectories: true)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        let results = cases.map(scoreCase)
        let expectedCaseCount = casePathArgument.contains("300-cases") ? 300 : 1000
        let missingIds = (1...expectedCaseCount).filter { id in !cases.contains(where: { $0.id == id }) }
        let passed = results.filter(\.passed).count
        let failureCounts = Dictionary(grouping: results.filter { !$0.passed }.flatMap(\.failureTypes), by: { $0 }).mapValues(\.count)
        let mainFailureTypes = failureCounts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }.map { "\($0.key):\($0.value)" }

        let topFailed = results.filter { !$0.passed }.sorted { $0.score == $1.score ? $0.id < $1.id : $0.score < $1.score }.prefix(20).map {
            TopFailedCase(
                caseId: $0.id, input: $0.input,
                expectedDomain: $0.expectedCategories.joined(separator: "/"),
                actualOutput: $0.output.replacingOccurrences(of: "\n", with: " | "),
                score: $0.score,
                failureReason: $0.failureTypes.joined(separator: ", "),
                suggestedFix: suggestFix(for: $0)
            )
        }

        let totalCases = cases.count
        let passRate = Double(passed) / Double(max(totalCases, 1)) * 100
        let isPassed = passRate >= 90.0 && missingIds.isEmpty

        let report = TestReport(
            totalCases: totalCases,
            passed: passed,
            failed: totalCases - passed,
            passRate: String(format: "%.1f%%", passRate),
            isPassed: isPassed,
            mainFailureTypes: mainFailureTypes,
            topFailedCases: Array(topFailed),
            fixedRules: [
                "统一1000案例语料 merge + 10分制回归脚本",
                "补齐 Case301-340（否定纠正/方向级/结果级）",
                "newGoalReset 多轮状态模拟 + 清空检测",
                "扩展 expandedCategories 别名（关系/自由/性格/时间管理）",
                "路由修复：不上班/副业收入/具体是X 优先解析",
                "方向型/目标型/细节型三层结构识别 + 1000案例 goalType 批量重构",
                "presetCandidates 方向级改写：自由职业/创业/提高英语/不上班",
            ],
            nextAction: isPassed ? "测试通过，可进入案例库方向级/结果级审计收尾" : "继续修复 mainFailureTypes 前列问题并重测",
            missingCaseIds: missingIds
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(results).write(to: reportDir.appendingPathComponent("latest-details.json"))
        try encoder.encode(report).write(to: reportDir.appendingPathComponent("latest-summary.json"))
        print(String(data: try encoder.encode(report), encoding: .utf8)!)

        for r in results.filter({ !$0.passed }).prefix(30) {
            print("FAIL #\(r.id) [\(r.score)/10] \(r.input) -> \(r.actualCategory)")
            print("  \(r.failureTypes.joined(separator: ", "))")
        }
        if !isPassed { exit(1) }
    }
}
