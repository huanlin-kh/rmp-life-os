import Foundation

@main
enum ThreeEnginePipelineTests {
    static func main() {
        // Uncertainty Diagnosis V2
        let successDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: "成功")
        precondition(successDiag.currentGap == "不知道是什么意思", "成功 → 定义缺口")
        precondition(!successDiag.canStop, "成功 cannot stop")

        let mediaDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: "做自媒体")
        precondition(mediaDiag.currentGap == "不知道为什么", "做自媒体 → 目的缺口")

        let mediaMoneyDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(
            userInput: "我想通过自媒体赚钱"
        )
        precondition(mediaMoneyDiag.currentGap == "收入形式不清", "自媒体+赚钱 → 收入形式子缺口")
        precondition(mediaMoneyDiag.currentGap != "不知道选哪条路", "不应判路线缺口")

        let examDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: "考公")
        precondition(examDiag.currentGap == "不知道选哪条路", "考公 → 路线缺口")

        let identityDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: "我想成为健身教练")
        precondition(identityDiag.currentGap == "不知道最终想成为什么样", "身份 → 身份结果缺口")

        let emotionDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: "我很焦虑")
        precondition(emotionDiag.currentGap == "不知道想变成什么状态", "情绪 → 期望状态缺口")

        let repairDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(
            userInput: "我没有技能，不知道做什么"
        )
        precondition(repairDiag.currentGap == "不知道先解决什么", "困境 → 优先修复缺口")

        let outcomeDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: "获得100个付费用户")
        precondition(outcomeDiag.currentGap == "没有缺口", "outcome no gap")
        precondition(outcomeDiag.canStop, "can stop")

        // Structure Detector V2（桥接兼容）
        assertStructure("成功", .vision, .tooAbstract)
        assertStructure("做自媒体", .method, .onlyMethod)
        assertStructure("失业", .problem, .onlyProblem)
        assertStructure("成为健身教练", .identity, .onlyIdentity)
        assertStructure("焦虑", .emotion, .onlyEmotion)
        assertStructure("获得100个付费用户", .outcome, .validOutcome)

        let mediaDetect = ResultClarificationStructureDetector.detect(userInput: "做自媒体")
        precondition(!mediaDetect.canEnterVerificationAI, "OnlyMethod blocks verification")
        precondition(mediaDetect.handoffModule == "目的澄清模块", "OnlyMethod handoff")

        // Decision Engine mapping
        let mediaMode = ResultClarificationDecisionModeEngine.decide(userInput: "做自媒体")
        precondition(mediaMode.decisionType == .purpose, "Method→PURPOSE")

        let successMode = ResultClarificationDecisionModeEngine.decide(userInput: "成功")
        precondition(successMode.decisionType == .clarify, "Vision→CLARIFY")

        // Question Engine
        let q = ResultClarificationQuestionEngine.generate(userInput: "做自媒体")
        precondition(q.options.count >= 2, "Purpose options")
        precondition(q.forbiddenReasonCheck.contains("通过"), "forbidden check: \(q.forbiddenReasonCheck)")
        precondition(
            !q.options.contains(where: { $0.contains("背单词") }),
            "no execution options"
        )

        let outcomeQ = ResultClarificationQuestionEngine.generate(userInput: "获得100个付费用户")
        precondition(outcomeQ.question.contains("结果澄清完成"), "Outcome converge")

        // Goal Navigation Engine
        let nav = ResultClarificationDecisionModeEngine.navigate(userInput: "做自媒体")
        precondition(nav.nodeType == .method, "Method node")
        precondition(nav.options.count >= 2, "navigation options")
        precondition(!nav.isOutcomeReady, "method not outcome ready")

        // Full pipeline
        let plan = ResultClarificationClarificationPipeline.plan(userInput: "害怕失败")
        precondition(plan.diagnosis.currentGap == "不知道想变成什么状态", "pipeline 状态缺口")
        precondition(plan.structure.structureObstacle == .onlyEmotion, "pipeline OnlyEmotion bridge")
        precondition(plan.navigation.nodeType == .emotion, "pipeline Emotion navigation")
        precondition(plan.decision.decisionType == .stateToResult, "pipeline STATE_TO_RESULT")
        precondition(!plan.question.options.isEmpty, "pipeline question")

        // V2 JSON decode
        let decoded = ResultClarificationUncertaintyDiagnosisEngine.decode(
            from: """
            {"currentGap":"不知道为什么","reason":"做自媒体是手段","missingInformation":"想通过它获得什么","nextQuestionGoal":"澄清目的","canStop":false}
            """,
            fallbackInput: "做自媒体"
        )
        precondition(decoded.currentGap == "不知道为什么", "V2 JSON decode")

        // Gap Progression（多轮缺口递进 + 结果候选生成器）
        let successSynth = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: "我想成功",
            confirmedPath: ["成功", "事业结果"]
        )
        precondition(successSynth == "获得事业上的成功", "success vision: \(successSynth)")

        let successRound2 = ResultClarificationResultCandidateGenerator.generate(
            currentNode: successSynth,
            context: ResultClarificationNextStepMap.FollowUpContext(initialWish: "我想成功")
        )
        precondition(successRound2?.patternId == "career_success", "career success candidates")

        let englishSynth = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: "我想学英语",
            confirmedPath: ["学英语", "工作机会"]
        )
        precondition(englishSynth == "通过英语获得工作机会", "english job: \(englishSynth)")

        let englishCandidates = ResultClarificationResultCandidateGenerator.generate(
            currentNode: englishSynth,
            context: ResultClarificationNextStepMap.FollowUpContext(initialWish: "我想学英语")
        )
        precondition(englishCandidates?.patternId == "english_job", "english job candidates")

        let freelanceSynth = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: "我想自由职业但是没有技能",
            confirmedPath: ["自由职业", "低门槛接单方向"]
        )
        precondition(
            GoalClarificationStopGate.passesResultSentenceGate(currentNode: freelanceSynth),
            "freelance repair should pass: \(freelanceSynth)"
        )

        // Gap Progression（做自媒体多轮）
        let synthesized = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: "我想做自媒体",
            confirmedPath: ["做自媒体", "获得收入"]
        )
        precondition(synthesized == "通过自媒体获得收入", "synthesize media+income: \(synthesized)")

        let incomeDiag = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: synthesized)
        precondition(incomeDiag.currentGap == "收入形式不清", "partial income → income type sub-gap")
        precondition(!incomeDiag.canStop, "partial income cannot stop")

        let finalNode = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: "我想做自媒体",
            confirmedPath: ["做自媒体", "获得收入", "副业收入"]
        )
        precondition(finalNode == "通过自媒体获得副业收入", "synthesize final: \(finalNode)")
        precondition(
            GoalClarificationStopGate.passesResultSentenceGate(currentNode: finalNode),
            "副业收入 outcome should pass gate"
        )

        var state = ResultClarificationLocalEngine.State()
        state.subtitle = "我想做自媒体"
        state.currentStage = "clarify"
        state.refinementStep = "gap:purpose"
        state.pendingOptions = ["获得收入", "打造个人品牌", "获得影响力", "给产品/业务引流"]
        state.selectedPath = ["做自媒体"]
        state.currentNode = "做自媒体"

        guard let round2 = ResultClarificationGapProgressionEngine.processSelection(
            userMessage: "A",
            initialWish: "我想做自媒体",
            prior: state
        ) else {
            precondition(false, "gap progression round2 failed")
            return
        }
        precondition(round2.state.currentNode == "通过自媒体获得收入", "round2 node: \(round2.state.currentNode)")
        precondition(round2.reply.contains("哪种收入"), "round2 asks income type: \(round2.reply)")
        precondition(!round2.canProceedToValidation, "round2 must not stop")

        guard let round3 = ResultClarificationGapProgressionEngine.processSelection(
            userMessage: "A",
            initialWish: "我想做自媒体",
            prior: round2.state
        ) else {
            precondition(false, "gap progression round3 failed")
            return
        }
        precondition(round3.canProceedToValidation, "round3 should converge")
        precondition(round3.state.currentNode.contains("副业收入"), "round3 node: \(round3.state.currentNode)")

        // Output Review Engine（V1 · 第 6 层）
        let mediaPlan = ResultClarificationClarificationPipeline.plan(userInput: "做自媒体")
        let goodReview = ResultClarificationOutputReviewEngine.review(
            ResultClarificationOutputReviewEngine.context(
                userMessage: "做自媒体",
                pipeline: mediaPlan,
                reply: "\(mediaPlan.question.question)\nA 获得收入\nB 打造个人品牌",
                options: Array(mediaPlan.question.options.prefix(2)),
                canProceedToValidation: false,
                draftGoal: "",
                localState: ResultClarificationLocalEngine.State(),
                initialWish: "做自媒体"
            )
        )
        precondition(goodReview.passed, "purpose question should pass review: \(goodReview.failures)")

        let execReview = ResultClarificationOutputReviewEngine.review(
            ResultClarificationOutputReviewEngine.context(
                userMessage: "做自媒体",
                pipeline: mediaPlan,
                reply: "你更想先做哪一步？\nA 内容定位\nB 稳定更新",
                options: ["内容定位", "稳定更新"],
                canProceedToValidation: false,
                draftGoal: "",
                localState: ResultClarificationLocalEngine.State(),
                initialWish: "做自媒体"
            )
        )
        precondition(!execReview.passed, "execution options must fail review")
        precondition(
            execReview.failures.contains(where: { $0.contains("执行") }),
            "expected execution failure: \(execReview.failures)"
        )

        // Prompts wired into V4
        let v4 = ResultClarificationV4Prompt.rolePrompt
        precondition(v4.contains("Uncertainty Diagnosis Engine V2"), "V4 has uncertainty V2 prompt")
        precondition(v4.contains("Goal Navigation Engine"), "V4 has goal navigation engine prompt")
        precondition(v4.contains("Question Engine"), "V4 has question engine prompt")
        precondition(v4.contains("Output Review Engine"), "V4 has output review prompt")

        print("PASS pipeline · uncertainty V2 → goal navigation → question → output review")
    }

    private static func assertStructure(
        _ input: String,
        _ expectedType: ResultClarificationStructureDetector.StructureType,
        _ expectedObstacle: ResultClarificationStructureDetector.StructureObstacle
    ) {
        let d = ResultClarificationStructureDetector.detect(userInput: input)
        precondition(d.structureType == expectedType, "\(input) → \(d.structureType), want \(expectedType)")
        precondition(d.structureObstacle == expectedObstacle, "\(input) obstacle → \(d.structureObstacle), want \(expectedObstacle)")
    }
}
