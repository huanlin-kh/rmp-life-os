//
//  PositionStageMapValidator.swift
//  mylifeos
//
//  RMP 当前位置引擎 V1 · 阶段图校验与输出门禁
//

import Foundation

enum PositionStageMapValidator {
    static let genericPlaceholderNames: Set<String> = [
        "澄清现状",
        "最小验证",
        "稳定推进",
        "验证验收",
        "现状澄清",
        "路径验证",
        "能力建设",
        "成果达成",
    ]

    static func validate(_ map: PositionStageMap) -> [String] {
        var failures: [String] = []

        if map.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("verificationGoal 为空")
        }

        if map.stages.count < 3 || map.stages.count > 5 {
            failures.append("阶段数量必须在 3-5，当前 \(map.stages.count)")
        }

        let ids = map.stages.map(\.id)
        if Set(ids).count != ids.count {
            failures.append("阶段 ID 重复")
        }

        let orders = map.stages.map(\.order).sorted()
        let expectedOrders = Array(1 ... map.stages.count)
        if orders != expectedOrders {
            failures.append("阶段 order 必须连续从 1 递增")
        }

        for stage in map.stages {
            failures.append(contentsOf: validateStage(stage, in: map))
        }

        if let last = map.stages.max(by: { $0.order < $1.order }) {
            let goal = map.verificationGoal.lowercased()
            let exitBlob = last.exitConditions.map(\.description).joined(separator: " ").lowercased()
            if !sharesGoalSemantics(goal: goal, text: exitBlob) {
                failures.append("最后阶段退出条件与验证目标不一致")
            }
        }

        let names = map.stages.map(\.name)
        if Set(names).count != names.count {
            failures.append("多个阶段名称重复")
        }

