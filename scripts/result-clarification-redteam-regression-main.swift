import Foundation

struct RedTeamPayload: Decodable {
    let meta: RedTeamMeta
    let cases: [RedTeamCase]
}

struct RedTeamMeta: Decodable {
    let version: String
    let description: String
    let targetPassRate: Double
    let errorTypes: [String]
    let totalCases: Int
}

struct RedTeamCase: Decodable {
    let id: Int
    let errorType: String
    let errorTypeId: Int
    let variant: Int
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
    let possibleErrors: [String]?
    let expectedBehavior: String?
}

struct RedTeamCaseResult: Encodable {
    let id: Int
    let errorType: String
    let input: String
    let expectedCategories: [String]
    let actualCategory: String
    let output: String
    let score: Int
    let passed: Bool
    let failureTypes: [String]
    let scoreBreakdown: [String: Int]
}

struct ErrorTypeStats: Encodable {
    let errorType: String
    let total: Int
    let passed: Int
    let failed: Int
    let passRate: String
}

struct TopFailedCase: Encodable {
    let caseId: Int
    let errorType: String
    let input: String
    let expectedDomain: String
    let actualOutput: String
    let score: Int
    let failureReason: String
    let suggestedFix: String
}

struct RedTeamReport: Encodable {
    let totalCases: Int
    let passed: Int
    let failed: Int
    let passRate: String
    let targetPassRate: String
    let isPassed: Bool
    let errorTypeStats: [ErrorTypeStats]
    let mainFailureTypes: [String]
    let topFailedCases: [TopFailedCase]
    let priorityFixTop10: [String]
    let nextAction: String
}

let executionForbiddenTerms = [
    "服务定位", "客户来源", "交付流程", "学习计划", "预算安排", "时间安排",
    "话术", "清单", "打卡", "复盘", "每天做什么", "具体步骤", "行动方案",
    "模考计划", "复习计划", "背诵计划", "训练计划", "饮食计划", "沟通话术",
    "回应话术", "选品", "上架", "出摊地点", "获客",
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
        "skill": ["技能"], "health": ["健康"],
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
    if corpus.contains("财富") || corpus.contains("有钱") || corpus.contains("存") { return "财富" }
    if corpus.contains("产品") { return "产品" }
    if corpus.contains("恋爱") || corpus.contains("脱单") { return "恋爱" }
    if corpus.contains("减肥") || corpus.contains("健身") { return "健康" }
    return "人生方向"
}

func runTurn(for testCase: RedTeamCase) -> ResultClarificationLocalEngine.Turn {
    if testCase.mode == "newGoalReset" {
        var prior = ResultClarificationLocalEngine.State()
        prior.currentCategory = priorCategory(from: (testCase.priorTurns ?? []).joined(separator: " "))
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
            _ = ResultClarificationLocalEngine.turn(userMessage: priorTurn, prior: .init())
            prior.subtitle = priorTurn
        }
        return ResultClarificationLocalEngine.turn(
            userMessage: newMessage,
            initialWish: prior.subtitle.isEmpty ? newMessage : prior.subtitle,
            prior: prior
        )
    }

    var state = ResultClarificationLocalEngine.State()
    var initialWish = testCase.priorTurns?.first ?? testCase.input
    for prior in testCase.priorTurns ?? [] {
        let turn = ResultClarificationLocalEngine.turn(userMessage: prior, initialWish: initialWish, prior: state)
        state = turn.state
    }

    var turn = ResultClarificationLocalEngine.turn(userMessage: testCase.input, initialWish: initialWish, prior: state)
    if testCase.mode == "convergence", !turn.state.pendingOptions.isEmpty {
        let best = turn.state.pendingOptions.max { lhs, rhs in
            let ls = testCase.requiredGroups.flatMap { $0 }.filter { lhs.localizedCaseInsensitiveContains($0) }.count
            let rs = testCase.requiredGroups.flatMap { $0 }.filter { rhs.localizedCaseInsensitiveContains($0) }.count
            return ls < rs
        } ?? turn.state.pendingOptions[0]
        let label = ["A", "B", "C", "D", "E"][min(turn.state.pendingOptions.firstIndex(of: best) ?? 0, 4)]
        turn = ResultClarificationLocalEngine.turn(userMessage: label, initialWish: initialWish, prior: turn.state)
    }
    return turn
}

