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

private func replacingCandidate(
    _ value: PlanningJSONValue,
    with candidate: PlanningJSONValue
) throws -> PlanningJSONValue {
    try replacing(value, key: "parsedCandidate", with: candidate)
}

private func mutatingCodable<T: Codable>(
    _ value: T,
    _ mutation: (inout [String: Any]) throws -> Void
) throws -> T {
    let encoded = try JSONEncoder().encode(value)
    guard var object = try JSONSerialization.jsonObject(with: encoded) as? [String: Any] else {
        throw CutoverFailure(description: "expected Codable object")
    }
    try mutation(&object)
    return try JSONDecoder().decode(T.self, from: JSONSerialization.data(withJSONObject: object))
}

private func replacingRoadmap(
    _ roadmap: PlanningContractRoadmap,
    id: String? = nil,
    schemaVersion: String? = nil,
    entityVersion: Int? = nil,
    createdAt: String? = nil,
    updatedAt: String? = nil,
    goalId: String? = nil,
    versionId: String? = nil,
    status: PlanningRoadmapStatus? = nil,
    confidence: Double? = nil,
    warnings: [String]? = nil
) -> PlanningContractRoadmap {
    PlanningContractRoadmap(
        id: id ?? roadmap.id,
        schemaVersion: schemaVersion ?? roadmap.schemaVersion,
        entityVersion: entityVersion ?? roadmap.entityVersion,
        createdAt: createdAt ?? roadmap.createdAt,
        updatedAt: updatedAt ?? roadmap.updatedAt,
        goalId: goalId ?? roadmap.goalId,
        versionId: versionId ?? roadmap.versionId,
        pathType: roadmap.pathType,
        status: status ?? roadmap.status,
        confidence: confidence ?? roadmap.confidence,
        warnings: warnings ?? roadmap.warnings,
        tracks: roadmap.tracks,
        loop: roadmap.loop,
        activeStageId: roadmap.activeStageId
    )
}

private func replacingRoadmapVersion(
    _ version: PlanningContractRoadmapVersion,
    id: String? = nil,
    schemaVersion: String? = nil,
    entityVersion: Int? = nil,
    createdAt: String? = nil,
    updatedAt: String? = nil,
    goalId: String? = nil,
    roadmapId: String? = nil,
    snapshot: [String: PlanningJSONValue]? = nil
) -> PlanningContractRoadmapVersion {
    PlanningContractRoadmapVersion(
        id: id ?? version.id,
        schemaVersion: schemaVersion ?? version.schemaVersion,
        entityVersion: entityVersion ?? version.entityVersion,
        createdAt: createdAt ?? version.createdAt,
        updatedAt: updatedAt ?? version.updatedAt,
        goalId: goalId ?? version.goalId,
        roadmapId: roadmapId ?? version.roadmapId,
        parentVersionId: version.parentVersionId,
        changeReason: version.changeReason,
        creationSource: version.creationSource,
        confirmedAt: version.confirmedAt,
        isActive: version.isActive,
        snapshot: snapshot ?? version.snapshot
    )
}

private func mutatingSummaryPath(
    _ version: PlanningContractRoadmapVersion,
    _ mutation: (inout [PlanningJSONValue]) throws -> Void
) throws -> PlanningContractRoadmapVersion {
    guard case var .array(summaries)? = version.snapshot["summaryPath"] else {
        throw CutoverFailure(description: "expected summaryPath array")
    }
    try mutation(&summaries)
    var snapshot = version.snapshot
    snapshot["summaryPath"] = .array(summaries)
    return replacingRoadmapVersion(version, snapshot: snapshot)
}

private func mutatingJSONObject(
    _ value: PlanningJSONValue,
    _ mutation: (inout [String: PlanningJSONValue]) throws -> Void
) throws -> PlanningJSONValue {
    guard case var .object(object) = value else {
        throw CutoverFailure(description: "expected JSON object")
    }
    try mutation(&object)
    return .object(object)
}

private struct RoadmapCommitComponents {
    var goal: PlanningContractGoal
    var roadmapVersion: PlanningContractRoadmapVersion
    var roadmap: PlanningContractRoadmap
    var stages: [PlanningContractStage]
}

