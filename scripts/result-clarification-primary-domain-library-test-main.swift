import Foundation

@main
struct PrimaryDomainLibraryTest {
    static func main() {
        var failures: [String] = []

        func assert(_ condition: Bool, _ message: String) {
            if !condition { failures.append(message) }
        }

        assert(
            ResultClarificationResultLibraryV1.resultCount == 20,
            "V1 应有 20 个标准结果，实际 \(ResultClarificationResultLibraryV1.resultCount)"
        )
        assert(
            ResultClarificationPrimaryDomainLibrary.allCandidates.count == 20,
            "PrimaryDomainLibrary 应委托 V1 的 20 个结果，实际 \(ResultClarificationPrimaryDomainLibrary.allCandidates.count)"
        )

        let earnPlan = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: "我想赚钱")!
        assert(earnPlan.domain.id == "wealth_income", "赚钱应识别为财富收入")
        assert(earnPlan.options.contains("获得副业收入"), "赚钱首轮应含获得副业收入")
        assert(!earnPlan.options.contains("创业"), "赚钱禁止输出创业")

        let beautyPlan = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: "我想变美")!
        assert(beautyPlan.domain.id == "appearance", "变美应识别为形象提升")
        assert(beautyPlan.options.contains("改善皮肤状态"), "变美应含改善皮肤状态")
        assert(!beautyPlan.options.contains("减肥"), "变美禁止直接收敛到手段词减肥")

        let successPlan = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: "我想成功")!
        if case .vision = successPlan.interceptor {
        } else {
            failures.append("成功应触发愿景拦截")
        }
        assert(!successPlan.options.contains("创业"), "愿景禁止创业候选")

        let startupPlan = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: "我想创业")!
        if case .method(let label, _) = startupPlan.interceptor {
            assert(label == "创业", "创业手段标签")
        } else {
            failures.append("创业应触发手段拦截")
        }
        assert(startupPlan.questionLead.contains("创业"), "手段拦截应追问通过创业获得什么结果")
        assert(!startupPlan.options.contains("开公司"), "禁止执行/手段候选")

        assert(
            ResultClarificationPrimaryDomainLibrary.isForbiddenNonResult("创业"),
            "创业禁止作为最终结果收敛"
        )
        assert(
            !GoalClarificationStopGate.passesResultSentenceGate(currentNode: "成功"),
            "成功禁止收敛"
        )
        assert(
            GoalClarificationStopGate.passesResultSentenceGate(currentNode: "获得副业收入"),
            "获得副业收入应可收敛"
        )

        let followUp = ResultClarificationFollowUpStrategyEngine.planFirstRound(userInput: "我想赚钱")!
        assert(followUp.options.contains("获得副业收入"), "追问策略引擎应使用 V1 结果库")
        assert(!followUp.options.contains("创业"), "追问策略禁止创业")

        if failures.isEmpty {
            print("PASS primary-domain-library (V1 \(ResultClarificationPrimaryDomainLibrary.allCandidates.count) results)")
        } else {
            fputs("FAIL primary-domain-library\n", stderr)
            for f in failures { fputs("  - \(f)\n", stderr) }
            exit(1)
        }
    }
}
