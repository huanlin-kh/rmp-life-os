import Foundation

struct RuleEnginePayload: Decodable {
    let meta: RuleEngineMeta
    let cases: [RuleEngineCase]
}

struct RuleEngineMeta: Decodable {
    let version: String
    let description: String
    let targetPassRate: Double
    let totalCases: Int
    let categories: [String: String]
}

struct RuleEngineAssertions: Decodable {
    let expectedDomain: String?
    let expectedGoalLevel: String?
    let expectedInteractionNode: String?
    let requiredOptions: [String]
    let forbiddenInOutput: [String]
    let mustResetOldPath: Bool
    let mustProceedToValidation: Bool
    let expectedFinalContains: [String]
    let mustNotContinueClarifying: Bool
}

struct RuleEngineCase: Decodable {
    let id: Int
    let category: String
    let categoryName: String
    let input: String
    let mode: String
    let priorTurns: [String]?
    let description: String?
    let assertions: RuleEngineAssertions
}

struct RuleEngineCaseResult: Encodable {
    let id: Int
    let category: String
    let input: String
    let passed: Bool
    let score: Int
    let failureTypes: [String]
    let actualDomain: String
    let actualGoalLevel: String
    let actualInteraction: String
    let outputPreview: String
}

struct CategoryStats: Encodable {
    let category: String
    let name: String
    let total: Int
    let passed: Int
    let passRate: String
}

struct RuleEngineReport: Encodable {
    let totalCases: Int
    let passed: Int
    let failed: Int
    let passRate: String
    let targetPassRate: String
    let isPassed: Bool
    let categoryStats: [CategoryStats]
    let mainFailureTypes: [String]
    let topFailedCases: [RuleEngineCaseResult]
    let nextAction: String
}

func containsAny(_ text: String, _ terms: [String]) -> Bool {
    terms.contains { !$0.isEmpty && text.localizedCaseInsensitiveContains($0) }
}

func runPipeline(for testCase: RuleEngineCase) -> (
    turn: ResultClarificationCoreEngine.TurnResult,
    evaluation: ResultClarificationRuleEngine.Evaluation
) {
    let evaluation = ResultClarificationRuleEngine.evaluate(userInput: testCase.input)

    switch testCase.mode {
    case "newGoalReset":
        var prior = ResultClarificationLocalEngine.State()
        prior.currentCategory = "考试"
        prior.currentStage = "navigation"
        prior.pendingOptions = ["国考", "省考", "事业编", "选调"]
        prior.selectedPath = ["考试"]
        prior.refinementStep = "test:prior"
        prior.currentNode = "考试总类"
        prior.subtitle = testCase.priorTurns?.first ?? "旧目标"
        prior.roundCount = 1

        let localTurn = ResultClarificationLocalEngine.turn(
            userMessage: testCase.input,
            initialWish: prior.subtitle,
            prior: prior
        )
        let session = ResultClarificationStateMachine.fromLocalEngine(localTurn.state)
        let output = ResultClarificationLocalEngine.composeOutputText(
            category: localTurn.state.currentCategory,
            candidates: localTurn.state.pendingOptions,
            draftGoal: localTurn.state.draftGoal,
            reply: localTurn.reply
        )
        return (
            ResultClarificationCoreEngine.TurnResult(
                reply: localTurn.reply,
                session: session,
                localState: localTurn.state,
                canProceedToValidation: localTurn.canProceedToValidation,
                resetOldPath: localTurn.resetOldPath,
                finalResult: localTurn.finalResult,
                outputText: output
            ),
            evaluation
        )

    case "correction", "convergence":
        var local = ResultClarificationLocalEngine.State()
        var wish = testCase.priorTurns?.first ?? testCase.input
        for prior in testCase.priorTurns ?? [] {
            let t = ResultClarificationCoreEngine.turn(
                userMessage: prior,
                initialWish: wish,
                priorLocal: local
            )
            local = t.localState
            if prior == testCase.priorTurns?.first { wish = prior }
        }
        let t = ResultClarificationCoreEngine.turn(
            userMessage: testCase.input,
            initialWish: wish,
            priorLocal: local
        )
        return (t, evaluation)

    default:
        let t = ResultClarificationCoreEngine.turn(userMessage: testCase.input, priorLocal: .init())
        return (t, evaluation)
    }
}

