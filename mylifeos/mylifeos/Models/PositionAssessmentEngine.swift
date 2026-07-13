//
//  PositionAssessmentEngine.swift
//  mylifeos
//
//  RMP 当前位置引擎 V1 · AI 位置判断、差距分析、下一步行动
//

import Foundation

enum PositionAssessmentEngine {
    struct Input: Equatable {
        let stageMap: PositionStageMap
        let evidence: [PositionEvidence]
    }

    static func assess(input: Input) -> PositionAssessment {
        let local = locateContinuously(stageMap: input.stageMap, evidence: input.evidence)
        return enrichWithGapAndAction(assessment: local, stageMap: input.stageMap, evidence: input.evidence)
    }

    static func locateContinuously(
        stageMap: PositionStageMap,
        evidence: [PositionEvidence]
    ) -> PositionAssessment {
        let validEvidence = evidence.filter { $0.confidence >= 0.70 }
        let sortedStages = stageMap.stages.sorted { $0.order < $1.order }

        guard hasProgressEvidence(validEvidence, for: stageMap) else {
            return buildNeedsMoreEvidenceAssessment(stageMap: stageMap, evidence: validEvidence)
        }

        var satisfiedMatches: [PositionEvidenceMatch] = []
        var highestEnteredStage: PositionStage?
        var highestCompletedStage: PositionStage?

        for stage in sortedStages {
            let entryMatches = matches(for: stage.entryConditions, stage: stage, evidence: validEvidence)
            let requiredEntry = stage.entryConditions.filter(\.required)
            let entrySatisfied = requiredEntry.allSatisfy { criterion in
                entryMatches.contains { $0.criterionID == criterion.id }
            }

            if !entrySatisfied {
                break
            }

            highestEnteredStage = stage
            satisfiedMatches.append(contentsOf: entryMatches)

            let exitMatches = matches(for: stage.exitConditions, stage: stage, evidence: validEvidence)
            let requiredExit = stage.exitConditions.filter(\.required)
            let exitSatisfied = requiredExit.allSatisfy { criterion in
                exitMatches.contains { $0.criterionID == criterion.id }
            }

            satisfiedMatches.append(contentsOf: exitMatches)

            if exitSatisfied {
                highestCompletedStage = stage
            } else {
                return buildLocatedAssessment(
                    stageMap: stageMap,
                    stage: stage,
                    satisfiedMatches: deduplicatedMatches(satisfiedMatches),
                    evidence: validEvidence
                )
            }
        }

        if let completed = highestCompletedStage,
           completed.order == sortedStages.count {
            return buildGoalCompletedAssessment(
                stageMap: stageMap,
                stage: completed,
                satisfiedMatches: deduplicatedMatches(satisfiedMatches),
                evidence: validEvidence
            )
        }

        if highestEnteredStage == nil {
            return buildNeedsMoreEvidenceAssessment(stageMap: stageMap, evidence: validEvidence)
        }

        return buildLocatedAssessment(
            stageMap: stageMap,
            stage: highestEnteredStage!,
            satisfiedMatches: deduplicatedMatches(satisfiedMatches),
            evidence: validEvidence
        )
    }