private func expectedCandidate(_ components: RoadmapCommitComponents) throws -> PlanningJSONValue {
    guard case let .string(domain)? = components.roadmapVersion.snapshot["domain"],
          case let .array(summaryPath)? = components.roadmapVersion.snapshot["summaryPath"] else {
        throw CutoverFailure(description: "missing canonical candidate snapshot")
    }
    return .object([
        "responsibility": .string(PlanningMockResponsibility.goalAnalysis.rawValue),
        "originalText": .string(components.goal.originalText),
        "normalizedText": .string(components.goal.normalizedText),
        "successDefinition": .string(components.goal.successDefinition),
        "domain": .string(domain),
        "pathType": .string(components.roadmap.pathType.rawValue),
        "confidence": .number(components.roadmap.confidence),
        "warnings": .array(components.roadmap.warnings.map(PlanningJSONValue.string)),
        "stages": .array(components.stages.map { stage in
            .object([
                "id": .string(stage.id),
                "title": .string(stage.title),
                "summary": .string(stage.summary),
                "stateBefore": .string(stage.stateBefore),
                "stateAfter": .string(stage.stateAfter),
                "goalContribution": .string(stage.goalContribution),
                "entryEvidence": .array(stage.entryEvidence.map(PlanningJSONValue.string)),
                "completionEvidence": .array(stage.completionEvidence.map(PlanningJSONValue.string)),
                "dependencyIds": .array(stage.dependencyIds.map(PlanningJSONValue.string)),
                "parallelStageIds": .array(stage.parallelStageIds.map(PlanningJSONValue.string)),
                "order": .number(Double(stage.order)),
            ])
        }),
        "summaryPath": .array(summaryPath),
    ])
}

private func synchronizedAudit(
    _ audit: PlanningJSONValue,
    components: RoadmapCommitComponents
) throws -> PlanningJSONValue {
    try replacingCandidate(audit, with: expectedCandidate(components))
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
    private var loads = 0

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
        loads += 1
        return try await base.load(goalId: goalId)
    }

    func list() async throws -> [PlanningGoalSummary] { try await base.list() }

    func recover(goalId: String) async throws -> PlanningRecoveryResult {
        try await base.recover(goalId: goalId)
    }

    func saveCount() -> Int { saves }
    func loadCount() -> Int { loads }
}

