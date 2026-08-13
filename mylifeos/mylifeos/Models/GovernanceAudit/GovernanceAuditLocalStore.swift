import Foundation

enum GovernanceAuditStoreError: Error, Equatable {
    case duplicateEventCollision(String)
    case brokenHashChain(String)
    case malformedRecord(Int)
}

actor GovernanceAuditInMemoryStore: GovernanceAuditStoring {
    private var records: [GovernanceAuditEvent] = []

    func append(_ event: GovernanceAuditEvent) async throws -> GovernanceAuditAppendResult {
        if let existing = records.first(where: { $0.eventId == event.eventId }) {
            if existing == event { return .idempotent }
            throw GovernanceAuditStoreError.duplicateEventCollision(event.eventId)
        }
        if event.previousEventHash != records.last.flatMap({ try? GovernanceAuditRuntime.hash($0) }) {
            throw GovernanceAuditStoreError.brokenHashChain(event.eventId)
        }
        records.append(event)
        return .appended
    }

    func events(correlationId: String?) async throws -> [GovernanceAuditEvent] {
        correlationId.map { id in records.filter { $0.correlationId == id } } ?? records
    }

    func verifyIntegrity() async throws {
        for (index, event) in records.enumerated() {
            let expected = index == 0 ? nil : try GovernanceAuditRuntime.hash(records[index - 1])
            if event.previousEventHash != expected {
                throw GovernanceAuditStoreError.brokenHashChain(event.eventId)
            }
        }
    }
}

actor GovernanceAuditLocalStore: GovernanceAuditStoring {
    private let fileURL: URL

    init(fileURL: URL) {
        self.fileURL = fileURL
    }

    func append(_ event: GovernanceAuditEvent) async throws -> GovernanceAuditAppendResult {
        let records = try load()
        if let existing = records.first(where: { $0.eventId == event.eventId }) {
            if existing == event { return .idempotent }
            throw GovernanceAuditStoreError.duplicateEventCollision(event.eventId)
        }
        if event.previousEventHash != records.last.flatMap({ try? GovernanceAuditRuntime.hash($0) }) {
            throw GovernanceAuditStoreError.brokenHashChain(event.eventId)
        }
        let data = try GovernanceAuditContractValidator.canonicalData(event)
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        if !FileManager.default.fileExists(atPath: fileURL.path) {
            try Data().write(to: fileURL, options: .atomic)
        }
        let handle = try FileHandle(forWritingTo: fileURL)
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: data)
        try handle.write(contentsOf: Data([0x0A]))
        try handle.synchronize()
        return .appended
    }

    func events(correlationId: String?) async throws -> [GovernanceAuditEvent] {
        let records = try load()
        return correlationId.map { id in records.filter { $0.correlationId == id } } ?? records
    }

    func verifyIntegrity() async throws {
        let records = try load()
        for (index, event) in records.enumerated() {
            let expected = index == 0 ? nil : try GovernanceAuditRuntime.hash(records[index - 1])
            if event.previousEventHash != expected {
                throw GovernanceAuditStoreError.brokenHashChain(event.eventId)
            }
        }
    }

    private func load() throws -> [GovernanceAuditEvent] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let lines = try String(contentsOf: fileURL, encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: true)
        return try lines.enumerated().map { index, line in
            do { return try GovernanceAuditContractValidator.decodeStrict(Data(line.utf8)) }
            catch { throw GovernanceAuditStoreError.malformedRecord(index + 1) }
        }
    }
}
