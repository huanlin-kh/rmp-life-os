import Foundation

private struct CutoverFailure: Error, CustomStringConvertible {
    let description: String
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else { throw CutoverFailure(description: message) }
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
            passed += 1
        } catch {
            failures.append("valid: \(error)")
        }

        let output: [String: Any] = [
            "failures": failures.sorted(),
            "passed": passed,
            "invalidSaveCounts": invalidSaveCounts,
            "generation": generationObject,
        ]
        let data = try JSONSerialization.data(withJSONObject: output, options: [.sortedKeys])
        print(String(decoding: data, as: UTF8.self))
        if !failures.isEmpty { exit(1) }
    }
}