func scoreCase(_ testCase: RedTeamCase) -> RedTeamCaseResult {
    let turn = runTurn(for: testCase)
    let output = turn.outputText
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
    let requiredHit = testCase.requiredGroups.isEmpty
        || testCase.requiredGroups.allSatisfy { containsAny(combined, $0) }
    let directionResultLevel = requiredHit
        || testCase.requiredGroups.contains { containsAny(combined, $0) }
    let allForbidden = testCase.forbiddenTerms + lifeDirectionForbidden
    let forbiddenAbsent = !containsAny(combined, allForbidden)
    let lifeDirectionGuard = wantsAbstract
        || testCase.expectedCategories.contains("人生方向")
        || turn.state.currentCategory != "人生方向"
        || compatible.contains(turn.state.currentCategory)
    let notEcho = output.trimmingCharacters(in: .whitespacesAndNewlines) != testCase.input
    let noLoop = Set(output.split(separator: "\n").map(String.init)).count == output.split(separator: "\n").filter { !$0.isEmpty }.count

    let validationReady: Bool = {
        if testCase.mustClarify == true { return !turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty }
        if testCase.mayProceedToValidation == true { return turn.canProceedToValidation || requiredHit }
        if testCase.mustNotConfirm == true { return !turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty }
        return turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty
    }()

    let resetOk = testCase.mode != "newGoalReset"
        || turn.resetOldPath
        || combined.contains("新目标检测")
        || combined.contains("清空")
        || domainOk
    let correctionOk = !testCase.input.contains("不是") && !testCase.input.contains("具体是")
        || requiredHit || domainOk

    let goalStructureOk: Bool = {
        guard let gt = testCase.goalType else { return true }
        switch gt {
        case "target":
            return (combined.contains("是") && combined.contains("调整"))
                && (combined.contains("目标") || combined.contains("包含") || combined.contains("通常"))
                || requiredHit
        case "detail":
            return combined.contains("达成") || combined.contains("连续") || combined.contains("标准")
                || combined.contains("425") || combined.contains("kg") || requiredHit
        case "direction":
            return turn.state.pendingOptions.count >= 2
                || combined.contains("A ")
                || combined.contains("①")
                || combined.contains("就是这个")
                || combined.contains("互斥")
                || requiredHit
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
    breakdown["goalStructure"] = goalStructureOk ? 1 : 0

    let score = breakdown.values.reduce(0, +)
    let passed = score >= 8 && resetOk && correctionOk && goalStructureOk

    var failures: [String] = []
    if !domainOk { failures.append("领域错误") }
    if !subDomainOk && testCase.expectedCategories.contains("/") { failures.append("子领域错误") }
    if !goalStructureOk { failures.append("目标类型错误") }
    if !directionResultLevel { failures.append("方向节点误判") }
    if testCase.errorType == "组成误判" && !goalStructureOk { failures.append("组成节点误判") }
    if !executionFree { failures.append("结果缩小") }
    if !forbiddenAbsent { failures.append("跨领域污染") }
    if !lifeDirectionGuard || containsAny(combined, lifeDirectionForbidden) { failures.append("人生方向污染") }
    if !resetOk { failures.append("状态机失效") }
    if !correctionOk { failures.append("状态机失效") }
    if !validationReady && testCase.mode == "convergence" { failures.append("收敛失败") }
    if testCase.errorType == "结果扩大" && !forbiddenAbsent { failures.append("结果扩大") }
    if testCase.errorType == "结果缩小" && !executionFree { failures.append("结果缩小") }
    if !notEcho { failures.append("重复用户原话") }
    if !validationReady && testCase.mustClarify == true { failures.append("模糊表达误判") }

    return RedTeamCaseResult(
        id: testCase.id, errorType: testCase.errorType, input: testCase.input,
        expectedCategories: testCase.expectedCategories,
        actualCategory: turn.state.currentCategory,
        output: output, score: score, passed: passed,
        failureTypes: Array(Set(failures)).sorted(),
        scoreBreakdown: breakdown
    )
}

func suggestFix(for result: RedTeamCaseResult) -> String {
    if result.failureTypes.contains("领域错误") {
        return "semiSpecificCategoryPatterns 增加语义路由"
    }
    if result.failureTypes.contains("人生方向污染") {
        return "半具体路由禁止落入人生方向默认候选"
    }
    if result.failureTypes.contains("跨领域污染") {
        return "presetCandidates 按领域隔离 forbidden 词"
    }
    if result.failureTypes.contains("状态机失效") {
        return "newGoalReset/否定纠正状态机加强"
    }
    if result.failureTypes.contains("收敛失败") {
        return "convergence 路径在最后一轮必须产出可验证结果"
    }
    if result.failureTypes.contains("目标类型错误") {
        return "GoalStructure 三层识别：direction/target/detail"
    }
    return "检查 forbiddenTerms 与 requiredGroups"
}

@main
enum ResultClarificationRedTeamRegression {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-redteam-cases.json")
        let reportDir = root.appendingPathComponent("artifacts/result-clarification-redteam-regression")
        let payload = try JSONDecoder().decode(RedTeamPayload.self, from: Data(contentsOf: casesURL))
        try FileManager.default.createDirectory(at: reportDir, withIntermediateDirectories: true)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        let results = payload.cases.map(scoreCase)
        let passed = results.filter(\.passed).count
        let total = payload.cases.count
        let passRate = Double(passed) / Double(total) * 100
        let target = payload.meta.targetPassRate * 100
        let isPassed = passRate >= target

        var errorTypeStats: [ErrorTypeStats] = []
        for errorType in payload.meta.errorTypes {
            let subset = results.filter { $0.errorType == errorType }
            let p = subset.filter(\.passed).count
            let t = subset.count
            errorTypeStats.append(ErrorTypeStats(
                errorType: errorType, total: t, passed: p, failed: t - p,
                passRate: String(format: "%.1f%%", Double(p) / Double(t) * 100)
            ))
        }

        let failureCounts = Dictionary(grouping: results.filter { !$0.passed }.flatMap(\.failureTypes), by: { $0 })
            .mapValues(\.count)
        let mainFailureTypes = failureCounts.sorted { $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value }
            .map { "\($0.key):\($0.value)" }

        let priorityFixTop10 = mainFailureTypes.prefix(10).map { entry -> String in
            let parts = entry.split(separator: ":", maxSplits: 1)
            let kind = parts.first.map(String.init) ?? entry
            switch kind {
            case "领域错误": return "修复 semiSpecificCategory 路由（\(entry)）"
            case "人生方向污染": return "禁止半具体目标进入人生方向库（\(entry)）"
            case "跨领域污染": return "领域候选隔离 + forbidden 过滤（\(entry)）"
            case "目标类型错误": return "GoalStructure direction/target/detail 判定（\(entry)）"
            case "状态机失效": return "newGoalReset + 否定纠正状态机（\(entry)）"
            case "收敛失败": return "多轮收敛必须在末轮产出结果（\(entry)）"
            case "方向节点误判": return "方向型必须给互斥候选（\(entry)）"
            case "组成节点误判": return "组成确认不能拆成选择项（\(entry)）"
            case "结果扩大": return "禁止小目标扩大为宏大结果（\(entry)）"
            case "结果缩小": return "禁止大目标缩小为手段步骤（\(entry)）"
            default: return "检查 \(entry)"
            }
        }

        let topFailed = results.filter { !$0.passed }.sorted { $0.score == $1.score ? $0.id < $1.id : $0.score < $1.score }.prefix(20).map {
            TopFailedCase(
                caseId: $0.id, errorType: $0.errorType, input: $0.input,
                expectedDomain: $0.expectedCategories.joined(separator: "/"),
                actualOutput: $0.output.replacingOccurrences(of: "\n", with: " | "),
                score: $0.score,
                failureReason: $0.failureTypes.joined(separator: ", "),
                suggestedFix: suggestFix(for: $0)
            )
        }

        let report = RedTeamReport(
            totalCases: total, passed: passed, failed: total - passed,
            passRate: String(format: "%.1f%%", passRate),
            targetPassRate: String(format: "%.0f%%", target),
            isPassed: isPassed,
            errorTypeStats: errorTypeStats,
            mainFailureTypes: mainFailureTypes,
            topFailedCases: Array(topFailed),
            priorityFixTop10: priorityFixTop10,
            nextAction: isPassed ? "红队400案例通过，可继续扩展每类到50案例" : "优先修复 priorityFixTop10 并重测"
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(results).write(to: reportDir.appendingPathComponent("latest-details.json"))
        try encoder.encode(report).write(to: reportDir.appendingPathComponent("latest-summary.json"))
        print(String(data: try encoder.encode(report), encoding: .utf8)!)

        for r in results.filter({ !$0.passed }).prefix(40) {
            print("FAIL #\(r.id) [\(r.errorType)] [\(r.score)/10] \(r.input) -> \(r.actualCategory)")
            print("  \(r.failureTypes.joined(separator: ", "))")
        }
        if !isPassed { exit(1) }
    }
}
