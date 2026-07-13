import Foundation

struct ExtremeCase {
    enum Kind {
        case vision
        case method
        case fuzzy
        case result
        case mixed
    }

    let id: Int
    let input: String
    let kind: Kind
}

struct ExtremeFailure {
    let id: Int
    let input: String
    let reason: String
}

@main
enum ResultClarificationRMPExtreme100Tests {
    static func main() {
        var failures: [ExtremeFailure] = []

        for testCase in cases {
            let stripped = stripWishPrefix(testCase.input)
            let layer = ResultClarificationPrimaryDomainLibrary.classifyIntent(testCase.input)
            let stopGate = GoalClarificationStopGate.evaluate(currentNode: stripped)
            let convergence = ResultClarificationConvergence.evaluateConvergence(
                currentNode: stripped,
                roundCount: 1
            )
            let plan = ResultClarificationPrimaryDomainLibrary.plan(userInput: testCase.input)

            switch testCase.kind {
            case .vision:
                if layer != .vision {
                    failures.append(.init(id: testCase.id, input: testCase.input, reason: "VISION 未识别为愿景层，got \(layer.rawValue)"))
                }
                if stopGate.isFinalResult || convergence.status != .continue || convergence.canConverge {
                    failures.append(.init(id: testCase.id, input: testCase.input, reason: "VISION 提前收敛"))
                }

            case .method:
                if layer != .method {
                    failures.append(.init(id: testCase.id, input: testCase.input, reason: "METHOD 未识别为手段层，got \(layer.rawValue)"))
                }
                if stopGate.isFinalResult || convergence.status != .continue || convergence.canConverge {
                    failures.append(.init(id: testCase.id, input: testCase.input, reason: "METHOD 提前收敛"))
                }
                validateMethodPlan(testCase, plan, failures: &failures)

            case .fuzzy:
                if layer == .result || stopGate.isFinalResult || convergence.canConverge {
                    failures.append(.init(id: testCase.id, input: testCase.input, reason: "模糊目标提前收敛"))
                }

            case .result:
                if layer != .result {
                    failures.append(.init(id: testCase.id, input: testCase.input, reason: "RESULT 未识别为结果层，got \(layer.rawValue)"))
                }
                if !stopGate.isFinalResult || convergence.status != .converged || !convergence.canConverge {
                    failures.append(.init(id: testCase.id, input: testCase.input, reason: "RESULT 未通过收敛门槛：\(stopGate.reason) / \(convergence.reason)"))
                }

            case .mixed:
                if layer == .result || stopGate.isFinalResult || convergence.canConverge {
                    failures.append(.init(id: testCase.id, input: testCase.input, reason: "复杂混合输入提前收敛"))
                }
                validateNoCrossDomainPollution(testCase, plan, failures: &failures)
            }

            if testCase.kind != .result && testCase.kind != .mixed {
                validateNoCrossDomainPollution(testCase, plan, failures: &failures)
            }
        }

        if !failures.isEmpty {
            for failure in failures {
                fputs("FAIL #\(failure.id) \(failure.input): \(failure.reason)\n", stderr)
            }
            exit(1)
        }

        print("PASS RMP extreme 100 acceptance")
    }

    private static func validateMethodPlan(
        _ testCase: ExtremeCase,
        _ plan: ResultClarificationPrimaryDomainLibrary.CandidatePlan?,
        failures: inout [ExtremeFailure]
    ) {
        guard let plan else {
            failures.append(.init(id: testCase.id, input: testCase.input, reason: "METHOD 没有生成结果候选"))
            return
        }
        if plan.intentLayer != .method {
            failures.append(.init(id: testCase.id, input: testCase.input, reason: "METHOD plan 未保持手段拦截"))
        }
        if !plan.questionLead.contains("获得哪种结果") {
            failures.append(.init(id: testCase.id, input: testCase.input, reason: "METHOD 未转成结果问题：\(plan.questionLead)"))
        }
        if plan.options.contains(where: { !ResultClarificationPrimaryDomainLibrary.isAllowedResultCandidate($0) }) {
            failures.append(.init(id: testCase.id, input: testCase.input, reason: "METHOD 候选含非 RESULT：\(plan.options)"))
        }
    }

    private static func validateNoCrossDomainPollution(
        _ testCase: ExtremeCase,
        _ plan: ResultClarificationPrimaryDomainLibrary.CandidatePlan?,
        failures: inout [ExtremeFailure]
    ) {
        guard let plan else { return }
        let joined = plan.options.joined(separator: " ")
        let input = testCase.input
        if input.contains("变美"), containsAny(joined, ["赚钱", "收入", "副业", "订单", "客户", "用户", "offer"]) {
            failures.append(.init(id: testCase.id, input: input, reason: "变美跨到财富/职业候选：\(plan.options)"))
        }
        if input.contains("赚钱"), containsAny(joined, ["减肥", "减重", "体脂", "皮肤", "穿搭", "发型"]) {
            failures.append(.init(id: testCase.id, input: input, reason: "赚钱跨到形象/健康候选：\(plan.options)"))
        }
        if input.contains("脱单"),
           !containsAny(input, ["赚钱", "搞钱", "收入", "副业"]),
           containsAny(joined, ["收入", "副业", "减重", "体脂"]) {
            failures.append(.init(id: testCase.id, input: input, reason: "脱单跨领域污染：\(plan.options)"))
        }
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

    private static let cases: [ExtremeCase] = [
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
        .init(id: 41, input: "我想赚钱但不知道做什么", kind: .fuzzy),
        .init(id: 42, input: "我想变美但不知道怎么做", kind: .fuzzy),
        .init(id: 43, input: "我想减肥但坚持不下来", kind: .fuzzy),
        .init(id: 44, input: "我想脱单但不会聊天", kind: .fuzzy),
        .init(id: 45, input: "我想成功但很迷茫", kind: .fuzzy),
        .init(id: 46, input: "我想改变但不知道方向", kind: .fuzzy),
        .init(id: 47, input: "我想提升但没有方法", kind: .fuzzy),
        .init(id: 48, input: "我想发展副业但没思路", kind: .fuzzy),
        .init(id: 49, input: "我想找工作但不知道做什么", kind: .fuzzy),
        .init(id: 50, input: "我想创业但怕失败", kind: .fuzzy),
        .init(id: 51, input: "我想学习但总拖延", kind: .fuzzy),
        .init(id: 52, input: "我想努力但没动力", kind: .fuzzy),
        .init(id: 53, input: "我想自律但做不到", kind: .fuzzy),
        .init(id: 54, input: "我想成长但没路径", kind: .fuzzy),
        .init(id: 55, input: "我想变强但不知道怎么做", kind: .fuzzy),
        .init(id: 56, input: "我想存钱但总花掉", kind: .fuzzy),
        .init(id: 57, input: "我想脱单但没有机会", kind: .fuzzy),
        .init(id: 58, input: "我想换工作但不确定", kind: .fuzzy),
        .init(id: 59, input: "我想改变生活但很混乱", kind: .fuzzy),
        .init(id: 60, input: "我想进步但没有计划", kind: .fuzzy),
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
