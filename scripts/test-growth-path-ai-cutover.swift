import Foundation

private struct CutoverFailure: Error, CustomStringConvertible {
    let description: String
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else { throw CutoverFailure(description: message) }
}

private func replacing(
    _ value: PlanningJSONValue,
    key: String,
    with replacement: PlanningJSONValue
) throws -> PlanningJSONValue {
    guard case var .object(object) = value else {
        throw CutoverFailure(description: "expected JSON object")
    }
    object[key] = replacement
    return .object(object)
}

private func replacingValidation(
    _ value: PlanningJSONValue,
    key: String,
    with replacement: PlanningJSONValue
) throws -> PlanningJSONValue {
    guard case var .object(object) = value,
          case let .object(validation)? = object["validationResult"] else {
        throw CutoverFailure(description: "expected validationResult object")
    }
    var nextValidation = validation
    nextValidation[key] = replacement
    object["validationResult"] = .object(nextValidation)
    return .object(object)
}

private struct FixedClock: PlanningClock {
    func nowISO8601() -> String { "2026-07-28T00:00:00Z" }
    func wait(milliseconds _: Int) async throws {}
}

private actor NoOpTodayLinker: PlanningMockTodayActionLinking {
    func createTaskItemID(stepId: String, requestId _: String) async throws -> String {
        "task:\(stepId)"
    }
}

private actor EnvelopeGenerator: PlanningMockGenerating {
    let candidate: PlanningMockGoalAnalysisCandidate
    let audit: PlanningMockGenerationAudit?

    init(candidate: PlanningMockGoalAnalysisCandidate, audit: PlanningMockGenerationAudit?) {
        self.candidate = candidate
        self.audit = audit
    }

    func generate(_ request: PlanningMockRequest) async throws -> PlanningMockCandidateEnvelope {
        PlanningMockCandidateEnvelope(
            requestId: request.metadata.requestId,
            requestFingerprint: request.metadata.requestFingerprint,
            responsibility: .goalAnalysis,
            candidate: .goalAnalysis(candidate),
            generationAudit: audit
        )
    }
}

private actor CountingRepository: PlanningAggregateRepository {
    private let base: PlanningFileRepository
    private var saves = 0

    init(root: URL) {
        base = PlanningFileRepository(
            rootURL: root,
            protectionHook: { _ in },
            transactionIDProvider: { UUID().uuidString },
            isoTimeProvider: { "2026-07-28T00:00:00Z" }
        )
    }

    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
        saves += 1
        return try await base.save(request)
    }

    func load(goalId: String) async throws -> PlanningLoadResult {
        try await base.load(goalId: goalId)
    }

    func list() async throws -> [PlanningGoalSummary] { try await base.list() }

    func recover(goalId: String) async throws -> PlanningRecoveryResult {
        try await base.recover(goalId: goalId)
    }

    func saveCount() -> Int { saves }
}

private func audit(
    knowledgeVersion: String = "knowledge.v1",
    promptVersion: String = "prompt.v1",
    outputSchemaVersion: String = "1.0.0",
    modelIdentifier: String = "model-v1",
    providerRequestId: String? = "provider-request",
    startedAt: String = "2026-07-28T00:00:00Z",
    completedAt: String = "2026-07-28T00:00:01Z",
    latencyMilliseconds: Int = 1000,
    rawResponse: String = "validated raw response",
    validationSucceeded: Bool = true,
    validationErrors: [String] = []
) -> PlanningMockGenerationAudit {
    PlanningMockGenerationAudit(
        knowledgeVersion: knowledgeVersion,
        promptVersion: promptVersion,
        outputSchemaVersion: outputSchemaVersion,
        modelIdentifier: modelIdentifier,
        providerRequestId: providerRequestId,
        startedAt: startedAt,
        completedAt: completedAt,
        latencyMilliseconds: latencyMilliseconds,
        rawResponse: rawResponse,
        validationSucceeded: validationSucceeded,
        validationErrors: validationErrors
    )
}

private func submitCommand(_ input: PlanningMockScenarioGoalInput, id: String) -> PlanningMockFlowCommand {
    PlanningMockFlowCommand(
        schemaVersion: "1.0.0",
        commandId: id,
        goalId: nil,
        expectedAggregateVersion: nil,
        occurredAt: "2026-07-28T00:00:00Z",
        type: .submitGoal,
        payload: .object([
            "goal": .string(input.goal),
            "deadline": .string(input.deadline),
            "optionalContext": input.optionalContext.map(PlanningJSONValue.string) ?? .null,
        ])
    )
}

