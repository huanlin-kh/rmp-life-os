import Foundation

@main
enum ResultClarificationLocalEngineTests {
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

        func assertAbstractShellAsksSpecific(
            option: String,
            sourceLine: UInt = #line
        ) {
            let state = ResultClarificationLocalEngine.State(
                resultType: "愿望",
                subtitle: "我想成功",
                currentCategory: "人生方向",
                currentStage: "navigation",
                draftGoal: "成功",
                refinementStep: "vision.abstract",
                pendingOptions: [option, "获得副业收入", "获得理想工作", "获得稳定收入"],
                currentNode: "成功",
                selectedPath: ["成功"],
                judgmentBasis: ["回归：抽象壳候选不能自动猜具体结果"],
                isAbstract: true,
                goalType: "Vision"
            )
            let turn = ResultClarificationLocalEngine.turn(userMessage: "A", prior: state)
            require(
                turn.reply.contains("具体") || turn.reply.contains("现实结果") || turn.reply.contains("什么"),
                """
                expected abstract shell to ask for specific meaning at line \(sourceLine)
                option=\(option)
                reply=\(turn.reply)
                options=\(turn.state.pendingOptions)
                """
            )
            require(
                !turn.outputText.contains("奖项")
                    && !turn.outputText.contains("证书")
                    && !turn.outputText.contains("重新描述目标")
                    && !turn.outputText.contains("换一个方向")
                    && !turn.outputText.contains("进入自由输入"),
                """
                abstract shell should not jump to awards/certificates/system menus at line \(sourceLine)
                option=\(option)
                output=\(turn.outputText)
                options=\(turn.state.pendingOptions)
                """
            )
            let noMatch = ResultClarificationLocalEngine.turn(userMessage: "E", prior: turn.state)
            require(
                noMatch.reply.contains("一句话") && noMatch.state.pendingOptions.isEmpty,
                """
                expected E after abstract shell to request free input at line \(sourceLine)
                option=\(option)
                reply=\(noMatch.reply)
                options=\(noMatch.state.pendingOptions)
                """
            )
        }

        let exam = ResultClarificationLocalEngine.turn(
            userMessage: "我要考研上岸",
            prior: .init()
        )
        precondition(exam.state.currentCategory == "考试")
        precondition(!exam.outputText.contains("考公"))

        let cet4Pass = ResultClarificationLocalEngine.turn(
            userMessage: "我想考过四级",
            prior: .init()
        )
        require(
            cet4Pass.canProceedToValidation,
            """
            expected explicit exam pass goal to proceed to validation
            reply=\(cet4Pass.reply)
            output=\(cet4Pass.outputText)
            step=\(cet4Pass.state.refinementStep)
            """
        )
        require(
            cet4Pass.reply.contains("结果澄清完成") && !cet4Pass.reply.contains("请用一句话描述"),
            """
            explicit exam pass goal should not receive generic free-input prompt
            reply=\(cet4Pass.reply)
            """
        )

        let correction = ResultClarificationLocalEngine.turn(
            userMessage: "我要国奖不是校奖",
            prior: .init()
        )
        precondition(correction.state.currentCategory == "荣誉奖项")
        precondition(!correction.outputText.contains("校级奖学金"))

        let spokenCorrection = ResultClarificationLocalEngine.turn(
            userMessage: "不是减肥，我是想自由职业稳定接单",
            prior: .init()
        )
        require(
            spokenCorrection.resetOldPath,
            "expected spoken negative correction to reset old path"
        )
        require(
            spokenCorrection.state.currentCategory != "减肥",
            "expected spoken negative correction to leave excluded domain, got \(spokenCorrection.state.currentCategory)"
        )
        require(
            !spokenCorrection.outputText.contains("不是减肥"),
            "expected spoken negative correction output to use normalized goal, got \(spokenCorrection.outputText)"
        )
        require(
            spokenCorrection.outputText.contains("自由职业") || spokenCorrection.outputText.contains("稳定接单"),
            "expected spoken negative correction output to preserve corrected goal, got \(spokenCorrection.outputText)"
        )

