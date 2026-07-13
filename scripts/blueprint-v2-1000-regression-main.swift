import Foundation

struct RCCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let forbiddenTerms: [String]?
    let mayProceedToValidation: Bool?
    let goalType: String?
}

struct FailureRecord: Encodable {
    let id: Int
    let input: String
    let failures: [String]
}

struct RegressionSummary: Encodable {
    let totalCases: Int
    let passed: Int
    let failed: Int
    let passRate: String
    let topFailureReasons: [String: Int]
    let sampleFailures: [FailureRecord]
}

@main
struct BlueprintV2ThousandRegression {
    static func main() {
        let args = CommandLine.arguments
        let casesPath = args.count > 1
            ? args[1]
            : "scripts/result-clarification-1000-cases.json"
        let limit = args.count > 2 ? Int(args[2]) ?? 1000 : 1000

        let url = URL(fileURLWithPath: casesPath, relativeTo: URL(fileURLWithPath: FileManager.default.currentDirectoryPath))
        let data = try! Data(contentsOf: url)
        let cases = try! JSONDecoder().decode([RCCase].self, from: data)
        let slice = Array(cases.prefix(limit))

        var passed = 0
        var reasonCounts: [String: Int] = [:]
        var failures: [FailureRecord] = []

        for rc in slice {
            let input = makeBlueprintInput(from: rc)
            let plan = BlueprintPlanLocalBuilder.build(input: input)
            let caseFailures = BlueprintV2Auditor.audit(plan: plan, forbiddenTerms: rc.forbiddenTerms ?? [])
            if caseFailures.isEmpty {
                passed += 1
            } else {
                for f in caseFailures {
                    reasonCounts[f, default: 0] += 1
                }
                if failures.count < 40 {
                    failures.append(FailureRecord(id: rc.id, input: rc.input, failures: caseFailures))
                }
            }
        }

        let total = slice.count
        let failed = total - passed
        let rate = total == 0 ? "0%" : String(format: "%.2f%%", Double(passed) / Double(total) * 100)
        let summary = RegressionSummary(
            totalCases: total,
            passed: passed,
            failed: failed,
            passRate: rate,
            topFailureReasons: reasonCounts,
            sampleFailures: failures
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let outDir = URL(fileURLWithPath: "artifacts/blueprint-v2-1000-regression", isDirectory: true)
        try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        let outURL = outDir.appendingPathComponent("latest-summary.json")
        try! encoder.encode(summary).write(to: outURL)

        if failed == 0 {
            let details = slice.map { rc -> [String: Any] in
                let input = makeBlueprintInput(from: rc)
                let plan = BlueprintPlanLocalBuilder.build(input: input)
                return [
                    "id": rc.id,
                    "input": rc.input,
                    "verificationGoal": plan.territory.finalGoal,
                    "criticalGap": plan.verificationPath?.criticalGapName ?? "",
                    "firstFlag": plan.todayFirstFlag.title,
                    "passed": true,
                ] as [String: Any]
            }
            let detailsData = try! JSONSerialization.data(withJSONObject: details, options: [.prettyPrinted, .sortedKeys])
            try! detailsData.write(to: outDir.appendingPathComponent("latest-details.json"))
        }

        print("Blueprint V2 1000-case regression: \(passed)/\(total) passed (\(rate))")
        if !reasonCounts.isEmpty {
            print("Top failures:")
            for (reason, count) in reasonCounts.sorted(by: { $0.value > $1.value }).prefix(12) {
                print("  \(count)x \(reason)")
            }
        }
        if failed > 0 {
            print("Sample failures written to \(outURL.path)")
            for f in failures.prefix(8) {
                print("  #\(f.id) \(f.input.prefix(24))… → \(f.failures.joined(separator: "; "))")
            }
            exit(1)
        }
    }

    private static func makeBlueprintInput(from rc: RCCase) -> BlueprintPlanInput {
        let territory = rc.expectedCategories.first ?? "专属领地"
        let goal = rc.input.trimmingCharacters(in: .whitespacesAndNewlines)
        let position = defaultPosition(for: rc)
        return BlueprintPlanInput(
            territory: territory,
            finalGoal: goal,
            currentPosition: position,
            mainObstacle: defaultObstacle(for: rc),
            dailyTime: "每天 15 分钟"
        )
    }

    private static func defaultPosition(for rc: RCCase) -> String {
        let text = rc.input.lowercased()
        if text.contains("已经") || text.contains("已有") || text.contains("上线") {
            return "已有一定进展，正在验证下一步"
        }
        if rc.mayProceedToValidation == true {
            return "目标已明确，尚未开始验证"
        }
        return "刚开始，还没形成稳定节奏"
    }

    private static func defaultObstacle(for rc: RCCase) -> String {
        "还不清楚下一步具体验证什么"
    }
}

enum BlueprintV2Auditor {
    private static let forbiddenTaskFragments = [
        "记录收入", "记录支出", "制定规则", "现金流盘点", "增收验证", "资产积累",
        "财务自由", "学习阶段", "准备阶段",
    ]

    private static let templateRiskFragments = [
        "每日推进不稳定", "拖延", "懒惰", "连续 3 天无推进",
    ]

    static func audit(plan: BlueprintPlanPayload, forbiddenTerms: [String]) -> [String] {
        _ = forbiddenTerms
        var failures: [String] = []

        failures.append(contentsOf: EvidenceBlueprintValidator.validatePlanPayload(plan))

        if BlueprintPlanLocalBuilder.hasRepetitiveStandards(plan) {
            failures.append("重复或模板化完成标准")
        }

        guard let path = plan.verificationPath, !path.isEmpty else {
            failures.append("缺少 verificationPath")
            return failures
        }
        if path.successPath.isEmpty { failures.append("成功路径为空") }
        if path.criticalGapName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("缺少关键缺口")
        }
        if path.criticalGapReason.count < 8 { failures.append("缺口原因过短") }
        if path.currentStageRisk.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("缺少阶段风险")
        }
        if path.nextStageCondition.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("缺少下一阶段条件")
        }

        for t in templateRiskFragments where path.currentStageRisk.contains(t) {
            failures.append("模板风险：\(t)")
        }

        let flag = plan.todayFirstFlag
        if flag.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("第一旗缺少动作")
        }
        if flag.why.count < 8 { failures.append("第一旗缺少为什么做") }
        let after = flag.afterCompletion.trimmingCharacters(in: .whitespacesAndNewlines)
        if after.isEmpty && !flag.doneStandard.contains("证据") {
            failures.append("第一旗缺少做完获得什么")
        }

        let blob = (
            plan.stages.map(\.name) +
            plan.stages.flatMap(\.levels).map(\.name) +
            plan.stages.flatMap(\.levels).flatMap(\.keyActions).map(\.title) +
            [plan.territory.summary, path.criticalGapReason]
        ).joined(separator: " ")

        for f in forbiddenTaskFragments where blob.contains(f) {
            failures.append("含禁止任务清单片段：\(f)")
        }

        if plan.stages.isEmpty { failures.append("无证据阶段") }
        if plan.stages.count > 6 { failures.append("证据阶段过多") }

        return Array(Set(failures)).sorted()
    }
}
