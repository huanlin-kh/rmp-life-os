import Foundation

private func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

private func expectThrows(_ message: String, _ operation: () throws -> Void) {
    do {
        try operation()
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    } catch {
        return
    }
}

private func json(_ nodes: [(String, String)]) -> String {
    let payload: [String: Any] = [
        "summaryPath": nodes.map { ["title": $0.0, "description": $0.1] },
    ]
    let data = try! JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
    return String(data: data, encoding: .utf8)!
}

private let validNodes = [
    ("锁定变现方向", "说清能为谁解决什么问题"),
    ("验证真实需求", "确认潜在客户愿意为结果付费"),
    ("形成可售方案", "明确交付内容与成功标准"),
    ("跑通首单闭环", "完成获客成交交付并收到收入"),
]

@main
private enum GrowthPathCompressorContractTests {
    static func main() throws {
        let valid = try SummaryGrowthPathParser.parse(json(validNodes))
        expect(valid.summaryPath.count == 4, "preserve four strategic stages")
        expect(valid.summaryPath[0].title == "锁定变现方向", "preserve goal-specific title")

        expectThrows("reject fewer than three nodes") {
            _ = try SummaryGrowthPathParser.parse(json(Array(validNodes.prefix(2))))
        }
        expectThrows("reject more than six nodes") {
            _ = try SummaryGrowthPathParser.parse(json(validNodes + [
                ("建立转介来源", "已付费客户愿意推荐新客户"),
                ("扩大稳定收入", "副业收入可以被稳定地复现"),
                ("形成长期复利", "收入来源能够持续积累价值"),
            ]))
        }
        expectThrows("reject title shorter than two Han characters") {
            var nodes = validNodes
            nodes[0] = ("找", "说清能为谁解决什么问题")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject title longer than six Han characters") {
            var nodes = validNodes
            nodes[0] = ("锁定个人副业变现方向", "说清能为谁解决什么问题")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject description shorter than four characters") {
            var nodes = validNodes
            nodes[0] = ("锁定变现方向", "方向明")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject description longer than eighteen characters") {
            var nodes = validNodes
            nodes[0] = ("锁定变现方向", "说清自己能够为哪一类具体客户解决哪一个真实且愿意付费的问题")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject duplicate title") {
            var nodes = validNodes
            nodes[1] = ("锁定变现方向", "确认潜在客户愿意为结果付费")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject screenshot generic path") {
            _ = try SummaryGrowthPathParser.parse(json([
                ("明确边界", "清晰定义目标范围"),
                ("产出成果", "持续形成可验证成果"),
                ("验收稳定", "确认结果并关闭问题"),
            ]))
        }
        expectThrows("reject forbidden technical term") {
            var nodes = validNodes
            nodes[1] = ("建立接口能力", "使用接口完成客户交付流程")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject task phrasing") {
            var nodes = validNodes
            nodes[1] = ("编写销售清单", "按照清单执行所有销售任务")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject percentage") {
            var nodes = validNodes
            nodes[1] = ("验证真实需求", "潜在客户付费意愿达到80%")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject schedule") {
            var nodes = validNodes
            nodes[1] = ("验证真实需求", "预计30天确认客户付费意愿")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }
        expectThrows("reject reward") {
            var nodes = validNodes
            nodes[1] = ("验证真实需求", "确认需求后获得金币奖励")
            _ = try SummaryGrowthPathParser.parse(json(nodes))
        }

        let fenced = "```json\n\(json(validNodes))\n```"
        let fencedPath = try SummaryGrowthPathParser.parse(fenced)
        expect(fencedPath == valid, "strip one markdown fence")

        let decomposition = GoalDecomposition(
            goalDomain: "事业项目",
            goalType: "成果型目标",
            capabilityTree: [
                GoalCapabilityNode(
                    id: "direction",
                    title: "找到方向",
                    description: "明确真正需要解决的问题",
                    dependsOn: nil
                ),
            ],
            milestones: (1 ... 5).map { index in
                GoalMilestone(
                    id: "m\(index)",
                    title: "阶段成果\(index)",
                    completionCriteria: "能够验证阶段成果",
                    evidence: ["保留对应验证证据"]
                )
            },
            positionSeeds: ["目前还缺少什么？"]
        )
        expect(
            GrowthPathCompressorPrompt.system.contains("识别用户目标的精确终点状态"),
            "must reason from the exact end state"
        )
        expect(
            GrowthPathCompressorPrompt.system.contains("复制到一个完全无关的目标"),
            "must reject replaceable generic stages"
        )
        expect(GrowthPathCompressorPrompt.system.contains("可观察"), "must require observable results")
        let userPrompt = try GrowthPathCompressorPrompt.makeUserPrompt(
            goal: "上架应用",
            decomposition: decomposition
        )
        expect(userPrompt.contains("\"goal\""), "must include goal")
        expect(userPrompt.contains("\"capabilityTree\""), "must include capability tree")
        expect(userPrompt.contains("\"milestones\""), "must include milestones")

        print("growth path compressor assertions passed")
    }
}