    static func enrichWithGapAndAction(
        assessment: PositionAssessment,
        stageMap: PositionStageMap,
        evidence: [PositionEvidence]
    ) -> PositionAssessment {
        switch assessment.status {
        case .located:
            guard let stageID = assessment.currentStageID,
                  let stage = stageMap.stage(byID: stageID) else {
                return assessment
            }
            let nextStage = stageMap.stage(byOrder: stage.order + 1)
            let unmet = Array(unmetCriteria(for: stage, nextStage: nextStage, evidence: evidence).prefix(1))
            let gap = buildGap(currentStage: stage, nextStage: nextStage, unmet: unmet)
            let action = buildNextAction(unmet: unmet, currentStage: stage, nextStage: nextStage)
            let reason = buildReason(
                stage: stage,
                nextStage: nextStage,
                satisfied: assessment.satisfiedEvidence,
                unmet: unmet,
                evidence: evidence
            )
            return PositionAssessment(
                stageMapID: assessment.stageMapID,
                stageMapVersion: assessment.stageMapVersion,
                status: assessment.status,
                currentStageID: assessment.currentStageID,
                currentStageOrder: assessment.currentStageOrder,
                currentStageName: assessment.currentStageName,
                satisfiedEvidence: assessment.satisfiedEvidence,
                unmetCriteria: unmet,
                reason: reason,
                nextStageGap: gap,
                nextAction: action,
                confidence: assessment.confidence,
                followUpQuestion: nil
            )

        case .goalCompleted:
            let action = PositionNextAction(
                title: "复核验证目标完成状态",
                object: stageMap.verificationGoal,
                action: "核对现有证据是否仍满足验证目标",
                verifiableResult: "确认目标完成记录仍然有效",
                addressesCriterionID: stageMap.stages.last?.exitConditions.first?.id ?? "goal_completed"
            )
            return PositionAssessment(
                stageMapID: assessment.stageMapID,
                stageMapVersion: assessment.stageMapVersion,
                status: assessment.status,
                currentStageID: assessment.currentStageID,
                currentStageOrder: assessment.currentStageOrder,
                currentStageName: assessment.currentStageName,
                satisfiedEvidence: assessment.satisfiedEvidence,
                unmetCriteria: [],
                reason: assessment.reason,
                nextStageGap: PositionNextStageGap(
                    targetStageID: nil,
                    targetStageName: nil,
                    summary: "验证目标已完成，没有下一阶段。",
                    gaps: []
                ),
                nextAction: action,
                confidence: assessment.confidence,
                followUpQuestion: nil
            )

        case .needsMoreEvidence, .invalidStageMap:
            return assessment
        }
    }

    // MARK: - Matching

    private static func matches(
        for criteria: [PositionCriterion],
        stage: PositionStage,
        evidence: [PositionEvidence]
    ) -> [PositionEvidenceMatch] {
        var result: [PositionEvidenceMatch] = []
        for item in evidence {
            for criterion in criteria where criterion.required {
                if matchesCriterion(evidence: item, criterion: criterion, stage: stage) {
                    result.append(
                        PositionEvidenceMatch(
                            evidenceID: item.id,
                            criterionID: criterion.id,
                            explanation: item.fact
                        )
                    )
                }
            }
        }
        return deduplicatedMatches(result)
    }

    private static func matchesCriterion(
        evidence: PositionEvidence,
        criterion: PositionCriterion,
        stage: PositionStage
    ) -> Bool {
        if let requiredQuantity = quantityRequirement(in: criterion.description),
           !fact(evidence.fact, satisfies: requiredQuantity) {
            return false
        }

        if requiresRevenueProof(criterion.description),
           !factShowsRevenue(evidence.fact) {
            return false
        }

        if requiresWeightGoalProof(criterion.description),
           !factShowsWeightGoal(evidence.fact) {
            return false
        }

        let requirementKinds = stage.evidenceRequirements
            .filter { $0.satisfiesCriterionIDs.contains(criterion.id) }
            .flatMap(\.acceptedEvidenceKinds)
        if !requirementKinds.isEmpty, !requirementKinds.contains(evidence.kind) {
            return false
        }

        let criterionTokens = tokenize(criterion.description)
        let factTokens = tokenize(evidence.fact)
        if !criterionTokens.intersection(factTokens).isEmpty {
            return true
        }

        return semanticMatch(criterion: criterion.description, fact: evidence.fact)
    }

    private static func semanticMatch(criterion: String, fact: String) -> Bool {
        let pairs: [(needles: [String], hints: [String])] = [
            (["产品", "mvp", "ui", "内容", "服务", "作品", "方向"], ["产品", "来源", "建立", "交付", "方向", "明确"]),
            (["用户", "客户", "体验", "试用", "体验用户"], ["用户", "客户", "体验", "验证"]),
            (["付款", "付费", "收入", "成交", "入账", "第一笔"], ["收入", "付款", "付费", "第一笔", "产生"]),
            (["offer", "录用", "面试", "投递"], ["offer", "面试", "投递", "求职"]),
            (["体重", "kg", "公斤", "下降"], ["体重", "下降", "目标", "执行", "习惯"]),
            (["习惯", "训练", "记录", "打卡"], ["习惯", "执行", "稳定", "记录"]),
            (["收支", "生活费", "缺口", "目标", "开支"], ["收入", "生活费", "缺口", "明确"]),
            (["反馈", "内测", "试用"], ["用户", "反馈", "验证"]),
            (["确认", "验证目标"], ["确认", "验证", "目标"]),
        ]

        let factLower = fact.lowercased()
        let criterionLower = criterion.lowercased()
        for pair in pairs {
            let factHit = pair.needles.contains { factLower.contains($0.lowercased()) }
            let criterionHit = pair.hints.contains { criterionLower.contains($0.lowercased()) }
            if factHit && criterionHit { return true }
        }
        return false
    }