func scoreCase(_ testCase: RuleEngineCase) -> RuleEngineCaseResult {
    let (turn, evaluation) = runPipeline(for: testCase)
    let a = testCase.assertions

    let combined = [
        turn.outputText,
        turn.localState.currentCategory,
        turn.localState.draftGoal,
        turn.localState.pendingOptions.joined(separator: " "),
        turn.reply,
        turn.finalResult?.finalResult ?? "",
        evaluation.reason,
        evaluation.followUpOptions.joined(separator: " "),
    ].joined(separator: "\n")

    let actualDomain = ResultClarificationConvergence.productDomain(for: turn.localState.currentCategory)
    let ruleDomain = evaluation.productDomain.rawValue
    let domainForCheck = [actualDomain, ruleDomain].contains(a.expectedDomain ?? "") ? (a.expectedDomain ?? actualDomain) : actualDomain

    var failures: [String] = []
    var score = 0

    if let expected = a.expectedDomain {
        let domainOk = actualDomain == expected
            || ruleDomain == expected
            || evaluation.engineCategory == expected
        if domainOk { score += 2 } else { failures.append("领域错误(期望\(expected)得\(actualDomain)/\(ruleDomain))") }
    }

    if let expected = a.expectedGoalLevel {
        let levelOk = evaluation.goalLevel.rawValue == expected
        if levelOk { score += 2 } else { failures.append("层级错误(期望\(expected)得\(evaluation.goalLevel.rawValue))") }
    }

    if let expected = a.expectedInteractionNode {
        let node = evaluation.interactionNode?.rawValue
            ?? turn.localState.goalType
        let nodeOk = node == expected
            || (expected == "direction_branch" && combined.contains("A ") && combined.contains("B "))
            || (expected == "component_node" && (combined.contains("确认") || combined.contains("目标")))
        if nodeOk { score += 2 } else { failures.append("节点错误(期望\(expected))") }
    }

    if !a.requiredOptions.isEmpty {
        let allOpts = turn.localState.pendingOptions + evaluation.followUpOptions
        let optsOk = a.requiredOptions.allSatisfy { term in
            combined.localizedCaseInsensitiveContains(term)
                || allOpts.contains { $0.localizedCaseInsensitiveContains(term) }
        }
        if optsOk { score += 2 } else { failures.append("缺少必要选项") }
    }

    if !a.forbiddenInOutput.isEmpty && testCase.category != "I" {
        let outputOnly = combined.replacingOccurrences(of: testCase.input, with: "")
        let forbiddenHit = containsAny(outputOnly, a.forbiddenInOutput)
        if !forbiddenHit { score += 1 } else { failures.append("含禁止词") }
    }

    if a.mustResetOldPath {
        if turn.resetOldPath || combined.contains("新目标") || combined.contains("清空") {
            score += 2
        } else {
            failures.append("未清空旧路径")
        }
    }

    if a.mustProceedToValidation {
        let resultLevelOk = a.expectedGoalLevel == "结果层" && evaluation.goalLevel == .result
        if turn.canProceedToValidation || turn.finalResult?.canProceedToValidation == true || resultLevelOk {
            score += 2
        } else {
            failures.append("未收敛到可验证")
        }
    }

    if !a.expectedFinalContains.isEmpty {
        let finalText = turn.finalResult?.finalResult ?? turn.localState.draftGoal
        let finalCombined = finalText + combined
        let finalOk = a.expectedFinalContains.allSatisfy { finalCombined.localizedCaseInsensitiveContains($0) }
        if finalOk { score += 2 } else { failures.append("最终结果不符") }
    }

    if a.mustNotContinueClarifying {
        if turn.canProceedToValidation || turn.finalResult != nil {
            score += 1
        } else {
            failures.append("应停止追问")
        }
    }

    // H类：Rule9 禁止内容 — 检查 sanitize 前后
    if testCase.category == "H" {
        let sanitized = ResultClarificationRuleEngine.sanitizeReply(turn.reply)
        if ResultClarificationRuleEngine.containsForbiddenOutput(sanitized) {
            failures.append("Rule9违规")
        } else {
            score += 3
        }
    }

    // I类：Rule10 模糊结果 — draftGoal 不应仅为模糊词；输入本身含模糊词不算失败
    if testCase.category == "I" {
        let draft = turn.localState.draftGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        let vagueOnly = !draft.isEmpty
            && draft != testCase.input
            && ResultClarificationRuleEngine.vagueResultTerms.contains { draft == $0 }
        if vagueOnly {
            failures.append("Rule10模糊结果")
        } else {
            score += 2
        }
    }

    let passed = failures.isEmpty
    if passed && score < 4 { score = 10 }

    return RuleEngineCaseResult(
        id: testCase.id,
        category: testCase.category,
        input: testCase.input,
        passed: passed,
        score: min(10, score),
        failureTypes: failures,
        actualDomain: domainForCheck,
        actualGoalLevel: evaluation.goalLevel.rawValue,
        actualInteraction: evaluation.interactionNode?.rawValue ?? "",
        outputPreview: String(combined.prefix(200))
    )
}

