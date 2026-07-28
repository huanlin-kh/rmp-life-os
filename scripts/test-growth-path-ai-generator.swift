import Foundation

private actor StubDownstreamGenerator: PlanningMockGenerating {
    private var calls = 0

    func generate(_ request: PlanningMockRequest) async throws -> PlanningMockCandidateEnvelope {
        calls += 1
        return PlanningMockCandidateEnvelope(
            requestId: request.metadata.requestId,
            requestFingerprint: request.metadata.requestFingerprint,
            responsibility: .positioning,
            candidate: .positioning(PlanningMockPositioningCandidate(
                completedStageIds: [], currentStageId: "stage-1",
                upcomingStageIds: ["stage-2"], confidence: 0.9,
                followUpReason: nil, questions: []
            ))
        )
    }

    func callCount() -> Int { calls }
}

@main
enum GrowthPathAIGeneratorTests {
    static func main() async throws {
        let fixture = try loadFixtureCandidate()
        let fixtureArchitecture = makeArchitecture(from: fixture, deadline: "2027-01-09")
        let downstream = StubDownstreamGenerator()
        let adapter = try PlanningGrowthPathAIGenerator(
            downstream: downstream,
            canonicalDomain: fixture.domain,
            generateArchitecture: { profile in
                try require(profile.goalDomain == fixture.domain, "inject canonical domain into profile")
                return PlanningGrowthPathAIGeneration(
                    architecture: fixtureArchitecture,
                    generationAudit: mockAudit()
                )
            }
        )

        let goalRequest = goalAnalysisRequest(
            goal: fixture.originalText,
            deadline: "2027-01-09",
            optionalContext: .string("本地优先")
        )
        let envelope = try await adapter.generate(goalRequest)
        try require(envelope.requestId == "request-goal", "preserve request identity")
        try require(envelope.requestFingerprint == "fingerprint-goal", "preserve fingerprint")
        try require(envelope.responsibility == .goalAnalysis, "goal responsibility")
        try require(envelope.generationAudit == mockAudit(), "preserve complete validated audit")
        guard case let .goalAnalysis(candidate) = envelope.candidate else {
            throw TestFailure(message: "return canonical goal candidate")
        }
        try require(candidate.domain == fixture.domain, "preserve fixture domain")
        try require(candidate.originalText == fixture.originalText, "preserve fixture original text")
        try require(candidate.normalizedText == fixture.normalizedText, "preserve fixture normalized text")
        try require(candidate.successDefinition == fixture.successDefinition, "preserve fixture success definition")
        try require(candidate.pathType == fixture.pathType, "preserve fixture path type")
        try require(candidate.confidence == fixture.confidence, "preserve fixture confidence")
        try require(candidate.warnings == fixture.warnings, "preserve fixture warnings")
        try require(candidate.stages == fixture.stages, "preserve every fixture stage field")
        try require(candidate.summaryPath.count == fixture.summaryPath.count, "preserve fixture summary count")
        for index in candidate.summaryPath.indices {
            let actual = candidate.summaryPath[index]
            let fixtureSummary = fixture.summaryPath[index]
            try require(actual.id == fixtureSummary.id, "preserve fixture summary id")
            try require(actual.summary == fixtureSummary.summary, "preserve fixture summary body")
            try require(actual.sourceStageIds == fixtureSummary.sourceStageIds, "preserve fixture summary sources")
            try require(actual.order == fixtureSummary.order, "preserve fixture summary order")
            try require(actual.title == fixtureArchitecture.summaryPath[index].title, "derive summary title from architecture")
        }
        let goalDownstreamCalls = await downstream.callCount()
        try require(goalDownstreamCalls == 0, "do not use mock for goal analysis")

        let positioningRequest = PlanningMockRequest(
            metadata: PlanningMockRequestMetadata(
                requestId: "request-position", requestFingerprint: "fingerprint-position",
                responsibility: .positioning, goalId: "goal-1", targetId: "stage-1",
                issuedAt: "2026-07-27T03:00:01Z"
            ),
            payload: .object([:])
        )
        let delegated = try await adapter.generate(positioningRequest)
        try require(delegated.responsibility == .positioning, "delegate later responsibilities")
        let positioningDownstreamCalls = await downstream.callCount()
        try require(positioningDownstreamCalls == 1, "delegate exactly once")

        for malformed in [
            goalAnalysisRequest(goal: fixture.originalText, deadline: "", optionalContext: .null),
            goalAnalysisRequest(goal: "\u{200B}", deadline: "2027-01-09", optionalContext: .null),
            goalAnalysisRequest(goal: fixture.originalText, deadline: "\u{200B}", optionalContext: .null),
            goalAnalysisRequest(goal: fixture.originalText, deadline: "2027-01-09", optionalContext: .string("\u{200B}")),
            goalAnalysisRequest(
                goal: fixture.originalText,
                deadline: "2027-01-09",
                optionalContext: .null,
                extra: ["unexpected": .string("reject")]
            ),
        ] {
            try await requireMalformed(adapter, request: malformed)
        }

        do {
            _ = try PlanningGrowthPathAIGenerator(
                downstream: downstream,
                canonicalDomain: "\u{200B}",
                generateArchitecture: { _ in
                    PlanningGrowthPathAIGeneration(
                        architecture: makeArchitecture(from: fixture, deadline: "2027-01-09"),
                        generationAudit: mockAudit()
                    )
                }
            )
            throw TestFailure(message: "reject invisible canonical domain")
        } catch PlanningMockRuntimeError.malformedCandidate {
            // Expected.
        }

        let invalidConfidenceAdapter = try PlanningGrowthPathAIGenerator(
            downstream: downstream,
            canonicalDomain: fixture.domain,
            generateArchitecture: { profile in
                PlanningGrowthPathAIGeneration(
                    architecture: makeArchitecture(
                        from: fixture,
                        deadline: profile.deadline,
                        confidence: 1.1
                    ),
                    generationAudit: mockAudit()
                )
            }
        )
        try await requireArchitectureValidation(
            invalidConfidenceAdapter,
            request: goalRequest,
            expected: .invalidField("confidence")
        )

        let lowConfidenceAdapter = try PlanningGrowthPathAIGenerator(
            downstream: downstream,
            canonicalDomain: fixture.domain,
            generateArchitecture: { profile in
                PlanningGrowthPathAIGeneration(
                    architecture: makeArchitecture(
                        from: fixture,
                        deadline: profile.deadline,
                        confidence: 0.5,
                        warnings: []
                    ),
                    generationAudit: mockAudit()
                )
            }
        )
        try await requireArchitectureValidation(
            lowConfidenceAdapter,
            request: goalRequest,
            expected: .lowConfidenceWithoutWarning
        )

        let validArchitecture = makeArchitecture(from: fixture, deadline: "2027-01-09")
        let invalidGoalUnderstanding = GoalPathUnderstanding(
            originalGoal: validArchitecture.goalUnderstanding.originalGoal,
            normalizedGoal: "\u{200B}",
            successDefinition: validArchitecture.goalUnderstanding.successDefinition,
            deadline: validArchitecture.goalUnderstanding.deadline
        )
        let firstStage = validArchitecture.stages[0]
        let invisibleTitleStage = stage(firstStage, title: "\u{2065}")
        let firstEntryEvidence = firstStage.entryEvidence[0]
        let invisibleEvidenceStage = stage(
            firstStage,
            entryEvidence: [GoalPathEvidence(id: firstEntryEvidence.id, text: "\u{FFF0}")]
                + Array(firstStage.entryEvidence.dropFirst())
        )
        let invisibleContributionStage = stage(firstStage, goalContribution: "\u{1BCA0}")
        let invisibleSummaryStage = stage(firstStage, summary: "\u{E0100}")
        for invalidArchitecture in [
            architecture(validArchitecture, goalUnderstanding: invalidGoalUnderstanding),
            architecture(validArchitecture, warnings: ["\u{180B}"]),
            architecture(validArchitecture, stages: [invisibleTitleStage] + Array(validArchitecture.stages.dropFirst())),
            architecture(validArchitecture, stages: [invisibleEvidenceStage] + Array(validArchitecture.stages.dropFirst())),
            architecture(validArchitecture, stages: [invisibleContributionStage] + Array(validArchitecture.stages.dropFirst())),
            architecture(validArchitecture, stages: [invisibleSummaryStage] + Array(validArchitecture.stages.dropFirst())),
        ] {
            let invalidAdapter = try PlanningGrowthPathAIGenerator(
                downstream: downstream,
                canonicalDomain: fixture.domain,
                generateArchitecture: { _ in
                    PlanningGrowthPathAIGeneration(
                        architecture: invalidArchitecture,
                        generationAudit: mockAudit()
                    )
                }
            )
            let callsBefore = await downstream.callCount()
            try await requireMalformed(invalidAdapter, request: goalRequest)
            let callsAfter = await downstream.callCount()
            try require(callsAfter == callsBefore, "reject invalid architecture before downstream delegation")
        }

        print("{\"failures\":[],\"passed\":14}")
    }

