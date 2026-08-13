import CryptoKit
import Foundation

nonisolated protocol GovernanceAuditRecording: Sendable {
    @discardableResult
    func record(_ draft: GovernanceAuditDraft) async throws -> GovernanceAuditEvent
}

nonisolated protocol GovernanceAuditStoring: Sendable {
    func append(_ event: GovernanceAuditEvent) async throws -> GovernanceAuditAppendResult
    func events(correlationId: String?) async throws -> [GovernanceAuditEvent]
    func verifyIntegrity() async throws
}

nonisolated struct GovernanceAuditDraft: Sendable {
    let eventId: String
    let eventType: GovernanceAuditEventType
    let occurredAt: String
    let actorType: GovernanceAuditActorType
    let actorReference: String
    let sessionId: String
    let requestId: String
    let correlationId: String
    let causationId: String?
    let inputVersion: Int?
    let outputVersion: Int?
    let resultStatus: GovernanceAuditResultStatus
    let reasonCode: String
    let source: String
    let metadata: [String: String]
}

nonisolated enum GovernanceAuditRuntimeError: Error, Equatable {
    case sensitiveContentRejected(String)
    case unknownMetadataField(String)
    case integrityFailure
}

nonisolated enum GovernanceAuditAppendResult: Equatable, Sendable {
    case appended
    case idempotent
}

actor GovernanceAuditRuntime: GovernanceAuditRecording {
    nonisolated static let allowedMetadataKeys: Set<String> = [
        "capability", "entityType", "entityReference", "operation", "recordCount",
        "redactionResult", "resultFingerprint", "versionReference",
    ]
    private nonisolated static let sensitiveTerms = [
        "prompt", "password", "token", "apiKey", "secret", "chat", "message",
        "rawOutput", "response", "personalModel", "databaseKey", "deletionPayload",
    ]

    private let store: any GovernanceAuditStoring
    private let now: @Sendable () -> String

    init(
        store: any GovernanceAuditStoring,
        now: @escaping @Sendable () -> String = { ISO8601DateFormatter().string(from: Date()) }
    ) {
        self.store = store
        self.now = now
    }

    @discardableResult
    func record(_ draft: GovernanceAuditDraft) async throws -> GovernanceAuditEvent {
        let metadata = try sanitize(draft.metadata)
        let prior = try await store.events(correlationId: nil).last
        let event = GovernanceAuditEvent(
            eventId: draft.eventId,
            eventType: draft.eventType,
            occurredAt: draft.occurredAt,
            recordedAt: now(),
            actorType: draft.actorType,
            actorReference: draft.actorReference,
            sessionId: draft.sessionId,
            requestId: draft.requestId,
            correlationId: draft.correlationId,
            causationId: draft.causationId,
            contractVersion: GovernanceAuditContractValidator.contractVersion,
            inputVersion: draft.inputVersion,
            outputVersion: draft.outputVersion,
            resultStatus: draft.resultStatus,
            reasonCode: draft.reasonCode,
            source: draft.source,
            metadata: metadata,
            schemaVersion: GovernanceAuditContractValidator.schemaVersion,
            previousEventHash: try prior.map(Self.hash)
        )
        try GovernanceAuditContractValidator.validate(event)
        _ = try await store.append(event)
        return event
    }

    func events(correlationId: String? = nil) async throws -> [GovernanceAuditEvent] {
        try await store.events(correlationId: correlationId)
    }

    func incompleteCorrelations() async throws -> Set<String> {
        let events = try await store.events(correlationId: nil)
        let starts = Set(events.filter {
            $0.eventType == .intentReceived || $0.eventType == .commandAccepted
        }.map(\.correlationId))
        let terminals = Set(events.filter {
            [.commandRejected, .aiGeneration, .humanDecision, .versionCommit,
             .persistenceFailure, .recovery, .dataDeletion].contains($0.eventType)
        }.map(\.correlationId))
        return starts.subtracting(terminals)
    }

    private func sanitize(_ metadata: [String: String]) throws -> [String: String] {
        if let field = Set(metadata.keys).subtracting(Self.allowedMetadataKeys).sorted().first {
            throw GovernanceAuditRuntimeError.unknownMetadataField(field)
        }
        for (key, value) in metadata {
            let candidate = "\(key) \(value)".lowercased()
            if Self.sensitiveTerms.contains(where: { candidate.contains($0.lowercased()) }) {
                throw GovernanceAuditRuntimeError.sensitiveContentRejected(key)
            }
            guard key.count <= 64, value.count <= 256 else {
                throw GovernanceAuditRuntimeError.sensitiveContentRejected(key)
            }
        }
        return metadata
    }

    nonisolated static func hash(_ event: GovernanceAuditEvent) throws -> String {
        SHA256.hash(data: try GovernanceAuditContractValidator.canonicalData(event))
            .map { String(format: "%02x", $0) }.joined()
    }
}
