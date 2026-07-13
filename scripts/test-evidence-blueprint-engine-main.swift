import Foundation

@main
struct EvidenceBlueprintEngineTest {
    static func main() {
        testOrderGoalProducesEvidencePath()
        testForbiddenFakeEffortRejected()
        testAuditScoreDecision()
        testMeasurementEvidenceActionAllowed()
        testWeightLossEvidencePath()
        testPaidUserGoalKeepsPaymentEvidence()
        testBlueprintPlanPayloadValidation()
        testPathPersonalizerUsesEvidenceStages()
        print("evidence blueprint engine assertions passed")
    }

    private static func testOrderGoalProducesEvidencePath() {
        let input = EvidenceBlueprintInput(
            verificationGoal: "30天获得3笔真实订单",
            territory: "副业创业",
            currentPosition: "有产品想法，还没有用户",
            mainObstacle: "不知道找谁",
            dailyTime: "每天 15 分钟",
            dailyMinutes: 15
        )
        let blueprint = EvidenceBlueprintEngine.generate(from: input)
        expect(blueprint.stages.count >= 3, "order goal should produce at least 3 evidence stages")
        expect(blueprint.stages.first?.name == "方向验证", "first stage should be direction validation")
        expect(blueprint.stages.contains(where: { $0.evidenceGained.contains("体验") || $0.name.contains("体验") }), "should include trial validation stage")

        let gateNames = blueprint.stages.flatMap { $0.gates.map(\.name) }.joined(separator: " ")
        expect(gateNames.contains("第一位体验用户"), "should include first trial user gate")
        expect(gateNames.contains("3 笔真实订单"), "should include target order gate")

        let failures = EvidenceBlueprintValidator.validate(blueprint)
        expect(failures.isEmpty, "order blueprint should pass validator: \(failures.joined(separator: "; "))")
    }

    private static func testForbiddenFakeEffortRejected() {
        let badBlueprint = EvidenceBlueprint(
            verificationGoal: "测试",
            stages: [
                EvidenceStage(
                    id: "bad",
                    order: 1,
                    name: "学习阶段",
                    evidenceGained: "学会了",
                    stageRisk: "假风险",
                    nextStageCondition: "假条件",
                    gates: [
                        EvidenceGate(
                            id: "g1",
                            name: "整理资料",
                            stateChange: "从没有资料变成有资料",
                            actions: [
                                MinimalVerificationAction(
                                    id: "a1",
                                    title: "学习课程",
                                    completionStandard: "看完",
                                    evidenceGained: "学会了",
                                    estimatedMinutes: 15
                                ),
                            ]
                        ),
                    ]
                ),
            ]
        )
        let failures = EvidenceBlueprintValidator.validate(badBlueprint)
        expect(!failures.isEmpty, "fake effort blueprint should fail validation")
        expect(failures.contains(where: { $0.contains("整理") || $0.contains("学习") }), "should flag forbidden tokens")
    }

    private static func testAuditScoreDecision() {
        let good = EvidenceBlueprintEngine.generate(
            from: EvidenceBlueprintInput(
                verificationGoal: "30天获得3笔真实订单",
                territory: "副业创业",
                currentPosition: "有产品想法，还没有用户",
                mainObstacle: "不知道找谁",
                dailyTime: "每天 15 分钟",
                dailyMinutes: 15
            )
        )
        let goodScore = EvidenceBlueprintValidator.score(good)
        expect(goodScore.score == 10, "good evidence path should score 10, got \(goodScore.score): \(goodScore.failures)")
        expect(goodScore.decision == "PASS", "good evidence path should PASS")

        let polluted = EvidenceBlueprint(
            verificationGoal: "提升能力",
            stages: [
                EvidenceStage(
                    id: "s1",
                    order: 1,
                    name: "准备阶段",
                    evidenceGained: "能力提升",
                    stageRisk: "继续做但没反馈",
                    nextStageCondition: "继续做",
                    gates: [
                        EvidenceGate(
                            id: "g1",
                            name: "学习知识",
                            stateChange: "看完资料",
                            actions: [
                                MinimalVerificationAction(
                                    id: "a1",
                                    title: "研究市场并优化方案",
                                    completionStandard: "看资料",
                                    evidenceGained: "",
                                    estimatedMinutes: 60
                                ),
                            ]
                        ),
                    ]
                ),
            ]
        )
        let pollutedScore = EvidenceBlueprintValidator.score(polluted)
        expect(pollutedScore.score < 8, "polluted task tree should score below 8, got \(pollutedScore.score)")
        expect(pollutedScore.decision == "REGENERATE", "polluted task tree should regenerate")
    }

