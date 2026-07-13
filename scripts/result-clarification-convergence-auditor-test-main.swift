import Foundation

@main
enum ResultClarificationConvergenceAuditorTests {
    static func main() {
        // 审查问题1/4/5：非 RESULT 或方法/愿景 → CONTINUE_ASKING
        assertContinue([
            "成功", "改变命运", "自由", "幸福", "优秀", "证明自己", "变优秀",
            "创业", "写作", "考研", "做自媒体", "学习编程", "健身", "时间管理",
            "焦虑", "自卑", "迷茫",
            "不知道做什么", "赚不到钱", "找不到对象",
            "赚钱方向", "找到赚钱方向", "找到适合自己的赚钱方向",
            "提高能力", "提升能力",
            "获得收入", "增加收入",
        ])

        // 全部审查通过 → ALLOW_CONVERGENCE
        assertAllow([
            "获得第一份程序员Offer",
            "获得广东省考录取资格",
            "通过自媒体获得副业收入",
            "获得100个付费用户",
            "减重10公斤",
            "减到60kg",
            "脱单",
            "被动收入覆盖生活费",
            "获得稳定副业收入",
            "在恋爱关系中表达真实需求",
        ])

        // 审查问题2 示例
        assertContinue(["成功", "自由", "创业"])
        assertAllow(["获得Offer", "获得第一份程序员Offer"])

        // 审查问题3 示例
        assertContinue(["提高能力"])
        assertAllow(["减重10公斤", "获得100用户", "获得100个付费用户"])

        // 收敛器集成：愿景/手段不得在 round 1 收敛
        for blocked in ["成功", "创业", "找到赚钱方向", "提高能力"] {
            let decision = ResultClarificationConvergence.evaluateConvergence(
                currentNode: blocked,
                roundCount: 1
            )
            precondition(decision.status == .continue, "\(blocked) 不应收敛，got \(decision.status)")
        }

        for allowed in ["获得第一份程序员Offer", "减重10公斤", "通过自媒体获得副业收入"] {
            let decision = ResultClarificationConvergence.evaluateConvergence(
                currentNode: allowed,
                roundCount: 1
            )
            precondition(decision.status == .converged, "\(allowed) 应收敛，got \(decision.status) — \(decision.reason)")
        }

        // round 3：愿景/手段仍禁止 partial_result
        let visionPartial = ResultClarificationConvergence.evaluateConvergence(
            currentNode: "成功",
            roundCount: 3
        )
        precondition(visionPartial.status == .continue, "愿景 round3 仍应 continue")

        print("PASS result clarification convergence auditor v1")
    }

    private static func assertContinue(_ inputs: [String]) {
        for input in inputs {
            let report = ResultClarificationConvergenceAuditor.audit(currentNode: input)
            precondition(
                report.verdict == .continueAsking,
                "应 CONTINUE_ASKING: \(input) got \(report.verdict) — \(report.reason)"
            )
            precondition(
                report.resultType != .result || !report.allowsConvergence,
                "非 RESULT 或审查未全过: \(input) type=\(report.resultType)"
            )
        }
    }

    private static func assertAllow(_ inputs: [String]) {
        for input in inputs {
            let report = ResultClarificationConvergenceAuditor.audit(currentNode: input)
            precondition(
                report.verdict == .allowConvergence,
                "应 ALLOW_CONVERGENCE: \(input) got \(report.verdict) — \(report.failures)"
            )
            precondition(report.resultType == .result, "\(input) 应为 RESULT 类型")
        }
    }
}
