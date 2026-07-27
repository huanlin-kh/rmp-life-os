import CryptoKit
import Foundation

private struct TestFailure: Error, CustomStringConvertible {
    let description: String
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else { throw TestFailure(description: message) }
}

private func expectError(
    _ code: PlanningPersistenceErrorCode,
    _ operation: () throws -> Void
) throws -> PlanningPersistenceError {
    do {
        try operation()
        throw TestFailure(description: "expected \(code.rawValue)")
    } catch let error as PlanningPersistenceError {
        try require(error.code == code, "expected \(code.rawValue), got \(error.code.rawValue)")
        return error
    }
}

private func aggregate(
    goalId: String = "goal-a",
    goalRecordId: String? = nil,
    version: Int,
    schemaVersion: String = "1.0.0",
    normalizedText: String = "Goal A",
    originalText: String = "Goal A",
    optionalContext: String? = nil
) throws -> PlanningContractAggregate {
    let timestamp = version == 1 ? "2026-07-13T01:00:00.000Z" : "2026-07-13T02:00:00.000Z"
    let object: [String: Any] = [
        "id": goalId,
        "schemaVersion": schemaVersion,
        "aggregateVersion": version,
        "goal": [
            "id": goalRecordId ?? goalId,
            "schemaVersion": schemaVersion,
            "entityVersion": version,
            "createdAt": "2026-07-13T01:00:00.000Z",
            "updatedAt": timestamp,
            "originalText": originalText,
            "normalizedText": normalizedText,
            "successDefinition": "Done",
            "deadline": "2026-12-31",
            "optionalContext": optionalContext ?? NSNull(),
            "status": "active",
            "activeRoadmapVersionId": NSNull(),
        ],
        "roadmapVersions": [], "roadmaps": [], "stages": [], "quests": [],
        "milestones": [], "steps": [], "positioningSessions": [], "aiGenerations": [],
        "userCorrections": [],
        "events": [[
            "id": "stored-event-\(version)", "schemaVersion": schemaVersion, "entityVersion": 1,
            "createdAt": timestamp, "updatedAt": timestamp,
        ]],
        "todayActionLinks": [], "processedCommandIds": ["command-\(version)"],
    ]
    let data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    return try JSONDecoder().decode(PlanningContractAggregate.self, from: data)
}

private func event(
    goalId: String = "goal-a",
    version: Int,
    schemaVersion: String = "1.0.0",
    marker: String = "saved"
) -> PlanningJSONValue {
    let timestamp = version == 1 ? "2026-07-13T01:00:00.000Z" : "2026-07-13T02:00:00.000Z"
    return .object([
        "id": .string("delta-event-\(version)-\(marker.prefix(16))"),
        "schemaVersion": .string(schemaVersion),
        "entityVersion": .number(1),
        "createdAt": .string(timestamp),
        "updatedAt": .string(timestamp),
        "aggregateId": .string(goalId),
        "aggregateVersion": .number(Double(version)),
        "commandId": .string("command-\(version)"),
        "actor": .string("user"),
        "eventType": .string("goal_updated"),
        "entityType": .string("goal"),
        "entityId": .string(goalId),
        "fromStatus": .null,
        "toStatus": .string("active"),
        "payload": .object(["marker": .string(marker)]),
        "occurredAt": .string(timestamp),
    ])
}

private func inputs(
    goalId: String = "goal-a",
    goalRecordId: String? = nil,
    version: Int,
    expected: Int,
    schemaVersion: String = "1.0.0",
    normalizedText: String = "Goal A",
    originalText: String = "Goal A",
    optionalContext: String? = nil,
    marker: String = "saved"
) throws -> (PlanningSaveRequest, Data, Data) {
    let value = try aggregate(
        goalId: goalId,
        goalRecordId: goalRecordId,
        version: version,
        schemaVersion: schemaVersion,
        normalizedText: normalizedText,
        originalText: originalText,
        optionalContext: optionalContext
    )
    return (
        PlanningSaveRequest(aggregate: value, expectedStoredVersion: expected, savedAt: "2026-07-13T0\(version):00:00.000Z"),
        try PlanningPersistenceEncoding.encodeAggregate(value),
        try PlanningPersistenceEncoding.encodeEventDelta([event(goalId: goalId, version: version, schemaVersion: schemaVersion, marker: marker)])
    )
}

