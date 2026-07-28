import Foundation

private struct TestFailure: Error, CustomStringConvertible {
    let description: String
}

private struct InjectedFailure: Error {}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else { throw TestFailure(description: message) }
}

private func expectPersistenceError<T>(
    _ code: PlanningPersistenceErrorCode,
    _ operation: () async throws -> T
) async throws -> PlanningPersistenceError {
    do {
        _ = try await operation()
        throw TestFailure(description: "expected \(code.rawValue)")
    } catch let error as PlanningPersistenceError {
        try require(error.code == code, "expected \(code.rawValue), got \(error.code.rawValue)")
        return error
    }
}

private func saveOutcome(
    _ repository: PlanningFileRepository,
    _ request: PlanningSaveRequest
) async -> PlanningPersistenceErrorCode? {
    do {
        _ = try await repository.save(request)
        return nil
    } catch let error as PlanningPersistenceError {
        return error.code
    } catch {
        return .ioOperationFailed
    }
}

private func makeRepository(
    rootURL: URL,
    failureHook: @escaping PlanningFileRepository.FailureHook = { _ in },
    protectionHook: @escaping PlanningFileRepository.ProtectionHook = { _ in },
    transactionIDProvider: @escaping PlanningFileRepository.TransactionIDProvider = { UUID().uuidString }
) -> PlanningFileRepository {
    PlanningFileRepository(
        rootURL: rootURL,
        failureHook: failureHook,
        protectionHook: protectionHook,
        transactionIDProvider: transactionIDProvider,
        isoTimeProvider: { "2026-07-13T12:00:00.000Z" }
    )
}

private func event(goalId: String, version: Int, marker: String = "saved") -> [String: Any] {
    let timestamp = String(format: "2026-07-13T%02d:00:00.000Z", version)
    return [
        "id": "delta-event-\(goalId)-\(version)-\(marker)",
        "schemaVersion": "1.0.0",
        "entityVersion": 1,
        "createdAt": timestamp,
        "updatedAt": timestamp,
        "aggregateId": goalId,
        "aggregateVersion": version,
        "commandId": "command-\(goalId)-\(version)",
        "actor": "user",
        "eventType": "goal_updated",
        "entityType": "goal",
        "entityId": goalId,
        "fromStatus": NSNull(),
        "toStatus": "active",
        "payload": ["marker": marker],
        "occurredAt": timestamp,
    ]
}

private func aggregate(
    goalId: String,
    version: Int,
    normalizedText: String? = nil,
    marker: String = "saved",
    updatedAt: String? = nil
) throws -> PlanningContractAggregate {
    let timestamp = updatedAt ?? String(format: "2026-07-13T%02d:00:00.000Z", version)
    let object: [String: Any] = [
        "id": goalId,
        "schemaVersion": "1.0.0",
        "aggregateVersion": version,
        "goal": [
            "id": goalId,
            "schemaVersion": "1.0.0",
            "entityVersion": version,
            "createdAt": "2026-07-13T01:00:00.000Z",
            "updatedAt": timestamp,
            "originalText": "Original \(goalId)",
            "normalizedText": normalizedText ?? "Goal \(goalId)",
            "successDefinition": "Done",
            "deadline": "2026-12-31",
            "optionalContext": NSNull(),
            "status": "active",
            "activeRoadmapVersionId": NSNull(),
        ],
        "roadmapVersions": [], "roadmaps": [], "stages": [], "quests": [],
        "milestones": [], "steps": [], "positioningSessions": [], "aiGenerations": [],
        "userCorrections": [],
        "events": (1...version).map { event(goalId: goalId, version: $0, marker: $0 == version ? marker : "saved") },
        "todayActionLinks": [],
        "processedCommandIds": (1...version).map { "command-\(goalId)-\($0)" },
    ]
    let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    return try JSONDecoder().decode(PlanningContractAggregate.self, from: data)
}

private func request(
    goalId: String,
    version: Int,
    expected: Int,
    normalizedText: String? = nil,
    marker: String = "saved",
    updatedAt: String? = nil
) throws -> PlanningSaveRequest {
    PlanningSaveRequest(
        aggregate: try aggregate(
            goalId: goalId,
            version: version,
            normalizedText: normalizedText,
            marker: marker,
            updatedAt: updatedAt
        ),
        expectedStoredVersion: expected,
        savedAt: String(format: "2026-07-13T%02d:00:00.000Z", version)
    )
}