        return failures
    }

    static func passesOutputGate(
        _ assessment: PositionAssessment,
        stageMap: PositionStageMap,
        evidence: [PositionEvidence]
    ) -> [String] {
        switch assessment.status {
        case .needsMoreEvidence:
            var failures: [String] = []
            if assessment.followUpQuestion?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false {
                failures.append("needsMoreEvidence 必须包含一个追问")
            }
            if assessment.currentStageID != nil {
                failures.append("needsMoreEvidence 不得伪造当前阶段")
            }
            return failures

        case .invalidStageMap:
            return ["invalidStageMap"]

        case .located, .goalCompleted:
            return validateCompleteAssessment(assessment, stageMap: stageMap, evidence: evidence)
        }
    }

    private static func validateStage(_ stage: PositionStage, in map: PositionStageMap) -> [String] {
        var failures: [String] = []

        if stage.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            failures.append("阶段 \(stage.order) 名称为空")
        }
        if genericPlaceholderNames.contains(stage.name) {
            failures.append("阶段 \(stage.order) 使用了通用占位名称：\(stage.name)")
        }
        if stage.entryConditions.isEmpty {
            failures.append("阶段 \(stage.order) 缺少进入条件")
        }
        if stage.exitConditions.isEmpty {
            failures.append("阶段 \(stage.order) 缺少退出条件")
        }
        if stage.evidenceRequirements.isEmpty {
            failures.append("阶段 \(stage.order) 缺少证据要求")
        }

        let criterionIDs = Set(
            stage.entryConditions.map(\.id) + stage.exitConditions.map(\.id)
        )
        for requirement in stage.evidenceRequirements {
            if requirement.satisfiesCriterionIDs.isEmpty {
                failures.append("阶段 \(stage.order) 证据要求未绑定条件")
            }
            for criterionID in requirement.satisfiesCriterionIDs where !criterionIDs.contains(criterionID) {
                failures.append("阶段 \(stage.order) 证据要求引用了不存在的条件 \(criterionID)")
            }
        }

        if stage.order > 1,
           let previous = map.stage(byOrder: stage.order - 1) {
            let previousExit = previous.exitConditions.map(\.description).joined(separator: " ")
            let currentEntry = stage.entryConditions.map(\.description).joined(separator: " ")
            if !areStagesContinuous(previousExit: previousExit, currentEntry: currentEntry) {
                failures.append("阶段 \(previous.order) 到 \(stage.order) 存在无法解释的跳跃")
            }
        }

        return failures
    }

    private static func validateCompleteAssessment(
        _ assessment: PositionAssessment,
        stageMap: PositionStageMap,
        evidence: [PositionEvidence]
    ) -> [String] {
        var failures: [String] = []

        if assessment.stageMapID != stageMap.id {
            failures.append("assessment 引用了错误的 stageMapID")
        }
        if assessment.stageMapVersion != stageMap.version {
            failures.append("assessment 引用了过期的 stageMapVersion")
        }

        if assessment.status == .located {
            guard let stageID = assessment.currentStageID,
                  let stageName = assessment.currentStageName,
                  let order = assessment.currentStageOrder,
                  !stageID.isEmpty,
                  !stageName.isEmpty else {
                failures.append("缺少当前阶段（我在哪）")
                return failures
            }
            if stageMap.stage(byID: stageID) == nil {
                failures.append("当前阶段 ID 不存在于阶段图")
            }
            if order < 1 || order > stageMap.stages.count {
                failures.append("当前阶段 order 无效")
            }
        }

        if assessment.satisfiedEvidence.isEmpty, !assessment.isDefaultStagePrediction {
            failures.append("缺少已满足证据（为什么在这）")
        }

        if assessment.reason?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty != false {
            failures.append("缺少判断原因（为什么在这）")
        }

        if assessment.status == .located {
            if assessment.nextStageGap == nil
                || assessment.nextStageGap?.gaps.isEmpty != false {
                failures.append("缺少下一阶段差距（距离下一阶段差什么）")
            }
            if assessment.unmetCriteria.isEmpty {
                failures.append("缺少未满足条件（距离下一阶段差什么）")
            }
        }

        if assessment.nextAction == nil {
            failures.append("缺少下一步行动（下一步干什么）")
        }

        let evidenceIDs = Set(evidence.map(\.id))
        let criterionIDs = Set(
            stageMap.stages.flatMap { stage in
                stage.entryConditions.map(\.id) + stage.exitConditions.map(\.id)
            }
        )

        for match in assessment.satisfiedEvidence {
            if !evidenceIDs.contains(match.evidenceID) {
                failures.append("引用了不存在的 evidenceID")
            }
            if !criterionIDs.contains(match.criterionID) {
                failures.append("引用了不存在的 criterionID")
            }
        }

        for gap in assessment.unmetCriteria where !criterionIDs.contains(gap.criterionID) {
            failures.append("未满足条件引用了不存在的 criterionID")
        }

        if let action = assessment.nextAction,
           !criterionIDs.contains(action.addressesCriterionID) {
            failures.append("下一步行动引用了不存在的 criterionID")
        }

        return failures
    }

    private static func sharesGoalSemantics(goal: String, text: String) -> Bool {
        if text.isEmpty { return false }
        let goalTokens = tokenize(goal)
        let textTokens = tokenize(text)
        if goalTokens.isEmpty { return true }
        let overlap = goalTokens.intersection(textTokens)
        return !overlap.isEmpty || text.contains(goal) || goal.contains(text)
    }

    private static func areStagesContinuous(previousExit: String, currentEntry: String) -> Bool {
        let exitTokens = tokenize(previousExit)
        let entryTokens = tokenize(currentEntry)
        if exitTokens.isEmpty || entryTokens.isEmpty { return true }
        return !exitTokens.intersection(entryTokens).isEmpty
            || previousExit.contains("完成")
            || currentEntry.contains("已")
    }

    private static func tokenize(_ text: String) -> Set<String> {
        Set(
            text
                .lowercased()
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count >= 2 }
        )
    }
}
