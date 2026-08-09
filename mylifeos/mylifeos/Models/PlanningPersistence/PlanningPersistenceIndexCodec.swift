import Foundation

nonisolated enum PlanningPersistenceIndexCodec {
    static func sortedEntries(_ entries: [PlanningPersistenceIndexEntry]) throws -> [PlanningPersistenceIndexEntry] {
        try entries.sorted { left, right in
            guard let leftDate = PlanningPersistenceStructureValidator.isoDate(left.updatedAt),
                  let rightDate = PlanningPersistenceStructureValidator.isoDate(right.updatedAt) else {
                throw persistenceError(.aggregateInvalid)
            }
            if leftDate != rightDate { return leftDate > rightDate }
            return left.goalId < right.goalId
        }
    }

    static func encode(_ index: PlanningPersistenceIndex) throws -> Data {
        try validate(index)
        return try PlanningPersistenceEncoding.encodeJSON(index)
    }

    static func decode(_ exactBytes: Data) throws -> PlanningPersistenceIndex {
        let index: PlanningPersistenceIndex
        do {
            index = try JSONDecoder().decode(PlanningPersistenceIndex.self, from: exactBytes)
        } catch {
            throw persistenceError(.encodingFailed)
        }
        try validate(index)
        let canonical = try PlanningPersistenceEncoding.encodeJSON(index)
        guard canonical == exactBytes else { throw persistenceError(.integrityMismatch) }
        return index
    }

    static func validate(_ index: PlanningPersistenceIndex) throws {
        guard index.storageFormatVersion == PlanningPersistenceKnowledge.storageFormatVersion else {
            throw persistenceError(.unsupportedSchemaVersion)
        }
        var goalIds = Set<String>()
        for entry in index.entries {
            guard !entry.goalId.isEmpty, goalIds.insert(entry.goalId).inserted,
                  entry.aggregateVersion > 0, !entry.normalizedText.isEmpty,
                  PlanningPersistenceValidator.isExactISO8601(entry.updatedAt) else {
                throw persistenceError(.aggregateInvalid)
            }
            guard entry.commitDirectory == (try PlanningPersistenceEncoding.commitDirectory(for: entry.aggregateVersion)) else {
                throw persistenceError(.encodingFailed)
            }
            guard PlanningPersistenceValidator.isSHA256(entry.commitHash) else {
                throw persistenceError(.integrityMismatch)
            }
        }
        guard try sortedEntries(index.entries) == index.entries else { throw persistenceError(.aggregateInvalid) }
    }

    private static func persistenceError(_ code: PlanningPersistenceErrorCode) -> PlanningPersistenceError {
        PlanningPersistenceError(code: code, context: nil)
    }
}