    private static func mockAudit() -> PlanningMockGenerationAudit {
        PlanningMockGenerationAudit(
            knowledgeVersion: "test-knowledge.v1",
            promptVersion: "test-prompt.v1",
            outputSchemaVersion: "1.0.0",
            modelIdentifier: "test-model",
            providerRequestId: "test-provider-request",
            startedAt: "2026-07-28T00:00:00Z",
            completedAt: "2026-07-28T00:00:01Z",
            latencyMilliseconds: 1000,
            rawResponse: "validated test response",
            validationSucceeded: true,
            validationErrors: []
        )
    }

    private static func goalAnalysisRequest(
        goal: String,
        deadline: String,
        optionalContext: PlanningJSONValue,
        extra: [String: PlanningJSONValue] = [:]
    ) -> PlanningMockRequest {
        var payload: [String: PlanningJSONValue] = [
            "goal": .string(goal),
            "deadline": .string(deadline),
            "optionalContext": optionalContext,
        ]
        for (key, value) in extra { payload[key] = value }
        return PlanningMockRequest(
            metadata: PlanningMockRequestMetadata(
                requestId: "request-goal", requestFingerprint: "fingerprint-goal",
                responsibility: .goalAnalysis, goalId: "goal-1", targetId: nil,
                issuedAt: "2026-07-27T03:00:00Z"
            ),
            payload: .object(payload)
        )
    }

