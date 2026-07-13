//
//  PositionEvidenceCollector.swift
//  mylifeos
//
//  RMP 当前位置引擎 V1 · 证据收集与标准化
//

import Foundation

enum PositionEvidenceCollector {
    struct Input: Equatable {
        let verificationGoal: String
        let completionProof: String
        let quickDirection: QuickDirectionRecord?
        let chatMessages: [ExpeditionChatMessage]
        let userStatements: [String]
        let existingEvidence: [PositionEvidence]
    }

    private static let futureTenseMarkers = [
        "准备", "计划", "想要", "打算", "预计", "应该", "将会", "将要", "希望", "打算做",
    ]

    static func collect(from input: Input) -> [PositionEvidence] {
        var candidates: [PositionEvidence] = []

        let goal = input.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if !goal.isEmpty {
            appendFact(
                "已确认验证目标：\(goal)",
                kind: .systemRecord,
                source: .system,
                confidence: 0.95,
                to: &candidates
            )
        }

        if let quick = input.quickDirection {
            appendFact(
                quick.currentState,
                kind: .systemRecord,
                source: .system,
                confidence: 0.88,
                to: &candidates
            )
            appendFact(
                quick.strongestResource,
                kind: .artifact,
                source: .system,
                confidence: 0.82,
                to: &candidates
            )
            appendFact(
                quick.recommendedDirection,
                kind: .behavior,
                source: .system,
                confidence: 0.72,
                to: &candidates
            )
        }

        for message in input.chatMessages where message.role == "user" {
            appendSentences(
                from: message.content,
                source: .userStatement,
                confidence: 0.78,
                to: &candidates
            )
        }

        for statement in input.userStatements {
            appendSentences(
                from: statement,
                source: .userStatement,
                confidence: 0.80,
                to: &candidates
            )
        }

        candidates.append(contentsOf: input.existingEvidence)
        let deduped = deduplicated(candidates)
        return inferDerivedEvidence(from: deduped, verificationGoal: goal)
    }

    private static func inferDerivedEvidence(
        from evidence: [PositionEvidence],
        verificationGoal: String
    ) -> [PositionEvidence] {
        var result = evidence
        let blob = evidence
            .filter { !isGoalConfirmation($0.fact, verificationGoal: verificationGoal) }
            .map(\.fact)
            .joined(separator: " ")
            .lowercased()

        guard !blob.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return deduplicated(result)
        }

        if containsAny(blob, ["产品", "mvp", "ui", "内容", "服务", "作品"]) {
            appendFact(
                "已明确收入方向与产品形态",
                kind: .systemRecord,
                source: .aiExtracted,
                confidence: 0.82,
                to: &result
            )
        }

        if containsAny(blob, ["用户", "客户", "体验", "试用", "内测"]) {
            appendFact(
                "已完成首批用户验证",
                kind: .externalValidation,
                source: .aiExtracted,
                confidence: 0.80,
                to: &result
            )
        }

        if containsAny(blob, ["记账", "收支", "生活费", "支出", "缺口", "目标金额"]) {
            appendFact(
                "已明确生活开支与收入缺口",
                kind: .measurement,
                source: .aiExtracted,
                confidence: 0.84,
                to: &result
            )
        }

        if containsAny(blob, ["offer", "录用", "面试", "投递"]) {
            appendFact(
                "已进入求职验证流程",
                kind: .behavior,
                source: .aiExtracted,
                confidence: 0.82,
                to: &result
            )
        }

        if containsAny(blob, ["体重", "训练", "饮食", "打卡", "记录"]) {
            appendFact(
                "已开始执行并可记录进展",
                kind: .behavior,
                source: .aiExtracted,
                confidence: 0.80,
                to: &result
            )
        }

        if containsAny(blob, ["连续", "多周", "每周"]) &&
            containsAny(blob, ["训练", "饮食", "打卡", "习惯"]) {
            appendFact(
                "已形成稳定执行习惯",
                kind: .behavior,
                source: .aiExtracted,
                confidence: 0.84,
                to: &result
            )
        }

        if containsAny(blob, ["体重", "下降"]) {
            appendFact(
                "体重已持续下降",
                kind: .measurement,
                source: .aiExtracted,
                confidence: 0.86,
                to: &result
            )
        }

        if verificationGoal.localizedCaseInsensitiveContains("被动收入"),
           containsAny(blob, ["产品", "用户", "内容", "服务"]) {
            appendFact(
                "已明确被动收入实现方向",
                kind: .systemRecord,
                source: .aiExtracted,
                confidence: 0.83,
                to: &result
            )
        }