    // MARK: - Builders

    private static func buildLocatedAssessment(
        stageMap: PositionStageMap,
        stage: PositionStage,
        satisfiedMatches: [PositionEvidenceMatch],
        evidence: [PositionEvidence],
        confidenceOverride: Double? = nil
    ) -> PositionAssessment {
        let resolvedConfidence = confidenceOverride ?? confidence(for: satisfiedMatches, evidence: evidence)
        return PositionAssessment(
            stageMapID: stageMap.id,
            stageMapVersion: stageMap.version,
            status: .located,
            currentStageID: stage.id,
            currentStageOrder: stage.order,
            currentStageName: stage.name,
            satisfiedEvidence: satisfiedMatches,
            unmetCriteria: [],
            reason: nil,
            nextStageGap: nil,
            nextAction: nil,
            confidence: resolvedConfidence,
            followUpQuestion: nil
        )
    }

    private static func buildGoalCompletedAssessment(
        stageMap: PositionStageMap,
        stage: PositionStage,
        satisfiedMatches: [PositionEvidenceMatch],
        evidence: [PositionEvidence]
    ) -> PositionAssessment {
        PositionAssessment(
            stageMapID: stageMap.id,
            stageMapVersion: stageMap.version,
            status: .goalCompleted,
            currentStageID: stage.id,
            currentStageOrder: stage.order,
            currentStageName: stage.name,
            satisfiedEvidence: satisfiedMatches,
            unmetCriteria: [],
            reason: "所有阶段退出条件均已满足，验证目标「\(stageMap.verificationGoal)」已完成。",
            nextStageGap: nil,
            nextAction: nil,
            confidence: confidence(for: satisfiedMatches, evidence: evidence),
            followUpQuestion: nil
        )
    }

    private static func buildNeedsMoreEvidenceAssessment(
        stageMap: PositionStageMap,
        evidence: [PositionEvidence]
    ) -> PositionAssessment {
        PositionAssessment(
            stageMapID: stageMap.id,
            stageMapVersion: stageMap.version,
            status: .needsMoreEvidence,
            currentStageID: nil,
            currentStageOrder: nil,
            currentStageName: nil,
            satisfiedEvidence: [],
            unmetCriteria: [],
            reason: "现有材料不足以证明已经进入任何阶段，不能猜测当前位置。",
            nextStageGap: nil,
            nextAction: nil,
            confidence: evidence.isEmpty ? 0 : 0.40,
            followUpQuestion: PositionEvidenceCollector.followUpQuestion(
                stageMap: stageMap,
                evidence: evidence
            )
        )
    }

    private static func unmetCriteria(
        for currentStage: PositionStage,
        nextStage: PositionStage?,
        evidence: [PositionEvidence]
    ) -> [PositionCriterionGap] {
        var gaps: [PositionCriterionGap] = []
        let validEvidence = evidence.filter { $0.confidence >= 0.70 }

        for (index, criterion) in currentStage.exitConditions.filter(\.required).enumerated() {
            let satisfied = matches(for: [criterion], stage: currentStage, evidence: validEvidence)
                .contains { $0.criterionID == criterion.id }
            if !satisfied {
                gaps.append(
                    PositionCriterionGap(
                        criterionID: criterion.id,
                        description: criterion.description,
                        priority: index + 1
                    )
                )
            }
        }

        if gaps.isEmpty, let nextStage {
            for (index, criterion) in nextStage.entryConditions.filter(\.required).enumerated() {
                let satisfied = matches(for: [criterion], stage: nextStage, evidence: validEvidence)
                    .contains { $0.criterionID == criterion.id }
                if !satisfied {
                    gaps.append(
                        PositionCriterionGap(
                            criterionID: criterion.id,
                            description: criterion.description,
                            priority: currentStage.exitConditions.count + index + 1
                        )
                    )
                }
            }
        }

        return gaps.sorted { $0.priority < $1.priority }
    }

