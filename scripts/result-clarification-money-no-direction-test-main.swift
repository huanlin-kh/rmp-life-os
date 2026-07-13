import Foundation

@main
enum ResultClarificationMoneyNoDirectionTests {
    static func require(_ condition: @autoclosure () -> Bool, _ message: String) {
        if !condition() {
            fputs("\(message)\n", stderr)
            Foundation.exit(1)
        }
    }

    static func main() {
        ResultClarificationCaseLibrary.configureDataDirectory(
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("mylifeos/mylifeos/Data")
        )

        let inputs = [
            "我想赚钱但是不知道做什么好",
            "我想搞钱但没思路",
            "我想挣钱但是没有方向",
            "我想做副业但不知道做什么",
            "我想提高收入但没方向",
            "我想增加收入但是不知道选什么方向",
            "我想赚副业收入但不知道做啥",
            "想赚钱不知道选哪个方向",
        ]

        for input in inputs {
            let first = ResultClarificationLocalEngine.turn(
                userMessage: input,
                prior: .init()
            )

            require(first.state.currentCategory == "财富", "expected wealth domain for \(input), got \(first.state.currentCategory)")
            require(first.reply.contains("方向") || first.reply.contains("路径"), "expected direction-oriented reply for \(input), got \(first.reply)")
            require(
                first.state.pendingOptions == ["主业提收方向", "低风险副业方向", "技能变现方向", "小生意/产品方向"],
                "unexpected first options for \(input): \(first.state.pendingOptions)"
            )
            require(!first.outputText.contains("人生方向"), "should not enter life direction for \(input): \(first.outputText)")
            require(
                !first.state.pendingOptions.contains("获得副业收入")
                    && !first.state.pendingOptions.contains("获得稳定收入")
                    && !first.state.pendingOptions.contains("获得第一笔收入")
                    && !first.state.pendingOptions.contains("增加月收入"),
                "should not show generic income-result menu for \(input): \(first.state.pendingOptions)"
            )

            let second = ResultClarificationLocalEngine.turn(userMessage: "A", prior: first.state)
            require(second.state.currentCategory == "财富", "expected wealth domain after selection for \(input), got \(second.state.currentCategory)")
            require(second.reply.contains("主业提收"), "expected main-job income branch for \(input), got \(second.reply)")
            require(!second.outputText.contains("确定长期结果"), "should not fall back to life-direction candidates for \(input): \(second.outputText)")
            require(!second.outputText.contains("人生方向"), "should not mention life direction for \(input): \(second.outputText)")
        }

        let vagueWealth = ResultClarificationLocalEngine.turn(
            userMessage: "我想有钱",
            prior: .init()
        )
        let vagueWealthSelection = ResultClarificationLocalEngine.turn(
            userMessage: "A",
            prior: vagueWealth.state
        )
        require(
            !vagueWealthSelection.canProceedToValidation,
            "vague wealth selection should not proceed directly: \(vagueWealthSelection.reply)"
        )
        require(
            !vagueWealthSelection.reply.contains("结果澄清完成")
                && vagueWealthSelection.state.pendingOptions.count >= 2,
            "vague wealth selection should continue clarifying: \(vagueWealthSelection.reply)"
        )

        print("PASS result clarification money/no-direction")
    }
}
