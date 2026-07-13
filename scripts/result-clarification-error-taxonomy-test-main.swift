import Foundation

@main
enum ResultClarificationErrorTaxonomyTests {
    static func main() {
        var failures: [String] = []

        func expect(_ condition: Bool, _ message: String) {
            if !condition { failures.append(message) }
        }

        let cet6 = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: "考过英语六级")!
        expect(cet6.domain.id == "exam_certification", "英语六级应进入考试认证领域，实际 \(cet6.domain.id)")
        expect(cet6.options.contains("通过英语六级"), "英语六级候选应含通过英语六级：\(cet6.options)")
        expect(cet6.options.contains("达到425分"), "英语六级候选应含425分：\(cet6.options)")
        expect(!cet6.options.contains("完成作品集"), "英语六级不得串到作品集候选：\(cet6.options)")
        expect(!cet6.options.contains("完成论文初稿"), "英语六级不得串到论文候选：\(cet6.options)")

        let english = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: "学英语")!
        expect(english.domain.id == "exam_certification", "学英语默认应进入考试认证结果库，实际 \(english.domain.id)")
        expect(english.options.contains("通过英语四级") || english.options.contains("通过英语六级"), "学英语候选应是英语考试/证书结果：\(english.options)")
        expect(!english.options.contains("获得竞赛奖项"), "学英语不得串到竞赛候选：\(english.options)")

        let sameGoal = ResultClarificationGoalSessionManager.representsSameGoal("我想赚钱但是不知道做什么", as: "我想赚钱")
        expect(sameGoal, "赚钱同义表达应保持同一个 Goal Identity")
        expect(
            ResultClarificationGoalSessionManager.representsSameGoal("我想赚大钱", as: "我想赚钱"),
            "赚大钱和赚钱应保持同一个 Goal Identity"
        )

        var examState = ResultClarificationLocalEngine.State()
        examState.subtitle = "考过英语六级"
        examState.currentCategory = "考试"
        examState.currentStage = "clarify"
        examState.currentNode = "英语六级"
        examState.draftGoal = "英语六级"
        examState.pendingOptions = ["通过英语六级", "达到425分", "达到550分", "获得六级证书"]
        examState.selectedPath = ["英语六级"]
        examState.goalSession = ResultClarificationGoalSessionManager.freshSession(for: "考过英语六级")
        let noSwitch = ResultClarificationGoalSessionManager.processPreTurn(
            userMessage: "我有梦想，我要实现",
            prior: examState
        )
        expect(!noSwitch.skipCoreTurn, "情绪表达不应触发 Goal Switch")
        expect(!noSwitch.prior.pendingGoalSwitch, "情绪表达不应进入 goal_switch_pending")

        var reviewState = examState
        reviewState.pendingOptions = ["获得竞赛奖项", "进入理想学校", "完成作品集", "完成论文初稿"]
        let review = ResultClarificationOutputReviewEngine.quickAudit(
            currentInput: "考过英语六级",
            reply: "你更接近以下哪个结果？",
            options: reviewState.pendingOptions,
            canProceedToValidation: false,
            draftGoal: "英语六级",
            localState: reviewState,
            initialWish: "考过英语六级",
            priorPendingOptions: []
        )
        expect(!review.passed, "串库候选必须被快速审查拦截")
        expect(
            review.failures.contains(where: { $0.contains("CandidateLibraryLeakage") || $0.contains("DomainMisclassification") }),
            "审查失败应带错误归因类型，实际 \(review.failures)"
        )

        var weakState = examState
        weakState.pendingOptions = ["是", "调整"]
        let weak = ResultClarificationOutputReviewEngine.quickAudit(
            currentInput: "学英语",
            reply: "我理解你的目标结果是：学英语\nA 是\nB 调整",
            options: weakState.pendingOptions,
            canProceedToValidation: true,
            draftGoal: "学英语",
            localState: weakState,
            initialWish: "学英语",
            priorPendingOptions: []
        )
        expect(!weak.passed, "手段/弱结果确认必须被拦截")
        expect(weak.failures.contains(where: { $0.contains("MeansAsResult") || $0.contains("PrematureResultConfirmation") }), "弱结果审查应包含归因，实际 \(weak.failures)")

        let duplicate = ResultClarificationOutputReviewEngine.quickAudit(
            currentInput: "A",
            reply: "请选择：",
            options: ["A", "A", "B", "B"],
            canProceedToValidation: false,
            draftGoal: "",
            localState: examState,
            initialWish: "考过英语六级",
            priorPendingOptions: ["A", "A", "B", "B"]
        )
        expect(!duplicate.passed, "重复/占位候选必须拦截")
        expect(duplicate.failures.contains(where: { $0.contains("InvalidOrDuplicateCandidates") }), "重复候选应标注 InvalidOrDuplicateCandidates，实际 \(duplicate.failures)")

        if failures.isEmpty {
            print("PASS result-clarification-error-taxonomy")
        } else {
            fputs("FAIL result-clarification-error-taxonomy\n", stderr)
            for failure in failures { fputs("  - \(failure)\n", stderr) }
            exit(1)
        }
    }
}