    private static func buildGap(
        currentStage: PositionStage,
        nextStage: PositionStage?,
        unmet: [PositionCriterionGap]
    ) -> PositionNextStageGap {
        let summary: String
        if let nextStage {
            summary = "距离「\(nextStage.name)」还差：\(unmet.first?.description ?? "关键验收")"
        } else {
            summary = "距离完成当前阶段还差：\(unmet.first?.description ?? "关键验收")"
        }
        return PositionNextStageGap(
            targetStageID: nextStage?.id,
            targetStageName: nextStage?.name ?? currentStage.name,
            summary: summary,
            gaps: unmet.map(\.description)
        )
    }

    private static func buildNextAction(
        unmet: [PositionCriterionGap],
        currentStage: PositionStage,
        nextStage: PositionStage?
    ) -> PositionNextAction? {
        guard let gap = unmet.first else { return nil }
        let targetStageName = nextStage?.name ?? currentStage.name

        if gap.description.localizedCaseInsensitiveContains("付款")
            || gap.description.localizedCaseInsensitiveContains("收入")
            || gap.description.localizedCaseInsensitiveContains("成交") {
            return PositionNextAction(
                title: "验证付费意愿",
                object: "现有体验用户",
                action: "联系 3 位现有用户，提出明确价格并记录是否愿意付款",
                verifiableResult: "得到至少 1 条明确的付费意愿反馈",
                addressesCriterionID: gap.criterionID
            )
        }

        if gap.description.localizedCaseInsensitiveContains("体验用户") {
            return PositionNextAction(
                title: "补齐体验用户证据",
                object: "目标用户",
                action: "邀请目标用户体验产品，并记录是否达到「\(gap.description)」",
                verifiableResult: "留下足够数量的体验用户记录",
                addressesCriterionID: gap.criterionID
            )
        }

        if gap.description.localizedCaseInsensitiveContains("作品")
            || gap.description.localizedCaseInsensitiveContains("项目") {
            return PositionNextAction(
                title: "补齐项目作品",
                object: targetStageName,
                action: "完成 1 个可展示项目并记录仓库或演示链接",
                verifiableResult: "获得可分享的项目链接或演示",
                addressesCriterionID: gap.criterionID
            )
        }

        if gap.description.localizedCaseInsensitiveContains("体重")
            || gap.description.localizedCaseInsensitiveContains("习惯") {
            return PositionNextAction(
                title: "建立可核对记录",
                object: targetStageName,
                action: "连续 7 天记录体重并完成 3 次训练或饮食调整",
                verifiableResult: "形成 7 天连续记录",
                addressesCriterionID: gap.criterionID
            )
        }

        return PositionNextAction(
            title: "补齐关键证据",
            object: targetStageName,
            action: "完成一件能直接证明「\(gap.description)」的最小动作",
            verifiableResult: "留下可核对的事实记录",
            addressesCriterionID: gap.criterionID
        )
    }

    private static func buildReason(
        stage: PositionStage,
        nextStage: PositionStage?,
        satisfied: [PositionEvidenceMatch],
        unmet: [PositionCriterionGap],
        evidence: [PositionEvidence]
    ) -> String {
        let satisfiedFacts = satisfied
            .compactMap { match in evidence.first(where: { $0.id == match.evidenceID })?.fact }
            .prefix(3)
            .map { "✓ \($0)" }
            .joined(separator: "；")

        let unmetText = unmet.prefix(4).map { "✗ \($0.description)" }.joined(separator: "；")
        let nextName = nextStage?.name ?? "下一阶段"

        var parts: [String] = []
        if !satisfiedFacts.isEmpty {
            parts.append(satisfiedFacts)
        }
        if !unmetText.isEmpty {
            parts.append(unmetText)
        } else if satisfiedFacts.isEmpty {
            parts.append("✗ 暂未获得可核对的已完成证据")
        }
        if nextStage != nil {
            parts.append("因此位于阶段\(stage.order)「\(stage.name)」，尚未进入「\(nextName)」")
        } else {
            parts.append("因此位于阶段\(stage.order)「\(stage.name)」")
        }
        return parts.joined(separator: "；")
    }

    private static func confidence(
        for matches: [PositionEvidenceMatch],
        evidence: [PositionEvidence]
    ) -> Double {
        let values = matches.compactMap { match in
            evidence.first(where: { $0.id == match.evidenceID })?.confidence
        }
        guard !values.isEmpty else { return 0.55 }
        return min(0.98, values.reduce(0, +) / Double(values.count))
    }