    private static func requireMalformed(
        _ adapter: PlanningGrowthPathAIGenerator,
        request: PlanningMockRequest
    ) async throws {
        do {
            _ = try await adapter.generate(request)
            throw TestFailure(message: "reject malformed goal request")
        } catch PlanningMockRuntimeError.malformedCandidate {
            // Expected.
        }
    }

    private static func requireArchitectureValidation(
        _ adapter: PlanningGrowthPathAIGenerator,
        request: PlanningMockRequest,
        expected: GoalPathArchitectureValidationError
    ) async throws {
        do {
            _ = try await adapter.generate(request)
            throw TestFailure(message: "reject invalid architecture")
        } catch let error as GoalPathArchitectureValidationError {
            try require(error == expected, "preserve architecture validation error")
        }
    }

    private static func loadFixtureCandidate() throws -> PlanningMockGoalAnalysisCandidate {
        guard let path = ProcessInfo.processInfo.environment["GROWTH_PATH_AI_CANDIDATE_FIXTURE"],
              let data = FileManager.default.contents(atPath: path),
              let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let values = root["value"] as? [[String: Any]],
              let first = values.first else {
            throw TestFailure(message: "read shared TS goal-analysis fixture")
        }
        let candidateData = try JSONSerialization.data(withJSONObject: first)
        return try JSONDecoder().decode(PlanningMockGoalAnalysisCandidate.self, from: candidateData)
    }

