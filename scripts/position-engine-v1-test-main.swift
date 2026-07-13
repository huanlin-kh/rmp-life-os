import Foundation

@main
enum PositionEngineV1Tests {
    static func main() {
        testDynamicStageGeneration()
        testDistinctGoalsDoNotShareTemplate()
        testOrderGoalBuildsEvidenceNavigation()
        testEvidenceLocatesDistanceToOrderGoal()
        testProductWithUsersNoPaymentStaysBeforeRevenue()
        testPaymentWithoutPriorEvidenceDoesNotSkipStages()
        testGoalCompleted()
        testNeedsMoreEvidenceWithoutFacts()
        testOutputGateFailsWhenMissingFields()
        testStageMapInvalidatesOnGoalChange()
        testRemoteGenerationBudgetKeepsGrowthPathInteractive()
        print("PASS Position Engine V1")
    }

    private static func testDynamicStageGeneration() {
        let goals = [
            "获得足以覆盖生活费的被动收入",
            "获得第一份程序员Offer",
            "减重10公斤",
        ]

        for goal in goals {
            let map = PositionStageGenerator.localStageMap(
                input: .init(
                    verificationGoal: goal,
                    completionProof: goal,
                    northStar: "",
                    mainLine: "",
                    territoryName: ""
                )
            )
            precondition(map.stages.count >= 3 && map.stages.count <= 5, goal)
            precondition(PositionStageMapValidator.validate(map).isEmpty, "\(goal) invalid: \(PositionStageMapValidator.validate(map))")
        }
    }

    private static func testDistinctGoalsDoNotShareTemplate() {
        let passive = stageNames(for: "获得足以覆盖生活费的被动收入")
        let offer = stageNames(for: "获得第一份程序员Offer")
        let weight = stageNames(for: "减重10公斤")

        precondition(passive != offer, "被动收入与 Offer 不应共用阶段模板")
        precondition(passive != weight, "被动收入与减重不应共用阶段模板")
        precondition(offer != weight, "Offer 与减重不应共用阶段模板")

        let banned = ["澄清现状", "最小验证", "稳定推进", "验证验收"]
        for names in [passive, offer, weight] {
            precondition(Set(names).isDisjoint(with: banned), "不应出现固定四阶段：\(names)")
        }
    }

    private static func testOrderGoalBuildsEvidenceNavigation() {
        let map = stageNamesMap(for: "30天获得3笔真实订单")
        let names = map.stages.map(\.name)
        precondition(names.contains("明确目标用户"), "订单目标必须先生成目标用户阶段：\(names)")
        precondition(names.contains("获得体验用户"), "订单目标必须生成体验用户阶段：\(names)")
        precondition(names.contains("获得第一位付费用户"), "订单目标必须生成付费用户阶段：\(names)")
        precondition(names.last?.contains("3笔订单") == true || names.last?.contains("真实订单") == true, "最后阶段必须对应3笔订单：\(names)")

        for stage in map.stages {
            precondition(!stage.entryConditions.isEmpty, "阶段必须有进入证据：\(stage.name)")
            precondition(!stage.exitConditions.isEmpty, "阶段必须有完成证据：\(stage.name)")
            precondition(!stage.evidenceRequirements.isEmpty, "阶段必须有证据要求：\(stage.name)")
        }
    }

    private static func testEvidenceLocatesDistanceToOrderGoal() {
        let map = stageNamesMap(for: "30天获得3笔真实订单")
        let evidence = [
            evidence("已有可交付产品", kind: .artifact),
            evidence("已有2位体验用户", kind: .externalValidation),
        ]
        let (assessment, collected) = assess(map: map, evidence: evidence)
        precondition(assessment.status == .located, assessment.status.rawValue)
        precondition(assessment.currentStageName == "获得体验用户", assessment.currentStageName ?? "")
        precondition(assessment.nextStageGap?.gaps.count == 1, "只能输出一个差距：\(assessment.nextStageGap?.gaps ?? [])")
        precondition(assessment.nextStageGap?.gaps.first?.contains("3位体验用户") == true, assessment.nextStageGap?.gaps.first ?? "")
        precondition(assessment.nextAction?.action.contains("体验用户") == true, assessment.nextAction?.action ?? "")
        precondition(PositionStageMapValidator.passesOutputGate(assessment, stageMap: map, evidence: collected).isEmpty)
    }

    private static func testProductWithUsersNoPaymentStaysBeforeRevenue() {
        let map = stageNamesMap(for: "获得足以覆盖生活费的被动收入")
        let evidence = [
            evidence("已有可交付产品", kind: .artifact),
            evidence("已获得10位体验用户", kind: .externalValidation),
        ]
        let (assessment, collected) = assess(map: map, evidence: evidence)
        precondition(assessment.status == .located, assessment.status.rawValue)
        precondition(assessment.currentStageName == "建立收入来源", assessment.currentStageName ?? "")
        precondition(assessment.nextStageGap?.gaps.isEmpty == false, "must have gap")
        precondition(assessment.nextAction != nil, "must have next action")
        precondition(PositionStageMapValidator.passesOutputGate(assessment, stageMap: map, evidence: collected).isEmpty)
    }