private func goalRoot(_ root: URL, _ goalId: String) throws -> URL {
    root.appendingPathComponent("goals", isDirectory: true)
        .appendingPathComponent(try PlanningPersistenceEncoding.encodeGoalPathComponent(goalId), isDirectory: true)
}

private func commitRoot(_ root: URL, _ goalId: String, _ version: Int) throws -> URL {
    try goalRoot(root, goalId).appendingPathComponent("commits/v\(String(format: "%08d", version))", isDirectory: true)
}

private func corrupt(_ url: URL) throws {
    try Data("{corrupt".utf8).write(to: url)
}

private func directoryNames(_ url: URL) throws -> [String] {
    guard FileManager.default.fileExists(atPath: url.path) else { return [] }
    return try FileManager.default.contentsOfDirectory(atPath: url.path).sorted()
}

private func eventVersion(_ value: PlanningJSONValue) -> Int? {
    guard case let .object(object) = value,
          case let .number(raw)? = object["aggregateVersion"],
          raw.isFinite, raw.rounded() == raw else { return nil }
    return Int(raw)
}

private func eventMarker(_ value: PlanningJSONValue) -> String? {
    guard case let .object(object) = value,
          case let .object(payload)? = object["payload"],
          case let .string(marker)? = payload["marker"] else { return nil }
    return marker
}

private func requireCorruptV2Quarantined(
    root: URL,
    goalId: String,
    loaded: PlanningLoadResult,
    label: String
) throws {
    try require(
        loaded.warnings.contains { $0.code == .corruptArtifactQuarantined },
        "\(label) emits quarantine warning"
    )
    let versionOne = try commitRoot(root, goalId, 1)
    let versionTwo = try commitRoot(root, goalId, 2)
    try require(FileManager.default.fileExists(atPath: versionOne.path), "\(label) retains valid v1")
    try require(!FileManager.default.fileExists(atPath: versionTwo.path), "\(label) removes corrupt v2 from commits")

    let quarantine = try goalRoot(root, goalId).appendingPathComponent("quarantine", isDirectory: true)
    let artifacts = try FileManager.default.contentsOfDirectory(
        at: quarantine,
        includingPropertiesForKeys: [.isDirectoryKey]
    )
    let quarantinedCommit = try artifacts.first { artifact in
        guard try artifact.resourceValues(forKeys: [.isDirectoryKey]).isDirectory == true else { return false }
        let names = Set(try directoryNames(artifact))
        return names.isSuperset(of: ["aggregate.json", "events.jsonl", "metadata.json"])
    }
    try require(quarantinedCommit != nil, "\(label) quarantines an identifiable complete v2 commit tree")
    if let quarantinedCommit {
        let metadata = try JSONDecoder().decode(
            PlanningPersistenceMetadata.self,
            from: Data(contentsOf: quarantinedCommit.appendingPathComponent("metadata.json"))
        )
        try require(metadata.aggregateVersion == 2 && metadata.goalId == goalId, "\(label) isolated artifact is v2 for the Goal")
    }
}

private final class ProtectionRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private let rootPath: String
    private var paths = Set<String>()
    private var outsideRoot = false

    init(root: URL) { rootPath = root.standardizedFileURL.path }

    func record(_ url: URL) {
        let path = url.standardizedFileURL.path
        lock.lock()
        if path == rootPath {
            paths.insert(".")
        } else if path.hasPrefix(rootPath + "/") {
            paths.insert(String(path.dropFirst(rootPath.count + 1)))
        } else {
            outsideRoot = true
        }
        lock.unlock()
    }

    func snapshot() -> (paths: Set<String>, outsideRoot: Bool) {
        lock.lock()
        defer { lock.unlock() }
        return (paths, outsideRoot)
    }
}

private final class OneShotFailure: @unchecked Sendable {
    private let lock = NSLock()
    private let target: PlanningPersistenceFailurePoint
    private var fired = false

    init(_ target: PlanningPersistenceFailurePoint) { self.target = target }