        return deduplicated(result)
    }

    private static func isGoalConfirmation(_ fact: String, verificationGoal: String) -> Bool {
        let normalizedFact = PositionEngineFingerprint.normalize(fact)
        let normalizedGoal = PositionEngineFingerprint.normalize(verificationGoal)
        return normalizedFact.contains("已确认验证目标") && normalizedFact.contains(normalizedGoal)
    }

    static func isValidCompletedFact(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 4 else { return false }
        let lower = trimmed.lowercased()
        if futureTenseMarkers.contains(where: { lower.contains($0.lowercased()) }) {
            return containsCompletedMarker(lower)
        }
        return true
    }

    static func classifyKind(for fact: String) -> PositionEvidenceKind {
        let lower = fact.lowercased()
        if containsAny(lower, ["kg", "公斤", "体重", "收入", "覆盖", "比例", "数量", "位", "次", "月"]) {
            return .measurement
        }
        if containsAny(lower, ["付款", "付费", "offer", "录取", "成交", "反馈", "评价", "通过"]) {
            return .externalValidation
        }
        if containsAny(lower, ["产品", "作品", "ui", "mvp", "文档", "记录", "方案", "内容"]) {
            return .artifact
        }
        if containsAny(lower, ["完成", "已经", "已有", "获得", "收到", "开始", "投递", "面试", "训练"]) {
            return .behavior
        }
        return .systemRecord
    }

    static func followUpQuestion(
        stageMap: PositionStageMap,
        evidence: [PositionEvidence],
        candidateStageOrders: [Int] = [1, 2]
    ) -> String {
        let sortedOrders = candidateStageOrders.sorted()
        guard let firstOrder = sortedOrders.first,
              let firstStage = stageMap.stage(byOrder: firstOrder) else {
            return "请补充一条你已经完成的具体事实，例如产品、用户、收入或体重变化。"
        }

        let nextOrder = sortedOrders.dropFirst().first
        let targetStage = nextOrder.flatMap { stageMap.stage(byOrder: $0) } ?? firstStage
        let distinguishing = distinguishingCriterion(
            between: firstStage,
            and: targetStage,
            evidence: evidence
        )

        if let distinguishing {
            return "为了判断当前位置，请补充：\(distinguishing.description)"
        }

        if let requirement = firstStage.evidenceRequirements.first {
            return "请补充一条已完成事实：\(requirement.description)"
        }

        return "请补充一条你已经完成的具体事实，不要描述计划或感受。"
    }

    private static func appendSentences(
        from text: String,
        source: PositionEvidenceSource,
        confidence: Double,
        to candidates: inout [PositionEvidence]
    ) {
        let chunks = text
            .components(separatedBy: CharacterSet(charactersIn: "。；\n;"))
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        for chunk in chunks {
            appendFact(
                chunk,
                kind: classifyKind(for: chunk),
                source: source,
                confidence: confidence,
                to: &candidates
            )
        }
    }

    private static func appendFact(
        _ raw: String,
        kind: PositionEvidenceKind,
        source: PositionEvidenceSource,
        confidence: Double,
        to candidates: inout [PositionEvidence]
    ) {
        let fact = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isValidCompletedFact(fact) else { return }
        candidates.append(
            PositionEvidence(
                fact: fact,
                kind: kind,
                source: source,
                confidence: confidence
            )
        )
    }

    private static func deduplicated(_ evidence: [PositionEvidence]) -> [PositionEvidence] {
        var seen: Set<String> = []
        var result: [PositionEvidence] = []
        for item in evidence {
            let key = PositionEngineFingerprint.normalize(item.fact)
            guard !key.isEmpty, !seen.contains(key) else { continue }
            seen.insert(key)
            result.append(item)
        }
        return result
    }

    private static func containsCompletedMarker(_ lower: String) -> Bool {
        containsAny(
            lower,
            [
                "已经完成", "已完成", "已经有", "已获得", "已经获得", "已经收到", "已经做到",
                "已有", "已获得", "已收到", "已开始", "已经开始", "已产生", "已经产生",
            ]
        )
    }

    private static func distinguishingCriterion(
        between first: PositionStage,
        and second: PositionStage,
        evidence: [PositionEvidence]
    ) -> PositionCriterion? {
        let matchedIDs = Set(
            evidence.flatMap { item in
                matchEvidence(item, against: first).map(\.criterionID)
                    + matchEvidence(item, against: second).map(\.criterionID)
            }
        )

        let firstMissing = first.exitConditions.first { criterion in
            criterion.required && !matchedIDs.contains(criterion.id)
        }
        if let firstMissing { return firstMissing }

        return second.entryConditions.first { criterion in
            criterion.required && !matchedIDs.contains(criterion.id)
        }
    }

    private static func matchEvidence(
        _ evidence: PositionEvidence,
        against stage: PositionStage
    ) -> [PositionEvidenceMatch] {
        guard evidence.confidence >= 0.70 else { return [] }

        var matches: [PositionEvidenceMatch] = []
        let allCriteria = stage.entryConditions + stage.exitConditions

        for criterion in allCriteria {
            if matchesCriterion(evidence: evidence, criterion: criterion, stage: stage) {
                matches.append(
                    PositionEvidenceMatch(
                        evidenceID: evidence.id,
                        criterionID: criterion.id,
                        explanation: evidence.fact
                    )
                )
            }
        }
        return matches
    }

    private static func matchesCriterion(
        evidence: PositionEvidence,
        criterion: PositionCriterion,
        stage: PositionStage
    ) -> Bool {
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
        let pairs: [(needles: [String], criterionHints: [String])] = [
            (["产品", "mvp", "ui", "内容", "服务"], ["产品", "来源", "建立", "交付"]),
            (["用户", "客户", "体验", "试用"], ["用户", "客户", "体验"]),
            (["付款", "付费", "收入", "成交", "入账"], ["收入", "付款", "付费", "第一笔"]),
            (["offer", "录用", "面试", "投递"], ["offer", "面试", "投递"]),
            (["体重", "kg", "公斤", "下降"], ["体重", "下降", "目标"]),
            (["习惯", "训练", "记录"], ["习惯", "执行", "稳定"]),
            (["收支", "生活费", "缺口", "目标"], ["收入", "生活费", "缺口", "明确"]),
        ]

        let factLower = fact.lowercased()
        let criterionLower = criterion.lowercased()

        for pair in pairs {
            let factHit = pair.needles.contains { factLower.contains($0.lowercased()) }
            let criterionHit = pair.criterionHints.contains { criterionLower.contains($0.lowercased()) }
            if factHit && criterionHit { return true }
        }

        return false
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

    private static func containsAny(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.localizedCaseInsensitiveContains($0) }
    }
}