    private static func hasProgressEvidence(_ evidence: [PositionEvidence], for stageMap: PositionStageMap) -> Bool {
        let goalFingerprint = PositionEngineFingerprint.normalize(stageMap.verificationGoal)
        return evidence.contains { item in
            let fact = PositionEngineFingerprint.normalize(item.fact)
            guard !fact.isEmpty else { return false }
            if item.source == .system,
               fact.contains("已确认验证目标"),
               fact.contains(goalFingerprint) {
                return false
            }
            return true
        }
    }

    private static func deduplicatedMatches(_ matches: [PositionEvidenceMatch]) -> [PositionEvidenceMatch] {
        var seen: Set<String> = []
        var result: [PositionEvidenceMatch] = []
        for match in matches {
            let key = "\(match.evidenceID.uuidString)|\(match.criterionID)"
            guard !seen.contains(key) else { continue }
            seen.insert(key)
            result.append(match)
        }
        return result
    }

    private static func tokenize(_ text: String) -> Set<String> {
        let lower = text.lowercased()
        var tokens = Set(
            lower
                .components(separatedBy: CharacterSet.alphanumerics.inverted)
                .filter { $0.count >= 2 }
        )

        let keywords = [
            "连续", "多周", "训练", "饮食", "体重", "下降", "习惯", "记录", "打卡", "公斤",
            "产品", "用户", "客户", "体验", "收入", "付款", "付费", "覆盖", "缺口",
            "offer", "面试", "投递", "作品", "确认", "验证", "目标", "执行", "稳定",
        ]
        for word in keywords where lower.contains(word) {
            tokens.insert(word)
        }
        return tokens
    }

    private static func requiresRevenueProof(_ criterion: String) -> Bool {
        let lower = criterion.lowercased()
        return lower.contains("第一笔")
            || lower.contains("50%")
            || lower.contains("100%")
            || (lower.contains("覆盖") && lower.contains("生活费"))
    }

    private struct QuantityRequirement {
        let count: Int
        let unit: String
    }

    private static func quantityRequirement(in text: String) -> QuantityRequirement? {
        let normalized = text
            .replacingOccurrences(of: "第一", with: "1")
            .replacingOccurrences(of: "一", with: "1")
            .replacingOccurrences(of: "二", with: "2")
            .replacingOccurrences(of: "两", with: "2")
            .replacingOccurrences(of: "三", with: "3")
            .replacingOccurrences(of: "四", with: "4")
            .replacingOccurrences(of: "五", with: "5")
        let units = ["位", "个", "笔", "单", "次"]
        for unit in units {
            let pattern = #"(\d+)\#(unit)"#
            if let range = normalized.range(of: pattern, options: .regularExpression) {
                let match = String(normalized[range])
                let digits = match.prefix { $0.isNumber }
                if let count = Int(digits) {
                    return QuantityRequirement(count: count, unit: unit)
                }
            }
        }
        return nil
    }

    private static func fact(_ fact: String, satisfies requirement: QuantityRequirement) -> Bool {
        let normalized = fact
            .replacingOccurrences(of: "第一", with: "1")
            .replacingOccurrences(of: "一", with: "1")
            .replacingOccurrences(of: "二", with: "2")
            .replacingOccurrences(of: "两", with: "2")
            .replacingOccurrences(of: "三", with: "3")
            .replacingOccurrences(of: "四", with: "4")
            .replacingOccurrences(of: "五", with: "5")
        let pattern = #"(\d+)\#(requirement.unit)"#
        guard let range = normalized.range(of: pattern, options: .regularExpression) else {
            return false
        }
        let match = String(normalized[range])
        let digits = match.prefix { $0.isNumber }
        guard let actual = Int(digits) else { return false }
        return actual >= requirement.count
    }

    private static func factShowsRevenue(_ fact: String) -> Bool {
        let lower = fact.lowercased()
        return containsAny(
            lower,
            ["付款", "付费", "入账", "收到", "覆盖", "50%", "100%", "第一笔", "成交", "到账"]
        ) || (lower.contains("收入") && containsAny(lower, ["产生", "收到", "已有", "获得", "第一笔", "入账"]))
    }

    private static func requiresWeightGoalProof(_ criterion: String) -> Bool {
        let lower = criterion.lowercased()
        return lower.contains("减重") || lower.contains("目标体重")
    }

    private static func factShowsWeightGoal(_ fact: String) -> Bool {
        let lower = fact.lowercased()
        return containsAny(lower, ["减重", "达到", "目标体重", "公斤", "kg"])
    }

    private static func containsAny(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.localizedCaseInsensitiveContains($0) }
    }
}
