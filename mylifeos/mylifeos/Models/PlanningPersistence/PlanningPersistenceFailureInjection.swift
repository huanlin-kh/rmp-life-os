import Foundation

nonisolated enum PlanningPersistenceFailurePoint: String, Codable, CaseIterable, Sendable {
    case afterStagingDirectory
    case afterAggregateWrite
    case afterEventWrite
    case afterMetadataWrite
    case afterStagedValidation
    case afterCommitMove
    case afterBackupHeadReplace
    case afterPrimaryHeadReplace
    case beforeIndexReplace
    case afterIndexReplace
}
