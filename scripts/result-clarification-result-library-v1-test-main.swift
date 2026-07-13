import Foundation

@main
enum ResultClarificationResultLibraryV1Tests {
    static func main() {
        assertLibraryShape()
        assertForbiddenNonResults()
        assertDomainLock()
        assertMethodMapping()
        assertConvergenceGate()
        assertEndToEndFlow()
        print("PASS result-library-v1 (\(ResultClarificationResultLibraryV1.resultCount) standard results)")
    }

    private static func assertLibraryShape() {
        precondition(ResultClarificationResultLibraryV1.resultCount >= 20)
        precondition(ResultClarificationResultLibraryV1.allResults.count == ResultClarificationResultLibraryV1.resultCount)
        let texts = Set(ResultClarificationResultLibraryV1.allResults.map(\.text))
        precondition(texts.count == ResultClarificationResultLibraryV1.resultCount, "结果必须唯一")

        let exactForbidden = ["创业", "做自媒体", "成功", "自由", "改变命运", "赚钱", "学习", "提升自己"]
        for marker in exactForbidden {
            precondition(
                !ResultClarificationResultLibraryV1.allResults.contains { $0.text == marker },
                "结果库禁止精确输出 \(marker)"
            )
        }
    }

    private static func assertForbiddenNonResults() {
        for input in ["创业", "做自媒体", "成功", "自由", "改变命运", "赚钱", "学习", "提升自己"] {
            precondition(ResultClarificationResultLibraryV1.isForbiddenNonResult(input), "\(input) 禁止收敛")
            precondition(!GoalClarificationStopGate.passesResultSentenceGate(currentNode: input), "\(input) 不准过门槛")
        }
    }

    private static func assertDomainLock() {
        let wealth = ResultClarificationResultLibraryV1.plan(userInput: "我想赚钱")!
        precondition(wealth.domain == .wealthIncome)
        precondition(wealth.options.contains("获得副业收入"))
        precondition(!wealth.options.contains(where: { $0.contains("减重") || $0.contains("皮肤") }))

        let appearance = ResultClarificationResultLibraryV1.plan(userInput: "我想变美")!
        precondition(appearance.domain == .appearance)
        precondition(appearance.options.contains("改善皮肤状态"))
        precondition(!appearance.options.contains(where: { $0.contains("副业") || $0.contains("月收入") }))

        let social = ResultClarificationResultLibraryV1.plan(userInput: "我想有很多朋友")!
        precondition(social.domain == .socialConnection)
        precondition(social.options.contains("结识5位新朋友") || social.options.contains("建立稳定朋友圈"))
        precondition(!social.options.contains("找到明确人生方向"))
    }

    private static func assertMethodMapping() {
        let startup = ResultClarificationResultLibraryV1.plan(userInput: "我想创业")!
        precondition(startup.domain == .startupCareer)
        precondition(startup.questionLead.contains("创业"))
        precondition(startup.options.contains("获得第一位付费用户") || startup.options.contains("获得第一个可上线产品"))

        let media = ResultClarificationResultLibraryV1.plan(userInput: "我想做自媒体")!
        precondition(media.domain == .startupCareer)
        precondition(!media.options.contains("做自媒体"))
    }

    private static func assertConvergenceGate() {
        for input in [
            "获得副业收入",
            "获得稳定现金流",
            "获得Offer",
            "减重10kg",
            "脱单",
            "结识5位新朋友",
            "获得100用户",
            "找到明确人生方向",
        ] {
            precondition(ResultClarificationResultLibraryV1.isStandardResult(input), "\(input) 应在 V1 库")
            precondition(GoalClarificationStopGate.passesResultSentenceGate(currentNode: input), "\(input) 应可收敛")
        }

        precondition(
            ResultClarificationResultLibraryV1.isStandardResult("被动收入覆盖生活费"),
            "别名应映射到获得稳定现金流"
        )
    }

    private static func assertEndToEndFlow() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想发财",
            initialWish: "我想发财"
        )
        precondition(first.localState.pendingOptions.contains("获得稳定现金流")
            || first.localState.pendingOptions.contains("获得第一桶金（1万+）"),
            "发财应给出财富 V1 候选：\(first.localState.pendingOptions)")

        guard let index = first.localState.pendingOptions.firstIndex(of: "获得稳定现金流")
            ?? first.localState.pendingOptions.firstIndex(where: { $0.contains("稳定现金流") }) else {
            preconditionFailure("缺少稳定现金流候选")
        }
        let token = ["A", "B", "C", "D"][index]
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: token,
            initialWish: "我想发财",
            priorLocal: first.localState
        )
        precondition(
            second.canProceedToValidation || second.localState.refinementStep == "awaiting_goal_confirm",
            "选择 V1 结果后应进入确认或验证目标"
        )

        let social = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想有很多朋友",
            initialWish: "我想有很多朋友"
        )
        precondition(social.localState.currentCategory == "社交", "朋友目标应进入社交，got \(social.localState.currentCategory)")
        precondition(social.localState.pendingOptions.contains("结识5位新朋友")
            || social.localState.pendingOptions.contains("建立稳定朋友圈"),
            "朋友目标应给社交候选：\(social.localState.pendingOptions)")
        precondition(!social.reply.contains("人生方向") && !social.localState.pendingOptions.contains("找到明确人生方向"))
    }
}
