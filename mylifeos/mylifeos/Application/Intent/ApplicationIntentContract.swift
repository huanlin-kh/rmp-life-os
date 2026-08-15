import Foundation

nonisolated enum ApplicationIntentOperation: String, Codable, CaseIterable, Sendable {
    case start, submit, confirm, retry, cancel, resume, delete
}

nonisolated enum ApplicationIntentTarget: String, Codable, CaseIterable, Sendable {
    case planning
    case goalResearch = "goal_research"
    case diagnosis
    case position
    case resultClarification = "result_clarification"
    case sop, expedition, action, evidence
    case problemArchive = "problem_archive"
    case membership
    case uiRecovery = "ui_recovery"
    case base, honor, companion
}

nonisolated enum ApplicationLifecycleFlag: String, Sendable {
    case starterGuideSeen
    case pendingExpeditionRoadWelcome
    case pendingStarterGuidePositionEntry
    case actionTabSuppressGlobalChrome
    case actionTabSuppressTabBackground
    case actionTabVictorySettlement
    case actionTabFocusStepImmersive
}

nonisolated struct ApplicationIntent: Codable, Equatable, Sendable {
    static let schemaVersion = "1.0.0"
    let schemaVersion: String
    let requestId: String
    let operation: ApplicationIntentOperation
    let target: ApplicationIntentTarget
    let actorReference: String
    let correlationId: String
    let subjectId: String?
    let expectedVersion: Int?
    let humanConfirmed: Bool
    let payload: [String: String]
}

nonisolated enum ApplicationIntentContractError: Error, Equatable {
    case unsupportedVersion(String)
    case missingRequiredField(String)
    case unknownField(String)
    case invalidValue(String)
    case humanConfirmationRequired
}

nonisolated enum ApplicationIntentContractValidator {
    static let exactFields: Set<String> = [
        "schemaVersion", "requestId", "operation", "target", "actorReference",
        "correlationId", "subjectId", "expectedVersion", "humanConfirmed", "payload",
    ]
    static let exactPayloadFields: Set<String> = [
        "action", "source", "identifier", "value", "secondaryValue", "encodedValue",
    ]

    static func validate(_ intent: ApplicationIntent) throws {
        guard intent.schemaVersion == ApplicationIntent.schemaVersion else {
            throw ApplicationIntentContractError.unsupportedVersion(intent.schemaVersion)
        }
        for (field, value) in [
            ("requestId", intent.requestId), ("actorReference", intent.actorReference),
            ("correlationId", intent.correlationId),
        ] where value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            throw ApplicationIntentContractError.missingRequiredField(field)
        }
        guard intent.expectedVersion.map({ $0 >= 0 }) ?? true else {
            throw ApplicationIntentContractError.invalidValue("expectedVersion")
        }
        guard Set(intent.payload.keys).isSubset(of: exactPayloadFields),
              intent.payload["action"] == intent.operation.rawValue,
              intent.payload.allSatisfy({ $0.value.count <= 512 })
        else {
            throw ApplicationIntentContractError.invalidValue("payload")
        }
        if [.confirm, .delete].contains(intent.operation), !intent.humanConfirmed {
            throw ApplicationIntentContractError.humanConfirmationRequired
        }
    }

    static func decodeStrict(_ data: Data) throws -> ApplicationIntent {
        guard let object = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ApplicationIntentContractError.invalidValue("json")
        }
        if let unknown = Set(object.keys).subtracting(exactFields).sorted().first {
            throw ApplicationIntentContractError.unknownField(unknown)
        }
        for field in exactFields where object[field] == nil {
            throw ApplicationIntentContractError.missingRequiredField(field)
        }
        let intent = try JSONDecoder().decode(ApplicationIntent.self, from: data)
        try validate(intent)
        return intent
    }
}
