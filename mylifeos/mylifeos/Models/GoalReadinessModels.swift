import Foundation

enum GoalReadinessDimension: String, Codable, CaseIterable, Equatable, Sendable {
    case intendedOutcome
    case applicationContext
    case successEvidence
}

enum GoalReadinessStatus: String, Codable, Equatable, Sendable {
    case needsClarification
    case readyForArchitecture
    case clarificationLimitReached
}

enum GoalProfilePatchSource: String, Codable, Equatable, Sendable {
    case explicitGoal
    case userAnswer
    case modelInference
}

struct GoalReadinessProfile: Codable, Equatable, Sendable {
    var originalGoal: String
    var normalizedGoal: String
    var goalDomain: String
    var intendedOutcome: String
    var applicationContext: String
    var successEvidence: [String]
    var deadline: String
    var resolvedDimensions: [GoalReadinessDimension]
    var questionCount: Int

    static func seed(goal: String, deadline: String) -> GoalReadinessProfile {
        GoalReadinessProfile(
            originalGoal: goal.trimmed,
            normalizedGoal: "",
            goalDomain: "",
            intendedOutcome: "",
            applicationContext: "",
            successEvidence: [],
            deadline: deadline.trimmed,
            resolvedDimensions: [],
            questionCount: 0
        )
    }
}

struct GoalProfilePatch: Codable, Equatable, Sendable {
    let normalizedGoal: String?
    let goalDomain: String?
    let intendedOutcome: String?
    let applicationContext: String?
    let successEvidence: [String]
    let source: GoalProfilePatchSource

    init(
        normalizedGoal: String? = nil,
        goalDomain: String? = nil,
        intendedOutcome: String? = nil,
        applicationContext: String? = nil,
        successEvidence: [String] = [],
        source: GoalProfilePatchSource
    ) {
        self.normalizedGoal = normalizedGoal
        self.goalDomain = goalDomain
        self.intendedOutcome = intendedOutcome
        self.applicationContext = applicationContext
        self.successEvidence = successEvidence
        self.source = source
    }

    static func userAnswer(
        dimension: GoalReadinessDimension,
        values: [String]
    ) -> GoalProfilePatch {
        let cleaned = values.map(\.trimmed).filter { !$0.isEmpty }
        switch dimension {
        case .intendedOutcome:
            return GoalProfilePatch(intendedOutcome: cleaned.first, source: .userAnswer)
        case .applicationContext:
            return GoalProfilePatch(applicationContext: cleaned.first, source: .userAnswer)
        case .successEvidence:
            return GoalProfilePatch(successEvidence: cleaned, source: .userAnswer)
        }
    }

    var changedDimensions: Set<GoalReadinessDimension> {
        var dimensions = Set<GoalReadinessDimension>()
        if intendedOutcome?.trimmed.isEmpty == false { dimensions.insert(.intendedOutcome) }
        if applicationContext?.trimmed.isEmpty == false { dimensions.insert(.applicationContext) }
        if successEvidence.contains(where: { !$0.trimmed.isEmpty }) { dimensions.insert(.successEvidence) }
        return dimensions
    }
}

struct GoalReadinessDecision: Codable, Equatable, Sendable {
    let status: GoalReadinessStatus
    let nextDimension: GoalReadinessDimension?
}

enum GoalReadinessError: Error, Equatable, LocalizedError {
    case forbiddenPatchSource
    case invalidUserAnswerPatch
    case emptyPatch

    var errorDescription: String? {
        switch self {
        case .forbiddenPatchSource:
            return "模型推断不能替代用户确认的信息。"
        case .invalidUserAnswerPatch:
            return "每次回答只能补充一个目标信息维度。"
        case .emptyPatch:
            return "回答没有提供有效信息。"
        }
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