    func call(_ point: PlanningPersistenceFailurePoint) throws {
        lock.lock()
        defer { lock.unlock() }
        if point == target && !fired {
            fired = true
            throw InjectedFailure()
        }
    }

    func didFire() -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return fired
    }
}

private final class TransactionSequence: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    func next() -> String {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return "tx\(value)"
    }
}

private struct TestCommitIdentity: Encodable {
    let storageFormatVersion: Int
    let schemaVersion: String
    let goalId: String
    let targetAggregateVersion: Int
    let parentAggregateVersion: Int?
    let parentCommitHash: String?
    let aggregateHash: String
    let eventDeltaHash: String
    let eventVersionStart: Int
    let eventVersionEnd: Int
    let committedAt: String
}

private func breakOnlyParentLink(root: URL, goalId: String) throws {
    let commit = try commitRoot(root, goalId, 2)
    let metadataURL = commit.appendingPathComponent("metadata.json")
    let original = try JSONDecoder().decode(PlanningPersistenceMetadata.self, from: Data(contentsOf: metadataURL))
    let wrongParentHash = String(repeating: "0", count: 64)
    let identity = TestCommitIdentity(
        storageFormatVersion: original.storageFormatVersion,
        schemaVersion: original.schemaVersion,
        goalId: original.goalId,
        targetAggregateVersion: original.aggregateVersion,
        parentAggregateVersion: original.parentAggregateVersion,
        parentCommitHash: wrongParentHash,
        aggregateHash: original.aggregateHash,
        eventDeltaHash: original.eventDeltaHash,
        eventVersionStart: original.eventVersionStart,
        eventVersionEnd: original.eventVersionEnd,
        committedAt: original.committedAt
    )
    let selfConsistentHash = PlanningPersistenceEncoding.sha256Hex(try PlanningPersistenceEncoding.encodeJSON(identity))
    let metadata = PlanningPersistenceMetadata(
        storageFormatVersion: original.storageFormatVersion,
        schemaVersion: original.schemaVersion,
        goalId: original.goalId,
        aggregateVersion: original.aggregateVersion,
        parentAggregateVersion: original.parentAggregateVersion,
        parentCommitHash: wrongParentHash,
        aggregateHash: original.aggregateHash,
        eventDeltaHash: original.eventDeltaHash,
        eventVersionStart: original.eventVersionStart,
        eventVersionEnd: original.eventVersionEnd,
        normalizedText: original.normalizedText,
        goalStatus: original.goalStatus,
        updatedAt: original.updatedAt,
        committedAt: original.committedAt,
        commitHash: selfConsistentHash
    )
    try PlanningPersistenceEncoding.encodeJSON(metadata).write(to: metadataURL)

    let headURL = try goalRoot(root, goalId).appendingPathComponent("HEAD.json")
    let originalHead = try JSONDecoder().decode(PlanningPersistenceHead.self, from: Data(contentsOf: headURL))
    let head = PlanningPersistenceHead(
        storageFormatVersion: originalHead.storageFormatVersion,
        goalId: originalHead.goalId,
        aggregateVersion: originalHead.aggregateVersion,
        commitDirectory: originalHead.commitDirectory,
        commitHash: selfConsistentHash
    )
    try PlanningPersistenceEncoding.encodeJSON(head).write(to: headURL)
}

private struct Case: Sendable {
    let name: String
    let run: @Sendable (URL) async throws -> Int
}

