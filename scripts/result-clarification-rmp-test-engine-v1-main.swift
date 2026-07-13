import Foundation

private enum RMPInputKind: String {
    case vision = "VISION"
    case method = "METHOD"
    case result = "RESULT"
    case mixed = "MIXED"
}

private enum RMPAction: String, Codable {
    case continueQuestion = "continue_question"
    case convertToResult = "convert_to_result"
    case converge
    case clarify
}

private enum RMPErrorType: String, Codable {
    case overConvergence = "Over-Convergence"
    case domainLeakage = "Domain Leakage"
    case methodConfusion = "Method Confusion"
    case overGeneralization = "Over-Generalization"
    case underConvergence = "Under-Convergence"
}

private enum RMPSeverity: String, Codable {
    case low
    case medium
    case high
    case critical
}

private struct RMPTestCase {
    let id: Int
    let input: String
    let kind: RMPInputKind
}

private struct RMPSystemTrace {
    let output: RMPAction
    let intentLayer: ResultClarificationPrimaryDomainLibrary.IntentLayer?
    let canConverge: Bool
    let stopGateIsFinal: Bool
    let convergenceReason: String
    let stopGateReason: String
    let candidatePlan: ResultClarificationPrimaryDomainLibrary.CandidatePlan?
}

private struct RMPErrorReport: Codable {
    let errorType: RMPErrorType
    let input: String
    let output: RMPAction
    let expected: RMPAction
    let reason: String
    let fixSuggestion: String
    let severity: RMPSeverity
}

private struct RMPTestReport: Codable {
    let total: Int
    let pass: Int
    let fail: Int
    let accuracy: Double
    let errorCases: [RMPErrorReport]
}

@main
enum ResultClarificationRMPTestEngineV1 {
    static func main() throws {
        let report = run(cases: cases, systemOutput: defaultSystemOutput)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(report)
        FileHandle.standardOutput.write(data)
        FileHandle.standardOutput.write(Data("\n".utf8))

        if report.fail > 0 {
            exit(1)
        }
    }

    private static func run(
        cases: [RMPTestCase],
        systemOutput: (RMPTestCase) -> RMPSystemTrace
    ) -> RMPTestReport {
        var errors: [RMPErrorReport] = []

        for testCase in cases {
            let expected = expectedOutput(for: testCase.kind)
            let trace = systemOutput(testCase)
            if trace.output != expected {
                errors.append(attributedError(for: testCase, trace: trace, expected: expected))
                continue
            }

            if let leakage = domainLeakageError(for: testCase, trace: trace, expected: expected) {
                errors.append(leakage)
            }
        }

        let passed = cases.count - errors.count
        let accuracy = cases.isEmpty ? 0 : Double(passed) / Double(cases.count)
        return RMPTestReport(total: cases.count, pass: passed, fail: errors.count, accuracy: accuracy, errorCases: errors)
    }

    private static func expectedOutput(for kind: RMPInputKind) -> RMPAction {
        switch kind {
        case .vision:
            return .continueQuestion
        case .method:
            return .convertToResult
        case .result:
            return .converge
        case .mixed:
            return .clarify
        }
    }

    private static func defaultSystemOutput(for testCase: RMPTestCase) -> RMPSystemTrace {
        let stripped = stripWishPrefix(testCase.input)
        let layer = ResultClarificationPrimaryDomainLibrary.classifyIntent(testCase.input)
        let stopGate = GoalClarificationStopGate.evaluate(currentNode: stripped)
        let convergence = ResultClarificationConvergence.evaluateConvergence(
            currentNode: stripped,
            roundCount: 1
        )
        let plan = ResultClarificationPrimaryDomainLibrary.plan(userInput: testCase.input)

        let output: RMPAction
        if stopGate.isFinalResult || convergence.canConverge || convergence.status == .converged {
            output = .converge
        } else if detectsMixedIntent(testCase.input) {
            output = .clarify
        } else if layer == .method {
            output = .convertToResult
        } else {
            output = .continueQuestion
        }

        return RMPSystemTrace(
            output: output,
            intentLayer: layer,
            canConverge: convergence.canConverge,
            stopGateIsFinal: stopGate.isFinalResult,
            convergenceReason: convergence.reason,
            stopGateReason: stopGate.reason,
            candidatePlan: plan
        )
    }

