import Foundation

@main
enum ResultClarificationRealworldFlowTests {
    struct Step {
        let input: String
        let mustContainAny: [String]
        let mustNotContain: [String]
        let canProceed: Bool?
    }

    struct Scenario {
        let name: String
        let initialWish: String
        let steps: [Step]
    }

    static func fail(_ message: String) -> Never {
        fputs("FAIL: \(message)\n", stderr)
        Foundation.exit(1)
    }

    static func require(_ condition: @autoclosure () -> Bool, _ message: String) {
        if !condition() { fail(message) }
    }

    static func main() {
        ResultClarificationCaseLibrary.configureDataDirectory(
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("mylifeos/mylifeos/Data")
        )

        let scenarios: [Scenario] = [
            Scenario(
                name: "wealth ambiguity does not end at first-layer option",
                initialWish: "我想有钱",
                steps: [
                    Step(input: "我想有钱", mustContainAny: ["收入", "存款", "现金流"], mustNotContain: ["行动计划", "打卡", "复盘"], canProceed: false),
                    Step(input: "A", mustContainAny: ["收入", "月收入", "副业"], mustNotContain: ["结果澄清完成", "行动计划"], canProceed: false),
                ]
            ),
            Scenario(
                name: "method plus income stays outcome-oriented",
                initialWish: "我想靠自媒体赚钱",
                steps: [
                    Step(input: "我想靠自媒体赚钱", mustContainAny: ["收入", "变现", "付费"], mustNotContain: ["内容定位", "稳定更新", "行动计划"], canProceed: false),
                ]
            ),
            Scenario(
                name: "pure method asks for desired outcome, not execution plan",
                initialWish: "我想做自媒体",
                steps: [
                    Step(input: "我想做自媒体", mustContainAny: ["收入", "影响力", "产品", "表达"], mustNotContain: ["内容定位", "稳定更新", "发布计划", "行动计划"], canProceed: false),
                ]
            ),
            Scenario(
                name: "vision word success must not converge",
                initialWish: "我想成功",
                steps: [
                    Step(input: "我想成功", mustContainAny: ["财富", "事业", "职业", "关系"], mustNotContain: ["结果澄清完成", "行动计划"], canProceed: false),
                ]
            ),
            Scenario(
                name: "specific product result can proceed",
                initialWish: "我要在90天内获得100个付费用户",
                steps: [
                    Step(input: "我要在90天内获得100个付费用户", mustContainAny: ["结果澄清完成", "验证目标"], mustNotContain: ["内容定位", "获客步骤", "执行清单"], canProceed: true),
                ]
            ),
            Scenario(
                name: "specific weight result can proceed",
                initialWish: "我要减到60kg",
                steps: [
                    Step(input: "我要减到60kg", mustContainAny: ["结果澄清完成", "验证目标", "60kg"], mustNotContain: ["饮食计划", "训练计划", "打卡"], canProceed: true),
                ]
            ),
            Scenario(
                name: "new goal resets old exam path",
                initialWish: "我要考研上岸",
                steps: [
                    Step(input: "我要考研上岸", mustContainAny: ["考研", "录取", "上岸"], mustNotContain: ["付费用户"], canProceed: false),
                    Step(input: "我要100个付费用户", mustContainAny: ["付费用户", "产品"], mustNotContain: ["考研", "国考", "省考"], canProceed: nil),
                ]
            ),
            Scenario(
                name: "correction keeps corrected exam target only",
                initialWish: "不是考公，是考研",
                steps: [
                    Step(input: "不是考公，是考研", mustContainAny: ["考研", "录取", "上岸"], mustNotContain: ["国考", "省考", "事业编"], canProceed: false),
                ]
            ),
            Scenario(
                name: "none of above enters free input and keeps domain",
                initialWish: "我想有钱",
                steps: [
                    Step(input: "我想有钱", mustContainAny: ["收入", "存款", "现金流"], mustNotContain: ["行动计划"], canProceed: false),
                    Step(input: "E", mustContainAny: ["一句话", "以上都不是"], mustNotContain: ["结果澄清完成", "人生方向"], canProceed: false),
                    Step(input: "我想先把月收入做到2万元", mustContainAny: ["2万", "收入", "结果澄清完成", "验证目标"], mustNotContain: ["人生方向", "行动计划"], canProceed: true),
                ]
            ),
        ]

        for scenario in scenarios {
            var prior: ResultClarificationLocalEngine.State?
            for (index, step) in scenario.steps.enumerated() {
                let outcome = ResultClarificationFiveLayerOrchestrator.turn(
                    userMessage: step.input,
                    initialWish: scenario.initialWish,
                    priorLocal: prior
                )
                let text = [
                    outcome.reply,
                    outcome.localState.title,
                    outcome.localState.subtitle,
                    outcome.localState.draftGoal,
                    outcome.localState.currentNode,
                    outcome.localState.pendingOptions.joined(separator: "\n"),
                    outcome.localState.judgmentBasis.joined(separator: "\n"),
                ].joined(separator: "\n")
                require(!outcome.reply.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(scenario.name) step \(index + 1): empty reply")
                if !step.mustContainAny.isEmpty {
                    require(
                        step.mustContainAny.contains { text.contains($0) },
                        "\(scenario.name) step \(index + 1): expected one of \(step.mustContainAny), got:\n\(text)"
                    )
                }
                for forbidden in step.mustNotContain {
                    require(!text.contains(forbidden), "\(scenario.name) step \(index + 1): forbidden \(forbidden), got:\n\(text)")
                }
                if let canProceed = step.canProceed {
                    require(
                        outcome.canProceedToValidation == canProceed,
                        "\(scenario.name) step \(index + 1): expected canProceed=\(canProceed), got \(outcome.canProceedToValidation), reply:\n\(outcome.reply)"
                    )
                }
                prior = outcome.localState
            }
        }

        print("PASS result clarification realworld flows")
    }
}