private let parentHash = String(repeating: "a", count: 64)
private let sensitiveSentinel = "SENSITIVE_SENTINEL_DO_NOT_LEAK"

private struct IndependentCommitIdentity: Encodable {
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

private func independentSHA256(_ data: Data) -> String {
    SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
}

private func independentCommitHash(_ plan: PlanningCommitPlan) throws -> String {
    let identity = IndependentCommitIdentity(
        storageFormatVersion: plan.storageFormatVersion,
        schemaVersion: plan.metadata.schemaVersion,
        goalId: plan.goalId,
        targetAggregateVersion: plan.targetAggregateVersion,
        parentAggregateVersion: plan.parentAggregateVersion,
        parentCommitHash: plan.parentCommitHash,
        aggregateHash: plan.aggregateHash,
        eventDeltaHash: plan.eventDeltaHash,
        eventVersionStart: plan.eventVersionStart,
        eventVersionEnd: plan.eventVersionEnd,
        committedAt: plan.metadata.committedAt
    )
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys]
    return independentSHA256(try encoder.encode(identity))
}

private func head(goalId: String = "goal-a", version: Int = 1) -> PlanningPersistenceHead {
    PlanningPersistenceHead(
        storageFormatVersion: 1,
        goalId: goalId,
        aggregateVersion: version,
        commitDirectory: String(format: "v%08d", version),
        commitHash: parentHash
    )
}

private func plan(
    _ values: (PlanningSaveRequest, Data, Data),
    head: PlanningPersistenceHead? = nil
) throws -> PlanningCommitPlan {
    try PlanningPersistenceEngine.makeCommitPlan(
        request: values.0,
        storedHead: head,
        encodedAggregate: values.1,
        encodedEventDelta: values.2
    )
}