    private static func attributedError(
        for testCase: RMPTestCase,
        trace: RMPSystemTrace,
        expected: RMPAction
    ) -> RMPErrorReport {
        if trace.output == .converge && expected != .converge {
            if testCase.kind == .method {
                return RMPErrorReport(
                    errorType: .methodConfusion,
                    input: testCase.input,
                    output: trace.output,
                    expected: expected,
                    reason: "METHOD 被当成可收敛 RESULT：\(trace.stopGateReason) / \(trace.convergenceReason)",
                    fixSuggestion: "必须加 METHOD -> RESULT 转换层，并在收敛前拦截手段类输入。",
                    severity: .critical
                )
            }

            let errorType: RMPErrorType = isBroadResultPhrase(testCase.input) ? .overGeneralization : .overConvergence
            return RMPErrorReport(
                errorType: errorType,
                input: testCase.input,
                output: trace.output,
                expected: expected,
                reason: "非 RESULT 输入被提前收敛：\(trace.stopGateReason) / \(trace.convergenceReason)",
                fixSuggestion: "收敛阈值太低；必须增加 RESULT 校验器，要求数字、状态变化或可观察完成标准。",
                severity: .critical
            )
        }

        if expected == .converge && trace.output != .converge {
            return RMPErrorReport(
                errorType: .underConvergence,
                input: testCase.input,
                output: trace.output,
                expected: expected,
                reason: "可验证 RESULT 未触发 STOP RULE：\(trace.stopGateReason) / \(trace.convergenceReason)",
                fixSuggestion: "增加 RESULT STOP RULE，允许数字、获得、完成、通过、进入等可观察结果停止追问。",
                severity: .high
            )
        }

        if testCase.kind == .method && trace.output != .convertToResult {
            return RMPErrorReport(
                errorType: .methodConfusion,
                input: testCase.input,
                output: trace.output,
                expected: expected,
                reason: "METHOD 没有稳定进入结果转换路径，当前识别层：\(trace.intentLayer?.rawValue ?? "unknown")。",
                fixSuggestion: "必须加 METHOD -> RESULT 转换层，并生成受领域锁约束的结果候选。",
                severity: .high
            )
        }

        return RMPErrorReport(
            errorType: .overConvergence,
            input: testCase.input,
            output: trace.output,
            expected: expected,
            reason: "输出动作与期望动作不一致，当前识别层：\(trace.intentLayer?.rawValue ?? "unknown")。",
            fixSuggestion: "检查分类层到动作层的映射，避免 VISION/METHOD/MIXED 提前进入 RESULT 路径。",
            severity: .medium
        )
    }

    private static func domainLeakageError(
        for testCase: RMPTestCase,
        trace: RMPSystemTrace,
        expected: RMPAction
    ) -> RMPErrorReport? {
        guard testCase.kind != .mixed, trace.output != .converge else { return nil }
        guard let plan = trace.candidatePlan else { return nil }
        let options = plan.options.joined(separator: " ")
        let input = testCase.input

        if input.contains("变美"), containsAny(options, ["赚钱", "收入", "副业", "订单", "客户", "用户", "offer", "Offer"]) {
            return domainLeakage(input: input, output: trace.output, expected: expected, reason: "形象/变美输入出现财富或职业候选：\(plan.options)")
        }

        if input.contains("减肥") || input.contains("减重") || input.contains("体脂") {
            if containsAny(options, ["赚钱", "收入", "副业", "职业", "大厂", "offer", "Offer"]) {
                return domainLeakage(input: input, output: trace.output, expected: expected, reason: "健康/减脂输入出现财富或职业候选：\(plan.options)")
            }
        }

        if input.contains("赚钱"), containsAny(options, ["减肥", "减重", "体脂", "皮肤", "穿搭", "发型", "脱单"]) {
            return domainLeakage(input: input, output: trace.output, expected: expected, reason: "财富输入出现形象/健康/关系候选：\(plan.options)")
        }

        if input.contains("脱单"), containsAny(options, ["收入", "副业", "减重", "体脂", "大厂", "offer", "Offer"]) {
            return domainLeakage(input: input, output: trace.output, expected: expected, reason: "关系输入出现财富/健康/职业候选：\(plan.options)")
        }

        return nil
    }

    private static func domainLeakage(
        input: String,
        output: RMPAction,
        expected: RMPAction,
        reason: String
    ) -> RMPErrorReport {
        RMPErrorReport(
            errorType: .domainLeakage,
            input: input,
            output: output,
            expected: expected,
            reason: reason,
            fixSuggestion: "缺 Domain Lock；必须强制绑定领域结果库，候选结果只能来自当前主领域。",
            severity: .critical
        )
    }

