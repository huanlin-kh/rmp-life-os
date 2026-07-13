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

struct GoalClarificationOption: Codable, Equatable, Identifiable, Sendable {
    let id: String
    let title: String
    let profilePatch: GoalProfilePatch
}

struct GoalClarificationQuestion: Codable, Equatable, Sendable {
    let questionId: String
    let targetDimension: GoalReadinessDimension
    let question: String
    let options: [GoalClarificationOption]
    let customAnswerAllowed: Bool
}

enum GoalClarificationValidationError: Error, Equatable, LocalizedError {
    case invalidJSON
    case invalidField(String)
    case optionCount(Int)
    case duplicateOption(String)
    case wrongDimension
    case invalidPatch
    case customAnswerRequired

    var errorDescription: String? {
        "AI 返回的澄清问题不符合目标就绪契约，请重试。"
    }
}

enum GoalClarificationQuestionParser {
    static func parse(
        _ raw: String,
        expectedDimension: GoalReadinessDimension
    ) throws -> GoalClarificationQuestion {
        for candidate in jsonCandidates(in: raw) {
            guard let data = candidate.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode(GoalClarificationQuestion.self, from: data)
            else { continue }
            let value = GoalClarificationQuestion(
                questionId: decoded.questionId.trimmed,
                targetDimension: decoded.targetDimension,
                question: decoded.question.trimmed,
                options: decoded.options.map {
                    GoalClarificationOption(
                        id: $0.id.trimmed,
                        title: $0.title.trimmed,
                        profilePatch: $0.profilePatch
                    )
                },
                customAnswerAllowed: decoded.customAnswerAllowed
            )
            try validate(value, expectedDimension: expectedDimension)
            return value
        }
        throw GoalClarificationValidationError.invalidJSON
    }

    static func validate(
        _ value: GoalClarificationQuestion,
        expectedDimension: GoalReadinessDimension
    ) throws {
        guard value.targetDimension == expectedDimension else {
            throw GoalClarificationValidationError.wrongDimension
        }
        guard !value.questionId.isEmpty, !value.question.isEmpty else {
            throw GoalClarificationValidationError.invalidField("question")
        }
        guard (3 ... 5).contains(value.options.count) else {
            throw GoalClarificationValidationError.optionCount(value.options.count)
        }
        guard value.customAnswerAllowed else {
            throw GoalClarificationValidationError.customAnswerRequired
        }
        var ids = Set<String>()
        var titles = Set<String>()
        for option in value.options {
            guard !option.id.isEmpty, !option.title.isEmpty else {
                throw GoalClarificationValidationError.invalidField("option")
            }
            guard ids.insert(option.id).inserted, titles.insert(option.title).inserted else {
                throw GoalClarificationValidationError.duplicateOption(option.id)
            }
            guard option.profilePatch.source == .userAnswer,
                  option.profilePatch.changedDimensions == [expectedDimension]
            else {
                throw GoalClarificationValidationError.invalidPatch
            }
        }
    }

    private static func stripMarkdownFence(_ raw: String) -> String {
        var text = raw.trimmed
        guard text.hasPrefix("```") else { return text }
        if let lineBreak = text.firstIndex(of: "\n") {
            text = String(text[text.index(after: lineBreak)...])
        }
        if text.hasSuffix("```") { text.removeLast(3) }
        return text.trimmed
    }

    private static func jsonCandidates(in raw: String) -> [String] {
        let text = stripMarkdownFence(raw)
        var candidates = [text]
        guard let closingBrace = text.lastIndex(of: "}") else { return candidates }
        var cursor = text.startIndex
        while cursor < closingBrace,
              let openingBrace = text[cursor...].firstIndex(of: "{") {
            candidates.append(String(text[openingBrace ... closingBrace]))
            cursor = text.index(after: openingBrace)
        }
        return Array(candidates.reversed())
    }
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
