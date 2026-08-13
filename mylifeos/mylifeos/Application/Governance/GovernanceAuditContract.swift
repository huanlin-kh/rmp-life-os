import Foundation

nonisolated enum GovernanceAuditActorType: String, Codable, CaseIterable, Sendable {
    case user, human, ai, system
}

nonisolated enum GovernanceAuditResultStatus: String, Codable, CaseIterable, Sendable {
    case received, accepted, rejected, succeeded, failed, cancelled, recovered, deleted, modified
}

nonisolated enum GovernanceAuditEventType: String, Codable, CaseIterable, Sendable {
    case intentReceived = "intent_received"
    case commandAccepted = "command_accepted"
    case commandRejected = "command_rejected"
    case aiGeneration = "ai_generation"
    case candidateCreated = "candidate_created"
    case humanDecision = "human_decision"
    case versionCommit = "version_commit"
    case persistenceFailure = "persistence_failure"
    case recovery
    case dataDeletion = "data_deletion"
}

nonisolated enum GovernanceAuditRedactionResult: String, Codable, Sendable {
    case notRequired = "not_required"
    case redacted
    case rejected
}

nonisolated struct GovernanceAuditEvent: Codable, Equatable, Sendable {
    let eventId: String
    let eventType: GovernanceAuditEventType
    let occurredAt: String
    let recordedAt: String
    let actorType: GovernanceAuditActorType
    let actorReference: String
    let sessionId: String
    let requestId: String
    let correlationId: String
    let causationId: String?
    let contractVersion: String
    let inputVersion: Int?
    let outputVersion: Int?
    let resultStatus: GovernanceAuditResultStatus
    let reasonCode: String
    let source: String
    let metadata: [String: String]
    let schemaVersion: String
    let previousEventHash: String?

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(eventId, forKey: .eventId)
        try container.encode(eventType, forKey: .eventType)
        try container.encode(occurredAt, forKey: .occurredAt)
        try container.encode(recordedAt, forKey: .recordedAt)
        try container.encode(actorType, forKey: .actorType)
        try container.encode(actorReference, forKey: .actorReference)
        try container.encode(sessionId, forKey: .sessionId)
        try container.encode(requestId, forKey: .requestId)
        try container.encode(correlationId, forKey: .correlationId)
        try container.encode(causationId, forKey: .causationId)
        try container.encode(contractVersion, forKey: .contractVersion)
        try container.encode(inputVersion, forKey: .inputVersion)
        try container.encode(outputVersion, forKey: .outputVersion)
        try container.encode(resultStatus, forKey: .resultStatus)
        try container.encode(reasonCode, forKey: .reasonCode)
        try container.encode(source, forKey: .source)
        try container.encode(metadata, forKey: .metadata)
        try container.encode(schemaVersion, forKey: .schemaVersion)
        try container.encode(previousEventHash, forKey: .previousEventHash)
    }
}

nonisolated enum GovernanceAuditContractError: Error, Equatable {
    case unsupportedVersion(String)
    case missingRequiredField(String)
    case unknownField(String)
    case invalidValue(String)
    case invalidAuthority(String)
}

nonisolated enum GovernanceAuditContractValidator {
    static let schemaVersion = "1.0.0"
    static let contractVersion = "1.0.0"
    static let exactFields: Set<String> = [
        "eventId", "eventType", "occurredAt", "recordedAt", "actorType",
        "actorReference", "sessionId", "requestId", "correlationId", "causationId",
        "contractVersion", "inputVersion", "outputVersion", "resultStatus",
        "reasonCode", "source", "metadata", "schemaVersion", "previousEventHash",
    ]

    static func rejectUnknownFields(_ fields: Set<String>) throws {
        if let field = fields.subtracting(exactFields).sorted().first {
            throw GovernanceAuditContractError.unknownField(field)
        }
    }

    static func validate(_ event: GovernanceAuditEvent) throws {
        guard event.schemaVersion == schemaVersion else {
            throw GovernanceAuditContractError.unsupportedVersion(event.schemaVersion)
        }
        guard event.contractVersion == contractVersion else {
            throw GovernanceAuditContractError.unsupportedVersion(event.contractVersion)
        }
        for (field, value) in [
            ("eventId", event.eventId), ("occurredAt", event.occurredAt),
            ("recordedAt", event.recordedAt), ("actorReference", event.actorReference),
            ("sessionId", event.sessionId), ("requestId", event.requestId),
            ("correlationId", event.correlationId), ("reasonCode", event.reasonCode),
            ("source", event.source),
        ] where value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw GovernanceAuditContractError.missingRequiredField(field)
        }
        guard ISO8601DateFormatter().date(from: event.occurredAt) != nil,
              ISO8601DateFormatter().date(from: event.recordedAt) != nil else {
            throw GovernanceAuditContractError.invalidValue("timestamp")
        }
        guard event.inputVersion.map({ $0 >= 0 }) ?? true,
              event.outputVersion.map({ $0 >= 0 }) ?? true else {
            throw GovernanceAuditContractError.invalidValue("version")
        }
        if event.eventType == .humanDecision && event.actorType != .human {
            throw GovernanceAuditContractError.invalidAuthority("human_decision_requires_human")
        }
        if event.eventType == .aiGeneration {
            guard event.actorType == .ai,
                  ![.accepted, .modified, .deleted].contains(event.resultStatus) else {
                throw GovernanceAuditContractError.invalidAuthority("ai_generation_authority")
            }
        }
        if event.eventType == .versionCommit {
            guard event.causationId?.isEmpty == false, event.outputVersion != nil else {
                throw GovernanceAuditContractError.invalidAuthority("version_commit_requires_decision")
            }
        }
        if event.eventType == .commandRejected && event.outputVersion != nil {
            throw GovernanceAuditContractError.invalidAuthority("reject_has_no_output_version")
        }
    }

    static func decodeStrict(_ data: Data) throws -> GovernanceAuditEvent {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw GovernanceAuditContractError.invalidValue("json")
        }
        try rejectUnknownFields(Set(object.keys))
        for field in exactFields where object[field] == nil {
            throw GovernanceAuditContractError.missingRequiredField(field)
        }
        let event = try JSONDecoder().decode(GovernanceAuditEvent.self, from: data)
        try validate(event)
        return event
    }

    static func canonicalData(_ event: GovernanceAuditEvent) throws -> Data {
        try validate(event)
        return try JSONEncoder.governanceAudit.encode(event)
    }
}

extension JSONEncoder {
    nonisolated static var governanceAudit: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return encoder
    }
}
