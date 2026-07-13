import Foundation

struct UnifiedCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let forbiddenTerms: [String]
    let mode: String
    let priorTurns: [String]?
    let goalType: String?
}

struct NextStepCaseExport: Encodable {
    let caseId: Int
    let input: String
    let domain: String
    let goalType: String
    let firstOptions: [String: String]
    let nextStepMap: [String: [String]]
    let finalConvergenceRule: String
    let forbidden: [String]
}

@main
enum ExportNextStepMap {
    static let labels = ["A", "B", "C", "D", "E"]
    static let eFallback = ["重新描述目标", "换一个方向", "进入自由输入", "返回上一步"]
    static let forbiddenNextPhrases = [
        "明确未来一年最重要结果", "完成90天方向验证", "明确未来3个月行动重心", "建立主线判断标准",
        "怎么做", "计划", "步骤", "话术", "打卡", "复盘", "时间安排", "资料准备",
        "服务定位", "客户来源", "交付流程", "学习计划", "预算安排", "清单", "具体步骤", "行动方案",
        "设置闹钟", "制定计划", "沟通模板", "执行路径", "找资料", "准备材料",
    ]
    static let finalRule = "用户连续确认2轮后，生成一个可进入验证目标的结果。"

    static func goalTypeLabel(_ raw: String) -> String {
        switch raw {
        case "target": return "target_goal"
        case "detail": return "detail_goal"
        default: return "direction_goal"
        }
    }

    static func runFirstTurn(_ testCase: UnifiedCase) -> ResultClarificationLocalEngine.Turn {
        var state = ResultClarificationLocalEngine.State()
        var initialWish = testCase.input
        for prior in testCase.priorTurns ?? [] {
            let turn = ResultClarificationLocalEngine.turn(userMessage: prior, initialWish: initialWish, prior: state)
            state = turn.state
            if prior == testCase.priorTurns?.first { initialWish = prior }
        }
        return ResultClarificationLocalEngine.turn(userMessage: testCase.input, initialWish: initialWish, prior: state)
    }

    static func runSecondTurn(_ testCase: UnifiedCase, after first: ResultClarificationLocalEngine.Turn, choice: String) -> ResultClarificationLocalEngine.Turn {
        var state = first.state
        var initialWish = testCase.input
        for prior in testCase.priorTurns ?? [] {
            let turn = ResultClarificationLocalEngine.turn(userMessage: prior, initialWish: initialWish, prior: state)
            state = turn.state
            if prior == testCase.priorTurns?.first { initialWish = prior }
        }
        state = first.state
        return ResultClarificationLocalEngine.turn(userMessage: choice, initialWish: initialWish, prior: state)
    }

    static func extractFirstOptions(from turn: ResultClarificationLocalEngine.Turn) -> [String: String] {
        var mapped: [String: String] = [:]
        let pending = turn.state.pendingOptions
        if pending.count >= 2 {
            for (idx, opt) in pending.prefix(4).enumerated() {
                mapped[labels[idx]] = opt
            }
        } else {
            for line in turn.outputText.split(separator: "\n").map(String.init) {
                for label in labels.prefix(4) {
                    if line.hasPrefix("\(label) ") || line.hasPrefix("\(label)　") {
                        mapped[label] = line.dropFirst(2).trimmingCharacters(in: .whitespaces)
                    }
                }
            }
        }
        mapped["E"] = "以上都不是"
        return mapped
    }

    static func sanitizeSteps(_ steps: [String]) -> [String] {
        steps.filter { step in
            let s = step.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !s.isEmpty else { return false }
            return !forbiddenNextPhrases.contains(where: { s.localizedCaseInsensitiveContains($0) })
        }
    }

    static func fallbackSteps(for option: String, domain: String, goalType: String, input: String) -> [String] {
        let opt = option.trimmingCharacters(in: .whitespacesAndNewlines)
        if goalType == "target_goal" {
            return [
                "确认完整目标（含全部组成部分）",
                "调整「\(opt)」的达成范围",
                "补充其他目标组成部分",
                "重新描述目标",
            ]
        }
        if goalType == "detail_goal" {
            return [
                "确认「\(opt)」为最终达成标准",
                "缩短达成周期",
                "延长达成周期",
                "自定义达成标准",
            ]
        }
        return [
            "在「\(opt)」下明确一个可验证结果",
            "在「\(opt)」下换一个更具体的结果",
            "在「\(opt)」下补充结果范围",
            "重新选择方向",
        ]
    }

    static func nextSteps(
        for testCase: UnifiedCase,
        first: ResultClarificationLocalEngine.Turn,
        firstOptions: [String: String],
        label: String,
        goalType: String
    ) -> [String] {
        if label == "E" { return eFallback }

        let second = runSecondTurn(testCase, after: first, choice: label)
        var steps = sanitizeSteps(Array(second.state.pendingOptions.prefix(4)))
        if steps.count < 4 {
            let optText = firstOptions[label] ?? label
            let fallbacks = fallbackSteps(for: optText, domain: first.state.currentCategory, goalType: goalType, input: testCase.input)
            for fb in fallbacks where steps.count < 4 && !steps.contains(fb) {
                steps.append(fb)
            }
        }
        if goalType == "target_goal", let optText = firstOptions[label] {
            // 组成部分模式：优先确认完整目标结构
            if !steps.contains(where: { $0.contains("完整目标") }) {
                steps[0] = "确认完整目标（含全部组成部分）"
            }
            if steps.count >= 2 {
                steps[1] = "聚焦「\(optText)」这一组成部分"
            }
        }
        return Array(steps.prefix(4))
    }

    static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        let casesURL = root.appendingPathComponent("scripts/result-clarification-1000-cases.json")
        let outURL = root.appendingPathComponent("artifacts/result-clarification-1000-regression/next-step-map-export.json")
        let cases = try JSONDecoder().decode([UnifiedCase].self, from: Data(contentsOf: casesURL))
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        var exports: [NextStepCaseExport] = []
        for testCase in cases.sorted(by: { $0.id < $1.id }) {
            let first = runFirstTurn(testCase)
            let firstOptions = extractFirstOptions(from: first)
            let rawGoal = testCase.goalType ?? ResultClarificationGoalStructure.detect(userInput: testCase.input).rawValue
            let goalType = goalTypeLabel(rawGoal)

            var nextMap: [String: [String]] = [:]
            for label in labels {
                nextMap[label] = nextSteps(
                    for: testCase,
                    first: first,
                    firstOptions: firstOptions,
                    label: label,
                    goalType: goalType
                )
            }

            exports.append(NextStepCaseExport(
                caseId: testCase.id,
                input: testCase.input,
                domain: first.state.currentCategory,
                goalType: goalType,
                firstOptions: firstOptions,
                nextStepMap: nextMap,
                finalConvergenceRule: finalRule,
                forbidden: testCase.forbiddenTerms
            ))
        }

        try FileManager.default.createDirectory(at: outURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(exports).write(to: outURL)
        print("exported \(exports.count) nextStepMap cases -> \(outURL.path)")
    }
}
