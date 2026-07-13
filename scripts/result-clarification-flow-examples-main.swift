import Foundation

func runFlow(_ name: String, input: String, choices: [String]) {
    print("=== \(name) ===")
    var state = ResultClarificationLocalEngine.State()
    let wish = input
    let t0 = ResultClarificationLocalEngine.turn(userMessage: input, initialWish: wish, prior: state)
    print("R0 options:", t0.state.pendingOptions)
    state = t0.state
    for (i, c) in choices.enumerated() {
        let t = ResultClarificationLocalEngine.turn(userMessage: c, initialWish: wish, prior: state)
        print("R\(i + 1) choice=\(c) node=\(t.state.currentNode) path=\(t.state.selectedPath) round=\(t.state.roundCount)")
        print("  options:", t.state.pendingOptions)
        print("  draft:", t.state.draftGoal)
        print("  canProceed:", t.canProceedToValidation)
        if let fr = t.finalResult { print("  FINAL:", fr.finalResult) }
        let combined = t.outputText + t.state.pendingOptions.joined()
        let bad = ["明确未来一年", "90天方向验证", "人生主线", "英语口语", "英语阅读", "英语考试", "英语写作", "人生方向"]
        for b in bad where combined.contains(b) { print("  BAD:", b) }
        state = t.state
        if t.canProceedToValidation { break }
    }
    print()
}

func assertOptions(_ name: String, options: [String], mustContain: [String], mustNotContain: [String] = []) {
    let joined = options.joined(separator: "|")
    var ok = true
    for m in mustContain where !joined.contains(m) {
        print("FAIL \(name): missing \(m) in \(options)")
        ok = false
    }
    for m in mustNotContain where joined.contains(m) {
        print("FAIL \(name): polluted with \(m) in \(options)")
        ok = false
    }
    if ok { print("PASS \(name)") }
}

@main
enum FlowExamples {
    static func main() {
        let root = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? FileManager.default.currentDirectoryPath)
        ResultClarificationCaseLibrary.configureDataDirectory(root.appendingPathComponent("mylifeos/mylifeos/Data"))

        // 强制测试 1-5
        runFlow("T1自由职业", input: "我想做自由职业", choices: ["A"])
        var s = ResultClarificationLocalEngine.State()
        var t = ResultClarificationLocalEngine.turn(userMessage: "我想做自由职业", initialWish: "我想做自由职业", prior: s)
        t = ResultClarificationLocalEngine.turn(userMessage: "A", initialWish: "我想做自由职业", prior: t.state)
        assertOptions("T1", options: t.state.pendingOptions,
                      mustContain: ["设计接单", "编程接单", "写作接单", "翻译接单"],
                      mustNotContain: ["英语口语", "英语阅读"])

        runFlow("T2创业电商", input: "我想创业", choices: ["B"])
        s = .init()
        t = ResultClarificationLocalEngine.turn(userMessage: "我想创业", initialWish: "我想创业", prior: s)
        t = ResultClarificationLocalEngine.turn(userMessage: "B", initialWish: "我想创业", prior: t.state)
        assertOptions("T2", options: t.state.pendingOptions,
                      mustContain: ["服装电商", "数码电商", "家居电商", "食品电商"],
                      mustNotContain: ["人生主线", "未来一年"])

        runFlow("T3学英语工作", input: "我想学英语", choices: ["B"])
        s = .init()
        t = ResultClarificationLocalEngine.turn(userMessage: "我想学英语", initialWish: "我想学英语", prior: s)
        t = ResultClarificationLocalEngine.turn(userMessage: "B", initialWish: "我想学英语", prior: t.state)
        assertOptions("T3", options: t.state.pendingOptions,
                      mustContain: ["英文面试", "英文邮件", "英文会议", "英文汇报"])

        runFlow("T4不知道创业", input: "我想创业", choices: ["不知道"])
        s = .init()
        t = ResultClarificationLocalEngine.turn(userMessage: "我想创业", initialWish: "我想创业", prior: s)
        t = ResultClarificationLocalEngine.turn(userMessage: "不知道", initialWish: "我想创业", prior: t.state)
        assertOptions("T4", options: t.state.pendingOptions,
                      mustContain: ["我不知道选哪种创业方向", "我想重新描述目标"],
                      mustNotContain: ["人生方向", "90天方向验证"])

        runFlow("T5付费用户", input: "我要100个付费用户", choices: ["A"])
        s = .init()
        t = ResultClarificationLocalEngine.turn(userMessage: "我要100个付费用户", initialWish: "我要100个付费用户", prior: s)
        t = ResultClarificationLocalEngine.turn(userMessage: "A", initialWish: "我要100个付费用户", prior: t.state)
        print("T5 canProceed:", t.canProceedToValidation, "final:", t.finalResult?.finalResult ?? t.state.draftGoal)

        // 回归示例
        runFlow("考公", input: "我想考公", choices: ["B", "A", "A"])
        runFlow("考证", input: "我想考证", choices: ["A", "B"])
        runFlow("委屈", input: "我不想总是委屈自己", choices: ["A", "B", "A"])
    }
}
