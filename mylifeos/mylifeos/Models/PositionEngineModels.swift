//
//  PositionEngineModels.swift
//  mylifeos
//
//  RMP 当前位置引擎 V1 · 领域模型
//

import Foundation

enum PositionAssessmentStatus: String, Equatable, Codable {
    case located
    case needsMoreEvidence
    case goalCompleted
    case invalidStageMap
}

enum PositionEvidenceKind: String, Equatable, Codable, CaseIterable {
    case artifact
    case behavior
    case measurement
    case externalValidation
    case systemRecord
}

enum PositionEvidenceSource: String, Equatable, Codable {
    case system
    case userStatement
    case aiExtracted
}

struct PositionCriterion: Identifiable, Equatable, Codable {
    let id: String
    let description: String
    let required: Bool
}

struct PositionEvidenceRequirement: Identifiable, Equatable, Codable {
    let id: String
    let description: String
    let acceptedEvidenceKinds: [PositionEvidenceKind]
    let satisfiesCriterionIDs: [String]
}

struct PositionStage: Identifiable, Equatable, Codable {
    let id: String
    let order: Int
    let name: String
    let objective: String
    let entryConditions: [PositionCriterion]
    let exitConditions: [PositionCriterion]
    let evidenceRequirements: [PositionEvidenceRequirement]
}

struct PositionStageMap: Equatable, Codable {
    let id: UUID
    let verificationGoal: String
    let goalFingerprint: String
    let version: Int
    let stages: [PositionStage]
    let generatedAt: Date

    init(
        id: UUID = UUID(),
        verificationGoal: String,
        goalFingerprint: String,
        version: Int = 1,
        stages: [PositionStage],
        generatedAt: Date = Date()
    ) {
        self.id = id
        self.verificationGoal = verificationGoal
        self.goalFingerprint = goalFingerprint
        self.version = version
        self.stages = stages
        self.generatedAt = generatedAt
    }
}

struct PositionEvidence: Identifiable, Equatable, Codable {
    let id: UUID
    let fact: String
    let kind: PositionEvidenceKind
    let source: PositionEvidenceSource
    let occurredAt: Date?
    let collectedAt: Date
    let confidence: Double

    init(
        id: UUID = UUID(),
        fact: String,
        kind: PositionEvidenceKind,
        source: PositionEvidenceSource,
        occurredAt: Date? = nil,
        collectedAt: Date = Date(),
        confidence: Double
    ) {
        self.id = id
        self.fact = fact
        self.kind = kind
        self.source = source
        self.occurredAt = occurredAt
        self.collectedAt = collectedAt
        self.confidence = confidence
    }
}

struct PositionEvidenceMatch: Equatable, Codable {
    let evidenceID: UUID
    let criterionID: String
    let explanation: String
}

struct PositionCriterionGap: Equatable, Codable {
    let criterionID: String
    let description: String
    let priority: Int
}

struct PositionNextStageGap: Equatable, Codable {
    let targetStageID: String?
    let targetStageName: String?
    let summary: String
    let gaps: [String]
}

struct PositionNextAction: Equatable, Codable {
    let title: String
    let object: String
    let action: String
    let verifiableResult: String
    let addressesCriterionID: String
}

struct PositionAssessment: Equatable, Codable {
    let stageMapID: UUID
    let stageMapVersion: Int
    let status: PositionAssessmentStatus
    let currentStageID: String?
    let currentStageOrder: Int?
    let currentStageName: String?
    let satisfiedEvidence: [PositionEvidenceMatch]
    let unmetCriteria: [PositionCriterionGap]
    let reason: String?
    let nextStageGap: PositionNextStageGap?
    let nextAction: PositionNextAction?
    let confidence: Double
    let followUpQuestion: String?

    /// V3：无证据时 AI 默认预判阶段1（低置信度），允许用户直接确认继续。
    var isDefaultStagePrediction: Bool {
        status == .located
            && currentStageOrder == 1
            && satisfiedEvidence.isEmpty
            && confidence <= 0.56
    }
}

enum PositionEngineFingerprint {
    static func make(for verificationGoal: String, completionProof: String = "") -> String {
        let normalized = [verificationGoal, completionProof]
            .map(normalize)
            .filter { !$0.isEmpty }
            .joined(separator: "|")
        return normalized
    }

    static func normalize(_ text: String) -> String {
        text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "　", with: "")
    }
}

extension PositionStageMap {
    func stage(byID id: String) -> PositionStage? {
        stages.first { $0.id == id }
    }

    func stage(byOrder order: Int) -> PositionStage? {
        stages.first { $0.order == order }
    }

    func isStale(comparedTo verificationGoal: String, completionProof: String = "") -> Bool {
        goalFingerprint != PositionEngineFingerprint.make(
            for: verificationGoal,
            completionProof: completionProof
        )
    }

    func toPersonalizedStages() -> [TerritoryPlanningPersonalizedStage] {
        stages.sorted { $0.order < $1.order }.enumerated().map { index, stage in
            let displayID = index + 1
            let exitFlags = stage.exitConditions.map(\.description)
            let evidenceHints = stage.evidenceRequirements.prefix(3).map(\.description)
            return TerritoryPlanningPersonalizedStage(
                id: displayID,
                phaseLabel: "阶段\(displayID) \(stage.name)",
                cardTitle: "阶段\(displayID)：\(stage.name)",
                subtitle: stage.objective,
                goals: exitFlags.isEmpty ? [stage.objective] : exitFlags,
                activities: evidenceHints.enumerated().map { offset, hint in
                    .init(icon: activityIcon(for: offset), text: hint)
                }
            )
        }
    }

    private func activityIcon(for index: Int) -> String {
        let icons = [
            "flag.fill",
            "checkmark.seal.fill",
            "person.2.fill",
            "chart.line.uptrend.xyaxis",
            "sparkles",
        ]
        return icons[index % icons.count]
    }
}
