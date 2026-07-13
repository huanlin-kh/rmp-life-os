import Foundation

struct AcceptanceCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let requiredGroups: [[String]]
    let forbiddenTerms: [String]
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

@main
enum ResultClarification101160Regression {
    static func priorState(for testCase: AcceptanceCase) -> ResultClarificationLocalEngine.State {
        switch testCase.id {
        case 151:
            return ResultClarificationLocalEngine.turn(userMessage: "我要考研", prior: .init()).state
        case 152:
            return ResultClarificationLocalEngine.turn(userMessage: "我要存10万", prior: .init()).state
        case 153:
            return ResultClarificationLocalEngine.turn(userMessage: "我要100个付费用户", prior: .init()).state
        case 154:
            return ResultClarificationLocalEngine.turn(userMessage: "我要脱单", prior: .init()).state
        case 155:
            return ResultClarificationLocalEngine.turn(userMessage: "我要考公", prior: .init()).state
        case 156, 157, 158, 159, 160:
            return ResultClarificationLocalEngine.turn(userMessage: "我想有钱", prior: .init()).state
        default:
            return .init()
        }
    }

    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-60-cases-group6-8.json")
        let reportDir = root.appendingPathComponent("artifacts/result-clarification-101-160-regression")
        let cases = try JSONDecoder().decode([AcceptanceCase].self, from: Data(contentsOf: casesURL))
        try FileManager.default.createDirectory(at: reportDir, withIntermediateDirectories: true)
        ResultClarificationCaseLibrary.configureDataDirectory(
            root.appendingPathComponent("mylifeos/mylifeos/Data")
        )

        var results: [CaseResult] = []
        for testCase in cases {
            let prior = priorState(for: testCase)
            let turn = ResultClarificationLocalEngine.turn(userMessage: testCase.input, prior: prior)
            let output = turn.outputText + "\n" + turn.state.judgmentBasis.joined(separator: "\n")
            let categoryMatch = testCase.expectedCategories.contains(turn.state.currentCategory)
            let forbiddenAbsent = !containsAny(output, testCase.forbiddenTerms)
            let lifeDirectionGuard = testCase.expectedCategories.contains("抽象表达")
                || testCase.expectedCategories.contains("人生方向")
                || !output.contains("人生方向")
            let allRequired = testCase.requiredGroups.allSatisfy { containsAny(output, $0) }
            let stronglyRelated = allRequired || testCase.requiredGroups.contains { containsAny(output, $0) }
            let moreSpecific = allRequired || turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty
            let notEchoOnly = turn.outputText.trimmingCharacters(in: .whitespacesAndNewlines) != testCase.input
            let lines = turn.outputText.split(separator: "\n").map(String.init).filter { !$0.isEmpty }
            let noLoop = Set(lines).count == lines.count
            let validationReady = turn.canProceedToValidation || !turn.state.pendingOptions.isEmpty
            let resetCorrect = testCase.mode != "newGoalReset" || turn.resetOldPath

            let checks = [
                categoryMatch,
                categoryMatch,
                lifeDirectionGuard,
                forbiddenAbsent,
                stronglyRelated,
                moreSpecific,
                notEchoOnly,
                noLoop,
                validationReady && resetCorrect,
                forbiddenAbsent && allRequired,
            ]
            let score = checks.filter { $0 }.count
            var failures: [String] = []
            if !categoryMatch { failures.append("A领域识别错误") }
            if !forbiddenAbsent { failures.append("D跨领域推荐") }
            if !lifeDirectionGuard { failures.append("E人生方向污染") }
            if !allRequired { failures.append("C具体目标识别错误") }
            if !noLoop { failures.append("G循环分类") }
            if !resetCorrect { failures.append("H目标切换失败") }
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
            "fixedRules": [
                "具体目标库 > 半具体目标库 > 抽象表达库",
                "边界词（上岸/拿证/进面/过线）必须先消歧义",
                "新目标检测立即清空旧路径",
                "「不是X是Y」「具体是Y」后半句优先",
            ],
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
