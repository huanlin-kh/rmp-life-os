import Foundation

@main
enum ResultClarificationV4ConvergenceFixTests {
    static func main() {
        // 案例1：赚钱困境 → 禁止把「找到方向」当结果收敛
        assertBlocked([
            "找到适合自己的赚钱方向",
            "找到赚钱方向",
            "找到方向",
            "待澄清的收入结果",
            "获得收入",
            "增加收入",
        ])
        assertSynthesis(
            original: "我想赚钱但不知道做什么",
            path: ["赚钱但不知道做什么", "获得副业收入"],
            expected: "获得副业收入"
        )
        assertSynthesis(
            original: "我想赚钱但不知道做什么",
            path: ["赚钱但不知道做什么", "找到赚钱方向"],
            expected: "待澄清的收入结果"
        )
        assertNoConverge(currentNode: "找到适合自己的赚钱方向", roundCount: 1)
        assertNoConverge(currentNode: "待澄清的收入结果", roundCount: 1)

        // 案例2：变美 → 禁止直接绑定减肥；应提供多路径候选
        assertBlocked(["变美", "变好看", "减肥", "形象提升"])
        assertNoConverge(currentNode: "减肥", roundCount: 1)
        assertPasses(["减重10公斤", "脱单"])
        if let beautyPlan = ResultClarificationResultCandidateGenerator.generate(
            currentNode: "我想变美",
            context: ResultClarificationNextStepMap.FollowUpContext(
                currentDomain: "生活方式",
                currentNode: "我想变美",
                confirmedPath: ["我想变美"],
                initialWish: "我想变美"
            )
        ) {
            let joined = beautyPlan.options.joined(separator: " ")
            precondition(joined.contains("皮肤") || joined.contains("穿搭") || joined.contains("形象"),
                         "变美候选应包含多路径形象结果，got: \(beautyPlan.options)")
            precondition(!beautyPlan.options.allSatisfy { $0.contains("减肥") || $0.contains("减重") },
                         "变美候选不能只有减肥路径")
        } else {
            preconditionFailure("变美应生成形象结果候选")
        }

        // 案例3：成功愿景 → 禁止直接收敛到获得收入
        assertBlocked(["成功", "我想成功", "获得收入", "获得财富结果"])
        assertNoConverge(currentNode: "获得收入", roundCount: 1)
        assertNoConverge(currentNode: "获得财富结果", roundCount: 1)

        // 困境 repair 候选必须是结果型
        let repairOptions = ResultClarificationProgressRuleEngine.genericOptions(
            for: ResultClarificationDecisionTypeEngine.DecisionType.repair
        )
        precondition(!repairOptions.contains(where: { $0.contains("找到方向") }),
                     "repair 候选禁止包含找到方向")
        precondition(repairOptions.contains(where: { $0.contains("收入") }),
                     "repair 候选应包含收入结果")

        // 审查器：手段/路径禁止收敛展示
        let review = ResultClarificationOutputReviewEngine.review(
            ResultClarificationOutputReviewEngine.Context(
                currentInput: "A",
                uncertainty: .outcomeReady,
                reply: "结果澄清完成",
                question: "",
                options: [],
                canProceedToValidation: true,
                draftGoal: "找到适合自己的赚钱方向",
                dialogueState: ResultClarificationGlobalRules.DialogueState(
                    currentNode: "找到适合自己的赚钱方向",
                    confirmedPath: ["我想赚钱", "找到赚钱方向"],
                    lastUserChoice: "找到赚钱方向",
                    roundCount: 1,
                    initialWish: "我想赚钱"
                ),
                navigationNodeType: .outcome,
                priorOptions: [],
                goalSession: .init()
            )
        )
        precondition(!review.passed, "手段当结果应被输出审查器拦截")

        print("PASS result clarification v4 convergence fix")
    }

    private static func assertBlocked(_ inputs: [String]) {
        for input in inputs {
            let verdict = GoalClarificationStopGate.evaluate(currentNode: input)
            precondition(!verdict.isFinalResult, "应禁止收敛: \(input) got \(verdict.layer) — \(verdict.reason)")
        }
    }

    private static func assertPasses(_ inputs: [String]) {
        for input in inputs {
            let verdict = GoalClarificationStopGate.evaluate(currentNode: input)
            precondition(verdict.isFinalResult, "应允许收敛: \(input) — \(verdict.reason)")
        }
    }

    private static func assertNoConverge(currentNode: String, roundCount: Int) {
        let decision = ResultClarificationConvergence.evaluateConvergence(
            currentNode: currentNode,
            roundCount: roundCount
        )
        precondition(decision.status == .continue, "\(currentNode) 不应收敛，got \(decision.status)")
    }

    private static func assertSynthesis(original: String, path: [String], expected: String) {
        let actual = ResultClarificationCurrentNodeSynthesizer.synthesize(
            originalInput: original,
            confirmedPath: path
        )
        precondition(actual == expected, "\(original)+\(path) expected \(expected), got \(actual)")
    }
}
