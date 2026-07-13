import Foundation

@main
enum ResultClarificationGoalSessionManagerTests {
    static func main() {
        let root = URL(
            fileURLWithPath: ProcessInfo.processInfo.environment["RC_TEST_ROOT"]
                ?? FileManager.default.currentDirectoryPath
        )
        ResultClarificationCaseLibrary.configureDataDirectory(
            root.appendingPathComponent("mylifeos/mylifeos/Data")
        )

        assertVisionMoneyRefinementDoesNotTriggerGoalSwitch()
        assertLiposuctionRefinesBeautyGoalWithoutSwitch()
        assertDomainResolution()
        assertAssetObjectGoalsUseWealthSpecificClarification()
        assertDomainLockOnFirstTurn()
        assertSameNormalizedGoalDoesNotSwitchOrReset()
        assertGoalSwitchPromptMidFlow()
        assertRepeatedSameGoalDoesNotTriggerSwitch()
        assertSameDomainGoalAfterConfirmClearsPreviousResult()
        assertSpecificMoneyAmountOverridesGenericWealthCandidate()
        assertAbandonSwitchResetsContext()
        assertGoalSwitchDuringConfirmPausesOldFlow()
        assertSwitchFromConfirmToWealthFreedomClarifies()
        assertPendingSwitchNewGoalInputDirectlyClarifiesAppearance()
        assertConcreteGoalSwitchesNeverUseAbstractTemplates()
        assertOutputReviewBlocksAbstractTemplatesForConcreteGoals()
        assertMetaConfirmationTemplatesAreBlocked()
        assertIdentityShellsAskConcreteResultsInsteadOfConfirmation()
        assertPendingGoalUpdatesWhileAwaitingChoice()
        assertWealthFreedomSelectionAdvancesToConfirmation()
        assertWeakWeightResultBlockedFromConfirm()
        assertWeightLossConfirmAdvancesToValidation()
        assertCandidateAuditorBlocksCrossDomain()
        assertSessionAuditorBlocksPollution()
        assertConvergeDomainPreCheck()

        print("PASS Goal Session Manager · domain lock · switch · dedup · audit · confirm pause · pending refresh · weak result")
    }

