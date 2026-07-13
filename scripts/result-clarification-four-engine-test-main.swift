import Foundation

@main
enum ResultClarificationFourEngineTests {
    static func main() {
        ResultClarificationCaseLibrary.configureDataDirectory(
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("mylifeos/mylifeos/Data")
        )

        // Rule Engine · 5 goal types
        let direction = ResultClarificationRuleEngine.classify(userInput: "我想赚钱")
        precondition(direction.goalType == .directionGoal, "我想赚钱 → direction_goal")

        let target = ResultClarificationRuleEngine.classify(userInput: "我想成为律师")
        precondition(target.goalType == .targetGoal, "我想成为律师 → target_goal")

        let detail = ResultClarificationRuleEngine.classify(userInput: "我要减到60kg")
        precondition(detail.goalType == .detailGoal, "我要减到60kg → detail_goal")

        let emotion = ResultClarificationRuleEngine.classify(userInput: "我不想总是委屈自己")
        precondition(emotion.goalType == .emotionGoal, "委屈自己 → emotion_goal")

        let vision = ResultClarificationRuleEngine.classify(userInput: "我想改变命运")
        precondition(vision.goalType == .visionGoal, "改变命运 → vision_goal")

        // Domain Tree · 15 trees
        precondition(ResultClarificationDomainTree.treeCount == 15, "必须有 15 棵树")
        let examLayer1 = ResultClarificationDomainTree.layer1Options(for: "exam")
        precondition(examLayer1.contains("考公"), "考试树第一层含考公")
        precondition(examLayer1.contains("考研"), "考试树第一层含考研")

        // Core Engine · 考公 → 省考 → 深圳 → 收敛
        var session = ResultClarificationStateMachine.fresh()
        var local = ResultClarificationLocalEngine.State()

        let t1 = ResultClarificationCoreEngine.turn(userMessage: "我要考公", priorLocal: local)
        local = t1.localState
        session = t1.session
        precondition(t1.session.currentTree == "exam" || t1.localState.currentCategory == "考试", "考公 → 考试树")

        let t2 = ResultClarificationCoreEngine.turn(
            userMessage: "A",
            initialWish: "我要考公",
            priorLocal: local
        )
        local = t2.localState
        precondition(local.selectedPath.contains(where: { $0.contains("省考") || $0.contains("国考") || $0.contains("考") }),
                     "第二轮沿考公路径推进")

        if let idx = local.pendingOptions.firstIndex(where: { $0.contains("省考") }) {
            let letter = ["A", "B", "C", "D"][idx]
            let t3 = ResultClarificationCoreEngine.turn(
                userMessage: letter,
                initialWish: "我要考公",
                priorLocal: local
            )
            local = t3.localState
            if local.roundCount < 3, !local.pendingOptions.isEmpty {
                let shenzhenIdx = local.pendingOptions.firstIndex(where: { $0.contains("深圳") })
                if let shenzhenIdx {
                    let t4 = ResultClarificationCoreEngine.turn(
                        userMessage: ["A", "B", "C", "D"][shenzhenIdx],
                        initialWish: "我要考公",
                        priorLocal: local
                    )
                    if t4.canProceedToValidation, let final = t4.finalResult {
                        precondition(final.finalResult.contains("深圳"), "三轮收敛 → 深圳公务员")
                        precondition(final.finalResult.contains("录取"), "最终结果含录取")
                    }
                }
            }
        }

        // State Machine · 新目标检测
        let reset = ResultClarificationCoreEngine.turn(
            userMessage: "我想恋爱",
            initialWish: "我要考公",
            priorLocal: local
        )
        precondition(reset.resetOldPath, "考公后说恋爱 → 清空状态")
        precondition(reset.session.domain != "考试证书" || reset.localState.currentCategory != "考试",
                     "新目标不得残留考试领域")

        // State Machine · 否定检测
        let negation = ResultClarificationStateMachine.detectNegation("不是考公，是考研")
        precondition(negation?.correctedInput.contains("考研") == true, "否定检测保留考研")

        // State Machine · 选择后合成 currentNode
        var mediaSession = ResultClarificationStateMachine.fresh(originalInput: "我想做自媒体")
        ResultClarificationStateMachine.applySelection(
            to: &mediaSession,
            choice: "获得收入",
            lastQuestion: "你想通过自媒体获得什么结果？",
            lastGap: "目的不清"
        )
        precondition(
            mediaSession.path.last == "获得收入" && mediaSession.path.first?.contains("自媒体") == true,
            "confirmedPath 追加 got \(mediaSession.path)"
        )
        precondition(
            mediaSession.currentNode == "通过自媒体获得收入",
            "必须合成 currentNode: \(mediaSession.currentNode)"
        )
        precondition(mediaSession.round == 1, "roundCount += 1")

        ResultClarificationStateMachine.applySelection(
            to: &mediaSession,
            choice: "副业收入"
        )
        precondition(
            mediaSession.currentNode == "通过自媒体获得副业收入",
            "多轮合成: \(mediaSession.currentNode)"
        )
        precondition(mediaSession.status == .converged, "结果句 → converged")

        // State Machine · 新目标 advance 重置
        let (_, newGoalOut) = ResultClarificationStateMachine.advance(
            userMessage: "我想考公",
            userChoice: nil,
            prior: mediaSession,
            hasActiveFlow: true
        )
        precondition(newGoalOut.shouldReset, "新目标 → shouldReset")
        precondition(newGoalOut.resetReason == "new_goal", "resetReason=new_goal")

        // State Machine · 以上都不是 → fallback
        var fbSession = ResultClarificationStateMachine.fresh(originalInput: "我想做自媒体")
        fbSession.currentNode = "通过自媒体获得收入"
        fbSession.path = ["做自媒体", "获得收入"]
        let (_, fbOut) = ResultClarificationStateMachine.advance(
            userMessage: "E",
            userChoice: nil,
            prior: fbSession,
            hasActiveFlow: true
        )
        precondition(fbOut.status == .clarifying, "fallback 保持 clarifying")
        precondition(fbOut.nextAllowedScope == "通过自媒体获得收入", "fallback 沿 currentNode")

        // State Machine · 三轮 partial_result
        var partialSession = ResultClarificationStateMachine.fresh(originalInput: "成功")
        partialSession.path = ["成功", "事业成功"]
        partialSession.currentNode = "获得事业上的成功"
        partialSession.round = 3
        precondition(partialSession.resolvedStatus() == .partialResult, "3轮未收敛 → partial_result")

        // Fallback · 不知道 → 人生方向树
        let unknown = ResultClarificationCoreEngine.turn(userMessage: "不知道做什么", priorLocal: .init())
        precondition(unknown.session.currentTree == "life_direction", "不知道 → 人生方向探索树")
        precondition(unknown.session.domain == "人生方向", "不知道 → 人生方向领域")

        // Convergence · max 3 rounds
        precondition(ResultClarificationConvergence.maxSelectionRounds == 3, "最多 3 轮")

        // Converger · 三态示例（与 convergerPrompt 对齐）
        let converged = ResultClarificationConvergence.evaluateConvergence(
            currentNode: "通过自媒体获得副业收入",
            roundCount: 2
        )
        precondition(converged.canConverge, "副业收入 → 可收敛")
        precondition(converged.status == .converged, "副业收入 → status converged")
        precondition(converged.nextAction == "进入验证目标AI", "收敛 → 进入验证目标")

        let continueClarify = ResultClarificationConvergence.evaluateConvergence(
            currentNode: "做自媒体",
            roundCount: 1
        )
        precondition(!continueClarify.canConverge, "做自媒体 → 不可收敛")
        precondition(continueClarify.status == .continue, "手段 → continue")
        precondition(continueClarify.nextAction == "继续澄清", "未收敛 → 继续澄清")

        let partial = ResultClarificationConvergence.evaluateConvergence(
            currentNode: "通过自媒体获得收入",
            roundCount: 3
        )
        precondition(!partial.canConverge, "泛收入 → 不可完美收敛")
        precondition(partial.status == .partialResult, "3轮泛收入 → partial_result")
        precondition(partial.resultSentence == "通过自媒体获得收入", "partial 保留当前最清晰句")
        precondition(partial.remainingUncertainty == "收入类型未确认", "partial 标记收入类型缺口")

        // Output Review · 独立拦截结果句/partial_result 后继续追问
        var outcomeState = ResultClarificationLocalEngine.State()
        outcomeState.subtitle = "我想发财"
        outcomeState.currentNode = "被动收入覆盖生活费"
        outcomeState.draftGoal = "被动收入覆盖生活费"
        outcomeState.selectedPath = ["发财", "被动收入覆盖生活费"]
        outcomeState.pendingOptions = ResultClarificationGlobalRules.fallbackMenuOptions
        outcomeState.lastUserChoice = "被动收入覆盖生活费"
        outcomeState.roundCount = 1
        let outcomePipeline = ResultClarificationClarificationPipeline.plan(
            userInput: outcomeState.currentNode
        )
        let outcomeReview = ResultClarificationOutputReviewEngine.review(
            ResultClarificationOutputReviewEngine.context(
                userMessage: "C",
                pipeline: outcomePipeline,
                reply: ResultClarificationGlobalRules.buildFallbackReply(
                    currentNode: outcomeState.currentNode
                ),
                options: outcomeState.pendingOptions,
                canProceedToValidation: false,
                draftGoal: outcomeState.draftGoal,
                localState: outcomeState,
                initialWish: outcomeState.subtitle
            )
        )
        precondition(
            outcomeReview.checks.contains {
                $0.id == .noContinueAfterOutcome && !$0.passed
            },
            "结果句后继续追问必须被独立拦截"
        )

        var partialState = outcomeState
        partialState.currentNode = "通过自媒体获得收入"
        partialState.draftGoal = partialState.currentNode
        partialState.roundCount = 3
        let partialPipeline = ResultClarificationClarificationPipeline.plan(
            userInput: partialState.currentNode
        )
        let partialReview = ResultClarificationOutputReviewEngine.review(
            ResultClarificationOutputReviewEngine.context(
                userMessage: "A",
                pipeline: partialPipeline,
                reply: ResultClarificationGlobalRules.buildFallbackReply(
                    currentNode: partialState.currentNode
                ),
                options: partialState.pendingOptions,
                canProceedToValidation: false,
                draftGoal: partialState.draftGoal,
                localState: partialState,
                initialWish: "我想做自媒体"
            )
        )
        precondition(
            partialReview.checks.contains {
                $0.id == .noContinueAfterOutcome && !$0.passed
            },
            "partial_result 后继续追问必须被拦截"
        )

        // Goal Ladder · 愿景禁止直接收敛/验证
        precondition(ResultClarificationGoalLadder.isPureVisionExpression("成功"), "成功 → 愿景层")
        precondition(ResultClarificationGoalLadder.isPureVisionExpression("掌控人生"), "掌控人生 → 愿景层")
        let visionOpts = ResultClarificationGoalLadder.visionToDirectionOptions
        precondition(visionOpts.contains("事业成功"), "愿景 → 五类方向成功")

        var visionLocal = ResultClarificationLocalEngine.State()
        let v1 = ResultClarificationCoreEngine.turn(userMessage: "成功", priorLocal: visionLocal)
        visionLocal = v1.localState
        precondition(!v1.canProceedToValidation, "愿景输入禁止直接进入验证目标")
        precondition(v1.localState.pendingOptions.count >= 2, "成功 → 至少 2 个澄清选项")
        precondition(
            v1.localState.pendingOptions.contains(where: { $0.contains("证明") || $0.contains("事业") || $0.contains("收入") })
                || v1.reply.contains("证明")
                || v1.reply.contains("事业"),
            "成功 → 愿景澄清选项，不得补充数量"
        )
        precondition(
            !ResultClarificationGoalLadder.isSupplementQuantityTimePrompt(v1.localState.pendingOptions),
            "愿景层禁止补充数量/时间选项"
        )

        let v2 = ResultClarificationCoreEngine.turn(
            userMessage: "A",
            initialWish: "成功",
            priorLocal: visionLocal
        )
        precondition(!v2.canProceedToValidation, "方向层禁止直接进入验证目标")
        precondition(
            v2.localState.pendingOptions.contains(where: { $0.contains("收入") })
                || v2.reply.contains("收入"),
            "愿景下一层 → 收入类型或结果澄清选项"
        )

        let stopVision = ResultClarificationConvergence.evaluateStop(
            roundCount: 3,
            selectedPath: ["事业成功"],
            draftGoal: "事业成功",
            initialWish: "成功",
            pendingOptions: [],
            proposedReply: "",
            domain: "人生方向",
            goalType: "vision_goal",
            canProceed: true,
            lastUserChoice: "事业成功"
        )
        precondition(!stopVision.shouldStop, "愿景/方向未完成阶梯禁止收敛")

        // Decision Engine · 节点性质优先于层级名
        let examDecision = ResultClarificationDecisionEngine.decide(userInput: "我要考公")
        precondition(examDecision.nature == .exclusive, "考公 → 互斥节点")
        precondition(examDecision.action == .branchSplit, "考公 → 方向分流")
        precondition(examDecision.options.contains("国考") || examDecision.options.contains("省考"),
                     "考公 → 国考/省考互斥路线")

        let coachDecision = ResultClarificationDecisionEngine.decide(userInput: "我想成为健身教练")
        precondition(coachDecision.nature == .composition, "健身教练 → 组成节点")
        precondition(coachDecision.action == .confirmComposition, "健身教练 → 组成确认")
        precondition(!coachDecision.options.contains("选一个"), "组成节点禁止互斥选择")
        precondition(coachDecision.questionLead.contains("证书") || coachDecision.questionLead.contains("训练"),
                     "健身教练 → 组成确认文案")

        let mediaDecision = ResultClarificationDecisionEngine.decide(userInput: "我想做自媒体")
        precondition(mediaDecision.nature == .purpose, "做自媒体 → 目的节点")
        precondition(mediaDecision.options.contains("赚钱"), "自媒体 → 追问目的非执行")
        precondition(!mediaDecision.options.contains("内容定位"), "禁止执行节点选项")

        let certEval = ResultClarificationRuleEngine.evaluate(userInput: "我想考证")
        precondition(certEval.goalLevel == .means, "考证 → 手段层（目的节点）")

        print("PASS Decision Engine · node nature first")
        print("PASS Goal Ladder · vision→direction→result gate")
        print("PASS Domain Tree · 15 trees")
        print("PASS State Machine · new goal + negation")
        print("PASS Convergence · 3-round cap")
        print("PASS Core Engine · four-engine pipeline")
    }
}