private let cases: [(name: String, run: () throws -> Void)] = [
    (name: "first_commit", run: {
        let values = try inputs(version: 1, expected: 0)
        let result = try plan(values)
        try require(result.targetAggregateVersion == 1 && result.parentAggregateVersion == nil && result.parentCommitHash == nil, "first commit linkage")
        try require(result.eventVersionStart == 1 && result.eventVersionEnd == 1, "first event range")
        try require(result.aggregateHash == independentSHA256(values.1), "independent aggregate hash")
        try require(result.eventDeltaHash == independentSHA256(values.2), "independent event hash")
        try require(result.metadata.aggregateHash == result.aggregateHash && result.metadata.eventDeltaHash == result.eventDeltaHash, "metadata hashes")
        try require(result.metadata.commitHash == result.head.commitHash && result.indexEntry.commitHash == result.head.commitHash, "commit hash agreement")
        let expectedCommitHash = try independentCommitHash(result)
        try require(result.head.commitHash == expectedCommitHash, "independent first commit hash")
        try require(result.artifacts.aggregate == "commits/v00000001/aggregate.json" && result.artifacts.events == "commits/v00000001/events.jsonl", "artifacts")
    }),
    (name: "linked_version_two", run: {
        let values = try inputs(version: 2, expected: 1)
        let result = try plan(values, head: head())
        try require(result.targetAggregateVersion == 2 && result.parentAggregateVersion == 1, "version two")
        try require(result.parentCommitHash == parentHash && result.metadata.parentCommitHash == parentHash, "parent hash")
        try require(result.eventVersionStart == 2 && result.eventVersionEnd == 2, "version two event")
        try require(result.aggregateHash == independentSHA256(values.1), "linked aggregate hash")
        let expectedCommitHash = try independentCommitHash(result)
        try require(result.head.commitHash == expectedCommitHash, "independent linked commit hash")
    }),
    (name: "deterministic_plan", run: {
        let values = try inputs(version: 2, expected: 1)
        let first = try plan(values, head: head())
        let second = try plan(values, head: head())
        try require(first == second && first.head.commitHash == second.head.commitHash, "plan must be deterministic")
    }),
    (name: "stale_expected_version", run: {
        let error = try expectError(.versionConflict) { _ = try plan(inputs(version: 2, expected: 0), head: head()) }
        try require(error.context?.expectedVersion == 0 && error.context?.actualVersion == 1, "safe conflict context")
    }),
    (name: "target_version_gap", run: {
        let error = try expectError(.versionConflict) { _ = try plan(inputs(version: 3, expected: 1), head: head()) }
        try require(error.context?.expectedVersion == 2 && error.context?.actualVersion == 3, "gap context")
    }),
    (name: "missing_event", run: {
        let values = try inputs(version: 1, expected: 0)
        _ = try expectError(.eventSequenceInvalid) {
            _ = try PlanningPersistenceEngine.makeCommitPlan(request: values.0, storedHead: nil, encodedAggregate: values.1, encodedEventDelta: Data())
        }
    }),
    (name: "duplicate_event", run: {
        let values = try inputs(version: 1, expected: 0)
        let duplicate = try PlanningPersistenceEncoding.encodeEventDelta([event(version: 1), event(version: 1)])
        _ = try expectError(.eventSequenceInvalid) {
            _ = try PlanningPersistenceEngine.makeCommitPlan(request: values.0, storedHead: nil, encodedAggregate: values.1, encodedEventDelta: duplicate)
        }
    }),
    (name: "wrong_aggregate_id", run: {
        let values = try inputs(goalRecordId: "goal-b", version: 1, expected: 0)
        _ = try expectError(.aggregateInvalid) { _ = try plan(values) }
    }),
    (name: "unsupported_schema", run: {
        let values = try inputs(version: 1, expected: 0, schemaVersion: "2.0.0")
        _ = try expectError(.unsupportedSchemaVersion) { _ = try plan(values) }
    }),
    (name: "oversized_aggregate", run: {
        let values = try inputs(version: 1, expected: 0)
        let oversized = Data(repeating: 0x20, count: PlanningPersistenceValidator.maximumAggregateBytes + 1)
        _ = try expectError(.aggregateInvalid) {
            _ = try PlanningPersistenceEngine.makeCommitPlan(request: values.0, storedHead: nil, encodedAggregate: oversized, encodedEventDelta: values.2)
        }
    }),
    (name: "oversized_event", run: {
        let values = try inputs(version: 1, expected: 0)
        let oversized = try PlanningPersistenceEncoding.encodeEventDelta([event(version: 1, marker: String(repeating: "x", count: PlanningPersistenceValidator.maximumEventBytes))])
        try require(oversized.dropLast().count > PlanningPersistenceValidator.maximumEventBytes, "event line must exceed limit")
        _ = try expectError(.eventSequenceInvalid) {
            _ = try PlanningPersistenceEngine.makeCommitPlan(request: values.0, storedHead: nil, encodedAggregate: values.1, encodedEventDelta: oversized)
        }
    }),
    (name: "hostile_goal_encoding", run: {
        let hostile = "goal/../中文"
        let encoded = try PlanningPersistenceEncoding.encodeGoalPathComponent(hostile)
        try require(encoded == "goal%2F%2E%2E%2F%E4%B8%AD%E6%96%87", "canonical hostile encoding")
        let decoded = try PlanningPersistenceEncoding.decodeGoalPathComponent(encoded)
        try require(decoded == hostile, "encoding round trip")
        let result = try plan(inputs(goalId: hostile, version: 1, expected: 0))
        let artifactData = try JSONEncoder().encode(result.artifacts)
        try require(!String(decoding: artifactData, as: UTF8.self).contains(hostile), "raw goal leaked into artifact")
    }),
    (name: "changed_hash_after_changed_bytes", run: {
        try require(
            independentSHA256(Data("abc".utf8)) == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
            "independent SHA-256 known vector"
        )
        let firstValues = try inputs(version: 1, expected: 0, normalizedText: "Goal A", marker: "alpha")
        let secondValues = try inputs(version: 1, expected: 0, normalizedText: "Goal B", marker: "beta")
        let first = try plan(firstValues)
        let second = try plan(secondValues)
        try require(firstValues.1 != secondValues.1 && firstValues.2 != secondValues.2, "canonical bytes changed")
        try require(first.aggregateHash != second.aggregateHash && first.eventDeltaHash != second.eventDeltaHash, "content hashes changed")
        try require(first.head.commitHash != second.head.commitHash, "commit hash changed")
        try require(first.aggregateHash == independentSHA256(firstValues.1) && second.aggregateHash == independentSHA256(secondValues.1), "independent changed aggregate hashes")
        try require(first.eventDeltaHash == independentSHA256(firstValues.2) && second.eventDeltaHash == independentSHA256(secondValues.2), "independent changed event hashes")
        let firstExpectedCommitHash = try independentCommitHash(first)
        let secondExpectedCommitHash = try independentCommitHash(second)
        try require(first.head.commitHash == firstExpectedCommitHash && second.head.commitHash == secondExpectedCommitHash, "independent changed commit hashes")
    }),
    (name: "redacted_public_errors", run: {
        let sensitiveInputs = try inputs(
            version: 2,
            expected: 0,
            originalText: sensitiveSentinel,
            optionalContext: "/Users/secret/\(sensitiveSentinel)",
            marker: sensitiveSentinel
        )
        let conflict = try expectError(.versionConflict) { _ = try plan(sensitiveInputs, head: head()) }
        let encoding = try expectError(.encodingFailed) {
            _ = try PlanningPersistenceEncoding.decodeGoalPathComponent("/Users/secret/\(sensitiveSentinel)")
        }
        let forbidden = ["absolutePath", "underlyingError", "rawContents", "rawBytes", "message", "/Users/", "/tmp/"]
        for error in [conflict, encoding] {
            let data = try JSONEncoder().encode(error)
            let json = String(decoding: data, as: UTF8.self)
            try require(!json.contains(sensitiveSentinel), "public error leaked sensitive sentinel")
            try require(forbidden.allSatisfy { !json.contains($0) }, "public error leaked private data")
            let root = try requireObject(data)
            try require(root["code"] != nil && Set(root.keys).isSubset(of: ["code", "context"]), "public error fields")
            if let context = root["context"] as? [String: Any] {
                try require(Set(context.keys).isSubset(of: ["goalId", "artifactId", "expectedVersion", "actualVersion", "recoveredFromVersion"]), "safe context fields")
            }
        }
        try require(conflict.context?.goalId == "goal-a", "version conflict safe goal context")
        try require(conflict.context?.expectedVersion == 0 && conflict.context?.actualVersion == 1, "version conflict safe versions")
    }),
]

private func requireObject(_ data: Data) throws -> [String: Any] {
    guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
        throw TestFailure(description: "expected JSON object")
    }
    return object
}

@main
private enum PlanningPersistenceEngineTests {
    static func main() {
        var failures: [String] = []
        var passed = 0
        for testCase in cases {
            do {
                try testCase.run()
                passed += 1
            } catch {
                failures.append("\(testCase.name): \(error)")
            }
        }
        if failures.isEmpty {
            print("{\"failures\":[],\"passed\":\(passed)}")
        } else {
            let data = try! JSONSerialization.data(withJSONObject: ["failures": failures, "passed": passed], options: [.sortedKeys])
            print(String(decoding: data, as: UTF8.self))
            exit(1)
        }
    }
}
