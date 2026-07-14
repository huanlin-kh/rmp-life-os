import Foundation

nonisolated enum PlanningPersistenceEngine {
    static func makeCommitPlan(
        request: PlanningSaveRequest,
        storedHead: PlanningPersistenceHead?,
        encodedAggregate: Data,
        encodedEventDelta: Data
    ) throws -> PlanningCommitPlan {
        guard request.expectedStoredVersion >= 0 else { throw error(.aggregateInvalid) }
        if let storedHead {
            try PlanningPersistenceValidator.validateHead(storedHead, goalId: request.aggregate.id)
        }
        let storedVersion = storedHead?.aggregateVersion ?? 0
        guard request.expectedStoredVersion == storedVersion else {
            throw versionConflict(goalId: request.aggregate.id, expected: request.expectedStoredVersion, actual: storedVersion)
        }

        let targetVersion = request.aggregate.aggregateVersion
        guard targetVersion == storedVersion + 1 else {
            throw versionConflict(goalId: request.aggregate.id, expected: storedVersion + 1, actual: targetVersion)
        }
        guard PlanningPersistenceValidator.isExactISO8601(request.savedAt) else { throw error(.aggregateInvalid) }
        try PlanningPersistenceValidator.validateAggregate(
            request.aggregate,
            exactBytes: encodedAggregate,
            targetVersion: targetVersion
        )
        let eventRange = try PlanningPersistenceValidator.validateEventDelta(
            exactBytes: encodedEventDelta,
            goalId: request.aggregate.id,
            storedVersion: storedVersion,
            targetVersion: targetVersion
        )

        let aggregateHash = PlanningPersistenceEncoding.sha256Hex(encodedAggregate)
        let eventDeltaHash = PlanningPersistenceEncoding.sha256Hex(encodedEventDelta)
        let parentVersion = storedHead?.aggregateVersion
        let parentHash = storedHead?.commitHash
        let identity = CommitIdentity(
            storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
            schemaVersion: request.aggregate.schemaVersion,
            goalId: request.aggregate.id,
            targetAggregateVersion: targetVersion,
            parentAggregateVersion: parentVersion,
            parentCommitHash: parentHash,
            aggregateHash: aggregateHash,
            eventDeltaHash: eventDeltaHash,
            eventVersionStart: eventRange.start,
            eventVersionEnd: eventRange.end,
            committedAt: request.savedAt
        )
        let commitHash = PlanningPersistenceEncoding.sha256Hex(try PlanningPersistenceEncoding.encodeJSON(identity))
        let directory = try PlanningPersistenceEncoding.commitDirectory(for: targetVersion)
        let commitRoot = "commits/\(directory)"

        let metadata = PlanningPersistenceMetadata(
            storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
            schemaVersion: request.aggregate.schemaVersion,
            goalId: request.aggregate.id,
            aggregateVersion: targetVersion,
            parentAggregateVersion: parentVersion,
            parentCommitHash: parentHash,
            aggregateHash: aggregateHash,
            eventDeltaHash: eventDeltaHash,
            eventVersionStart: eventRange.start,
            eventVersionEnd: eventRange.end,
            normalizedText: request.aggregate.goal.normalizedText,
            goalStatus: request.aggregate.goal.status,
            updatedAt: request.aggregate.goal.updatedAt,
            committedAt: request.savedAt,
            commitHash: commitHash
        )
        let head = PlanningPersistenceHead(
            storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
            goalId: request.aggregate.id,
            aggregateVersion: targetVersion,
            commitDirectory: directory,
            commitHash: commitHash
        )
        let artifacts = PlanningPersistenceArtifactIdentifiers(
            commitDirectory: commitRoot,
            aggregate: "\(commitRoot)/aggregate.json",
            events: "\(commitRoot)/events.jsonl",
            metadata: "\(commitRoot)/metadata.json",
            primaryHead: "HEAD.json",
            backupHead: "HEAD.backup.json",
            index: "index.json",
            backupIndex: "index.backup.json"
        )
        let indexEntry = PlanningPersistenceIndexEntry(
            goalId: request.aggregate.id,
            aggregateVersion: targetVersion,
            commitDirectory: directory,
            commitHash: commitHash,
            normalizedText: request.aggregate.goal.normalizedText,
            goalStatus: request.aggregate.goal.status,
            updatedAt: request.aggregate.goal.updatedAt
        )
        return PlanningCommitPlan(
            storageFormatVersion: PlanningPersistenceKnowledge.storageFormatVersion,
            goalId: request.aggregate.id,
            targetAggregateVersion: targetVersion,
            parentAggregateVersion: parentVersion,
            parentCommitHash: parentHash,
            aggregateHash: aggregateHash,
            eventDeltaHash: eventDeltaHash,
            eventVersionStart: eventRange.start,
            eventVersionEnd: eventRange.end,
            metadata: metadata,
            head: head,
            artifacts: artifacts,
            indexEntry: indexEntry
        )
    }

    private struct CommitIdentity: Encodable {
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

    private static func versionConflict(goalId: String, expected: Int, actual: Int) -> PlanningPersistenceError {
        PlanningPersistenceError(
            code: .versionConflict,
            context: PlanningPersistenceSafeContext(
                goalId: goalId.isEmpty ? nil : goalId,
                artifactId: nil,
                expectedVersion: max(0, expected),
                actualVersion: max(0, actual),
                recoveredFromVersion: nil
            )
        )
    }

    private static func error(_ code: PlanningPersistenceErrorCode) -> PlanningPersistenceError {
        PlanningPersistenceError(code: code, context: nil)
    }
}