@MainActor
private func runCase(
    name: String,
    audit: PlanningMockGenerationAudit?,
    candidate: PlanningMockGoalAnalysisCandidate,
    input: PlanningMockScenarioGoalInput,
    root: URL
) async throws -> (saveCount: Int, aggregate: PlanningContractAggregate) {
    let repository = CountingRepository(root: root.appendingPathComponent(name, isDirectory: true))
    let coordinator = PlanningCoordinator(
        repository: repository,
        generator: EnvelopeGenerator(candidate: candidate, audit: audit),
        clock: FixedClock(),
        todayLinker: NoOpTodayLinker(),
        goalInput: input
    )
    await coordinator.send(submitCommand(input, id: "submit-\(name)"))
    guard let aggregate = coordinator.aggregate else {
        throw CutoverFailure(description: "\(name): missing initial aggregate")
    }
    return (await repository.saveCount(), aggregate)
}

@main
private enum GrowthPathAICutoverTests {
    @MainActor
    static func main() async throws {
        guard CommandLine.arguments.count == 3 else {
            print(#"{"failures":["missing paths"],"passed":0}"#)
            exit(1)
        }
        let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let resources = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        let scenario = try PlanningMockScenarioCatalog(loader: .directory(resources)).scenario(id: "happy-path")
        guard case let .goalAnalysis(candidate) = scenario.exchanges[0].response.candidate else {
            throw CutoverFailure(description: "missing goal-analysis fixture")
        }

        let invalidAudits: [(String, PlanningMockGenerationAudit?)] = [
            ("missing", nil),
            ("empty-knowledge", audit(knowledgeVersion: "")),
            ("empty-prompt", audit(promptVersion: "")),
            ("empty-schema", audit(outputSchemaVersion: "")),
            ("empty-model", audit(modelIdentifier: "")),
            ("empty-started", audit(startedAt: "")),
            ("empty-completed", audit(completedAt: "")),
            ("empty-raw", audit(rawResponse: "")),
            ("empty-provider", audit(providerRequestId: "")),
            ("negative-latency", audit(latencyMilliseconds: -1)),
            ("validation-false", audit(validationSucceeded: false)),
            ("validation-errors", audit(validationErrors: ["invalid candidate"])),
        ]

        var failures: [String] = []
        var passed = 0
        var invalidSaveCounts: [String: Int] = [:]
        for (name, generationAudit) in invalidAudits {
            do {
                let result = try await runCase(
                    name: name,
                    audit: generationAudit,
                    candidate: candidate,
                    input: scenario.goalInput,
                    root: root
                )
                invalidSaveCounts[name] = result.saveCount
                try require(result.saveCount == 1, "\(name): invalid audit saved Roadmap")
                try require(result.aggregate.roadmaps.isEmpty, "\(name): invalid audit installed Roadmap")
                try require(result.aggregate.aiGenerations.isEmpty, "\(name): invalid audit installed generation")
                passed += 1
            } catch {
                failures.append("\(name): \(error)")
            }
        }

        var generationObject: Any = NSNull()
        var validAggregate: PlanningContractAggregate?
        var productionChainPassed = false
        do {
            let result = try await runCase(
                name: "valid",
                audit: audit(),
                candidate: candidate,
                input: scenario.goalInput,
                root: root
            )
            try require(result.saveCount == 2, "valid audit did not atomically save Roadmap")
            try require(result.aggregate.roadmaps.count == 1, "valid audit did not install Roadmap")
            try require(result.aggregate.aiGenerations.count == 1, "valid audit did not install one generation")
            let data = try JSONEncoder().encode(result.aggregate.aiGenerations[0])
            generationObject = try JSONSerialization.jsonObject(with: data)
            validAggregate = result.aggregate
            passed += 1
        } catch {
            failures.append("valid: \(error)")
        }

        var directAttackCount = 0
        do {
            guard let generated = validAggregate,
                  let roadmapVersion = generated.roadmapVersions.first,
                  let roadmap = generated.roadmaps.first,
                  let generation = generated.aiGenerations.first,
                  case let .object(generationObject) = generation,
                  case let .string(requestId)? = generationObject["id"],
                  case let .string(requestFingerprint)? = generationObject["requestFingerprint"] else {
                throw CutoverFailure(description: "missing direct reducer fixtures")
            }
            let base = PlanningContractAggregate(
                id: generated.id,
                schemaVersion: generated.schemaVersion,
                aggregateVersion: generated.aggregateVersion - 1,
                goal: generated.goal,
                roadmapVersions: [],
                roadmaps: [],
                stages: [],
                quests: generated.quests,
                milestones: generated.milestones,
                steps: generated.steps,
                positioningSessions: generated.positioningSessions,
                aiGenerations: [],
                userCorrections: generated.userCorrections,
                events: Array(generated.events.dropLast()),
                todayActionLinks: generated.todayActionLinks,
                processedCommandIds: Array(generated.processedCommandIds.dropLast())
            )
            let canonicalRequestId = String(requestId.dropFirst("ai-generation:".count))
            let canonicalAudit = try replacingValidation(
                generation,
                key: "generationId",
                with: .string(canonicalRequestId)
            )
            let identity = PlanningMockDomainRequestIdentity(
                requestId: canonicalRequestId,
                requestFingerprint: requestFingerprint,
                expectedFingerprint: requestFingerprint
            )
            let validDirect = PlanningMockDomainReducer.reduce(
                aggregate: base,
                commandId: "direct-valid",
                expectedAggregateVersion: base.aggregateVersion,
                occurredAt: "2026-07-28T00:00:00Z",
                request: identity,
                mutation: .installRoadmap(
                    goal: generated.goal,
                    roadmapVersion: roadmapVersion,
                    roadmap: roadmap,
                    stages: generated.stages,
                    generationAudit: canonicalAudit
                )
            )
            try require(validDirect.accepted, "canonical direct reducer record was rejected")
            try require(validDirect.transition?.aggregate.aiGenerations == [canonicalAudit], "canonical direct reducer record was not appended once")
            passed += 1

            var extraRoot = canonicalAudit
            if case var .object(object) = extraRoot {
                object["unexpected"] = .string("reject")
                extraRoot = .object(object)
            }
            let hostileRequestId = "request\u{034F}"
            let hostileFingerprint = "fingerprint\u{FE00}"
            let attacks: [(String, PlanningJSONValue, PlanningMockDomainRequestIdentity)] = [
                ("direct-extra-root", extraRoot, identity),
                ("direct-extra-validation", try replacingValidation(canonicalAudit, key: "unexpected", with: .string("reject")), identity),
                ("direct-wrong-generation", try replacingValidation(canonicalAudit, key: "generationId", with: .string("stale")), identity),
                ("direct-wrong-goal", try replacing(canonicalAudit, key: "goalId", with: .string("goal:other")), identity),
                ("direct-wrong-target", try replacing(canonicalAudit, key: "targetId", with: .string("roadmap-version:other")), identity),
                ("direct-wrong-fingerprint", try replacing(canonicalAudit, key: "requestFingerprint", with: .string("stale")), identity),
                ("direct-wrong-id", try replacing(canonicalAudit, key: "id", with: .string("ai-generation:other")), identity),
                ("direct-wrong-candidate", try replacing(canonicalAudit, key: "parsedCandidate", with: .object([:])), identity),
                ("direct-infinite-latency", try replacing(canonicalAudit, key: "latencyMs", with: .number(.infinity)), identity),
                ("direct-control-content", try replacing(canonicalAudit, key: "rawResponse", with: .string("valid\u{0000}")), identity),
                ("direct-mixed-provider", try replacing(canonicalAudit, key: "providerRequestId", with: .string("provider\u{180B}")), identity),
                ("direct-hostile-request", try replacingValidation(try replacing(canonicalAudit, key: "id", with: .string("ai-generation:\(hostileRequestId)")), key: "generationId", with: .string(hostileRequestId)), PlanningMockDomainRequestIdentity(requestId: hostileRequestId, requestFingerprint: requestFingerprint, expectedFingerprint: requestFingerprint)),
                ("direct-hostile-fingerprint", try replacing(canonicalAudit, key: "requestFingerprint", with: .string(hostileFingerprint)), PlanningMockDomainRequestIdentity(requestId: canonicalRequestId, requestFingerprint: hostileFingerprint, expectedFingerprint: hostileFingerprint)),
                ("direct-whitespace-request", try replacingValidation(try replacing(canonicalAudit, key: "id", with: .string("ai-generation:request id")), key: "generationId", with: .string("request id")), PlanningMockDomainRequestIdentity(requestId: "request id", requestFingerprint: requestFingerprint, expectedFingerprint: requestFingerprint)),
            ]
            for (name, attackedAudit, attackedIdentity) in attacks {
                let reduction = PlanningMockDomainReducer.reduce(
                    aggregate: base,
                    commandId: name,
                    expectedAggregateVersion: base.aggregateVersion,
                    occurredAt: "2026-07-28T00:00:00Z",
                    request: attackedIdentity,
                    mutation: .installRoadmap(
                        goal: generated.goal,
                        roadmapVersion: roadmapVersion,
                        roadmap: roadmap,
                        stages: generated.stages,
                        generationAudit: attackedAudit
                    )
                )
                try require(!reduction.accepted, "\(name): reducer accepted hostile direct call")
                try require(reduction.transition == nil, "\(name): reducer returned a hostile transition")
                directAttackCount += 1
                passed += 1
            }
        } catch {
            failures.append("direct-reducer: \(error)")
        }

        do {
            let downstream = EnvelopeGenerator(candidate: candidate, audit: audit())
            let productionGenerator = try PlanningGrowthPathAIGenerator(
                downstream: downstream,
                canonicalDomain: candidate.domain,
                generateArchitecture: { profile in
                    let generation = try await GoalPathArchitectAIService().generateWithAudit(profile: profile)
                    return PlanningGrowthPathAIGeneration(
                        architecture: generation.architecture,
                        generationAudit: PlanningMockGenerationAudit(
                            knowledgeVersion: generation.audit.knowledgeVersion,
                            promptVersion: generation.audit.promptVersion,
                            outputSchemaVersion: generation.audit.outputSchemaVersion,
                            modelIdentifier: generation.audit.modelIdentifier,
                            providerRequestId: generation.audit.providerRequestId,
                            startedAt: generation.audit.startedAt,
                            completedAt: generation.audit.completedAt,
                            latencyMilliseconds: generation.audit.latencyMilliseconds,
                            rawResponse: generation.audit.rawResponse,
                            validationSucceeded: generation.audit.validationSucceeded,
                            validationErrors: generation.audit.validationErrors
                        )
                    )
                }
            )
            _ = try await productionGenerator.generate(PlanningMockRequest(
                metadata: PlanningMockRequestMetadata(
                    requestId: "probe-request",
                    requestFingerprint: "probe-fingerprint",
                    responsibility: .goalAnalysis,
                    goalId: "probe-goal",
                    targetId: nil,
                    issuedAt: "2026-07-28T00:00:00Z"
                ),
                payload: .object([
                    "goal": .string(scenario.goalInput.goal),
                    "deadline": .string(scenario.goalInput.deadline),
                    "optionalContext": scenario.goalInput.optionalContext.map(PlanningJSONValue.string) ?? .null,
                ])
            ))
            let repository = CountingRepository(root: root.appendingPathComponent("production-chain", isDirectory: true))
            let coordinator = PlanningCoordinator(
                repository: repository,
                generator: productionGenerator,
                clock: FixedClock(),
                todayLinker: NoOpTodayLinker(),
                goalInput: scenario.goalInput
            )
            await coordinator.send(submitCommand(scenario.goalInput, id: "submit-production-chain"))
            let productionSaveCount = await repository.saveCount()
            try require(
                productionSaveCount == 2,
                "production chain did not atomically persist (saves=\(productionSaveCount), roadmaps=\(coordinator.aggregate?.roadmaps.count ?? -1), generations=\(coordinator.aggregate?.aiGenerations.count ?? -1))"
            )
            try require(coordinator.aggregate?.roadmaps.count == 1, "production chain did not install Roadmap")
            try require(coordinator.aggregate?.aiGenerations.count == 1, "production chain did not append one generation")
            productionChainPassed = true
            passed += 1
        } catch {
            failures.append("production-chain: \(String(reflecting: error))")
        }

        let output: [String: Any] = [
            "failures": failures.sorted(),
            "passed": passed,
            "invalidSaveCounts": invalidSaveCounts,
            "generation": generationObject,
            "directAttackCount": directAttackCount,
            "productionChainPassed": productionChainPassed,
        ]
        let data = try JSONSerialization.data(withJSONObject: output, options: [.sortedKeys])
        print(String(decoding: data, as: UTF8.self))
        if !failures.isEmpty { exit(1) }
    }
}
