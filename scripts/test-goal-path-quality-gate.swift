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
    } catch {}
}

@main
enum GoalPathQualityGateTests {
    static func main() throws {
        let repairJSON = #"""
        {
          "decision": "repair",
          "issues": [
            {
              "stageId": "stage_2",
              "type": "genericStage",
              "reason": "该阶段可以原样用于完全不同的目标"
            }
          ],
          "missingSuccessEvidence": [],
          "repairInstructions": ["用目标专属状态变化重写第二阶段"]
        }
        """#
        let repair = try GoalPathCriticParser.parse(repairJSON)
        expect(repair.decision == .repair, "generic path requests repair")
        expect(repair.issues.first?.type == .genericStage, "issue type is preserved")
        let wrappedRepair = "审查完成。```json\n\(repairJSON)\n```"
        let relayRepair = try GoalPathCriticParser.parse(wrappedRepair)
        expect(relayRepair.decision == .repair, "extract relay-wrapped critic JSON")

        let blockingIssue = GoalPathCriticIssue(
            stageId: "stage_2",
            type: .unverifiable,
            reason: "没有现实完成证据"
        )
        expectThrows("accept cannot contain blocking issues") {
            try GoalPathCriticParser.validate(GoalPathCriticReview(
                decision: .accept,
                issues: [blockingIssue],
                missingSuccessEvidence: [],
                repairInstructions: []
            ))
        }
        expectThrows("repair requires instructions") {
            try GoalPathCriticParser.validate(GoalPathCriticReview(
                decision: .repair,
                issues: [blockingIssue],
                missingSuccessEvidence: [],
                repairInstructions: []
            ))
        }
        expect(GoalPathCriticPrompt.system.contains("不能生成替代路径"), "critic cannot replace architect")
        expect(GoalPathCriticPrompt.system.contains("完全不同的目标"), "critic checks replaceable generic stages")

        print("goal path quality gate assertions passed")
    }
}
