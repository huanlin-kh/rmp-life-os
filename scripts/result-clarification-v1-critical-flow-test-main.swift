import Foundation

@main
enum ResultClarificationV1CriticalFlowTests {
    static func main() {
        let root = URL(
            fileURLWithPath: ProcessInfo.processInfo.environment["RC_TEST_ROOT"]
                ?? FileManager.default.currentDirectoryPath
        )
        ResultClarificationCaseLibrary.configureDataDirectory(
            root.appendingPathComponent("mylifeos/mylifeos/Data")
        )

        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想发财",
            initialWish: "我想发财"
        )
        let targetOption = first.localState.pendingOptions.first { $0.contains("稳定现金流") }
            ?? first.localState.pendingOptions.first { $0.contains("第一桶金") }
        guard let option = targetOption,
              let index = first.localState.pendingOptions.firstIndex(of: option) else {
            preconditionFailure("首轮候选缺少财富 V1 结果：\(first.localState.pendingOptions)")
        }

        let tokens = ["A", "B", "C", "D"]
        precondition(index < tokens.count, "终点候选必须位于 A-D")
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: tokens[index],
            initialWish: "我想发财",
            priorLocal: first.localState
        )

        precondition(
            GoalClarificationStopGate.passesResultSentenceGate(currentNode: second.localState.currentNode),
            "选择后 currentNode 必须是 V1 标准结果：\(second.localState.currentNode)"
        )
        precondition(
            ResultClarificationGlobalRules.isAwaitingGoalConfirmation(
                stage: second.localState.currentStage,
                refinementStep: second.localState.refinementStep,
                pendingOptions: second.localState.pendingOptions
            ),
            "选择结果句后必须进入确认轮：\(second.localState.refinementStep) · \(second.localState.pendingOptions)"
        )
        precondition(!second.canProceedToValidation, "确认前不得进入验证目标")

        let third = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想发财",
            priorLocal: second.localState
        )
        precondition(third.canProceedToValidation, "用户确认后必须进入验证目标 AI")
        precondition(third.localState.pendingOptions.isEmpty, "确认后必须清空候选")

        let forbidden = ["重新描述目标", "换一个同领域方向", "返回上一步", "进入自由输入"]
        for marker in forbidden {
            precondition(!second.reply.contains(marker), "收敛后禁止出现兜底菜单：\(marker)")
        }

        for directResult in [
            "获得副业收入",
            "获得100用户",
            "被动收入覆盖生活费",
        ] {
            let direct = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: directResult,
                initialWish: directResult
            )
            precondition(
                direct.canProceedToValidation,
                "直接输入 V1 结果句必须立即收敛：\(directResult) → \(direct.reply)"
            )
            precondition(
                direct.localState.pendingOptions.isEmpty,
                "直接结果句不得再显示确认/澄清候选：\(directResult)"
            )
        }

        let bareAdmission = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我要录取",
            initialWish: "我要录取"
        )
        precondition(!bareAdmission.canProceedToValidation, "裸录取缺少对象，不得提前收敛")
        precondition(!bareAdmission.localState.pendingOptions.isEmpty, "裸录取必须继续澄清录取对象")

        print("PASS V1 critical flow · 发财 → V1 财富结果 → validation")

        let wealthFirst = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "有钱",
            initialWish: "有钱"
        )
        precondition(!wealthFirst.localState.pendingOptions.isEmpty, "有钱首轮必须给出候选")

        let cashflowOption = wealthFirst.localState.pendingOptions.first {
            $0.contains("稳定现金流")
        } ?? wealthFirst.localState.pendingOptions.first { $0.contains("稳定收入") }
        guard let wealthChoice = cashflowOption,
              let wealthIndex = wealthFirst.localState.pendingOptions.firstIndex(of: wealthChoice),
              wealthIndex < tokens.count else {
            preconditionFailure("有钱澄清缺少现金流类候选：\(wealthFirst.localState.pendingOptions)")
        }

        let wealthSecond = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: tokens[wealthIndex],
            initialWish: "有钱",
            priorLocal: wealthFirst.localState
        )
        precondition(
            ResultClarificationGlobalRules.isAwaitingGoalConfirmation(
                stage: wealthSecond.localState.currentStage,
                refinementStep: wealthSecond.localState.refinementStep,
                pendingOptions: wealthSecond.localState.pendingOptions
            ),
            "选择结果后必须进入确认轮"
        )

        let wealthReject = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "B",
            initialWish: "有钱",
            priorLocal: wealthSecond.localState
        )
        precondition(!wealthReject.canProceedToValidation, "用户选 B 调整时不得确认目标")
        precondition(
            !wealthReject.reply.contains("已确认结果"),
            "用户选 B 时禁止输出已确认：\(wealthReject.reply)"
        )
        precondition(
            wealthReject.reply.contains("调整") || !wealthReject.localState.pendingOptions.isEmpty,
            "用户选 B 后应进入调整/继续澄清：\(wealthReject.reply)"
        )

        print("PASS V1 critical flow · 有钱 → 确认 → B 调整（非误确认）")
    }
}
