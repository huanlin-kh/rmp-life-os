import Foundation

nonisolated enum PlanningPersistenceKnowledge {
    static let storageFormatVersion = 1
    static let schemaVersion = "1.0.0"
    static let errorCodes: Set<String> = [
        "GOAL_NOT_FOUND", "VERSION_CONFLICT", "AGGREGATE_INVALID",
        "EVENT_SEQUENCE_INVALID", "UNSUPPORTED_SCHEMA_VERSION", "ENCODING_FAILED",
        "INTEGRITY_MISMATCH", "FILE_PROTECTION_FAILED", "IO_OPERATION_FAILED",
        "STORE_CORRUPTED",
    ]
    static let warningCodes: Set<String> = [
        "RECOVERED_FROM_BACKUP_HEAD", "RECOVERED_FROM_HISTORICAL_COMMIT",
        "CORRUPT_ARTIFACT_QUARANTINED", "INDEX_REBUILT", "INDEX_UPDATE_DEFERRED",
    ]
    static let sha256Pattern = "^[0-9a-f]{64}$"
    static let commitDirectoryPattern = "^v[0-9]{8}$"
}