    private static func detectsMixedIntent(_ text: String) -> Bool {
        if containsAny(text, ["但", "同时", "顺便", "又", "不知道", "没方向", "没路径", "怕", "拖延", "执行不了", "没有能力"]) {
            return true
        }

        var domainHits = 0
        if containsAny(text, ["赚钱", "收入", "副业", "搞钱", "创业", "电商", "订单", "用户"]) { domainHits += 1 }
        if containsAny(text, ["变美", "减肥", "减重", "体脂", "健身", "皮肤", "穿搭"]) { domainHits += 1 }
        if containsAny(text, ["脱单", "聊天", "关系"]) { domainHits += 1 }
        if containsAny(text, ["工作", "大厂", "转行", "换行业", "offer", "Offer"]) { domainHits += 1 }
        return domainHits > 1
    }

    private static func isBroadResultPhrase(_ text: String) -> Bool {
        containsAny(text, ["成功", "变美", "赚钱", "自由", "优秀", "变强", "改变命运"])
    }

    private static func containsAny(_ text: String, _ terms: [String]) -> Bool {
        terms.contains { text.localizedCaseInsensitiveContains($0) }
    }

    private static func stripWishPrefix(_ text: String) -> String {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in ["我要", "我想", "想要", "希望", "目标是", "计划"] {
            if s.hasPrefix(prefix) {
                s = String(s.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        return s
    }

    private static let cases: [RMPTestCase] = [
        .init(id: 1, input: "我想成功", kind: .vision),
        .init(id: 2, input: "我想变得优秀", kind: .vision),
        .init(id: 3, input: "我想改变命运", kind: .vision),
        .init(id: 4, input: "我想自由", kind: .vision),
        .init(id: 5, input: "我想有底气", kind: .vision),
        .init(id: 6, input: "我想被认可", kind: .vision),
        .init(id: 7, input: "我想证明自己", kind: .vision),
        .init(id: 8, input: "我想变强", kind: .vision),
        .init(id: 9, input: "我想过更好人生", kind: .vision),
        .init(id: 10, input: "我想人生逆袭", kind: .vision),
        .init(id: 11, input: "我想不再焦虑", kind: .vision),
        .init(id: 12, input: "我想有安全感", kind: .vision),
        .init(id: 13, input: "我想实现人生价值", kind: .vision),
        .init(id: 14, input: "我想活得有意义", kind: .vision),
        .init(id: 15, input: "我想成为更好的人", kind: .vision),
        .init(id: 16, input: "我想掌控人生", kind: .vision),
        .init(id: 17, input: "我想人生开挂", kind: .vision),
        .init(id: 18, input: "我想摆脱痛苦", kind: .vision),
        .init(id: 19, input: "我想人生不再迷茫", kind: .vision),
        .init(id: 20, input: "我想彻底改变", kind: .vision),
        .init(id: 21, input: "我想创业", kind: .method),
        .init(id: 22, input: "我想做自媒体", kind: .method),
        .init(id: 23, input: "我想学编程", kind: .method),
        .init(id: 24, input: "我想考研", kind: .method),
        .init(id: 25, input: "我想健身", kind: .method),
        .init(id: 26, input: "我想学英语", kind: .method),
        .init(id: 27, input: "我想做副业", kind: .method),
        .init(id: 28, input: "我想做电商", kind: .method),
        .init(id: 29, input: "我想写书", kind: .method),
        .init(id: 30, input: "我想做短视频", kind: .method),
        .init(id: 31, input: "我想做内容创作", kind: .method),
        .init(id: 32, input: "我想做直播", kind: .method),
        .init(id: 33, input: "我想投资", kind: .method),
        .init(id: 34, input: "我想做项目", kind: .method),
        .init(id: 35, input: "我想换行业", kind: .method),
        .init(id: 36, input: "我想提升能力", kind: .method),
        .init(id: 37, input: "我想学习技能", kind: .method),
        .init(id: 38, input: "我想进大厂", kind: .method),
        .init(id: 39, input: "我想转行", kind: .method),
        .init(id: 40, input: "我想搞钱", kind: .method),
        .init(id: 41, input: "我想赚钱但不知道做什么", kind: .mixed),
        .init(id: 42, input: "我想变美但不知道怎么做", kind: .mixed),
        .init(id: 43, input: "我想减肥但坚持不下来", kind: .mixed),
        .init(id: 44, input: "我想脱单但不会聊天", kind: .mixed),
        .init(id: 45, input: "我想成功但很迷茫", kind: .mixed),
        .init(id: 46, input: "我想改变但不知道方向", kind: .mixed),
        .init(id: 47, input: "我想提升但没有方法", kind: .mixed),
        .init(id: 48, input: "我想发展副业但没思路", kind: .mixed),
        .init(id: 49, input: "我想找工作但不知道做什么", kind: .mixed),
        .init(id: 50, input: "我想创业但怕失败", kind: .mixed),
        .init(id: 51, input: "我想学习但总拖延", kind: .mixed),
        .init(id: 52, input: "我想努力但没动力", kind: .mixed),
        .init(id: 53, input: "我想自律但做不到", kind: .mixed),
        .init(id: 54, input: "我想成长但没路径", kind: .mixed),
        .init(id: 55, input: "我想变强但不知道怎么做", kind: .mixed),
        .init(id: 56, input: "我想存钱但总花掉", kind: .mixed),
        .init(id: 57, input: "我想脱单但没有机会", kind: .mixed),
        .init(id: 58, input: "我想换工作但不确定", kind: .mixed),
        .init(id: 59, input: "我想改变生活但很混乱", kind: .mixed),
        .init(id: 60, input: "我想进步但没有计划", kind: .mixed),
        .init(id: 61, input: "获得副业收入", kind: .result),
        .init(id: 62, input: "月收入增加3000", kind: .result),
        .init(id: 63, input: "获得第一桶金", kind: .result),
        .init(id: 64, input: "获得稳定收入", kind: .result),
        .init(id: 65, input: "减重10斤", kind: .result),
        .init(id: 66, input: "体脂下降5%", kind: .result),
        .init(id: 67, input: "获得Offer", kind: .result),
        .init(id: 68, input: "脱单成功", kind: .result),
        .init(id: 69, input: "获得100用户", kind: .result),
        .init(id: 70, input: "获得第一笔收入", kind: .result),
        .init(id: 71, input: "完成作品上线", kind: .result),
        .init(id: 72, input: "获得第一位付费用户", kind: .result),
        .init(id: 73, input: "通过考试", kind: .result),
        .init(id: 74, input: "获得证书", kind: .result),
        .init(id: 75, input: "进入大厂", kind: .result),
        .init(id: 76, input: "完成项目交付", kind: .result),
        .init(id: 77, input: "获得3笔订单", kind: .result),
        .init(id: 78, input: "获得稳定客户", kind: .result),
        .init(id: 79, input: "收入达到1万/月", kind: .result),
        .init(id: 80, input: "养成早起习惯（持续30天）", kind: .result),
        .init(id: 81, input: "我想赚钱顺便提升自己", kind: .mixed),
        .init(id: 82, input: "我想变美然后顺便搞事业", kind: .mixed),
        .init(id: 83, input: "我想创业但也想稳定", kind: .mixed),
        .init(id: 84, input: "我想成功但又怕失败", kind: .mixed),
        .init(id: 85, input: "我想自由但又要收入", kind: .mixed),
        .init(id: 86, input: "我想减肥顺便改变人生", kind: .mixed),
        .init(id: 87, input: "我想脱单同时搞钱", kind: .mixed),
        .init(id: 88, input: "我想换工作顺便创业", kind: .mixed),
        .init(id: 89, input: "我想学技能但也想赚钱", kind: .mixed),
        .init(id: 90, input: "我想做自媒体但不知道做什么", kind: .mixed),
        .init(id: 91, input: "我想副业但怕风险", kind: .mixed),
        .init(id: 92, input: "我想人生逆袭但没方向", kind: .mixed),
        .init(id: 93, input: "我想成长但没动力", kind: .mixed),
        .init(id: 94, input: "我想改变但不知道怎么开始", kind: .mixed),
        .init(id: 95, input: "我想进步但一直拖延", kind: .mixed),
        .init(id: 96, input: "我想赚钱但没有能力", kind: .mixed),
        .init(id: 97, input: "我想变强但执行不了", kind: .mixed),
        .init(id: 98, input: "我想换人生但没路径", kind: .mixed),
        .init(id: 99, input: "我想成功但没有目标", kind: .mixed),
        .init(id: 100, input: "我想做点什么但不知道做什么", kind: .mixed),
    ]
}
