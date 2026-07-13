//
//  DeepDiagnosisRecord.swift
//  mylifeos
//
//  Pro · AI 深度定向分析：聊天访谈记录与方向诊断报告。
//

import Foundation

/// 访谈阶段（AI 一次只推进一个阶段，通过聊天自然过渡）。
enum DeepDiagnosisPhase: Int, Codable, CaseIterable {
    case coreDesire = 1
    case currentSituation = 2
    case resources = 3
    case capabilities = 4
    case riskProfile = 5
    case candidateDirections = 6
    case directionJudgment = 7

    var label: String {
        switch self {
        case .coreDesire: return "核心渴望"
        case .currentSituation: return "现实画像"
        case .resources: return "资源分析"
        case .capabilities: return "能力分析"
        case .riskProfile: return "风险偏好"
        case .candidateDirections: return "方向探索"
        case .directionJudgment: return "方向判断"
        }
    }
}

struct DeepDiagnosisRecord: Codable, Equatable {
    var deepDiagnosisEnabled: Bool = true
    var coreDesire: String = ""
    var currentSituation: String = ""
    var resources: [String] = []
    var skills: [String] = []
    var advantages: [String] = []
    var riskProfile: String = ""
    var candidateDirections: String = ""
    var recommendedDirection: String = ""
    var recommendedReasons: [String] = []
    var notRecommendedDirections: String = ""
    var riskPoints: [String] = []
    var ninetyDayGoal: String = ""
    var firstFlag: String = ""
    var chatMessages: [ExpeditionChatMessage] = []
    var createdAt: Date = Date()

    /// 旧字段兼容
    var currentProfile: String {
        get { currentSituation }
        set { currentSituation = newValue }
    }

    var riskLevel: String {
        get { riskProfile }
        set { riskProfile = newValue }
    }

    var ninetyDayExperimentGoal: String {
        get { ninetyDayGoal }
        set { ninetyDayGoal = newValue }
    }

    enum CodingKeys: String, CodingKey {
        case deepDiagnosisEnabled, coreDesire, currentSituation, resources, skills
        case advantages, riskProfile, candidateDirections, recommendedDirection
        case recommendedReasons, notRecommendedDirections, riskPoints
        case ninetyDayGoal, firstFlag, chatMessages, createdAt
        case currentProfile, riskLevel, ninetyDayExperimentGoal
    }

    init(
        deepDiagnosisEnabled: Bool = true,
        coreDesire: String = "",
        currentSituation: String = "",
        resources: [String] = [],
        skills: [String] = [],
        advantages: [String] = [],
        riskProfile: String = "",
        candidateDirections: String = "",
        recommendedDirection: String = "",
        recommendedReasons: [String] = [],
        notRecommendedDirections: String = "",
        riskPoints: [String] = [],
        ninetyDayGoal: String = "",
        firstFlag: String = "",
        chatMessages: [ExpeditionChatMessage] = [],
        createdAt: Date = Date()
    ) {
        self.deepDiagnosisEnabled = deepDiagnosisEnabled
        self.coreDesire = coreDesire
        self.currentSituation = currentSituation
        self.resources = resources
        self.skills = skills
        self.advantages = advantages
        self.riskProfile = riskProfile
        self.candidateDirections = candidateDirections
        self.recommendedDirection = recommendedDirection
        self.recommendedReasons = recommendedReasons
        self.notRecommendedDirections = notRecommendedDirections
        self.riskPoints = riskPoints
        self.ninetyDayGoal = ninetyDayGoal
        self.firstFlag = firstFlag
        self.chatMessages = chatMessages
        self.createdAt = createdAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        deepDiagnosisEnabled = try c.decodeIfPresent(Bool.self, forKey: .deepDiagnosisEnabled) ?? true
        coreDesire = try c.decodeIfPresent(String.self, forKey: .coreDesire) ?? ""
        currentSituation = try c.decodeIfPresent(String.self, forKey: .currentSituation)
            ?? c.decodeIfPresent(String.self, forKey: .currentProfile) ?? ""
        resources = try c.decodeIfPresent([String].self, forKey: .resources) ?? []
        skills = try c.decodeIfPresent([String].self, forKey: .skills) ?? []
        advantages = try c.decodeIfPresent([String].self, forKey: .advantages) ?? []
        riskProfile = try c.decodeIfPresent(String.self, forKey: .riskProfile)
            ?? c.decodeIfPresent(String.self, forKey: .riskLevel) ?? ""
        candidateDirections = try c.decodeIfPresent(String.self, forKey: .candidateDirections) ?? ""
        recommendedDirection = try c.decodeIfPresent(String.self, forKey: .recommendedDirection) ?? ""
        recommendedReasons = try c.decodeIfPresent([String].self, forKey: .recommendedReasons) ?? []
        notRecommendedDirections = try c.decodeIfPresent(String.self, forKey: .notRecommendedDirections) ?? ""
        riskPoints = try c.decodeIfPresent([String].self, forKey: .riskPoints) ?? []
        ninetyDayGoal = try c.decodeIfPresent(String.self, forKey: .ninetyDayGoal)
            ?? c.decodeIfPresent(String.self, forKey: .ninetyDayExperimentGoal) ?? ""
        firstFlag = try c.decodeIfPresent(String.self, forKey: .firstFlag) ?? ""
        chatMessages = try c.decodeIfPresent([ExpeditionChatMessage].self, forKey: .chatMessages) ?? []
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(deepDiagnosisEnabled, forKey: .deepDiagnosisEnabled)
        try c.encode(coreDesire, forKey: .coreDesire)
        try c.encode(currentSituation, forKey: .currentSituation)
        try c.encode(resources, forKey: .resources)
        try c.encode(skills, forKey: .skills)
        try c.encode(advantages, forKey: .advantages)
        try c.encode(riskProfile, forKey: .riskProfile)
        try c.encode(candidateDirections, forKey: .candidateDirections)
        try c.encode(recommendedDirection, forKey: .recommendedDirection)
        try c.encode(recommendedReasons, forKey: .recommendedReasons)
        try c.encode(notRecommendedDirections, forKey: .notRecommendedDirections)
        try c.encode(riskPoints, forKey: .riskPoints)
        try c.encode(ninetyDayGoal, forKey: .ninetyDayGoal)
        try c.encode(firstFlag, forKey: .firstFlag)
        try c.encode(chatMessages, forKey: .chatMessages)
        try c.encode(createdAt, forKey: .createdAt)
    }

    func encodedJSON() -> String? {
        guard let data = try? JSONEncoder().encode(self) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func decoded(from json: String?) -> DeepDiagnosisRecord? {
        guard let json,
              let data = json.data(using: .utf8),
              let record = try? JSONDecoder().decode(DeepDiagnosisRecord.self, from: data)
        else { return nil }
        return record
    }
}
