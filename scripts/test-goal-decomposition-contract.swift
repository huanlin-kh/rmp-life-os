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
        // Expected.
    }
}

private func makeJSON(
    capabilityTree: String,
    milestones: String,
    positionSeeds: String = #"["产品方向完成了吗？"]"#
) -> String {
    """
    {
      "goalDomain": "创业",
      "goalType": "结果型",
      "capabilityTree": \(capabilityTree),
      "milestones": \(milestones),
      "positionSeeds": \(positionSeeds)
    }
    """
}

private let validTree = """
[
  {"id":"direction","title":"明确产品方向","description":"确定用户与核心价值","dependsOn":""},
  {"id":"prototype","title":"完成产品原型","description":"核心流程可以被验证","dependsOn":"direction"},
  {"id":"mvp","title":"完成 MVP","description":"核心功能可运行","dependsOn":"prototype"},
  {"id":"test","title":"完成测试","description":"真实用户完成验证","dependsOn":"mvp"},
  {"id":"launch","title":"正式发布","description":"产品进入公开渠道","dependsOn":"test"}
]
"""

private let validMilestones = """
[
  {"id":"m1","title":"明确产品方向","completionCriteria":"目标用户与核心问题已确定","evidence":["已有方向说明"]},
  {"id":"m2","title":"完成产品原型","completionCriteria":"核心流程已形成完整原型","evidence":["已有完整原型图"]},
  {"id":"m3","title":"完成 MVP","completionCriteria":"用户可完成一次核心流程","evidence":["核心功能可运行"]},
  {"id":"m4","title":"完成测试","completionCriteria":"已有真实测试结论","evidence":["形成测试报告"]},
  {"id":"m5","title":"正式发布","completionCriteria":"产品已在公开渠道可用","evidence":["存在公开访问地址"]}
]
"""

@main
struct GoalDecompositionContractTest {
    static func main() throws {
        let prompt = GoalDecomposerPrompt.makeUserPrompt(
            goal: "上架一个 App",
            completionTime: "180 天"
        )
        expect(prompt.contains("目标：上架一个 App"), "must include goal")
        expect(prompt.contains("完成时间：180 天"), "must include completion time")
        expect(!prompt.contains("当前进度"), "must not inject unsupported user context")
        expect(GoalDecomposerPrompt.system.contains("不是生成 ToDo"), "must prohibit task output")
        expect(GoalDecomposerPrompt.system.contains("evidence"), "must require milestone evidence")

        let validJSON = makeJSON(capabilityTree: validTree, milestones: validMilestones)
        let valid = try GoalDecompositionParser.parse(validJSON)
        expect(valid.milestones.count == 5, "must preserve five milestones")
        expect(valid.milestones[1].evidence == ["已有完整原型图"], "must preserve evidence")
        expect(valid.capabilityTree[1].dependsOn == "direction", "must preserve dependencies")
        expect(valid.capabilityTree[0].dependsOn == nil, "must normalize empty dependency")
        expect(valid.positionSeeds == ["产品方向完成了吗？"], "must preserve position seeds")

        let fenced = """
        ```json
        \(validJSON)
        ```
        """
        let fencedResult = try GoalDecompositionParser.parse(fenced)
        expect(fencedResult == valid, "must parse one markdown fence")

        let tooFew = validMilestones.replacingOccurrences(
            of: #"""
,
  {"id":"m5","title":"正式发布","completionCriteria":"产品已在公开渠道可用","evidence":["存在公开访问地址"]}
"""#,
            with: ""
        )
        expectThrows("reject fewer than five milestones") {
            _ = try GoalDecompositionParser.parse(makeJSON(capabilityTree: validTree, milestones: tooFew))
        }

        let emptyEvidence = validMilestones.replacingOccurrences(
            of: #"["已有完整原型图"]"#,
            with: "[]"
        )
        expectThrows("reject empty evidence") {
            _ = try GoalDecompositionParser.parse(makeJSON(capabilityTree: validTree, milestones: emptyEvidence))
        }

        let danglingTree = validTree.replacingOccurrences(
            of: #""dependsOn":"direction""#,
            with: #""dependsOn":"missing""#
        )
        expectThrows("reject dangling dependency") {
            _ = try GoalDecompositionParser.parse(makeJSON(capabilityTree: danglingTree, milestones: validMilestones))
        }

        let cyclicTree = validTree.replacingOccurrences(
            of: #""dependsOn":"""#,
            with: #""dependsOn":"launch""#,
            options: [],
            range: validTree.range(of: #""dependsOn":"""#)
        )
        expectThrows("reject dependency cycle") {
            _ = try GoalDecompositionParser.parse(makeJSON(capabilityTree: cyclicTree, milestones: validMilestones))
        }

        let duplicateTree = validTree.replacingOccurrences(
            of: #""id":"prototype""#,
            with: #""id":"direction""#
        )
        expectThrows("reject duplicate capability IDs") {
            _ = try GoalDecompositionParser.parse(makeJSON(capabilityTree: duplicateTree, milestones: validMilestones))
        }

        expectThrows("reject empty position seeds") {
            _ = try GoalDecompositionParser.parse(
                makeJSON(capabilityTree: validTree, milestones: validMilestones, positionSeeds: "[]")
            )
        }

        print("goal decomposition contract assertions passed")
    }
}
