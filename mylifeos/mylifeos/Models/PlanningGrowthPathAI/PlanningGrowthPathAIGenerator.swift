import Foundation

nonisolated struct PlanningGrowthPathAIGeneration: Sendable {
    let architecture: GoalPathArchitecture
    let generationAudit: PlanningMockGenerationAudit?

    init(
        architecture: GoalPathArchitecture,
        generationAudit: PlanningMockGenerationAudit? = nil
    ) {
        self.architecture = architecture
        self.generationAudit = generationAudit
    }
}

actor PlanningGrowthPathAIGenerator: PlanningMockGenerating {
    typealias ArchitectureGeneration = @Sendable (GoalReadinessProfile) async throws -> PlanningGrowthPathAIGeneration

    private static let allowedGoalInputFields: Set<String> = ["goal", "deadline", "optionalContext"]

    private let downstream: any PlanningMockGenerating
    private let canonicalDomain: String
    private let generateArchitecture: ArchitectureGeneration

    init(
        downstream: any PlanningMockGenerating,
        canonicalDomain: String,
        generateArchitecture: @escaping ArchitectureGeneration
    ) throws {
        self.downstream = downstream
        self.canonicalDomain = try Self.requiredText(canonicalDomain)
        self.generateArchitecture = generateArchitecture
    }

    func generate(_ request: PlanningMockRequest) async throws -> PlanningMockCandidateEnvelope {
        guard request.metadata.responsibility == .goalAnalysis else {
            return try await downstream.generate(request)
        }
        let input = try Self.goalInput(from: request.payload)
        let profile = Self.profile(from: input, canonicalDomain: canonicalDomain)
        let generation = try await generateArchitecture(profile)
        let architecture = generation.architecture
        try GoalPathArchitectureParser.validate(architecture, against: profile)
        let candidate = try Self.candidate(
            from: architecture,
            originalGoal: input.goal,
            deadline: input.deadline,
            canonicalDomain: canonicalDomain,
            missingContext: input.optionalContext == nil
        )
        return PlanningMockCandidateEnvelope(
            requestId: request.metadata.requestId,
            requestFingerprint: request.metadata.requestFingerprint,
            responsibility: .goalAnalysis,
            candidate: .goalAnalysis(candidate),
            generationAudit: generation.generationAudit
        )
    }

    private static func goalInput(
        from payload: PlanningJSONValue
    ) throws -> (goal: String, deadline: String, optionalContext: String?) {
        guard case let .object(values) = payload,
              Set(values.keys).isSubset(of: allowedGoalInputFields),
              case let .string(goal)? = values["goal"],
              case let .string(deadline)? = values["deadline"] else {
            throw PlanningMockRuntimeError.malformedCandidate
        }
        let context: String?
        switch values["optionalContext"] {
        case let .string(value):
            context = try requiredText(value)
        case .null, .none:
            context = nil
        default:
            throw PlanningMockRuntimeError.malformedCandidate
        }
        return (try requiredText(goal), try requiredText(deadline), context)
    }

    private static func profile(
        from input: (goal: String, deadline: String, optionalContext: String?),
        canonicalDomain: String
    ) -> GoalReadinessProfile {
        GoalReadinessProfile(
            originalGoal: input.goal,
            normalizedGoal: input.goal,
            goalDomain: canonicalDomain,
            intendedOutcome: input.goal,
            applicationContext: input.optionalContext ?? "用户未提供额外背景",
            successEvidence: [],
            deadline: input.deadline,
            resolvedDimensions: [.intendedOutcome],
            questionCount: 0
        )
    }

    private static func candidate(
        from architecture: GoalPathArchitecture,
        originalGoal: String,
        deadline: String,
        canonicalDomain: String,
        missingContext: Bool
    ) throws -> PlanningMockGoalAnalysisCandidate {
        guard architecture.goalUnderstanding.originalGoal == originalGoal,
              architecture.goalUnderstanding.deadline == deadline,
              let pathType = PlanningPathType(rawValue: architecture.pathArchitecture.pathType.rawValue) else {
            throw PlanningMockRuntimeError.malformedCandidate
        }
        var warnings = architecture.warnings
        if missingContext {
            warnings.append("用户未提供额外背景，路径需在定位阶段继续校准。")
        }
        let stages = architecture.stages.enumerated().map { index, stage in
            PlanningMockStageCandidate(
                id: stage.id,
                title: stage.title,
                summary: stage.summary,
                stateBefore: stage.stateBefore,
                stateAfter: stage.stateAfter,
                goalContribution: stage.goalContribution,
                entryEvidence: stage.entryEvidence.map(\.text),
                completionEvidence: stage.completionEvidence.map(\.text),
                dependencyIds: stage.dependsOn,
                parallelStageIds: stage.canRunInParallelWith,
                order: index + 1
            )
        }
        let summaries = architecture.summaryPath.enumerated().map { index, summary in
            PlanningMockSummaryCandidate(
                id: summary.id,
                title: summary.title,
                summary: summary.summary,
                sourceStageIds: summary.sourceStageIds,
                order: index + 1
            )
        }
        let candidate = PlanningMockGoalAnalysisCandidate(
            originalText: originalGoal,
            normalizedText: architecture.goalUnderstanding.normalizedGoal,
            successDefinition: architecture.goalUnderstanding.successDefinition,
            domain: canonicalDomain,
            pathType: pathType,
            confidence: architecture.pathArchitecture.confidence,
            warnings: warnings,
            stages: stages,
            summaryPath: summaries
        )
        guard candidateStrings(candidate).allSatisfy(isVisibleText) else {
            throw PlanningMockRuntimeError.malformedCandidate
        }
        return candidate
    }

    private static func candidateStrings(_ candidate: PlanningMockGoalAnalysisCandidate) -> [String] {
        var values = [
            candidate.originalText,
            candidate.normalizedText,
            candidate.successDefinition,
            candidate.domain,
        ]
        values.append(contentsOf: candidate.warnings)
        for stage in candidate.stages {
            values.append(contentsOf: [
                stage.id,
                stage.title,
                stage.summary,
                stage.stateBefore,
                stage.stateAfter,
                stage.goalContribution,
            ])
            values.append(contentsOf: stage.entryEvidence)
            values.append(contentsOf: stage.completionEvidence)
            values.append(contentsOf: stage.dependencyIds)
            values.append(contentsOf: stage.parallelStageIds)
        }
        for summary in candidate.summaryPath {
            values.append(contentsOf: [summary.id, summary.title, summary.summary])
            values.append(contentsOf: summary.sourceStageIds)
        }
        return values
    }

    private static func requiredText(_ value: String) throws -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard isVisibleText(trimmed) else { throw PlanningMockRuntimeError.malformedCandidate }
        return trimmed
    }

    private static func isVisibleText(_ value: String) -> Bool {
        value.unicodeScalars.contains { scalar in
            !CharacterSet.whitespacesAndNewlines.contains(scalar)
                && !isDefaultIgnorableCodePoint(scalar.value)
        }
    }

    // Matches ECMAScript \p{Default_Ignorable_Code_Point}; the range union was
    // exhaustively compared with Node's Unicode 16.0 property over every scalar.
    private static func isDefaultIgnorableCodePoint(_ value: UInt32) -> Bool {
        switch value {
        case 0x00AD, 0x034F, 0x061C, 0x3164, 0xFEFF, 0xFFA0:
            return true
        case 0x115F...0x1160,
             0x17B4...0x17B5,
             0x180B...0x180F,
             0x200B...0x200F,
             0x202A...0x202E,
             0x2060...0x206F,
             0xFE00...0xFE0F,
             0xFFF0...0xFFF8,
             0x1BCA0...0x1BCA3,
             0x1D173...0x1D17A,
             0xE0000...0xE0FFF:
            return true
        default:
            return false
        }
    }
}