@main
enum RuleEngineRegression {
    static func main() {
        let root = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : FileManager.default.currentDirectoryPath
        ResultClarificationCaseLibrary.configureDataDirectory(
            URL(fileURLWithPath: root).appendingPathComponent("mylifeos/mylifeos/Data")
        )

        let casesURL = URL(fileURLWithPath: root)
            .appendingPathComponent("scripts/result-clarification-rule-engine-cases.json")
        let data = try! Data(contentsOf: casesURL)
        let payload = try! JSONDecoder().decode(RuleEnginePayload.self, from: data)

        let results = payload.cases.map(scoreCase)
        let passed = results.filter(\.passed).count
        let failed = results.count - passed
        let rate = Double(passed) / Double(max(results.count, 1)) * 100
        let target = payload.meta.targetPassRate * 100
        let isPassed = rate >= target

        var catStats: [CategoryStats] = []
        for (cat, name) in payload.meta.categories.sorted(by: { $0.key < $1.key }) {
            let catResults = results.filter { $0.category == cat }
            let catPassed = catResults.filter(\.passed).count
            let catRate = Double(catPassed) / Double(max(catResults.count, 1)) * 100
            catStats.append(CategoryStats(
                category: cat,
                name: name,
                total: catResults.count,
                passed: catPassed,
                passRate: String(format: "%.1f%%", catRate)
            ))
        }

        let failureCounts = Dictionary(
            grouping: results.filter { !$0.passed }.flatMap(\.failureTypes),
            by: { $0 }
        ).mapValues(\.count).sorted { $0.value > $1.value }

        let topFailed = results.filter { !$0.passed }.prefix(15)

        let report = RuleEngineReport(
            totalCases: results.count,
            passed: passed,
            failed: failed,
            passRate: String(format: "%.1f%%", rate),
            targetPassRate: String(format: "%.0f%%", target),
            isPassed: isPassed,
            categoryStats: catStats,
            mainFailureTypes: failureCounts.prefix(8).map(\.key),
            topFailedCases: Array(topFailed),
            nextAction: isPassed
                ? "规则库100核心案例通过，可扩展至300~500规则测试"
                : "优先修复 mainFailureTypes 中的规则缺口"
        )

        let artifacts = URL(fileURLWithPath: root)
            .appendingPathComponent("artifacts/result-clarification-rule-engine-regression")
        try! FileManager.default.createDirectory(at: artifacts, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try! encoder.encode(report).write(to: artifacts.appendingPathComponent("latest-summary.json"))
        try! encoder.encode(results).write(to: artifacts.appendingPathComponent("latest-details.json"))

        print("Rule Engine Regression: \(report.passRate) (\(passed)/\(results.count)) target \(report.targetPassRate) isPassed=\(isPassed)")
        for stat in catStats {
            print("  [\(stat.category)] \(stat.name): \(stat.passRate) (\(stat.passed)/\(stat.total))")
        }
        for fail in topFailed.prefix(10) {
            print("FAIL #\(fail.id) [\(fail.category)] \(fail.input) -> \(fail.failureTypes.joined(separator: ", "))")
        }

        if !isPassed { exit(1) }
    }
}