private let cases: [Case] = [
    Case(name: "first_save_load") { root in
        let repository = makeRepository(rootURL: root)
        let receipt = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        let loaded = try await repository.load(goalId: "goal-a")
        try require(receipt.storedVersion == 1, "first receipt version")
        try require(loaded.source == .primary && loaded.aggregate.aggregateVersion == 1, "first primary load")
        return 0
    },
    Case(name: "sequential_save_history") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        _ = try await repository.save(request(goalId: "goal-a", version: 2, expected: 1))
        let loaded = try await repository.load(goalId: "goal-a")
        let commits = try directoryNames(try goalRoot(root, "goal-a").appendingPathComponent("commits"))
        let delta = try String(contentsOf: try commitRoot(root, "goal-a", 2).appendingPathComponent("events.jsonl"), encoding: .utf8)
        try require(loaded.aggregate.aggregateVersion == 2 && loaded.aggregate.events.count == 2, "complete v2 snapshot")
        try require(commits == ["v00000001", "v00000002"], "immutable history retained")
        try require(delta.contains("\"aggregateVersion\":2") && !delta.contains("\"aggregateVersion\":1"), "v2 delta only")
        return 0
    },
    Case(name: "two_goal_isolation") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0, normalizedText: "Alpha"))
        _ = try await repository.save(request(goalId: "goal-b", version: 1, expected: 0, normalizedText: "Beta"))
        let a = try await repository.load(goalId: "goal-a")
        let b = try await repository.load(goalId: "goal-b")
        let aRoot = try goalRoot(root, "goal-a")
        let bRoot = try goalRoot(root, "goal-b")
        try require(a.aggregate.id == "goal-a" && b.aggregate.id == "goal-b", "Goal identity isolation")
        try require(aRoot != bRoot, "separate Goal roots")
        return 0
    },
    Case(name: "deterministic_list") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(
            goalId: "goal-b", version: 1, expected: 0, normalizedText: "Beta",
            updatedAt: "2026-07-13T02:00:00.000Z"
        ))
        _ = try await repository.save(request(
            goalId: "goal-c", version: 1, expected: 0, normalizedText: "Gamma",
            updatedAt: "2026-07-13T03:00:00.000Z"
        ))
        _ = try await repository.save(request(
            goalId: "goal-a", version: 1, expected: 0, normalizedText: "Alpha",
            updatedAt: "2026-07-13T02:00:00.000Z"
        ))
        let first = try await repository.list()
        let second = try await repository.list()
        try require(first == second, "repeat list is deterministic")
        try require(first.map(\.goalId) == ["goal-c", "goal-a", "goal-b"], "updatedAt desc then Goal ID asc")
        return 0
    },
    Case(name: "concurrent_version_conflict") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        let firstRequest = try request(goalId: "goal-a", version: 2, expected: 1, marker: "writer-a")
        let secondRequest = try request(goalId: "goal-a", version: 2, expected: 1, marker: "writer-b")
        async let first = saveOutcome(repository, firstRequest)
        async let second = saveOutcome(repository, secondRequest)
        let outcomes = await [first, second]
        let loaded = try await repository.load(goalId: "goal-a")
        try require(outcomes.filter { $0 == nil }.count == 1, "one writer succeeds")
        try require(outcomes.compactMap { $0 } == [.versionConflict], "one stale writer rejected")
        try require(loaded.aggregate.aggregateVersion == 2, "winner persisted")
        return 0
    },
    Case(name: "corrupt_primary_head") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        _ = try await repository.save(request(goalId: "goal-a", version: 2, expected: 1))
        try corrupt(try goalRoot(root, "goal-a").appendingPathComponent("HEAD.json"))
        let loaded = try await repository.load(goalId: "goal-a")
        try require(loaded.source == .recovered && loaded.aggregate.aggregateVersion == 1, "backup head selected before history")
        try require(loaded.warnings.contains { $0.code == .corruptArtifactQuarantined }, "head quarantined")
        return 0
    },
    Case(name: "corrupt_current_aggregate") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        _ = try await repository.save(request(goalId: "goal-a", version: 2, expected: 1))
        try corrupt(try commitRoot(root, "goal-a", 2).appendingPathComponent("aggregate.json"))
        let loaded = try await repository.load(goalId: "goal-a")
        try require(loaded.source == .recovered && loaded.aggregate.aggregateVersion == 1, "corrupt snapshot recovered")
        try requireCorruptV2Quarantined(root: root, goalId: "goal-a", loaded: loaded, label: "corrupt Aggregate")
        return 0
    },
    Case(name: "corrupt_event_delta") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        _ = try await repository.save(request(goalId: "goal-a", version: 2, expected: 1))
        try corrupt(try commitRoot(root, "goal-a", 2).appendingPathComponent("events.jsonl"))
        let loaded = try await repository.load(goalId: "goal-a")
        try require(loaded.source == .recovered && loaded.aggregate.aggregateVersion == 1, "corrupt delta recovered")
        try requireCorruptV2Quarantined(root: root, goalId: "goal-a", loaded: loaded, label: "corrupt Event delta")
        return 0
    },
    Case(name: "broken_parent_hash") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        _ = try await repository.save(request(goalId: "goal-a", version: 2, expected: 1))
        try breakOnlyParentLink(root: root, goalId: "goal-a")
        let loaded = try await repository.load(goalId: "goal-a")
        let disconnectedCommit = try commitRoot(root, "goal-a", 2)
        try require(loaded.source == .recovered && loaded.aggregate.aggregateVersion == 1, "broken chain rejected")
        try require(!FileManager.default.fileExists(atPath: disconnectedCommit.path), "self-consistent disconnected v2 quarantined")
        let quarantine = try directoryNames(try goalRoot(root, "goal-a").appendingPathComponent("quarantine"))
        try require(quarantine.contains { $0.hasPrefix("artifact-") }, "disconnected v2 isolated")
        return 0
    },
    Case(name: "corrupt_index_rebuild") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        try corrupt(root.appendingPathComponent("index.json"))
        let summaries = try await repository.list()
        let rebuilt = try PlanningPersistenceIndexCodec.decode(Data(contentsOf: root.appendingPathComponent("index.json")))
        let quarantineNames = try directoryNames(root.appendingPathComponent("quarantine"))
        try require(summaries.map(\.goalId) == ["goal-a"] && rebuilt.entries.map(\.goalId) == ["goal-a"], "corrupt index rebuilt")
        try require(!quarantineNames.isEmpty, "corrupt index quarantined")
        return 0
    },
    Case(name: "missing_index_rebuild") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        try FileManager.default.removeItem(at: root.appendingPathComponent("index.json"))
        let summaries = try await repository.list()
        try require(summaries.map(\.goalId) == ["goal-a"], "missing index rebuilt from Goal")
        try require(FileManager.default.fileExists(atPath: root.appendingPathComponent("index.json").path), "index recreated")
        return 0
    },
    Case(name: "unrecoverable_goal") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        try corrupt(try commitRoot(root, "goal-a", 1).appendingPathComponent("aggregate.json"))
        _ = try await expectPersistenceError(.storeCorrupted) { try await repository.load(goalId: "goal-a") }
        _ = try await expectPersistenceError(.storeCorrupted) { try await repository.load(goalId: "goal-a") }
        let markerNames = try directoryNames(root.appendingPathComponent("quarantine"))
        try require(!markerNames.filter { $0.hasPrefix("committed-goal-") }.isEmpty, "durable Goal marker retained")
        return 0
    },
    Case(name: "hostile_goal_path") { root in
        let hostile = "../目标/%2F/private"
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: hostile, version: 1, expected: 0))
        let loaded = try await repository.load(goalId: hostile)
        let component = try PlanningPersistenceEncoding.encodeGoalPathComponent(hostile)
        try require(loaded.aggregate.id == hostile, "hostile Goal round trip")
        try require(component == "%2E%2E%2F%E7%9B%AE%E6%A0%87%2F%252F%2Fprivate", "canonical hostile component")
        try require(FileManager.default.fileExists(atPath: root.appendingPathComponent("goals").appendingPathComponent(component).path), "encoded directory only")
        return 0
    },
    Case(name: "redacted_public_error") { root in
        let sentinel = "SENSITIVE_DO_NOT_LEAK_/Users/private"
        let protectedRoot = root.appendingPathComponent("protection-failure", isDirectory: true)
        let failingRepository = makeRepository(rootURL: protectedRoot, protectionHook: { url in
            throw NSError(
                domain: "\(sentinel):\(url.path)",
                code: 73,
                userInfo: [NSLocalizedDescriptionKey: "underlying \(sentinel) at \(url.path)"]
            )
        })
        let protectionError = try await expectPersistenceError(.fileProtectionFailed) {
            try await failingRepository.save(request(goalId: "goal-a", version: 1, expected: 0))
        }
        let protectionJSON = String(decoding: try JSONEncoder().encode(protectionError), as: UTF8.self)
        try require(!protectionJSON.contains(sentinel), "protection error sentinel redacted")
        try require(!protectionJSON.contains(protectedRoot.path) && !protectionJSON.contains("underlying"), "underlying protection details redacted")

        let repository = makeRepository(rootURL: root.appendingPathComponent("version-conflict"))
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0, normalizedText: sentinel))
        let error = try await expectPersistenceError(.versionConflict) {
            try await repository.save(request(goalId: "goal-a", version: 2, expected: 0, normalizedText: sentinel))
        }
        let json = String(decoding: try JSONEncoder().encode(error), as: UTF8.self)
        try require(!json.contains(sentinel) && !json.contains("/Users/") && !json.contains(root.path), "public error redaction")
        let object = try JSONSerialization.jsonObject(with: Data(json.utf8)) as! [String: Any]
        try require(Set(object.keys).isSubset(of: ["code", "context"]), "public error field allowlist")
        return 0
    },
    Case(name: "all_protection_requests") { root in
        let recorder = ProtectionRecorder(root: root)
        let transactions = TransactionSequence()
        let repository = makeRepository(
            rootURL: root,
            protectionHook: { recorder.record($0) },
            transactionIDProvider: { transactions.next() }
        )
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        _ = try await repository.save(request(goalId: "goal-a", version: 2, expected: 1))
        let recorded = recorder.snapshot()
        let component = try PlanningPersistenceEncoding.encodeGoalPathComponent("goal-a")
        let goal = "goals/\(component)"
        let markerKey = String(PlanningPersistenceEncoding.sha256Hex(Data(component.utf8)).prefix(16))
        let required: Set<String> = [
            ".", "goals", "quarantine",
            "quarantine/retryable-goal-\(markerKey)", "quarantine/committed-goal-\(markerKey)",
            goal, "\(goal)/commits", "\(goal)/staging", "\(goal)/quarantine",
            "\(goal)/staging/tx1", "\(goal)/staging/tx1/aggregate.json",
            "\(goal)/staging/tx1/events.jsonl", "\(goal)/staging/tx1/metadata.json",
            "\(goal)/commits/v00000001", "\(goal)/commits/v00000001/aggregate.json",
            "\(goal)/commits/v00000001/events.jsonl", "\(goal)/commits/v00000001/metadata.json",
            "\(goal)/staging/tx2", "\(goal)/staging/tx2/aggregate.json",
            "\(goal)/staging/tx2/events.jsonl", "\(goal)/staging/tx2/metadata.json",
            "\(goal)/commits/v00000002", "\(goal)/commits/v00000002/aggregate.json",
            "\(goal)/commits/v00000002/events.jsonl", "\(goal)/commits/v00000002/metadata.json",
            "\(goal)/.HEAD.tmp-tx1", "\(goal)/HEAD.json",
            "\(goal)/.HEAD.backup.tmp-tx2", "\(goal)/HEAD.backup.json",
            "\(goal)/.HEAD.tmp-tx2",
            ".index.tmp-tx1", "index.json", ".index.backup.tmp-tx2", "index.backup.json",
            ".index.tmp-tx2",
        ]
        try require(!recorded.outsideRoot, "protection never requested outside configured root")
        try require(recorded.paths.allSatisfy { !$0.hasPrefix("/") && !$0.contains(root.path) }, "recorded protection identifiers are relative")
        try require(required.isSubset(of: recorded.paths), "staging, immutable commits, pointer temps/targets, index temps/targets all protected")
        try require(recorded.paths.contains { $0.hasPrefix("quarantine/artifact-") }, "replaced retry marker quarantine destination protected")
        let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)!
        let existing = Set(["."] + enumerator.compactMap { item -> String? in
            guard let path = (item as? URL)?.standardizedFileURL.path, path.hasPrefix(root.path + "/") else { return nil }
            return String(path.dropFirst(root.path.count + 1))
        })
        try require(existing.isSubset(of: recorded.paths), "every surviving created path requested protection")
        return 0
    },
    Case(name: "orphan_staging_quarantine") { root in
        let repository = makeRepository(rootURL: root)
        _ = try await repository.save(request(goalId: "goal-a", version: 1, expected: 0))
        let staging = try goalRoot(root, "goal-a").appendingPathComponent("staging/orphan", isDirectory: true)
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
        try Data("partial".utf8).write(to: staging.appendingPathComponent("aggregate.json"))
        _ = try await repository.load(goalId: "goal-a")
        let savedGoalRoot = try goalRoot(root, "goal-a")
        let stagingNames = try directoryNames(savedGoalRoot.appendingPathComponent("staging"))
        let quarantineNames = try directoryNames(savedGoalRoot.appendingPathComponent("quarantine"))
        try require(stagingNames.isEmpty, "staging cleared")
        try require(quarantineNames.contains { $0.hasPrefix("retryable-") }, "orphan quarantined")
        return 0
    },
    Case(name: "complete_failure_point_matrix") { root in
        var passed = 0
        for point in PlanningPersistenceFailurePoint.allCases {
            let pointRoot = root.appendingPathComponent(point.rawValue, isDirectory: true)
            let baseline = makeRepository(rootURL: pointRoot)
            let oldRequest = try request(
                goalId: "goal-a", version: 1, expected: 0,
                normalizedText: "Old Aggregate", marker: "old"
            )
            let newRequest = try request(
                goalId: "goal-a", version: 2, expected: 1,
                normalizedText: "New Aggregate", marker: "new"
            )
            let oldAggregate = oldRequest.aggregate
            let newAggregate = newRequest.aggregate
            try require(oldAggregate != newAggregate, "matrix oracles must be distinct")
            try require(eventMarker(oldAggregate.events.last!) == "old", "old oracle has unique payload marker")
            try require(eventMarker(newAggregate.events.last!) == "new", "new oracle has unique payload marker")
            _ = try await baseline.save(oldRequest)
            let injector = OneShotFailure(point)
            let interrupted = makeRepository(
                rootURL: pointRoot,
                failureHook: { try injector.call($0) },
                protectionHook: { _ in }
            )
            do {
                _ = try await interrupted.save(newRequest)
            } catch is PlanningPersistenceError {
                // Expected at failure points before the Repository's committed boundary.
            }
            try require(injector.didFire(), "\(point.rawValue) hook did not fire")
            let reopened = makeRepository(rootURL: pointRoot)
            let loaded = try await reopened.load(goalId: "goal-a")
            let selected: PlanningContractAggregate
            if loaded.aggregate == oldAggregate {
                selected = oldAggregate
            } else if loaded.aggregate == newAggregate {
                selected = newAggregate
            } else {
                throw TestFailure(description: "\(point.rawValue) returned neither complete old nor complete new Aggregate")
            }
            let versions = loaded.aggregate.events.compactMap(eventVersion)
            try require(loaded.aggregate.aggregateVersion == selected.aggregateVersion, "\(point.rawValue) selected version mismatch")
            try require(loaded.aggregate.events == selected.events, "\(point.rawValue) selected Event payload mismatch")
            try require(versions.count == loaded.aggregate.events.count, "\(point.rawValue) has an unversioned Event")
            try require(versions == Array(1...selected.aggregateVersion), "\(point.rawValue) Event versions are not contiguous")
            try require(loaded.aggregate.goal.normalizedText == selected.goal.normalizedText, "\(point.rawValue) normalized text mismatch")
            try require(eventMarker(loaded.aggregate.events.last!) == eventMarker(selected.events.last!), "\(point.rawValue) unique payload marker mismatch")
            passed += 1
        }
        return passed
    },
]

@main
private enum PlanningPersistenceRepositoryTests {
    static func main() async {
        let base = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? NSTemporaryDirectory(), isDirectory: true)
        var failures: [String] = []
        var passed = 0
        var failurePointsPassed = 0
        for testCase in cases {
            let root = base.appendingPathComponent("\(testCase.name)-\(UUID().uuidString)", isDirectory: true)
            do {
                try FileManager.default.createDirectory(at: root.deletingLastPathComponent(), withIntermediateDirectories: true)
                failurePointsPassed += try await testCase.run(root)
                passed += 1
            } catch {
                failures.append("\(testCase.name): \(error)")
                FileHandle.standardError.write(Data("\(testCase.name): \(error)\n".utf8))
            }
            try? FileManager.default.removeItem(at: root)
        }
        if failures.isEmpty {
            print("{\"failures\":[],\"failurePointsPassed\":\(failurePointsPassed),\"passed\":\(passed)}")
        } else {
            let data = try! JSONSerialization.data(withJSONObject: [
                "failures": failures,
                "failurePointsPassed": failurePointsPassed,
                "passed": passed,
            ], options: [.sortedKeys])
            print(String(decoding: data, as: UTF8.self))
            exit(1)
        }
    }
}