        let first = ResultClarificationLocalEngine.turn(
            userMessage: "我要考公",
            prior: .init()
        )
        let reset = ResultClarificationLocalEngine.turn(
            userMessage: "我要100付费用户",
            prior: first.state
        )
        precondition(reset.resetOldPath)
        precondition(reset.state.currentCategory == "产品")
        precondition(!reset.outputText.contains("国考"))
        precondition(!reset.outputText.contains("省考"))

        let vision = ResultClarificationLocalEngine.turn(
            userMessage: "我想掌控命运",
            prior: .init()
        )
        require(
            vision.outputText.contains("E 都不是，我自己说"),
            """
            first recommendation screen must expose one-tap correction + free input
            output=\(vision.outputText)
            options=\(vision.state.pendingOptions)
            """
        )
        let visionCorrection = ResultClarificationLocalEngine.turn(
            userMessage: "E",
            prior: vision.state
        )
        require(
            visionCorrection.reply.contains("直接用一句话") && visionCorrection.state.pendingOptions.isEmpty,
            """
            E correction should enter free-input fallback
            reply=\(visionCorrection.reply)
            options=\(visionCorrection.state.pendingOptions)
            """
        )
        let visionFreeText = ResultClarificationLocalEngine.turn(
            userMessage: "我想改变命运",
            prior: vision.state
        )
        precondition(!visionFreeText.resetOldPath)
        precondition(!visionFreeText.reply.contains("检测到你换了目标"))
        precondition(!visionFreeText.state.pendingOptions.isEmpty)

        let success = ResultClarificationLocalEngine.State(
            resultType: "愿望",
            subtitle: "我想成功",
            currentCategory: "人生方向",
            currentStage: "navigation",
            draftGoal: "成功",
            refinementStep: "vision.success",
            pendingOptions: ["获得副业收入", "获得理想工作", "获得社会认可", "实现长期梦想"],
            currentNode: "成功",
            selectedPath: ["成功"],
            judgmentBasis: ["回归：模拟截图中的成功候选轮"],
            isAbstract: true,
            goalType: "Vision"
        )
        let longTermDream = ResultClarificationLocalEngine.turn(
            userMessage: "D",
            prior: success
        )
        require(
            longTermDream.reply.contains("长期梦想") && longTermDream.reply.contains("具体"),
            """
            expected long-term dream selection to ask what the dream is
            reply=\(longTermDream.reply)
            options=\(longTermDream.state.pendingOptions)
            """
        )
        require(
            !longTermDream.outputText.contains("奖项") && !longTermDream.outputText.contains("证书"),
            """
            long-term dream should not jump to awards/certificates
            output=\(longTermDream.outputText)
            options=\(longTermDream.state.pendingOptions)
            """
        )
        let longTermDreamNoMatch = ResultClarificationLocalEngine.turn(
            userMessage: "E",
            prior: longTermDream.state
        )
        require(
            longTermDreamNoMatch.reply.contains("一句话"),
            """
            expected free input prompt after long-term dream 以上都不是
            reply=\(longTermDreamNoMatch.reply)
            options=\(longTermDreamNoMatch.state.pendingOptions)
            """
        )
        assertAbstractShellAsksSpecific(option: "获得社会认可")
        assertAbstractShellAsksSpecific(option: "完成个人突破结果")
        assertAbstractShellAsksSpecific(option: "完成重要挑战")
        let rejectedAbstract = ResultClarificationLocalEngine.turn(
            userMessage: "不对，都不符合",
            prior: success
        )
        require(
            rejectedAbstract.reply.contains("一句话") && rejectedAbstract.state.pendingOptions.isEmpty,
            """
            expected explicit rejection to request free input instead of system menu
            reply=\(rejectedAbstract.reply)
            options=\(rejectedAbstract.state.pendingOptions)
            """
        )
        require(
            !rejectedAbstract.outputText.contains("我想重新描述目标")
                && !rejectedAbstract.outputText.contains("换一个同领域方向")
                && !rejectedAbstract.outputText.contains("进入自由输入"),
            """
            rejection should not show system fallback menu
            output=\(rejectedAbstract.outputText)
            """
        )