    private static func testPaymentWithoutPriorEvidenceDoesNotSkipStages() {
        let map = stageNamesMap(for: "获得足以覆盖生活费的被动收入")
        let evidence = [evidence("已经收到第一笔付款", kind: .externalValidation)]
        let (assessment, _) = assess(map: map, evidence: evidence)
        precondition(assessment.status == .located)
        precondition(assessment.currentStageOrder ?? 99 <= 2, "不能因单笔付款直接跳到后期阶段")
    }

    private static func testGoalCompleted() {
        let map = stageNamesMap(for: "减重10公斤")
        let evidence = [
            evidence("已开始记录体重并完成首次训练", kind: .measurement),
            evidence("已连续多周保持训练节奏", kind: .behavior),
            evidence("体重已连续多周下降", kind: .measurement),
            evidence("已达到减重10公斤", kind: .measurement),
        ]
        let (assessment, collected) = assess(map: map, evidence: evidence)
        precondition(assessment.status == .goalCompleted, assessment.status.rawValue)
        precondition(PositionStageMapValidator.passesOutputGate(assessment, stageMap: map, evidence: collected).isEmpty)
    }

    private static func testNeedsMoreEvidenceWithoutFacts() {
        let map = stageNamesMap(for: "获得第一份程序员Offer")
        let (assessment, collected) = assess(map: map, evidence: [])
        precondition(assessment.status == .needsMoreEvidence, assessment.status.rawValue)
        precondition(assessment.currentStageOrder == nil, "无证据不得默认阶段1")
        precondition(assessment.followUpQuestion?.isEmpty == false, "无证据必须追问一个关键事实")
        precondition(PositionStageMapValidator.passesOutputGate(assessment, stageMap: map, evidence: collected).isEmpty)
    }

    private static func testOutputGateFailsWhenMissingFields() {
        let map = stageNamesMap(for: "获得第一份程序员Offer")
        let broken = PositionAssessment(
            stageMapID: map.id,
            stageMapVersion: map.version,
            status: .located,
            currentStageID: map.stages.first?.id,
            currentStageOrder: 1,
            currentStageName: map.stages.first?.name,
            satisfiedEvidence: [],
            unmetCriteria: [],
            reason: nil,
            nextStageGap: nil,
            nextAction: nil,
            confidence: 0.5,
            followUpQuestion: nil
        )
        let failures = PositionStageMapValidator.passesOutputGate(broken, stageMap: map, evidence: [])
        precondition(!failures.isEmpty, "缺少四问答案时必须 FAIL")
    }

    private static func testStageMapInvalidatesOnGoalChange() {
        let goal = "获得足以覆盖生活费的被动收入"
        let first = stageNamesMap(for: goal)
        precondition(!first.isStale(comparedTo: goal, completionProof: goal))
        precondition(first.isStale(comparedTo: "获得第一份程序员Offer", completionProof: "获得第一份程序员Offer"))
    }

    private static func testRemoteGenerationBudgetKeepsGrowthPathInteractive() {
        precondition(
            PositionStageGenerator.remoteStageMapBudgetNanoseconds <= 2_000_000_000,
            "成长路线页远程 AI 等待预算必须 <= 2 秒，保证首屏 2-3 秒内可交互"
        )
    }

    private static func stageNames(for goal: String) -> [String] {
        stageNamesMap(for: goal).stages.map(\.name)
    }

    private static func stageNamesMap(for goal: String) -> PositionStageMap {
        PositionStageGenerator.localStageMap(
            input: .init(
                verificationGoal: goal,
                completionProof: goal,
                northStar: "",
                mainLine: "",
                territoryName: ""
            )
        )
    }

    private static func assess(map: PositionStageMap, evidence: [PositionEvidence]) -> (PositionAssessment, [PositionEvidence]) {
        let collected = PositionEvidenceCollector.collect(
            from: .init(
                verificationGoal: map.verificationGoal,
                completionProof: map.verificationGoal,
                quickDirection: nil,
                chatMessages: [],
                userStatements: [],
                existingEvidence: evidence
            )
        )
        let assessment = PositionAssessmentEngine.assess(input: .init(stageMap: map, evidence: collected))
        return (assessment, collected)
    }

    private static func evidence(_ fact: String, kind: PositionEvidenceKind) -> PositionEvidence {
        PositionEvidence(
            fact: fact,
            kind: kind,
            source: .userStatement,
            confidence: 0.85
        )
    }
}
