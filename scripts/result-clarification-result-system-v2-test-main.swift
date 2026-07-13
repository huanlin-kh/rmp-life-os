import Foundation

@main
struct ResultSystemV2Test {
    static func main() {
        var failures: [String] = []

        func assert(_ condition: Bool, _ message: String) {
            if !condition { failures.append(message) }
        }

        // 架构常量
        assert(
            ResultClarificationResultSystemV2.standardResultCount == 20,
            "应有 20 个标准结果"
        )
        assert(
            ResultClarificationResultSystemV2.semanticDomainCount == 8,
            "应有 8 个语义域"
        )

        // 用户文档示例：我想暴富 → 财富收入 → 获得第一桶金
        let baofu = ResultClarificationResultSystemV2.process(userInput: "我想暴富")
        assert(baofu.semanticDomain == .wealthIncome, "暴富 → 财富收入")
        assert(
            baofu.primaryResult?.id == "wealth.first_pot",
            "暴富主结果应为第一桶金，实际：\(baofu.primaryResult?.text ?? "nil")"
        )
        assert(
            baofu.candidateResults.first == "获得第一桶金（1万+）",
            "暴富候选应置顶第一桶金，实际：\(baofu.candidateResults)"
        )

        // 赚钱/搞钱/财务自由 → 财富收入，不同主结果
        let earn = ResultClarificationResultSystemV2.process(userInput: "我想赚钱")
        assert(earn.semanticDomain == .wealthIncome, "赚钱 → 财富收入")
        assert(earn.primaryResult?.id == "wealth.side_income", "赚钱 → 副业收入")

        let gaopian = ResultClarificationResultSystemV2.process(userInput: "我想搞钱")
        assert(gaopian.primaryResult?.id == "wealth.side_income", "搞钱 → 副业收入")

        let freedom = ResultClarificationResultSystemV2.process(userInput: "我想财务自由")
        assert(freedom.primaryResult?.id == "wealth.stable_cashflow", "财务自由 → 稳定现金流")

        // 变美 → 形象提升
        let beauty = ResultClarificationResultSystemV2.process(userInput: "我想变美")
        assert(beauty.semanticDomain == .appearance, "变美 → 形象提升")
        assert(beauty.primaryResult?.id == "appearance.body_fat", "变美 → 减脂")

        // 表达归一
        assert(
            ResultClarificationResultSystemV2.normalizeExpression("我想赚钱") == "赚钱",
            "表达层应剥壳"
        )

        // 多候选展示（Step 4）
        let candidates = baofu.candidateResults
        assert(candidates.count == 4, "应展示 4 个候选")
        assert(
            Set(candidates).isSubset(of: Set(ResultClarificationResultLibraryV1.results(for: .wealthIncome).map(\.text))),
            "候选必须来自同域 20 库"
        )

        // 接入 PrimaryDomainLibrary
        let plan = ResultClarificationPrimaryDomainLibrary.firstRoundPlan(userInput: "我想暴富")!
        assert(plan.domain.id == "wealth_income", "PrimaryDomain 应识别财富收入")
        assert(
            plan.options.first?.contains("第一桶金") == true,
            "PrimaryDomain 候选应经 V2 重排：\(plan.options)"
        )

        // 接入 FiveLayerOrchestrator
        let turn = ResultClarificationFiveLayerOrchestrator.turn(
            userMessage: "我想暴富",
            initialWish: "我想暴富"
        )
        assert(
            turn.localState.pendingOptions.first?.contains("第一桶金") == true
                || turn.reply.contains("第一桶金"),
            "编排器首轮应经 V2 路由：\(turn.localState.pendingOptions)"
        )

        // 禁止跨域
        let job = ResultClarificationResultSystemV2.process(userInput: "我想拿Offer")
        assert(job.semanticDomain == .jobHunting, "Offer → 求职就业")
        assert(!job.candidateResults.contains("获得副业收入"), "求职禁止跨域推荐财富结果")

        if failures.isEmpty {
            print("PASS result-system-v2 (\(ResultClarificationResultSystemV2.expressionCoverage.count) coverage entries)")
        } else {
            fputs("FAIL result-system-v2\n", stderr)
            for f in failures { fputs("  - \(f)\n", stderr) }
            exit(1)
        }
    }
}