    private static func makeArchitecture(
        from candidate: PlanningMockGoalAnalysisCandidate,
        deadline: String,
        confidence: Double? = nil,
        warnings: [String]? = nil
    ) -> GoalPathArchitecture {
        let stages = candidate.stages.map { stage in
            GoalPathStage(
                id: stage.id,
                title: stage.title,
                summary: stage.summary,
                stateBefore: stage.stateBefore,
                stateAfter: stage.stateAfter,
                goalContribution: stage.goalContribution,
                entryEvidence: stage.entryEvidence.enumerated().map {
                    GoalPathEvidence(id: "entry-\(stage.id)-\($0.offset)", text: $0.element)
                },
                completionEvidence: stage.completionEvidence.enumerated().map {
                    GoalPathEvidence(id: "completion-\(stage.id)-\($0.offset)", text: $0.element)
                },
                coveredSuccessEvidence: [],
                dependsOn: stage.dependencyIds,
                canRunInParallelWith: stage.parallelStageIds
            )
        }
        return GoalPathArchitecture(
            goalUnderstanding: GoalPathUnderstanding(
                originalGoal: candidate.originalText,
                normalizedGoal: candidate.normalizedText,
                successDefinition: candidate.successDefinition,
                deadline: deadline
            ),
            pathArchitecture: GoalPathArchitectureDecision(
                pathType: GoalPathType(rawValue: candidate.pathType.rawValue) ?? .linear,
                reason: "共享候选路径结构已验证",
                confidence: confidence ?? candidate.confidence
            ),
            stages: stages,
            tracks: [GoalPathTrack(id: "track-main", title: "主路径", stageIds: stages.map(\.id))],
            loopRules: GoalPathLoopRules(
                enabled: false, loopStartStageId: "", feedbackStageId: "", replanCondition: ""
            ),
            summaryPath: candidate.summaryPath.enumerated().map { index, summary in
                GoalPathSummaryNode(
                    id: summary.id,
                    title: architectureSummaryTitle(from: summary.title),
                    summary: summary.summary,
                    sourceStageIds: summary.sourceStageIds,
                    evidenceIds: ["completion-\(summary.sourceStageIds[0])-0"]
                )
            },
            positioningSeeds: stages.map {
                GoalPathPositioningSeed(
                    stageId: $0.id,
                    questionIntent: "确认\($0.title)状态",
                    evidenceDimensions: ["完成证据"]
                )
            },
            warnings: warnings ?? candidate.warnings
        )
    }

    private static func architecture(
        _ value: GoalPathArchitecture,
        goalUnderstanding: GoalPathUnderstanding? = nil,
        stages: [GoalPathStage]? = nil,
        warnings: [String]? = nil
    ) -> GoalPathArchitecture {
        GoalPathArchitecture(
            goalUnderstanding: goalUnderstanding ?? value.goalUnderstanding,
            pathArchitecture: value.pathArchitecture,
            stages: stages ?? value.stages,
            tracks: value.tracks,
            loopRules: value.loopRules,
            summaryPath: value.summaryPath,
            positioningSeeds: value.positioningSeeds,
            warnings: warnings ?? value.warnings
        )
    }

    private static func stage(
        _ value: GoalPathStage,
        title: String? = nil,
        summary: String? = nil,
        goalContribution: String? = nil,
        entryEvidence: [GoalPathEvidence]? = nil
    ) -> GoalPathStage {
        GoalPathStage(
            id: value.id,
            title: title ?? value.title,
            summary: summary ?? value.summary,
            stateBefore: value.stateBefore,
            stateAfter: value.stateAfter,
            goalContribution: goalContribution ?? value.goalContribution,
            entryEvidence: entryEvidence ?? value.entryEvidence,
            completionEvidence: value.completionEvidence,
            coveredSuccessEvidence: value.coveredSuccessEvidence,
            dependsOn: value.dependsOn,
            canRunInParallelWith: value.canRunInParallelWith
        )
    }

    private static func architectureSummaryTitle(from candidateTitle: String) -> String {
        [" 1": "一", " 2": "二", " 3": "三", " 4": "四", " 5": "五", " 6": "六"].reduce(candidateTitle) {
            $0.replacingOccurrences(of: $1.key, with: $1.value)
        }
    }

    private static func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() { throw TestFailure(message: message) }
    }

    private struct TestFailure: Error { let message: String }
}
