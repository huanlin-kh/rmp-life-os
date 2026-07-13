import Foundation

enum GoalReadinessEngine {
    private static let questionLimit = 5

    static func evaluate(_ profile: GoalReadinessProfile) -> GoalReadinessDecision {
        let nextDimension = unresolvedDimension(in: profile)
        if nextDimension == nil {
            return GoalReadinessDecision(status: .readyForArchitecture, nextDimension: nil)
        }
        if profile.questionCount >= questionLimit {
            return GoalReadinessDecision(status: .clarificationLimitReached, nextDimension: nil)
        }
        return GoalReadinessDecision(status: .needsClarification, nextDimension: nextDimension)
    }

    static func merge(
        _ patch: GoalProfilePatch,
        into profile: GoalReadinessProfile
    ) throws -> GoalReadinessProfile {
        guard patch.source != .modelInference else {
            throw GoalReadinessError.forbiddenPatchSource
        }
        let changedDimensions = patch.changedDimensions
        guard !changedDimensions.isEmpty else {
            throw GoalReadinessError.emptyPatch
        }
        if patch.source == .userAnswer, changedDimensions.count != 1 {
            throw GoalReadinessError.invalidUserAnswerPatch
        }

        var result = profile
        if let normalizedGoal = patch.normalizedGoal?.trimmed, !normalizedGoal.isEmpty {
            result.normalizedGoal = normalizedGoal
        }
        if let goalDomain = patch.goalDomain?.trimmed, !goalDomain.isEmpty {
            result.goalDomain = goalDomain
        }
        if let intendedOutcome = patch.intendedOutcome?.trimmed, !intendedOutcome.isEmpty {
            result.intendedOutcome = intendedOutcome
            if result.normalizedGoal.isEmpty { result.normalizedGoal = intendedOutcome }
        }
        if let applicationContext = patch.applicationContext?.trimmed, !applicationContext.isEmpty {
            result.applicationContext = applicationContext
        }
        let evidence = patch.successEvidence.map(\.trimmed).filter { !$0.isEmpty }
        if !evidence.isEmpty {
            result.successEvidence = deduplicated(result.successEvidence + evidence)
        }
        for dimension in changedDimensions where !result.resolvedDimensions.contains(dimension) {
            result.resolvedDimensions.append(dimension)
        }
        if patch.source == .userAnswer { result.questionCount += 1 }
        return result
    }

    private static func unresolvedDimension(
        in profile: GoalReadinessProfile
    ) -> GoalReadinessDimension? {
        if profile.intendedOutcome.trimmed.isEmpty { return .intendedOutcome }
        if profile.applicationContext.trimmed.isEmpty { return .applicationContext }
        if profile.successEvidence.allSatisfy({ $0.trimmed.isEmpty }) { return .successEvidence }
        return nil
    }

    private static func deduplicated(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { seen.insert($0).inserted }
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
