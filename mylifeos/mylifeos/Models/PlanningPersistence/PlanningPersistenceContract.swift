import Foundation

nonisolated struct PlanningPersistenceHead: Codable, Equatable, Sendable {
    let storageFormatVersion: Int
    let goalId: String
    let aggregateVersion: Int
    let commitDirectory: String
    let commitHash: String
}

nonisolated struct PlanningPersistenceMetadata: Codable, Equatable, Sendable {
    let storageFormatVersion: Int
    let schemaVersion: String
    let goalId: String
    let aggregateVersion: Int
    let parentAggregateVersion: Int?
    let parentCommitHash: String?
    let aggregateHash: String
    let eventDeltaHash: String
    let eventVersionStart: Int
    let eventVersionEnd: Int
    let normalizedText: String
    let goalStatus: PlanningGoalStatus
    let updatedAt: String
    let committedAt: String
    let commitHash: String
}

nonisolated struct PlanningPersistenceIndexEntry: Codable, Equatable, Sendable {
    let goalId: String
    let aggregateVersion: Int
    let commitDirectory: String
    let commitHash: String
    let normalizedText: String
    let goalStatus: PlanningGoalStatus
    let updatedAt: String
}

nonisolated struct PlanningPersistenceIndex: Codable, Equatable, Sendable {
    let storageFormatVersion: Int
    let entries: [PlanningPersistenceIndexEntry]
}

nonisolated struct PlanningSaveRequest: Codable, Equatable, Sendable {
    let aggregate: PlanningContractAggregate
    let expectedStoredVersion: Int
    let savedAt: String
}

nonisolated struct PlanningPersistenceArtifactIdentifiers: Codable, Equatable, Sendable {
    let commitDirectory: String
    let aggregate: String
    let events: String
    let metadata: String
    let primaryHead: String
    let backupHead: String
    let index: String
    let backupIndex: String
}

nonisolated struct PlanningCommitPlan: Codable, Equatable, Sendable {
    let storageFormatVersion: Int
    let goalId: String
    let targetAggregateVersion: Int
    let parentAggregateVersion: Int?
    let parentCommitHash: String?
    let aggregateHash: String
    let eventDeltaHash: String
    let eventVersionStart: Int
    let eventVersionEnd: Int
    let metadata: PlanningPersistenceMetadata
    let head: PlanningPersistenceHead
    let artifacts: PlanningPersistenceArtifactIdentifiers
    let indexEntry: PlanningPersistenceIndexEntry
}

nonisolated struct PlanningPersistenceSafeContext: Codable, Equatable, Sendable {
    let goalId: String?
    let artifactId: String?
    let expectedVersion: Int?
    let actualVersion: Int?
    let recoveredFromVersion: Int?
}

nonisolated enum PlanningPersistenceErrorCode: String, Codable, Equatable, Sendable {
    case goalNotFound = "GOAL_NOT_FOUND"
    case versionConflict = "VERSION_CONFLICT"
    case aggregateInvalid = "AGGREGATE_INVALID"
    case eventSequenceInvalid = "EVENT_SEQUENCE_INVALID"
    case unsupportedSchemaVersion = "UNSUPPORTED_SCHEMA_VERSION"
    case encodingFailed = "ENCODING_FAILED"
    case integrityMismatch = "INTEGRITY_MISMATCH"
    case fileProtectionFailed = "FILE_PROTECTION_FAILED"
    case ioOperationFailed = "IO_OPERATION_FAILED"
    case storeCorrupted = "STORE_CORRUPTED"
}

nonisolated enum PlanningPersistenceWarningCode: String, Codable, Equatable, Sendable {
    case recoveredFromBackupHead = "RECOVERED_FROM_BACKUP_HEAD"
    case recoveredFromHistoricalCommit = "RECOVERED_FROM_HISTORICAL_COMMIT"
    case corruptArtifactQuarantined = "CORRUPT_ARTIFACT_QUARANTINED"
    case indexRebuilt = "INDEX_REBUILT"
    case indexUpdateDeferred = "INDEX_UPDATE_DEFERRED"
}

nonisolated struct PlanningPersistenceError: Error, Codable, Equatable, Sendable {
    let code: PlanningPersistenceErrorCode
    let context: PlanningPersistenceSafeContext?
}

nonisolated struct PlanningPersistenceWarning: Codable, Equatable, Sendable {
    let code: PlanningPersistenceWarningCode
    let context: PlanningPersistenceSafeContext?
}

nonisolated struct PlanningCommitReceipt: Codable, Equatable, Sendable {
    let goalId: String
    let storedVersion: Int
    let commitHash: String
    let committedAt: String
    let warnings: [PlanningPersistenceWarning]
}

nonisolated enum PlanningLoadSource: String, Codable, Equatable, Sendable {
    case primary
    case recovered
}

nonisolated struct PlanningLoadResult: Codable, Equatable, Sendable {
    let aggregate: PlanningContractAggregate
    let source: PlanningLoadSource
    let recoveredFromVersion: Int?
    let warnings: [PlanningPersistenceWarning]
}

nonisolated struct PlanningStoredGoalSummary: Codable, Equatable, Sendable {
    let goalId: String
    let aggregateVersion: Int
    let normalizedText: String
    let goalStatus: PlanningGoalStatus
    let updatedAt: String
}

nonisolated struct PlanningRecoveryResult: Codable, Equatable, Sendable {
    let goalId: String
    let restoredVersion: Int
    let quarantinedArtifactIds: [String]
    let indexRebuilt: Bool
    let warnings: [PlanningPersistenceWarning]
}

protocol PlanningAggregateRepository: Sendable {
    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt
    func load(goalId: String) async throws -> PlanningLoadResult
    func list() async throws -> [PlanningStoredGoalSummary]
    func recover(goalId: String) async throws -> PlanningRecoveryResult
}
