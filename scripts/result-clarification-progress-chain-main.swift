import Foundation

@main
enum ResultClarificationProgressChainTests {
    static func main() {
        let root = URL(
            fileURLWithPath: ProcessInfo.processInfo.environment["RC_TEST_ROOT"]
                ?? FileManager.default.currentDirectoryPath
        )
        ResultClarificationCaseLibrary.configureDataDirectory(
            root.appendingPathComponent("mylifeos/mylifeos/Data")
        )

        assertCandidatePlan(
            node: "通过自媒体获得收入",
            pattern: "income_type",
            expected: ["副业收入", "全职收入", "知识付费收入", "带货/广告收入"]
        )
        assertCandidatePlan(
            node: "通过英语获得工作机会",
            pattern: "english_job",
            expected: ["获得外企面试机会", "获得英文岗位Offer", "获得海外远程工作机会"]
        )
        assertCandidatePlan(
            node: "获得事业上的成功",
            pattern: "career_success",
            expected: ["获得稳定收入", "做成一个产品/项目", "获得客户", "获得职业晋升"]
        )

        precondition(
            ResultClarificationResultCandidateGenerator.generate(
                currentNode: "获得稳定收入",
                context: .init(initialWish: "我想成功")
            ) == nil,
            "结果句不得继续生成候选"
        )

        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想做自媒体",
            initialWish: "我想做自媒体"
        )
        precondition(!first.canProceedToValidation, "手段首轮不得收敛")
        precondition(first.localState.pendingOptions.contains("赚钱"), "首轮应询问自媒体目的")
        assertNoExecution(first.localState.pendingOptions)

        guard let incomeIndex = first.localState.pendingOptions.firstIndex(where: {
            $0.contains("赚钱") || $0.contains("收入")
        }) else {
            preconditionFailure("首轮缺少收入结果候选：\(first.localState.pendingOptions)")
        }
        let token = ["A", "B", "C", "D"][incomeIndex]
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: token,
            initialWish: "我想做自媒体",
            priorLocal: first.localState
        )
        precondition(second.localState.currentNode == "通过自媒体获得收入")
        precondition(second.trace.uncertainty == "收入形式不清")
        precondition(second.localState.pendingOptions.contains("副业收入"))
        precondition(!second.canProceedToValidation)
        assertNoExecution(second.localState.pendingOptions)

        guard let sideIncomeIndex = second.localState.pendingOptions.firstIndex(of: "副业收入") else {
            preconditionFailure("二次候选缺少副业收入")
        }
        let third = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: ["A", "B", "C", "D"][sideIncomeIndex],
            initialWish: "我想做自媒体",
            priorLocal: second.localState
        )
        precondition(third.localState.currentNode == "通过自媒体获得副业收入")
        precondition(third.canProceedToValidation)
        precondition(third.localState.pendingOptions.isEmpty)

        print("PASS multi-round gap progression · synthesize → diagnose → candidates → converge")
    }

    private static func assertCandidatePlan(
        node: String,
        pattern: String,
        expected: [String]
    ) {
        guard let plan = ResultClarificationResultCandidateGenerator.generate(
            currentNode: node,
            context: .init(currentNode: node)
        ) else {
            preconditionFailure("没有为 \(node) 生成结果候选")
        }
        precondition(plan.patternId == pattern, "\(node) pattern=\(plan.patternId)")
        for option in expected {
            precondition(plan.options.contains(option), "\(node) 缺少 \(option)")
        }
        assertNoExecution(plan.options)
    }

    private static func assertNoExecution(_ options: [String]) {
        let forbidden = [
            "内容定位", "稳定更新", "背单词", "刷题", "打卡", "复盘",
            "学习计划", "执行步骤", "时间安排", "90天目标",
        ]
        for option in options {
            precondition(
                !forbidden.contains(where: option.contains),
                "结果候选进入执行/验证层：\(option)"
            )
        }
    }
}