    private static func testMeasurementEvidenceActionAllowed() {
        let action = MinimalVerificationAction(
            id: "measure-weight",
            title: "记录体重",
            completionStandard: "得到今天体重数字",
            evidenceGained: "当前体重基线",
            estimatedMinutes: 5
        )
        expect(!EvidenceBlueprintValidator.containsForbiddenFakeEffort(action.title), "weight measurement should be allowed as evidence")
        let failures = EvidenceBlueprintValidator.validateAction(action, gateName: "获得当前体重基线")
        expect(failures.isEmpty, "weight measurement action should pass: \(failures.joined(separator: "; "))")
    }

    private static func testWeightLossEvidencePath() {
        let plan = BlueprintPlanLocalBuilder.build(
            input: BlueprintPlanInput(
                territory: "身材管理",
                finalGoal: "3 个月内减脂 8 斤",
                currentPosition: "刚开始散步",
                mainObstacle: "晚上刷手机",
                dailyTime: "每天 30 分钟"
            )
        )
        let allText = plan.stages.flatMap(\.levels).map(\.name).joined(separator: " ")
        expect(allText.contains("第一") || allText.contains("公斤") || allText.contains("斤"), "weight loss plan should have measurable gate")
        expect(!allText.contains("记录连续"), "should not contain todo-style recording gate")
        expect(!allText.contains("整理"), "should not contain organizing tasks")

        let payloadFailures = EvidenceBlueprintValidator.validatePlanPayload(plan)
        expect(payloadFailures.isEmpty, "weight loss plan payload should pass: \(payloadFailures.joined(separator: "; "))")
    }

    private static func testPaidUserGoalKeepsPaymentEvidence() {
        let plan = BlueprintPlanLocalBuilder.build(
            input: BlueprintPlanInput(
                territory: "产品增长",
                finalGoal: "获得100个真实付费用户",
                currentPosition: "MVP 已内测，3人试用，0付费",
                mainObstacle: "功能还没完善不敢收费",
                dailyTime: "每天 25 分钟"
            )
        )
        let path = plan.verificationPath?.successPath.joined(separator: " ") ?? ""
        expect(path.contains("付费用户"), "paid-user goal should keep paid-user gates")
        expect(path.contains("获得第一位付费用户"), "paid-user goal should include first paid user gate")
        expect(!path.contains("100 个真实用户"), "paid-user goal must not degrade to generic real users")
        let payloadFailures = EvidenceBlueprintValidator.validatePlanPayload(plan)
        expect(payloadFailures.isEmpty, "paid-user plan payload should pass: \(payloadFailures.joined(separator: "; "))")
    }

    private static func testBlueprintPlanPayloadValidation() {
        let plan = BlueprintPlanLocalBuilder.build(
            input: BlueprintPlanInput(
                territory: "创业",
                finalGoal: "30天获得3笔真实订单",
                currentPosition: "有 MVP",
                mainObstacle: "没有客户",
                dailyTime: "每天 15 分钟"
            )
        )
        expect(plan.verificationPath?.successPath.isEmpty == false, "plan should include success path")
        expect(plan.verificationPath?.criticalGapName.isEmpty == false, "plan should include critical gap")
        expect(plan.todayFirstFlag.why.count >= 8, "today first flag should explain why")
        expect(!plan.todayFirstFlag.afterCompletion.isEmpty || plan.todayFirstFlag.doneStandard.contains("证据"), "today first flag should declare after-completion evidence")
        expect(plan.stages.allSatisfy { $0.goal.hasPrefix("获得证据：") }, "all stages should declare evidence gained")
        expect(plan.stages.flatMap(\.levels).allSatisfy { $0.goal.hasPrefix("状态变化：") }, "all levels should declare state change")
        expect(plan.stages.flatMap(\.levels).flatMap(\.keyActions).allSatisfy { $0.doneStandard.contains("证据") }, "all actions should declare evidence")
        expect(!BlueprintPlanLocalBuilder.hasRepetitiveStandards(plan), "plan should not have repetitive standards")
        let auditScore = EvidenceBlueprintValidator.scorePlanPayload(plan)
        expect(auditScore.score == 10, "plan payload should score 10, got \(auditScore.score): \(auditScore.failures)")
        expect(auditScore.decision == "PASS", "plan payload should PASS")
    }

    private static func testPathPersonalizerUsesEvidenceStages() {
        let stages = TerritoryPlanningPathPersonalizer.stages(
            territoryName: "创业",
            endpoint: "30天获得3笔真实订单"
        )
        expect(stages.count >= 3, "personalizer should return evidence stages")
        expect(stages.first?.subtitle.contains("获得证据") == true, "personalizer subtitle should be evidence-driven")
        let allGoals = stages.flatMap(\.goals).joined(separator: " ")
        expect(allGoals.contains("体验用户") || allGoals.contains("付费") || allGoals.contains("订单"), "personalizer goals should be state-change gates")
        expect(!(stages.first?.phaseLabel.contains("准备") == true), "should not use preparation phase naming")
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        if !condition() {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }
}
