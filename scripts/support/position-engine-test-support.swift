import Foundation

struct ExpeditionChatMessage: Codable, Identifiable, Equatable {
    let id: String
    let role: String
    let content: String

    init(id: String = UUID().uuidString, role: String, content: String) {
        self.id = id
        self.role = role
        self.content = content
    }
}

struct QuickDirectionRecord: Codable, Equatable {
    var goalWish: String = ""
    var strongestResource: String = ""
    var currentState: String = ""
    var recommendedDirection: String = ""
}

struct TerritoryPlanningActivitySuggestion: Equatable {
    let icon: String
    let text: String
}

struct TerritoryPlanningPersonalizedStage: Equatable {
    let id: Int
    let phaseLabel: String
    let cardTitle: String
    let subtitle: String
    let goals: [String]
    let activities: [TerritoryPlanningActivitySuggestion]

    var shortName: String {
        let trimmed = phaseLabel.trimmingCharacters(in: .whitespacesAndNewlines)
        if let space = trimmed.firstIndex(of: " ") {
            let tail = String(trimmed[trimmed.index(after: space)...]).trimmingCharacters(in: .whitespaces)
            if !tail.isEmpty { return tail }
        }
        return trimmed
    }
}

struct TerritoryPlanningDraft: Equatable {
    var positionStageMap: PositionStageMap?
    var positionEvidence: [PositionEvidence] = []
    var positionAssessment: PositionAssessment?
    var aiPlanningStages: [TerritoryPlanningPersonalizedStage] = []
    var aiPlanningStagesEndpointKey: String = ""
    var planningStageId: Int = 2
    var planningStageTitle: String = ""
    var evidencePhaseLabel: String = ""
    var positionEvidenceSummary: String = ""
    var currentProgress: String = ""
    var planningPath: String = ""
    var aiPathSuggestions: [String] = []
    var aiPrimaryPathRecommendation: String = ""
    var specificGoal: String = ""
    var endpoint: String = ""
}

enum APIConfig {
    static func resolvedAPIKey(for feature: Feature) -> String? { nil }
    static func chatCompletionsURL(for feature: Feature) -> String { "" }
    static func chatModel(for feature: Feature) -> String { "" }
    static var aiURLSession: URLSession { .shared }

    enum Feature {
        case blueprint
    }
}
