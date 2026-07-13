import Foundation

@main
enum GoalClarificationStopGateTests {
    static func main() {
        // FAIL — 全局错误类型
        assertStopFails([
            // 愿景
            "成功", "我想成功", "优秀", "翻身", "逆袭", "有底气", "证明自己", "被认可",
            // 手段
            "做自媒体", "我想做自媒体", "学英语", "考证", "健身", "读书", "学编程", "做直播", "做短视频",
            // 方向
            "创业", "我想创业", "自由职业", "考公", "移民", "结婚", "买房", "赚钱",
            // 执行
            "内容定位", "稳定更新", "背单词", "刷题", "获客", "打卡", "复盘", "学习计划",
            // 情绪
            "焦虑", "自卑", "害怕失败", "怕让人失望", "没有安全感", "委屈自己",
            // 困境
            "不知道做什么", "没有技能", "没方向", "失业", "负债", "想辞职",
            // 心理动机
            "安全感", "被爱", "被尊重", "生活安全感",
            // 其他
            "财富成功", "事业成功", "内容定位",
            "通过自媒体获得收入",
            "收入增加", "存款增加", "资产增加",
            "找到适合自己的赚钱方向", "找到赚钱方向", "找到方向",
            "获得收入", "增加收入", "减肥", "变美",
            "我要录取",
        ])

        // PASS — 允许停止的结果句
        assertStopPasses([
            "通过自媒体获得副业收入",
            "获得第一份程序员Offer",
            "获得广东省考录取资格",
            "考过四级",
            "通过英语四级",
            "通过英语获得外企面试机会",
            "成为可入职的健身教练",
            "获得100个付费用户",
            "减到60kg",
            "拥有稳定亲密关系",
            "在恋爱关系中表达真实需求",
            "获得第一笔自由职业收入",
            "通过自媒体获得每月5000元收入",
            "月入2万",
            "被动收入覆盖生活费",
            "收入覆盖基本生活费",
            "获得稳定副业收入",
            "我要业务月入1万",
            "攒够结婚的钱",
            "不再分期买东西",
            "脱单",
            "减重10公斤",
            "月收入增加3000元",
        ])

        for fail in ["成功", "做自媒体", "创业", "焦虑", "不知道做什么", "内容定位"] {
            precondition(
                GoalClarificationStopGate.mustBlockStop(currentNode: fail),
                "mustBlockStop: \(fail)"
            )
            precondition(
                GoalClarificationStopGate.mustBlockVerificationQuantification(currentNode: fail),
                "mustBlockQuantification: \(fail)"
            )
        }

        for pass in [
            "通过自媒体获得副业收入",
            "获得100个付费用户",
            "在恋爱关系中表达真实需求",
        ] {
            precondition(
                GoalClarificationStopGate.passesResultSentenceGate(currentNode: pass),
                "must pass gate: \(pass)"
            )
            precondition(
                !GoalClarificationStopGate.mustBlockStop(currentNode: pass),
                "must not block: \(pass)"
            )
        }

        precondition(
            GoalClarificationStopGate.isPrematureVerificationPrompt(
                options: ["补充数量或范围", "补充时间周期"],
                reply: "进入验证目标"
            ),
            "premature verification markers"
        )
        precondition(
            GoalClarificationStopGate.isPrematureVerificationPrompt(
                options: [],
                reply: "结果澄清完成"
            ),
            "结果澄清完成 blocked without gate"
        )

        // DecisionEngine respects gate
        let mediaDecision = ResultClarificationDecisionEngine.decide(userInput: "做自媒体")
        precondition(!mediaDecision.allowsConvergence, "做自媒体 → 禁止收敛")
        precondition(mediaDecision.action != .stop, "做自媒体 → 禁止 stop")

        let outcomeDecision = ResultClarificationDecisionEngine.decide(
            userInput: "通过自媒体获得每月5000元收入"
        )
        precondition(outcomeDecision.allowsConvergence, "成果 → 允许收敛")
        precondition(outcomeDecision.action == .stop, "成果 → stop")

        // Convergence gate
        let premature = ResultClarificationConvergence.evaluateStop(
            roundCount: 3,
            selectedPath: ["创业"],
            draftGoal: "创业",
            initialWish: "我想创业",
            pendingOptions: [],
            proposedReply: "",
            domain: "财富事业",
            goalType: "direction_goal",
            canProceed: true,
            lastUserChoice: "创业"
        )
        precondition(!premature.shouldStop, "创业 → Convergence 禁止停止")

        let ready = ResultClarificationConvergence.evaluateStop(
            roundCount: 1,
            selectedPath: [],
            draftGoal: "获得100个付费用户",
            initialWish: "做自媒体",
            pendingOptions: [],
            proposedReply: "",
            domain: "创作表达",
            goalType: "detail_goal",
            canProceed: true,
            lastUserChoice: "获得100个付费用户"
        )
        precondition(ready.shouldStop, "100付费用户 → Convergence 允许停止")
        precondition(ready.finalResult?.canProceedToValidation == true, "hand off allowed")

        // Converger · 与 applyConvergerGate 对齐
        precondition(
            ResultClarificationConvergence.meetsConvergerStandard(
                currentNode: "通过自媒体获得副业收入",
                roundCount: 2
            ),
            "副业收入 → meetsConvergerStandard"
        )
        precondition(
            ResultClarificationConvergence.meetsConvergerStandard(
                currentNode: "考过四级",
                roundCount: 1
            ),
            "考过四级 → meetsConvergerStandard"
        )
        precondition(
            !ResultClarificationConvergence.meetsConvergerStandard(
                currentNode: "做自媒体",
                roundCount: 1
            ),
            "手段 → 不可进入下一步"
        )
        let weakIncome = ResultClarificationConvergence.evaluateConvergence(
            currentNode: "通过自媒体获得收入",
            roundCount: 3
        )
        precondition(weakIncome.status == .continue, "3轮泛收入 → 继续澄清，禁止 partial_result")
        precondition(
            !ResultClarificationConvergence.meetsConvergerStandard(
                currentNode: "通过自媒体获得收入",
                roundCount: 3
            ),
            "泛收入未过结果句门槛，不可进入验证目标"
        )

        print("PASS ResultSentenceGate · global fail/pass · integration · converger")
    }

    private static func assertStopFails(_ inputs: [String]) {
        for input in inputs {
            let verdict = GoalClarificationStopGate.evaluate(currentNode: input)
            precondition(!verdict.isFinalResult, "FAIL should not stop: \(input) got \(verdict.layer)")
        }
    }

    private static func assertStopPasses(_ inputs: [String]) {
        for input in inputs {
            let verdict = GoalClarificationStopGate.evaluate(currentNode: input)
            precondition(verdict.isFinalResult, "PASS should stop: \(input) got \(verdict.layer) — \(verdict.reason)")
        }
    }
}
