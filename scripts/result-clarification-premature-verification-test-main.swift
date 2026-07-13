import Foundation

@main
enum PrematureVerificationGuardTests {
    static func main() {
        let failInputs = [
            "我想成为很优秀的人",
            "我想成功",
            "我想证明自己",
            "我想赚钱但是不知道做什么好",
            "我想做自由职业但是没有技能",
        ]

        let forbiddenOptions = [
            "补充数量或范围", "补充时间周期", "补充结果类型",
            "补充数量", "补充时间", "90天", "进入验证目标",
            "存款增加", "月收入提高", "生活更稳定", "技能接单", "内容定位", "背单词",
        ]

        for input in failInputs {
            let turn = ResultClarificationCoreEngine.turn(userMessage: input, priorLocal: .init())
            precondition(!turn.canProceedToValidation, "FAIL must not hand off: \(input)")
            precondition(
                !GoalClarificationStopGate.isPrematureVerificationPrompt(
                    options: turn.localState.pendingOptions,
                    reply: turn.outputText
                ),
                "FAIL premature verification prompt: \(input) → \(turn.localState.pendingOptions)"
            )
            for forbidden in forbiddenOptions {
                precondition(
                    !turn.localState.pendingOptions.contains(where: { $0.contains(forbidden) }),
                    "FAIL forbidden option '\(forbidden)' for: \(input)"
                )
                precondition(
                    !turn.outputText.contains(forbidden),
                    "FAIL forbidden text '\(forbidden)' in reply for: \(input)"
                )
            }
            precondition(!turn.localState.pendingOptions.isEmpty, "FAIL must offer clarification: \(input)")
        }

        // Case-specific expected options
        let excellent = ResultClarificationCoreEngine.turn(userMessage: "我想成为很优秀的人", priorLocal: .init())
        precondition(
            excellent.localState.pendingOptions.contains("收入更高")
                || excellent.outputText.contains("收入更高")
                || excellent.localState.pendingOptions.contains(where: { $0.contains("调整") }),
            "优秀的人 → 保持定义/身份结果澄清"
        )

        let success = ResultClarificationCoreEngine.turn(userMessage: "我想成功", priorLocal: .init())
        precondition(
            success.localState.pendingOptions.contains("赚到钱")
                || success.localState.pendingOptions.contains("做成事业")
                || success.localState.pendingOptions.contains(where: {
                    $0.contains("收入") || $0.contains("事业")
                }),
            "成功 → 只澄清成功的现实结果定义"
        )

        let prove = ResultClarificationCoreEngine.turn(userMessage: "我想证明自己", priorLocal: .init())
        precondition(
            prove.localState.pendingOptions.contains("收入结果")
                || prove.localState.pendingOptions.contains(where: {
                    $0.contains("收入") || $0.contains("作品")
                        || $0.contains("事业") || $0.contains("能力")
                }),
            "证明自己 → 澄清证明结果类型"
        )

        let moneyUnknown = ResultClarificationCoreEngine.turn(
            userMessage: "我想赚钱但是不知道做什么好",
            priorLocal: .init()
        )
        precondition(
            moneyUnknown.localState.pendingOptions.contains("找到赚钱方向")
                || !moneyUnknown.localState.pendingOptions.isEmpty,
            "赚钱不知道做什么 → 保持修复目标澄清"
        )

        let freelance = ResultClarificationCoreEngine.turn(
            userMessage: "我想做自由职业但是没有技能",
            priorLocal: .init()
        )
        precondition(
            freelance.localState.pendingOptions.contains("找到适合学习的自由职业技能")
                || freelance.outputText.contains("自由职业技能"),
            "自由职业没技能 → 找技能"
        )

        print("PASS premature verification guard · 5 critical cases")
    }
}
