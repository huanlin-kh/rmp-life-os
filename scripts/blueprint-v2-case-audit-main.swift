import Foundation

@main
struct BlueprintV2CaseAudit {
    struct CaseSpec {
        let name: String
        let input: BlueprintPlanInput
    }

    static func main() {
        let cases: [CaseSpec] = [
            CaseSpec(
                name: "案例1 · 30天3笔真实订单（已上线+体验用户+无付费）",
                input: BlueprintPlanInput(
                    territory: "副业创业",
                    finalGoal: "30天内获得3笔真实订单",
                    currentPosition: "已上线产品，已获得10位体验用户，无付费用户",
                    mainObstacle: "害怕收费，不知道定什么价",
                    dailyTime: "每天 15 分钟"
                )
            ),
            CaseSpec(
                name: "案例2 · 获得程序员 Offer",
                input: BlueprintPlanInput(
                    territory: "职业发展",
                    finalGoal: "获得第一份程序员 Offer",
                    currentPosition: "自学半年，有基础项目，没有投递过",
                    mainObstacle: "害怕面试失败",
                    dailyTime: "每天 45 分钟"
                )
            ),
            CaseSpec(
                name: "案例3 · 减重10公斤",
                input: BlueprintPlanInput(
                    territory: "身材管理",
                    finalGoal: "3个月内减重10公斤",
                    currentPosition: "体重波动大，饮食和睡眠不稳定",
                    mainObstacle: "周末饮食失控",
                    dailyTime: "每天 30 分钟"
                )
            ),
            CaseSpec(
                name: "案例4 · 副业收入（易偏任务清单的财富域）",
                input: BlueprintPlanInput(
                    territory: "财富自由",
                    finalGoal: "90天内通过副业获得稳定收入",
                    currentPosition: "有技能但从未收过费",
                    mainObstacle: "不知道报什么价",
                    dailyTime: "每天 20 分钟"
                )
            ),
            CaseSpec(
                name: "案例5 · 100个付费用户（产品域）",
                input: BlueprintPlanInput(
                    territory: "产品增长",
                    finalGoal: "获得100个真实付费用户",
                    currentPosition: "MVP 已内测，3人试用，0付费",
                    mainObstacle: "功能还没完善不敢收费",
                    dailyTime: "每天 25 分钟"
                )
            ),
        ]

        var passCount = 0
        for spec in cases {
            let plan = BlueprintPlanLocalBuilder.build(input: spec.input)
            let report = audit(plan: plan, input: spec.input, caseName: spec.name)
            print(report)
            print(String(repeating: "─", count: 72))
            if report.contains("审查结论：PASS") { passCount += 1 }
        }
        print("\n总计：\(passCount)/\(cases.count) 案例通过 V2 审查")
        if passCount < cases.count { exit(1) }
    }

    private static func audit(plan: BlueprintPlanPayload, input: BlueprintPlanInput, caseName: String) -> String {
        var lines: [String] = []
        lines.append("【\(caseName)】")
        lines.append("")

        let path = plan.verificationPath
        let flag = plan.todayFirstFlag

        // 8 required outputs
        lines.append("1 验证目标：\(plan.territory.finalGoal)")
        lines.append("2 成功路径：")
        for (i, step) in (path?.successPath ?? []).enumerated() {
            lines.append("   \(i + 1). \(step)")
        }
        lines.append("3 当前位置：\(plan.territory.currentPosition)")
        lines.append("4 当前最大缺口：\(path?.criticalGapName ?? "（缺失）")")
        lines.append("   原因：\(path?.criticalGapReason ?? "（缺失）")")
        lines.append("5 当前优先关卡：\(path?.currentPriorityLevel ?? "（缺失）")")
        lines.append("6 今日第一旗")
        lines.append("   动作：\(flag.title)")
        lines.append("   为什么做：\(flag.why)")
        lines.append("   做完获得：\(flag.afterCompletion.isEmpty ? flag.doneStandard : flag.afterCompletion)")
        lines.append("7 当前阶段最大风险：\(path?.currentStageRisk ?? "（缺失）")")
        lines.append("8 下一阶段条件：\(path?.nextStageCondition ?? "（缺失）")")
        lines.append("")

        // Evidence stages
        lines.append("证据阶段链：")
        for stage in plan.stages {
            let mark = stage.status == "active" ? " ← 当前" : ""
            lines.append("  · \(stage.name)\(mark) — \(stage.goal)")
            for level in stage.levels {
                lines.append("    关卡：\(level.name) | \(level.goal)")
            }
        }
        lines.append("")

        // Review
        var failures: [String] = []
        let validatorFailures = EvidenceBlueprintValidator.validatePlanPayload(plan)

        if path == nil || path?.isEmpty == true {
            failures.append("缺少 verificationPath")
        }
        if (path?.successPath ?? []).isEmpty { failures.append("成功路径为空") }
        if (path?.criticalGapName ?? "").isEmpty { failures.append("缺少关键缺口名称") }
        if (path?.criticalGapReason ?? "").count < 10 { failures.append("缺口原因过短") }
        if flag.why.count < 8 { failures.append("第一旗缺少为什么做") }
        let after = flag.afterCompletion.isEmpty ? "" : flag.afterCompletion
        if after.isEmpty && !flag.doneStandard.contains("证据") {
            failures.append("第一旗缺少做完获得什么")
        }

        let forbiddenTasks = ["记录收入", "记录支出", "制定规则", "现金流盘点", "增收验证", "资产积累"]
        let blob = (
            plan.stages.flatMap(\.levels).map(\.name) +
            plan.stages.flatMap(\.levels).flatMap(\.keyActions).map(\.title)
        ).joined(separator: " ")
        for f in forbiddenTasks where blob.contains(f) {
            failures.append("含任务清单式内容：\(f)")
        }

        let templateRisks = ["每日推进不稳定", "拖延", "懒惰"]
        let risk = path?.currentStageRisk ?? ""
        for t in templateRisks where risk.contains(t) {
            failures.append("模板风险：\(t)")
        }

        if !failures.isEmpty {
            lines.append("V2 自检 FAIL：")
            failures.forEach { lines.append("  ✗ \($0)") }
        }
        if !validatorFailures.isEmpty {
            lines.append("审查器 FAIL：")
            validatorFailures.forEach { lines.append("  ✗ \($0)") }
        }

        let allFailures = failures + validatorFailures
        if allFailures.isEmpty {
            lines.append("审查结论：PASS — 8 项齐全，无任务清单/模板风险")
        } else {
            lines.append("审查结论：FAIL（\(allFailures.count) 项）")
        }

        return lines.joined(separator: "\n")
    }
}