        let wealth = ResultClarificationLocalEngine.turn(
            userMessage: "我想有钱",
            prior: .init()
        )
        let wealthNoMatch = ResultClarificationLocalEngine.turn(
            userMessage: "E",
            prior: wealth.state
        )
        require(
            wealthNoMatch.reply.contains("一句话"),
            """
            expected free input prompt after 以上都不是
            wealthNoMatch.reply=\(wealthNoMatch.reply)
            wealthNoMatch.options=\(wealthNoMatch.state.pendingOptions)
            wealthNoMatch.step=\(wealthNoMatch.state.refinementStep)
            """
        )
        let wealthFreeText = ResultClarificationLocalEngine.turn(
            userMessage: "我想赚钱但是不知道做什么好",
            prior: wealthNoMatch.state
        )
        precondition(!wealthFreeText.resetOldPath)
        precondition(!wealthFreeText.reply.contains("检测到你换了目标"))
        precondition(wealthFreeText.state.currentCategory == "财富")
        require(
            wealthFreeText.outputText.contains("收入"),
            """
            expected wealth free text to keep income candidates
            wealthNoMatch.step=\(wealthNoMatch.state.refinementStep)
            wealthNoMatch.options=\(wealthNoMatch.state.pendingOptions)
            wealthNoMatch.basis=\(wealthNoMatch.state.judgmentBasis)
            wealthFreeText.reply=\(wealthFreeText.reply)
            wealthFreeText.options=\(wealthFreeText.state.pendingOptions)
            wealthFreeText.output=\(wealthFreeText.outputText)
            """
        )
        precondition(!wealthFreeText.outputText.contains("人生方向"))

        let moneyNoDirection = ResultClarificationLocalEngine.turn(
            userMessage: "我想赚钱但是不知道做什么好",
            prior: .init()
        )
        require(
            moneyNoDirection.state.currentCategory == "财富",
            "expected money/no-direction input to stay in wealth domain, got \(moneyNoDirection.state.currentCategory)"
        )
        require(
            moneyNoDirection.reply.contains("方向") || moneyNoDirection.reply.contains("路径") || moneyNoDirection.reply.contains("适合"),
            """
            expected money/no-direction reply to guide direction exploration
            reply=\(moneyNoDirection.reply)
            """
        )
        require(
            !moneyNoDirection.state.pendingOptions.contains("获得副业收入")
                && !moneyNoDirection.state.pendingOptions.contains("获得稳定收入")
                && !moneyNoDirection.state.pendingOptions.contains("获得第一笔收入")
                && !moneyNoDirection.state.pendingOptions.contains("增加月收入"),
            """
            expected money/no-direction options to avoid generic income-result menu
            options=\(moneyNoDirection.state.pendingOptions)
            reply=\(moneyNoDirection.reply)
            """
        )
        require(
            moneyNoDirection.state.pendingOptions.contains { $0.contains("主业") }
                && moneyNoDirection.state.pendingOptions.contains { $0.contains("副业") }
                && moneyNoDirection.state.pendingOptions.contains { $0.contains("技能") },
            """
            expected money/no-direction options to include practical earning direction branches
            options=\(moneyNoDirection.state.pendingOptions)
            """
        )
        let mainJobIncome = ResultClarificationLocalEngine.turn(
            userMessage: "A",
            prior: moneyNoDirection.state
        )
        require(
            mainJobIncome.state.currentCategory == "财富",
            "expected selected money direction to stay in wealth domain, got \(mainJobIncome.state.currentCategory)"
        )
        require(
            mainJobIncome.reply.contains("主业提收")
                && !mainJobIncome.outputText.contains("确定长期结果")
                && !mainJobIncome.outputText.contains("人生方向"),
            """
            expected selected money direction to continue into concrete earning results
            reply=\(mainJobIncome.reply)
            output=\(mainJobIncome.outputText)
            options=\(mainJobIncome.state.pendingOptions)
            """
        )

        let businessFear = ResultClarificationLocalEngine.turn(
            userMessage: "我想创业但害怕失败",
            prior: wealthFreeText.state
        )
        precondition(!businessFear.resetOldPath)
        precondition(businessFear.state.currentCategory == "财富" || businessFear.state.currentCategory == "事业")
        precondition(!businessFear.outputText.contains("情绪心理"))
        precondition(businessFear.outputText.contains("收入") || businessFear.outputText.contains("客户") || businessFear.outputText.contains("产品"))

        print("PASS result clarification local engine")
    }
}
