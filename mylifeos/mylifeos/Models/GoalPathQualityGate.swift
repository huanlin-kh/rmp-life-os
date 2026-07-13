import Foundation

enum GoalPathQualityGateResult: Equatable, Sendable {
    case accepted(GoalPathArchitecture)
    case needsClarification(GoalPathCriticReview)
    case rejected(GoalPathCriticReview)
}

struct GoalPathQualityGate {
    typealias CriticOperation = @Sendable (GoalReadinessProfile, GoalPathArchitecture) async throws -> GoalPathCriticReview
    typealias RepairOperation = @Sendable (GoalReadinessProfile, [String]) async throws -> GoalPathArchitecture

    private let criticOperation: CriticOperation
    private let repairOperation: RepairOperation

    init(
        criticOperation: @escaping CriticOperation = { profile, architecture in
            try await GoalPathCriticAIService().review(profile: profile, architecture: architecture)
        },
        repairOperation: @escaping RepairOperation = { profile, instructions in
            try await GoalPathArchitectAIService().generate(profile: profile, repairInstructions: instructions)
        }
    ) {
        self.criticOperation = criticOperation
        self.repairOperation = repairOperation
    }

    func evaluate(
        profile: GoalReadinessProfile,
        candidate: GoalPathArchitecture
    ) async throws -> GoalPathQualityGateResult {
        try GoalPathArchitectureParser.validate(candidate, against: profile)
        let firstReview = try await criticOperation(profile, candidate)
        switch firstReview.decision {
        case .accept:
            return .accepted(candidate)
        case .clarify:
            return .needsClarification(firstReview)
        case .repair:
            let repaired = try await repairOperation(profile, firstReview.repairInstructions)
            try GoalPathArchitectureParser.validate(repaired, against: profile)
            let secondReview = try await criticOperation(profile, repaired)
            switch secondReview.decision {
            case .accept:
                return .accepted(repaired)
            case .clarify:
                return .needsClarification(secondReview)
            case .repair:
                return .rejected(secondReview)
            }
        }
    }
}