private func audit(
    knowledgeVersion: String = "1.0.0",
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
        guard CommandLine.arguments.count == 4 else {
            print(#"{"failures":["missing paths"],"passed":0}"#)
            exit(1)
        }
        let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
        let resources = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
        let requestCountPath = CommandLine.arguments[3]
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
        var productionGenerationObject: Any = NSNull()
        var providerRequestCount = 0
        var productionLoadCount = 0
        var productionLoadedMatchesMemory = false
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
        var directInvalidSaveCounts: [String: Int] = [:]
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
            let canonicalGoal = PlanningContractGoal(
                id: generated.goal.id,
                schemaVersion: generated.goal.schemaVersion,
                entityVersion: generated.goal.entityVersion,
                createdAt: generated.goal.createdAt,
                updatedAt: "2026-07-28T00:00:00Z",
                originalText: generated.goal.originalText,
                normalizedText: generated.goal.normalizedText,
                successDefinition: generated.goal.successDefinition,
                deadline: generated.goal.deadline,
                optionalContext: generated.goal.optionalContext,
                status: .analyzing,
                activeRoadmapVersionId: nil
            )
            let base = PlanningContractAggregate(
                id: generated.id,
                schemaVersion: generated.schemaVersion,
                aggregateVersion: generated.aggregateVersion - 1,
                goal: canonicalGoal,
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
            let persistedAudit = try replacingValidation(
                generation,
                key: "generationId",
                with: .string(canonicalRequestId)
            )
            let canonicalComponents = RoadmapCommitComponents(
                goal: canonicalGoal,
                roadmapVersion: roadmapVersion,
                roadmap: roadmap,
                stages: generated.stages
            )
            let canonicalAudit = try synchronizedAudit(persistedAudit, components: canonicalComponents)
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
                    goal: canonicalComponents.goal,
                    roadmapVersion: roadmapVersion,
                    roadmap: roadmap,
                    stages: canonicalComponents.stages,
                    generationAudit: canonicalAudit
                )
            )
            try require(validDirect.accepted, "canonical direct reducer record was rejected")
            try require(validDirect.transition?.aggregate.aiGenerations == [canonicalAudit], "canonical direct reducer record was not appended once")
            passed += 1

            var attacks: [(String, RoadmapCommitComponents, PlanningJSONValue, PlanningMockDomainRequestIdentity)] = []
            func add(
                _ name: String,
                mutate: (inout RoadmapCommitComponents) throws -> Void = { _ in },
                auditMutation: ((PlanningJSONValue) throws -> PlanningJSONValue)? = nil,
                request: PlanningMockDomainRequestIdentity? = nil
            ) throws {
                var components = canonicalComponents
                try mutate(&components)
                var attackedAudit = try synchronizedAudit(canonicalAudit, components: components)
                if let auditMutation { attackedAudit = try auditMutation(attackedAudit) }
                attacks.append((name, components, attackedAudit, request ?? identity))
            }

            try add("direct-original-substitution") { components in
                components.goal = try mutatingCodable(components.goal) { $0["originalText"] = "替换后的目标" }
            }
            try add("direct-empty-goal-text") { components in
                components.goal = try mutatingCodable(components.goal) { $0["normalizedText"] = "" }
            }
            try add("direct-empty-stage-text") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["title"] = "" }
            }
            try add("direct-empty-summary-text") { components in
                components.roadmapVersion = try mutatingSummaryPath(components.roadmapVersion) { summaries in
                    summaries[0] = try mutatingJSONObject(summaries[0]) { $0["summary"] = .string("") }
                }
            }
            try add("direct-two-stages") { $0.stages = Array($0.stages.prefix(2)) }
            try add("direct-nine-stages") { components in
                for order in 4...9 {
                    let extra: PlanningContractStage = try mutatingCodable(components.stages[0]) {
                        $0["id"] = "stage-extra-\(order)"
                        $0["order"] = order
                        $0["dependencyIds"] = []
                        $0["parallelStageIds"] = []
                    }
                    components.stages.append(extra)
                }
            }
            try add("direct-two-summaries") { components in
                components.roadmapVersion = try mutatingSummaryPath(components.roadmapVersion) { $0 = Array($0.prefix(2)) }
            }
            try add("direct-seven-summaries") { components in
                components.roadmapVersion = try mutatingSummaryPath(components.roadmapVersion) { summaries in
                    for order in 4...7 {
                        summaries.append(try mutatingJSONObject(summaries[0]) {
                            $0["id"] = .string("summary-extra-\(order)")
                            $0["order"] = .number(Double(order))
                        })
                    }
                }
            }
            try add("direct-confidence-nan") { $0.roadmap = replacingRoadmap($0.roadmap, confidence: .nan) }
            try add("direct-confidence-infinity") { $0.roadmap = replacingRoadmap($0.roadmap, confidence: .infinity) }
            try add("direct-confidence-below-zero") { $0.roadmap = replacingRoadmap($0.roadmap, confidence: -0.01) }
            try add("direct-confidence-above-one") { $0.roadmap = replacingRoadmap($0.roadmap, confidence: 1.01) }
            try add("direct-low-confidence-without-warning") {
                $0.roadmap = replacingRoadmap($0.roadmap, confidence: 0.5, warnings: [])
            }
            try add("direct-empty-entry-evidence") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["entryEvidence"] = [] }
            }
            try add("direct-empty-completion-evidence") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["completionEvidence"] = [] }
            }
            try add("direct-dangling-dependency") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["dependencyIds"] = ["stage-missing"] }
            }
            try add("direct-dangling-parallel") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["parallelStageIds"] = ["stage-missing"] }
            }
            try add("direct-dangling-summary") { components in
                components.roadmapVersion = try mutatingSummaryPath(components.roadmapVersion) { summaries in
                    summaries[0] = try mutatingJSONObject(summaries[0]) { $0["sourceStageIds"] = .array([.string("stage-missing")]) }
                }
            }
            try add("direct-duplicate-stage-order") { components in
                components.stages[1] = try mutatingCodable(components.stages[1]) { $0["order"] = 1 }
            }
            try add("direct-noncontiguous-stage-order") { components in
                components.stages[2] = try mutatingCodable(components.stages[2]) { $0["order"] = 4 }
            }
            try add("direct-duplicate-summary-order") { components in
                components.roadmapVersion = try mutatingSummaryPath(components.roadmapVersion) { summaries in
                    summaries[1] = try mutatingJSONObject(summaries[1]) { $0["order"] = .number(1) }
                }
            }
            try add("direct-noncontiguous-summary-order") { components in
                components.roadmapVersion = try mutatingSummaryPath(components.roadmapVersion) { summaries in
                    summaries[2] = try mutatingJSONObject(summaries[2]) { $0["order"] = .number(4) }
                }
            }
            try add("direct-bad-goal-schema") { components in
                components.goal = try mutatingCodable(components.goal) { $0["schemaVersion"] = "2.0.0" }
            }
            try add("direct-bad-version-schema") { $0.roadmapVersion = replacingRoadmapVersion($0.roadmapVersion, schemaVersion: "2.0.0") }
            try add("direct-bad-roadmap-schema") { $0.roadmap = replacingRoadmap($0.roadmap, schemaVersion: "2.0.0") }
            try add("direct-bad-stage-schema") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["schemaVersion"] = "2.0.0" }
            }
            try add("direct-bad-goal-entity-version") { components in
                let entityVersion = components.goal.entityVersion + 1
                components.goal = try mutatingCodable(components.goal) { $0["entityVersion"] = entityVersion }
            }
            try add("direct-bad-version-entity-version") { $0.roadmapVersion = replacingRoadmapVersion($0.roadmapVersion, entityVersion: 2) }
            try add("direct-bad-roadmap-entity-version") { $0.roadmap = replacingRoadmap($0.roadmap, entityVersion: 2) }
            try add("direct-bad-stage-entity-version") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["entityVersion"] = 2 }
            }
            try add("direct-bad-goal-status") { components in
                components.goal = try mutatingCodable(components.goal) { $0["status"] = "completed" }
            }
            try add("direct-bad-roadmap-status") { $0.roadmap = replacingRoadmap($0.roadmap, status: .failed) }
            try add("direct-bad-stage-status") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["status"] = "current" }
            }
            try add("direct-bad-goal-time") { components in
                components.goal = try mutatingCodable(components.goal) { $0["createdAt"] = "2026-07-27T00:00:00Z" }
            }
            try add("direct-bad-version-time") { $0.roadmapVersion = replacingRoadmapVersion($0.roadmapVersion, createdAt: "2026-07-27T00:00:00Z") }
            try add("direct-bad-roadmap-time") { $0.roadmap = replacingRoadmap($0.roadmap, updatedAt: "2026-07-27T00:00:00Z") }
            try add("direct-bad-stage-time") { components in
                components.stages[0] = try mutatingCodable(components.stages[0]) { $0["updatedAt"] = "2026-07-27T00:00:00Z" }
            }
            try add("direct-bad-goal-id") { components in
                components.goal = try mutatingCodable(components.goal) { $0["id"] = "goal:other" }
            }
            try add("direct-bad-version-id", mutate: { components in
                components.roadmapVersion = replacingRoadmapVersion(components.roadmapVersion, id: "roadmap-version:other")
                components.roadmap = replacingRoadmap(components.roadmap, versionId: "roadmap-version:other")
            }, auditMutation: { try replacing($0, key: "targetId", with: .string("roadmap-version:other")) })
            try add("direct-bad-roadmap-id") { components in
                components.roadmapVersion = replacingRoadmapVersion(components.roadmapVersion, roadmapId: "roadmap:other")
                components.roadmap = replacingRoadmap(components.roadmap, id: "roadmap:other")
                components.stages = try components.stages.map { stage in
                    try mutatingCodable(stage) { $0["roadmapId"] = "roadmap:other" }
                }
            }
            try add("direct-snapshot-extra") { components in
                var snapshot = components.roadmapVersion.snapshot
                snapshot["unexpected"] = .string("reject")
                components.roadmapVersion = replacingRoadmapVersion(components.roadmapVersion, snapshot: snapshot)
            }
            try add("direct-wrong-knowledge", auditMutation: {
                try replacingValidation($0, key: "knowledgeVersion", with: .string("knowledge.v1"))
            })
            try add("direct-wrong-output-schema", auditMutation: {
                try replacing($0, key: "outputSchemaVersion", with: .string("2.0.0"))
            })

            for (name, components, attackedAudit, attackedIdentity) in attacks {
                let reduction = PlanningMockDomainReducer.reduce(
                    aggregate: base,
                    commandId: name,
                    expectedAggregateVersion: base.aggregateVersion,
                    occurredAt: "2026-07-28T00:00:00Z",
                    request: attackedIdentity,
                    mutation: .installRoadmap(
                        goal: components.goal,
                        roadmapVersion: components.roadmapVersion,
                        roadmap: components.roadmap,
                        stages: components.stages,
                        generationAudit: attackedAudit
                    )
                )
                try require(!reduction.accepted, "\(name): reducer accepted hostile direct call")
                try require(reduction.transition == nil, "\(name): reducer returned a hostile transition")
                let saveCount = reduction.transition == nil ? 0 : 1
                directInvalidSaveCounts[name] = saveCount
                try require(saveCount == 0, "\(name): hostile direct call reached persistence")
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
            guard let memoryAggregate = coordinator.aggregate else {
                throw CutoverFailure(description: "production chain has no in-memory aggregate")
            }
            let loadedAggregate = try await repository.load(goalId: memoryAggregate.goal.id).aggregate
            productionLoadCount = await repository.loadCount()
            productionLoadedMatchesMemory = loadedAggregate == memoryAggregate
            try require(
                productionSaveCount == 2,
                "production chain did not atomically persist (saves=\(productionSaveCount), roadmaps=\(loadedAggregate.roadmaps.count), generations=\(loadedAggregate.aiGenerations.count))"
            )
            try require(productionLoadCount == 1, "production chain repository load count was \(productionLoadCount)")
            try require(productionLoadedMatchesMemory, "production chain persisted aggregate differs from memory")
            try require(loadedAggregate.roadmaps.count == 1, "production chain did not persist Roadmap")
            try require(loadedAggregate.aiGenerations.count == 1, "production chain did not persist one generation")
            guard let productionGeneration = loadedAggregate.aiGenerations.first,
                  case let .object(productionObject) = productionGeneration,
                  case let .string(model)? = productionObject["model"],
                  case let .string(providerRequestId)? = productionObject["providerRequestId"],
                  case let .string(rawResponse)? = productionObject["rawResponse"],
                  case let .object(parsedCandidate)? = productionObject["parsedCandidate"],
                  case let .array(productionStages)? = parsedCandidate["stages"],
                  case let .object(firstStage)? = productionStages.first,
                  case let .string(stageTitle)? = firstStage["title"] else {
                throw CutoverFailure(description: "production chain generation is incomplete")
            }
            try require(model == "local-cutover-model", "production chain persisted the wrong model")
            try require(providerRequestId == "provider-e2e-1", "production chain persisted the wrong provider request")
            try require(rawResponse.contains("产品范围锁定"), "production chain did not persist provider raw response")
            try require(stageTitle == "产品范围锁定", "production chain did not persist provider candidate")
            providerRequestCount = Int(try String(contentsOfFile: requestCountPath, encoding: .utf8)) ?? -1
            try require(providerRequestCount == 1, "production chain made \(providerRequestCount) provider requests")
            let productionData = try JSONEncoder().encode(productionGeneration)
            productionGenerationObject = try JSONSerialization.jsonObject(with: productionData)
            productionChainPassed = true
            passed += 1
        } catch {
            failures.append("production-chain: \(String(reflecting: error))")
        }

        let output: [String: Any] = [
            "failures": failures.sorted(),
            "passed": passed,
            "invalidSaveCounts": invalidSaveCounts,
            "directInvalidSaveCounts": directInvalidSaveCounts,
            "generation": generationObject,
            "productionGeneration": productionGenerationObject,
            "productionLoadCount": productionLoadCount,
            "productionLoadedMatchesMemory": productionLoadedMatchesMemory,
            "providerRequestCount": providerRequestCount,
            "directAttackCount": directAttackCount,
            "productionChainPassed": productionChainPassed,
        ]
        let data = try JSONSerialization.data(withJSONObject: output, options: [.sortedKeys])
        print(String(decoding: data, as: UTF8.self))
        if !failures.isEmpty { exit(1) }
    }
}
