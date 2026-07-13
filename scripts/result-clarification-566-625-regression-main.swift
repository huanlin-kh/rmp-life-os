import Foundation

struct AcceptanceCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let requiredGroups: [[String]]
    let forbiddenTerms: [String]
    let mustClarify: Bool?
    let mustNotConfirm: Bool?
    let mode: String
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
}

func containsAny(_ text: String, _ terms: [String]) -> Bool {
    terms.contains { text.localizedCaseInsensitiveContains($0) }
}

func expandedCategories(_ cats: [String]) -> [String] {
    var result = Set<String>()
    let aliasMap: [String: [String]] = [
        "创业": ["事业"],
        "旅行": ["内容创作", "学习"],
        "房产": ["财富"],
        "居住": ["家庭", "财富"],
        "独立生活": ["家庭", "健康", "情绪"],
        "子女教育": ["家庭", "学习"],
        "养老": ["财富", "健康", "家庭"],
        "时间自由": ["财富", "职业", "情绪"],
        "自由": ["财富", "人生方向", "情绪"],
        "影响力": ["内容创作", "事业", "学习"],
        "创造": ["内容创作", "技能"],
        "抽象表达": ["人生方向"],
        "生活方式": ["健康", "学习", "情绪"],
        "生活技能": ["技能"],
        "形象": ["健康", "技能"],
        "自律": ["健康", "学习", "情绪"],
        "兴趣": ["技能", "学习", "内容创作"],
        "写作": ["内容创作", "学习"],
        "性格": ["情绪", "社交"],
        "职场关系": ["职业", "社交"],
        "职场": ["职业"],
        "关系": ["家庭", "社交", "恋爱", "情绪"],
        "居住关系": ["家庭", "社交"],
        "时间管理": ["学习", "情绪"],
        "价值观": ["人生方向"],
        "执行": ["学习", "情绪"],
        "教育选择": ["学习", "考试", "职业"],
        "人生选择": ["人生方向", "考试", "职业"],
        "生活选择": ["家庭", "财富", "职业", "健康"],
        "职业探索": ["职业", "技能"],
        "兴趣探索": ["技能", "学习", "内容创作"],
        "决策": ["情绪", "学习"],
        "价值感": ["人生方向", "财富", "职业", "事业"],
        "教育": ["学习", "考试", "职业"],
        "婚姻": ["恋爱", "家庭"],
        "婚姻选择": ["恋爱", "家庭"],
        "关系选择": ["恋爱", "社交", "情绪"],
        "梦想": ["内容创作", "职业", "事业"],
        "创作": ["内容创作", "技能"],
        "个人成长": ["情绪", "健康", "学习"],
        "情绪管理": ["情绪"],
        "财富困境": ["财富"],
        "职业困境": ["职业"],
        "情感恢复": ["情绪", "恋爱"],
        "人生愿景": ["人生方向", "家庭", "健康", "财富", "事业"],
        "人生复盘": ["人生方向", "情绪"],
        "工作方式": ["职业", "技能"],
        "沟通": ["社交", "情绪"],
        "家庭关系": ["家庭", "恋爱"],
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

@main
enum ResultClarification566625Regression {
    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-60-cases-566-625.json")
        let reportDir = root.appendingPathComponent("artifacts/result-clarification-566-625-regression")
        let cases = try JSONDecoder().decode([AcceptanceCase].self, from: Data(contentsOf: casesURL))
        try FileManager.default.createDirectory(at: reportDir, withIntermediateDirectories: true)
        ResultClarificationCaseLibrary.configureDataDirectory(
            root.appendingPathComponent("mylifeos/mylifeos/Data")
        )

        var results: [CaseResult] = []
        for testCase in cases {
            let turn = ResultClarificationLocalEngine.turn(userMessage: testCase.input, prior: .init())
            let output = turn.outputText + "\n" + turn.state.judgmentBasis.joined(separator: "\n")
            let compatible = expandedCategories(testCase.expectedCategories)
            let wantsAbstract = testCase.expectedCategories.contains("抽象表达")
            let categoryMatch = compatible.contains(turn.state.currentCategory)
                || (wantsAbstract && turn.state.currentCategory == "人生方向")
            let forbiddenAbsent = !containsAny(output, testCase.forbiddenTerms)
            let lifeDirectionGuard = wantsAbstract
                || testCase.expectedCategories.contains("人生方向")
                || !output.contains("人生方向")
                || compatible.contains(turn.state.currentCategory)
            let allRequired = testCase.requiredGroups.allSatisfy { containsAny(output, $0) }
            let stronglyRelated = allRequired || testCase.requiredGroups.contains { containsAny(output, $0) }
            let moreSpecific = allRequired || turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty
            let notEchoOnly = turn.outputText.trimmingCharacters(in: .whitespacesAndNewlines) != testCase.input
            let lines = turn.outputText.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
            let noLoop = Set(lines).count == lines.count
            let clarifyOk = testCase.mustClarify != true || !turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty
            let notConfirmOk = testCase.mustNotConfirm != true || !turn.canProceedToValidation
            let validationReady = turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty

            let checks = [
                categoryMatch,
                categoryMatch,
                lifeDirectionGuard,
                forbiddenAbsent,
                stronglyRelated,
                moreSpecific,
                notEchoOnly,
                noLoop,
                validationReady && clarifyOk && notConfirmOk,
                forbiddenAbsent && allRequired,
            ]
            let score = checks.filter { $0 }.count
            var failures: [String] = []
            if !categoryMatch { failures.append("A领域识别错误") }
            if !forbiddenAbsent { failures.append("D跨领域推荐") }
            if !lifeDirectionGuard { failures.append("E人生方向污染") }
            if !allRequired { failures.append("C具体目标识别错误") }
            if !clarifyOk { failures.append("F未澄清就确认") }
            if !notConfirmOk { failures.append("F未澄清就确认") }
            if !stronglyRelated { failures.append("C具体目标识别错误") }

            results.append(.init(
                id: testCase.id,
                input: testCase.input,
                expectedCategories: testCase.expectedCategories,
                actualCategory: turn.state.currentCategory,
                output: turn.outputText,
                score: score,
                passed: score >= 8,
                failureTypes: Array(Set(failures)).sorted()
            ))
        }

        let passed = results.filter(\.passed).count
        let failureCounts = Dictionary(
            grouping: results.filter { !$0.passed }.flatMap(\.failureTypes),
            by: { $0 }
        ).mapValues(\.count)
        let mainFailureTypes = failureCounts.sorted {
            $0.value == $1.value ? $0.key < $1.key : $0.value > $1.value
        }.map { "\($0.key):\($0.value)" }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(results).write(to: reportDir.appendingPathComponent("latest-details.json"))

        let summary: [String: Any] = [
            "totalCases": results.count,
            "passed": passed,
            "failed": results.count - passed,
            "passRate": String(format: "%.1f%%", Double(passed) / Double(results.count) * 100),
            "mainFailureTypes": mainFailureTypes,
            "remainingFailedCases": results.filter { !$0.passed }.map(\.id),
            "finalPrompt": ResultClarificationClassifier.rolePrompt,
        ]
        let summaryData = try JSONSerialization.data(withJSONObject: summary, options: [.prettyPrinted, .sortedKeys])
        try summaryData.write(to: reportDir.appendingPathComponent("latest-summary.json"))
        print(String(data: summaryData, encoding: .utf8)!)

        for r in results.filter({ !$0.passed }) {
            print("FAIL #\(r.id) [\(r.score)/10] \(r.input) -> cat=\(r.actualCategory)")
            print("  output: \(r.output.replacingOccurrences(of: "\n", with: " | "))")
            print("  reasons: \(r.failureTypes.joined(separator: ", "))")
        }

        if Double(passed) / Double(results.count) < 0.9 {
            exit(1)
        }
    }
}