    private static func assertWealthFreedomSelectionAdvancesToConfirmation() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想财富自由",
            initialWish: "我想财富自由"
        )
        precondition(
            first.localState.pendingOptions.contains("获得收入")
                || first.localState.pendingOptions.contains("增加收入"),
            "财富自由首轮应进入财富结果选择：\(first.localState.pendingOptions)"
        )

        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想财富自由",
            priorLocal: first.localState
        )
        precondition(
            second.localState.lastUserChoice.contains("收入"),
            "选择 A 后必须写入 currentResult/lastUserChoice，实际：\(second.localState.lastUserChoice)"
        )
        precondition(
            second.canProceedToValidation || second.localState.currentStage == "confirm",
            "选择结果后必须推进到确认/验证目标，不得继续停留选择态：stage=\(second.localState.currentStage), options=\(second.localState.pendingOptions), reply=\(second.reply)"
        )
        precondition(
            second.localState.pendingOptions.isEmpty,
            "确认结果后必须退出当前问题，不得重复展示候选：\(second.localState.pendingOptions)"
        )

        let third = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想财富自由",
            priorLocal: second.localState
        )
        precondition(
            third.canProceedToValidation || third.localState.currentStage == "confirm",
            "已确认后再次输入 A 应保持幂等确认，不得回到选择态：stage=\(third.localState.currentStage), options=\(third.localState.pendingOptions)"
        )
        precondition(
            third.localState.pendingOptions.isEmpty,
            "已确认后不得重新问同一组选项：\(third.localState.pendingOptions)"
        )
    }

    private static func assertPendingGoalUpdatesWhileAwaitingChoice() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变成自律的人",
            initialWish: "我想变成自律的人"
        )
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想变成自律的人",
            priorLocal: first.localState
        )
        let switchPrompt = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变成能够吃苦的人",
            initialWish: "我想变成自律的人",
            priorLocal: second.localState
        )
        precondition(switchPrompt.localState.pendingGoalSwitch, "应进入切换确认态")
        precondition(
            switchPrompt.reply.contains("能够吃苦"),
            "首次切换应展示第一次新目标"
        )

        let updated = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想财富自由",
            initialWish: "我想变成自律的人",
            priorLocal: switchPrompt.localState
        )
        precondition(updated.localState.pendingGoalSwitch, "切换确认态应保持")
        precondition(updated.reply.contains("最新目标"), "更新后应展示最新目标文案")
        precondition(updated.reply.contains("财富自由"), "pendingNewGoal 应更新为财富自由")
        precondition(
            !updated.reply.contains("能够吃苦"),
            "不应重复旧 pendingNewGoal：\(updated.reply)"
        )
        precondition(
            updated.localState.goalSession.pendingSwitch?.newInput.contains("财富自由") == true,
            "pendingSwitch.newInput 应持久化为最新目标"
        )

        let updatedAgain = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱但是不知道做什么",
            initialWish: "我想变成自律的人",
            priorLocal: updated.localState
        )
        precondition(
            updatedAgain.localState.goalSession.pendingSwitch?.newInput.contains("财富自由") == true,
            "同一财富目标不得污染 pendingNewGoal：\(updatedAgain.reply)"
        )
        precondition(
            updatedAgain.localState.goalSession.pendingSwitch?.updateCount == 2,
            "同一财富目标重复表达不得累计 updateCount"
        )

        let directSwitch = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "改成我想赚钱但是不知道做什么",
            initialWish: "我想变成自律的人",
            priorLocal: updated.localState
        )
        precondition(directSwitch.resetOldPath, "明确切换指令应直接切换")
        precondition(
            directSwitch.localState.subtitle.contains("赚钱") || directSwitch.localState.currentNode.contains("赚钱"),
            "直接切换后应进入新目标澄清"
        )
        precondition(directSwitch.localState.pendingGoalSwitch == false, "切换完成后应退出 pending 态")
    }

    private static func assertGoalSwitchDuringConfirmPausesOldFlow() {
        var prior = ResultClarificationLocalEngine.State()
        prior.subtitle = "减肥但是坚持不下来"
        prior.currentStage = "confirm"
        prior.draftGoal = "达到目标体重"
        prior.title = "达到目标体重"
        prior.currentNode = "达到目标体重"
        prior.pendingOptions = ["是", "调整"]
        prior.selectedPath = ["减肥但是坚持不下来", "达到目标体重"]
        prior.roundCount = 2
        prior.lockedDomainId = "health_management"
        prior.lockedDomainDisplay = "健康管理"
        var session = ResultClarificationGoalSessionManager.freshSession(for: prior.subtitle)
        session.currentDomainId = "health_management"
        session.currentDomain = "健康管理"
        session.currentGoal = prior.subtitle
        session.currentResult = "达到目标体重"
        session.status = .confirming
        prior.goalSession = session

        let switchTurn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想改变命运",
            initialWish: prior.subtitle,
            priorLocal: prior
        )
        precondition(switchTurn.localState.pendingGoalSwitch, "确认阶段新目标应触发切换确认")
        precondition(switchTurn.reply.contains("你正在确认旧目标"), "应提示正在确认旧目标")
        precondition(switchTurn.reply.contains("达到目标体重"), "应展示旧目标锚点")
        precondition(switchTurn.reply.contains("改变命运"), "应展示新目标输入")
        precondition(!switchTurn.reply.contains("我理解你的目标结果是"), "切换确认前禁止继续旧目标确认")
        precondition(switchTurn.localState.goalSession.pendingSwitch != nil, "pendingSwitch 应持久化")
    }

    private static func assertSwitchFromConfirmToWealthFreedomClarifies() {
        var prior = ResultClarificationLocalEngine.State()
        prior.subtitle = "创业但是不知道做什么好"
        prior.currentStage = "confirm"
        prior.draftGoal = "减重10斤"
        prior.title = "减重10斤"
        prior.currentNode = "减重10斤"
        prior.pendingOptions = ["是", "调整"]
        prior.selectedPath = ["创业但是不知道做什么好", "减重10斤"]
        prior.roundCount = 2
        prior.lockedDomainId = "health_management"
        prior.lockedDomainDisplay = "健康管理"
        var session = ResultClarificationGoalSessionManager.freshSession(for: prior.subtitle)
        session.currentDomainId = "health_management"
        session.currentDomain = "健康管理"
        session.currentGoal = prior.subtitle
        session.currentResult = "减重10斤"
        session.status = .confirming
        prior.goalSession = session

        let switchPrompt = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想财富自由",
            initialWish: "创业但是不知道做什么好",
            priorLocal: prior
        )
        precondition(switchPrompt.localState.pendingGoalSwitch, "确认阶段输入新目标应触发切换确认")
        precondition(switchPrompt.reply.contains("财富自由"), "应展示新目标")

        let switched = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "B",
            initialWish: "创业但是不知道做什么好",
            priorLocal: switchPrompt.localState
        )
        precondition(switched.resetOldPath, "切换后应重置旧路径")
        precondition(!switched.localState.pendingGoalSwitch, "切换完成后应退出 pending 态")
        precondition(
            switched.reply.contains("财富自由"),
            "切换后应围绕新目标追问，实际：\(switched.reply)"
        )
        precondition(
            !switched.reply.contains("我想重新描述目标"),
            "切换后禁止落入兜底菜单：\(switched.reply)"
        )
        precondition(
            !switched.reply.contains("创业但是不知道做什么好，"),
            "切换后 currentNode 不得污染旧目标：\(switched.localState.currentNode)"
        )
        precondition(
            switched.localState.pendingOptions.count >= 2,
            "切换后应给出结果候选：\(switched.localState.pendingOptions)"
        )
        precondition(
            switched.localState.lockedDomainId == "wealth_freedom"
                || switched.localState.pendingOptions.joined(separator: " ").contains("被动收入")
                || switched.localState.pendingOptions.joined(separator: " ").contains("副业"),
            "财富自由应进入财富结果候选：domain=\(switched.localState.lockedDomainId), options=\(switched.localState.pendingOptions)"
        )
    }

    private static func assertVisionMoneyRefinementDoesNotTriggerGoalSwitch() {
        var session = ResultClarificationGoalSessionManager.freshSession(for: "我想改变命运")
        session.currentDomainId = "life_direction"
        session.currentDomain = "人生方向"
        session.currentGoal = "我想改变命运"

        let detection = ResultClarificationGoalSessionManager.detectGoalSwitch(
            message: "我想有很多钱",
            session: session,
            hasActiveFlow: true,
            currentStage: "clarify"
        )

        precondition(
            detection.kind == .none,
            "改变命运下的财富细化属于同一愿景澄清，不应触发目标切换：\(detection)"
        )
    }

    private static func assertPendingSwitchNewGoalInputDirectlyClarifiesAppearance() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想成功",
            initialWish: "我想成功"
        )
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想成功",
            priorLocal: first.localState
        )
        let switchPrompt = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想成功",
            priorLocal: second.localState
        )
        precondition(switchPrompt.localState.pendingGoalSwitch, "跨领域新目标应先进入切换确认")

        let clarified = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想成功",
            priorLocal: switchPrompt.localState
        )
        let joinedOptions = clarified.localState.pendingOptions.joined(separator: " ")
        precondition(clarified.resetOldPath, "切换确认态再次输入明确新目标，应直接切换并清空旧路径")
        precondition(!clarified.localState.pendingGoalSwitch, "直接切换后不得停留在切换菜单")
        precondition(
            clarified.localState.lockedDomainId == "appearance",
            "新目标应锁定形象提升，实际：\(clarified.localState.lockedDomainId)"
        )
        precondition(
            clarified.reply.contains("变美") && (joinedOptions.contains("皮肤") || joinedOptions.contains("穿搭") || joinedOptions.contains("形象") || joinedOptions.contains("塑形")),
            "切换后必须围绕变美具体追问，reply=\(clarified.reply), options=\(clarified.localState.pendingOptions)"
        )
        precondition(
            !clarified.reply.contains("你更接近以下哪个结果")
                && !joinedOptions.contains("确定长期结果")
                && !joinedOptions.contains("完成转型结果")
                && !joinedOptions.contains("做出重要选择"),
            "切换后禁止出现通用模板套话，reply=\(clarified.reply), options=\(clarified.localState.pendingOptions)"
        )
    }

    private static func assertLiposuctionRefinesBeautyGoalWithoutSwitch() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想变美"
        )
        let refined = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想吸脂",
            initialWish: "我想变美",
            priorLocal: first.localState
        )
        let corpus = [
            refined.reply,
            refined.localState.currentNode,
            refined.localState.pendingOptions.joined(separator: " "),
        ].joined(separator: "\n")

        precondition(!refined.localState.pendingGoalSwitch, "吸脂属于变美细化，不应触发切换目标：\(corpus)")
        precondition(!corpus.contains("你似乎正在切换目标"), "吸脂不应展示切换目标提示：\(corpus)")
        precondition(
            refined.localState.lockedDomainId == "appearance"
                || corpus.contains("吸脂")
                || corpus.contains("塑形")
                || corpus.contains("体脂"),
            "吸脂应继续围绕变美/形象结果澄清：domain=\(refined.localState.lockedDomainId), \(corpus)"
        )
    }

    private static func assertConcreteGoalSwitchesNeverUseAbstractTemplates() {
        let scenarios: [(old: String, oldChoice: String, newGoal: String, expectedDomain: String, expectedToken: String)] = [
            ("我想成功", "A", "我想变美", "appearance", "皮肤"),
            ("我想赚钱", "A", "我想找对象", "dating", "伴侣"),
            ("我想变美", "A", "我想赚钱", "wealth_income", "收入"),
            ("我想减肥", "A", "我想考六级", "exam_certification", "六级"),
            ("我想找工作", "A", "我想变好看", "appearance", "形象"),
        ]

        for scenario in scenarios {
            let first = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: scenario.old,
                initialWish: scenario.old
            )
            let second = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: scenario.oldChoice,
                initialWish: scenario.old,
                priorLocal: first.localState
            )
            let switchPrompt = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: scenario.newGoal,
                initialWish: scenario.old,
                priorLocal: second.localState
            )
            let switched = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: scenario.newGoal,
                initialWish: scenario.old,
                priorLocal: switchPrompt.localState
            )
            assertNoAbstractTemplateLeakage(switched, label: "\(scenario.old) → \(scenario.newGoal)")
            precondition(
                switched.localState.lockedDomainId == scenario.expectedDomain
                    || switched.localState.pendingOptions.joined(separator: " ").contains(scenario.expectedToken),
                "切换后应围绕新目标领域，不得残留旧领域或抽象模板：\(scenario), domain=\(switched.localState.lockedDomainId), reply=\(switched.reply), options=\(switched.localState.pendingOptions)"
            )
        }
    }

    private static func assertOutputReviewBlocksAbstractTemplatesForConcreteGoals() {
        var state = ResultClarificationLocalEngine.State()
        state.subtitle = "我想变美"
        state.currentNode = "变美"
        state.currentStage = "clarify"
        state.pendingOptions = ["确定长期结果", "做出重要选择", "完成转型结果", "确定职业结果"]
        state.lockedDomainId = "appearance"
        state.lockedDomainDisplay = "形象提升"
        state.goalSession = ResultClarificationGoalSessionManager.freshSession(for: "我想变美")
        state.goalSession.currentDomainId = "appearance"
        state.goalSession.currentDomain = "形象提升"

        let report = ResultClarificationOutputReviewEngine.quickAudit(
            currentInput: "我想变美",
            reply: "你更接近以下哪个结果？\nA 确定长期结果\nB 做出重要选择\nC 完成转型结果\nD 确定职业结果\nE 以上都不是",
            options: state.pendingOptions,
            canProceedToValidation: false,
            draftGoal: "",
            localState: state,
            initialWish: "我想变美"
        )
        precondition(
            !report.passed && report.failures.joined(separator: " ").contains("抽象模板"),
            "具体目标输出抽象模板必须被输出审查器拦截：\(report.jsonString())"
        )
    }

    private static func assertMetaConfirmationTemplatesAreBlocked() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我要做自媒体",
            initialWish: "我要做自媒体"
        )
        let firstCorpus = "\(first.reply)\n\(first.localState.pendingOptions.joined(separator: "\n"))"
        precondition(
            !firstCorpus.contains("确认粉丝增长结果")
                && !firstCorpus.contains("确认内容收入结果")
                && !firstCorpus.contains("确认作品发布结果")
                && !firstCorpus.contains("确认商业合作结果"),
            "自媒体首轮不得输出确认类模板：\(first.reply), options=\(first.localState.pendingOptions)"
        )
        precondition(
            first.localState.pendingOptions.contains("获得1000粉丝")
                || first.localState.pendingOptions.contains("获得第一笔内容收入")
                || first.localState.pendingOptions.contains("获得广告合作"),
            "自媒体首轮应输出真实可选结果：\(first.localState.pendingOptions)"
        )

        var state = ResultClarificationLocalEngine.State()
        state.subtitle = "我要做自媒体"
        state.currentNode = "通过自媒体获得确认商业合作结果"
        state.currentStage = "clarify"
        state.pendingOptions = []
        state.lockedDomainId = "self_media"
        state.lockedDomainDisplay = "自媒体"
        state.goalSession = ResultClarificationGoalSessionManager.freshSession(for: "我要做自媒体")
        state.goalSession.currentDomainId = "self_media"
        state.goalSession.currentDomain = "自媒体"

        let report = ResultClarificationOutputReviewEngine.quickAudit(
            currentInput: "D",
            reply: "结果澄清完成。我理解你的目标是：通过自媒体获得确认商业合作结果",
            options: [],
            canProceedToValidation: true,
            draftGoal: "通过自媒体获得确认商业合作结果",
            localState: state,
            initialWish: "我要做自媒体"
        )
        precondition(
            !report.passed && report.failures.joined(separator: " ").contains("确认类模板"),
            "确认类模板收敛必须被输出审查器拦截：\(report.jsonString())"
        )
        precondition(
            !GoalClarificationStopGate.passesResultSentenceGate(currentNode: "通过自媒体获得确认商业合作结果"),
            "确认类模板不得通过结果句门槛"
        )
    }

    private static func assertIdentityShellsAskConcreteResultsInsteadOfConfirmation() {
        let inputs = [
            "我想成为有魅力的人",
            "我要成为项目负责人",
            "我想成为学霸",
            "我想成为可靠的人",
            "我想开咖啡店",
            "我想成为健身教练",
            "我想成为律师",
        ]
        for input in inputs {
            let first = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: input,
                initialWish: input
            )
            let corpus = [
                first.reply,
                first.localState.pendingOptions.joined(separator: " "),
                first.localState.currentNode,
            ].joined(separator: " ")
            precondition(
                !first.localState.pendingOptions.contains("是，这就是我的目标")
                    && !first.localState.pendingOptions.contains("不是，我想调整")
                    && !corpus.contains("这个目标通常包含")
                    && !corpus.contains("请确认："),
                "身份/人格壳目标不得进入 A是/B调整确认：\(input) -> \(first.reply)"
            )
            precondition(
                first.localState.pendingOptions.count >= 2,
                "身份/人格壳目标必须追问具体结果候选：\(input)"
            )
            precondition(
                corpus.contains("具体") || corpus.contains("可验证") || corpus.contains("成为之后")
                    || first.localState.pendingOptions.contains(where: { $0.contains("获得") || $0.contains("完成") || $0.contains("改善") || $0.contains("减少") }),
                "身份/人格壳目标应追问具体可验证结果：\(input) -> \(first.reply)"
            )
        }
    }

    private static func assertNoAbstractTemplateLeakage(
        _ turn: ResultClarificationFiveLayerOrchestrator.TurnOutcome,
        label: String
    ) {
        let corpus = "\(turn.reply)\n\(turn.localState.pendingOptions.joined(separator: "\n"))"
        let banned = [
            "你更接近以下哪个结果",
            "确定长期结果",
            "明确未来一年主线",
            "做出重要选择",
            "完成转型结果",
            "确定3个优先目标",
            "实现长期梦想",
            "获得公开演讲机会",
        ]
        let hits = banned.filter { corpus.contains($0) }
        precondition(hits.isEmpty, "\(label) 不得输出抽象模板，命中：\(hits)，reply=\(turn.reply), options=\(turn.localState.pendingOptions)")
    }

    private static func assertWeightLossConfirmAdvancesToValidation() {
        var turn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "减肥",
            initialWish: "减肥"
        )

        let weightChoice = letter(forOptionContaining: "减重", in: turn.localState.pendingOptions) ?? "A"
        turn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: weightChoice,
            initialWish: "减肥",
            priorLocal: turn.localState
        )

        turn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "减肥",
            priorLocal: turn.localState
        )
        precondition(
            turn.localState.currentNode.contains("减重") || turn.localState.draftGoal.contains("减重"),
            "选择具体斤数后应锁定结果句，实际 node=\(turn.localState.currentNode)"
        )

        turn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "减肥",
            priorLocal: turn.localState
        )
        precondition(
            turn.canProceedToValidation,
            "确认后应进入验证目标，不得继续追问：stage=\(turn.localState.currentStage), options=\(turn.localState.pendingOptions), reply=\(turn.reply)"
        )
        precondition(
            turn.localState.pendingOptions.isEmpty,
            "确认后不得再展示候选菜单：\(turn.localState.pendingOptions)"
        )
        precondition(
            !turn.reply.contains("确定3个优先目标")
                && !turn.reply.contains("完成价值观排序")
                && !turn.reply.contains("确定职业结果"),
            "确认后禁止回退到人生方向候选：\(turn.reply)"
        )
        precondition(
            turn.localState.lockedDomainId == "health_management",
            "减重结果应锁定健康管理领域，实际：\(turn.localState.lockedDomainId)"
        )
    }

    private static func assertWeakWeightResultBlockedFromConfirm() {
        precondition(
            !GoalClarificationStopGate.passesResultSentenceGate(currentNode: "达到目标体重"),
            "达到目标体重 应为弱结果句"
        )
        let audit = ResultClarificationGoalSessionManager.passesConfirmConvergenceCheck(
            resultSentence: "达到目标体重"
        )
        precondition(!audit.isClean, "弱结果句禁止进入确认弹窗")
        precondition(audit.code == "WEAK_RESULT", "应为 WEAK_RESULT")

        let plan = ResultClarificationResultCandidateGenerator.generate(
            currentNode: "达到目标体重",
            context: .init(
                currentDomain: "减肥",
                currentNode: "达到目标体重",
                confirmedPath: ["减肥但是坚持不下来"],
                lastUserChoice: "",
                lastOptions: [],
                initialWish: "减肥但是坚持不下来",
                lastSelection: ""
            )
        )
        precondition(plan != nil, "弱体重结果应生成具体候选")
        precondition(
            plan?.options.contains("减重5斤") == true || plan?.options.contains("减重10斤") == true,
            "应提供具体体重候选：\(plan?.options ?? [])"
        )
    }

    private static func assertDomainResolution() {
        let wealth = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: "我想暴富")
        precondition(wealth.id == "wealth_income", "暴富应识别为财富收入，实际：\(wealth.id)")

        let beauty = ResultClarificationPrimaryDomainLibrary.resolveDomain(userInput: "我想变美")
        precondition(beauty.id == "appearance", "变美应识别为形象提升，实际：\(beauty.id)")
    }

    private static func assertAssetObjectGoalsUseWealthSpecificClarification() {
        let scenarios = [
            "我想有别墅和轿车",
            "我想有房子和车",
            "我想买豪宅和豪车",
        ]

        for input in scenarios {
            let turn = ResultClarificationFiveLayerOrchestrator.turn(
                userMessage: input,
                initialWish: input
            )
            let corpus = [
                turn.reply,
                turn.localState.currentNode,
                turn.localState.draftGoal,
                turn.localState.pendingOptions.joined(separator: " "),
            ].joined(separator: " ")

            precondition(
                turn.localState.lockedDomainId == "wealth_income"
                    || turn.localState.lockedDomainId == "wealth_freedom",
                "资产目标应锁定财富/资产领域，不得落到人生方向：input=\(input), domain=\(turn.localState.lockedDomainId), corpus=\(corpus)"
            )
            precondition(
                turn.localState.pendingOptions.count >= 2,
                "资产目标必须继续具体化资产口径/金额/时间：input=\(input), options=\(turn.localState.pendingOptions), reply=\(turn.reply)"
            )
            precondition(
                corpus.contains("别墅") || corpus.contains("房") || corpus.contains("车") || corpus.contains("资产"),
                "资产目标回复必须保留用户资产对象或资产语义：input=\(input), corpus=\(corpus)"
            )
            precondition(
                !corpus.contains("找到明确人生方向"),
                "资产目标不得回答接近找到明确人生方向：input=\(input), corpus=\(corpus)"
            )
        }
    }

    private static func assertDomainLockOnFirstTurn() {
        let turn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱",
            initialWish: "我想赚钱"
        )
        precondition(
            turn.localState.lockedDomainId == "wealth_income",
            "首轮应锁定 wealth_income，实际：\(turn.localState.lockedDomainId)"
        )
        precondition(
            turn.localState.goalSession.currentDomain == "财富收入",
            "GoalSession 领域应为财富收入"
        )
    }

    private static func assertSameNormalizedGoalDoesNotSwitchOrReset() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱",
            initialWish: "我想赚钱"
        )
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱但是不知道做什么",
            initialWish: "我想赚钱",
            priorLocal: first.localState
        )
        precondition(!second.localState.pendingGoalSwitch, "同一 normalizedGoal 不得触发切换弹窗")
        precondition(!second.resetOldPath, "同一 normalizedGoal 不得清空旧路径")
        precondition(
            second.localState.lockedDomainId == "wealth_income",
            "同一目标继续澄清时必须保持财富领域锁定"
        )

        let third = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想财富自由",
            initialWish: "我想赚钱",
            priorLocal: second.localState
        )
        precondition(!third.localState.pendingGoalSwitch, "财富自由应归一为赚钱，不得重复弹窗")
        precondition(!third.resetOldPath, "同一 Goal Identity 不得重置状态")

        let switchTurn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想赚钱",
            priorLocal: third.localState
        )
        precondition(switchTurn.localState.pendingGoalSwitch, "赚钱 → 变美 才允许触发目标切换")
    }

    private static func assertGoalSwitchPromptMidFlow() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱",
            initialWish: "我想赚钱"
        )
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想赚钱",
            priorLocal: first.localState
        )
        precondition(second.localState.lockedDomainId == "wealth_income", "选择后领域不得漂移")

        let third = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想赚钱",
            priorLocal: second.localState
        )
        precondition(third.localState.pendingGoalSwitch, "跨领域输入应触发切换确认")
        precondition(third.reply.contains("切换目标"), "应展示目标切换提示")
        precondition(
            third.localState.pendingOptions.contains("继续当前目标"),
            "切换菜单应包含继续当前目标"
        )
        precondition(
            !third.reply.contains("减脂塑形") || third.localState.pendingGoalSwitch,
            "切换确认前不得直接展示新领域候选"
        )
    }

    private static func assertRepeatedSameGoalDoesNotTriggerSwitch() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱但是不知道做什么",
            initialWish: "我想赚钱但是不知道做什么"
        )
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想赚钱但是不知道做什么",
            priorLocal: first.localState
        )

        let repeatedShort = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱",
            initialWish: "我想赚钱但是不知道做什么",
            priorLocal: second.localState
        )
        precondition(
            !repeatedShort.localState.pendingGoalSwitch,
            "同一财富目标的缩写表达不得触发切换：\(repeatedShort.reply)"
        )
        precondition(
            repeatedShort.localState.lockedDomainId == "wealth_income",
            "重复目标后仍应锁定财富领域，实际：\(repeatedShort.localState.lockedDomainId)"
        )

        let repeatedSynonym = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想暴富",
            initialWish: "我想赚钱但是不知道做什么",
            priorLocal: repeatedShort.localState
        )
        precondition(
            !repeatedSynonym.localState.pendingGoalSwitch,
            "同一财富目标的同义表达不得触发切换：\(repeatedSynonym.reply)"
        )

        let changedDomain = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想赚钱但是不知道做什么",
            priorLocal: repeatedSynonym.localState
        )
        precondition(
            changedDomain.localState.pendingGoalSwitch,
            "跨领域目标变化仍必须触发切换确认"
        )
    }

    private static func assertSameDomainGoalAfterConfirmClearsPreviousResult() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱",
            initialWish: "我想赚钱"
        )
        let cashflowLetter = letter(forOptionContaining: "稳定现金流", in: first.localState.pendingOptions) ?? "D"
        let confirmed = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: cashflowLetter,
            initialWish: "我想赚钱",
            priorLocal: first.localState
        )
        precondition(
            confirmed.localState.currentStage == "confirm"
                || confirmed.canProceedToValidation
                || confirmed.localState.currentResultSentence.contains("稳定现金流"),
            "测试前置：应先进入稳定现金流确认态，实际：stage=\(confirmed.localState.currentStage), result=\(confirmed.localState.currentResultSentence), reply=\(confirmed.reply)"
        )

        let restarted = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚很多钱",
            initialWish: "我想赚钱",
            priorLocal: confirmed.localState
        )
        let corpus = [
            restarted.reply,
            restarted.localState.currentNode,
            restarted.localState.draftGoal,
            restarted.localState.currentResultSentence,
            restarted.localState.selectedPath.joined(separator: " "),
        ].joined(separator: "\n")

        precondition(!restarted.localState.pendingGoalSwitch, "同领域新表达不应弹跨目标切换：\(corpus)")
        precondition(
            restarted.resetOldPath,
            "确认态输入新的同领域目标应清空旧确认路径"
        )
        precondition(
            !restarted.canProceedToValidation && restarted.localState.currentStage == "clarify",
            "确认态新目标应回到澄清态，不得继续沿旧结果验证：\(corpus)"
        )
        precondition(
            restarted.localState.currentResultSentence.isEmpty
                && restarted.localState.goalSession.currentResult == nil,
            "旧 currentResult 必须清空，避免与新目标拼接：\(corpus)"
        )
        precondition(
            corpus.contains("赚很多钱") || corpus.contains("赚钱") || corpus.contains("收入"),
            "新一轮应围绕最新财富表达澄清：\(corpus)"
        )
    }

    private static func assertSpecificMoneyAmountOverridesGenericWealthCandidate() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想成功",
            initialWish: "我想成功"
        )
        let unsure = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我不知道",
            initialWish: "我想成功",
            priorLocal: first.localState
        )
        let specific = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚到1000万",
            initialWish: "我想成功",
            priorLocal: unsure.localState
        )

        precondition(
            !specific.localState.pendingGoalSwitch,
            "愿景澄清中的具体化输入不得被当作目标切换卡住：reply=\(specific.reply)"
        )
        let specificCorpus = [
            specific.reply,
            specific.localState.subtitle,
            specific.localState.currentNode,
            specific.localState.draftGoal,
            specific.localState.selectedPath.joined(separator: " "),
        ].joined(separator: " ")
        precondition(
            specificCorpus.contains("1000万"),
            "用户最新具体金额必须成为主锚点，不得丢失：\(specificCorpus)"
        )
        precondition(
            !specific.canProceedToValidation,
            "刚输入 1000 万时应继续澄清资产/收入/存款口径，不得直接验证：reply=\(specific.reply)"
        )
        precondition(
            !specific.localState.pendingOptions.joined(separator: " ").contains("100万资产")
                && specific.localState.pendingOptions.joined(separator: " ").contains("1000万"),
            "财富候选必须继承用户金额，不得回退固定模板：\(specific.localState.pendingOptions)"
        )

        let next = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "B",
            initialWish: "我想成功",
            priorLocal: specific.localState
        )
        let nextCorpus = [
            next.reply,
            next.localState.currentNode,
            next.localState.draftGoal,
            next.finalResult?.finalResult ?? "",
            next.finalResult?.confirmedPath.joined(separator: " ") ?? "",
        ].joined(separator: " ")
        precondition(
            nextCorpus.contains("1000万"),
            "后续选择不得把 1000 万降级成候选库模板：\(nextCorpus)"
        )
        precondition(
            !nextCorpus.contains("100万资产"),
            "不得把用户的 1000 万替换为固定候选「攒够100万资产」：\(nextCorpus)"
        )
    }

    private static func assertAbandonSwitchResetsContext() {
        let first = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想赚钱",
            initialWish: "我想赚钱"
        )
        let second = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "A",
            initialWish: "我想赚钱",
            priorLocal: first.localState
        )
        let switchPrompt = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想变美",
            initialWish: "我想赚钱",
            priorLocal: second.localState
        )
        let abandon = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "B",
            initialWish: "我想赚钱",
            priorLocal: switchPrompt.localState
        )
        precondition(abandon.resetOldPath, "放弃切换应重置旧路径")
        precondition(
            abandon.localState.lockedDomainId == "appearance",
            "切换后应锁定形象提升，实际：\(abandon.localState.lockedDomainId)"
        )
        let joined = abandon.localState.pendingOptions.joined(separator: " ")
        precondition(
            joined.contains("减脂") || joined.contains("皮肤") || joined.contains("穿搭"),
            "切换后候选应属于形象领域：\(abandon.localState.pendingOptions)"
        )
        precondition(
            !joined.contains("副业收入") && !joined.contains("第一桶金"),
            "切换后禁止残留财富候选"
        )
    }

    private static func assertCandidateAuditorBlocksCrossDomain() {
        var session = ResultClarificationGoalSessionManager.freshSession(for: "我想变美")
        session.currentDomainId = "appearance"
        session.currentDomain = "形象提升"

        let report = ResultClarificationGoalSessionManager.auditCandidates(
            ["获得副业收入", "增加月收入", "获得第一桶金", "实现财务自由"],
            session: session
        )
        precondition(!report.isClean, "形象领域不得出现财富候选")
        precondition(report.code == "CANDIDATE_DOMAIN_FAIL")
    }

    private static func assertSessionAuditorBlocksPollution() {
        var session = ResultClarificationGoalSessionManager.freshSession(for: "我想变美")
        session.currentDomainId = "appearance"
        session.currentDomain = "形象提升"

        let report = ResultClarificationGoalSessionManager.auditSession(
            question: "你更接近哪个结果？",
            options: ["获得副业收入", "增加月收入", "获得第一桶金", "实现财务自由"],
            session: session,
            currentNode: "变美"
        )
        precondition(!report.isClean)
        precondition(report.code == "SESSION_BROKEN" || report.code == "CANDIDATE_DOMAIN_FAIL")
    }

    private static func assertConvergeDomainPreCheck() {
        var session = ResultClarificationGoalSessionManager.freshSession(for: "我想变美")
        session.currentDomainId = "appearance"
        session.currentDomain = "形象提升"

        let report = ResultClarificationGoalSessionManager.canConverge(
            resultSentence: "获得副业收入",
            session: session
        )
        precondition(!report.isClean, "形象领域禁止收敛到财富结果句")
        precondition(report.code == "CONVERGE_DOMAIN_FAIL")
    }

    private static func letter(forOptionContaining token: String, in options: [String]) -> String? {
        let letters = ["A", "B", "C", "D", "E"]
        guard let index = options.firstIndex(where: { $0.contains(token) }),
              index < letters.count
        else { return nil }
        return letters[index]
    }
}
