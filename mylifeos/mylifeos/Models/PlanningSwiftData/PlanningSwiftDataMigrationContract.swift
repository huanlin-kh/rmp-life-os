import CoreFoundation
import Foundation

nonisolated enum PlanningSwiftDataLegacySourceKind: String, Codable, Equatable, Sendable {
    case verifiedSwiftData = "verified_swiftdata"
    case fileRepository = "file_repository"
    case userDefaultsExpedition = "user_defaults_expedition"
}

nonisolated enum PlanningSwiftDataMigrationStatus: String, Codable, Equatable, Sendable {
    case started, completed, failed, conflict
}

nonisolated enum PlanningSwiftDataBootstrapStateKind: String, Codable, Equatable, Sendable {
    case bootstrapping
    case swiftDataReady = "swiftdata_ready"
    case fileRepositoryFallback = "file_repository_fallback"
    case userDefaultsReadOnly = "user_defaults_read_only"
    case readOnlyRecovery = "read_only_recovery"
    case unavailable
}

nonisolated struct PlanningSwiftDataSemanticIdentity: Codable, Equatable, Sendable {
    let normalizedGoalText: String
    let goalFingerprint: String
    let architectureAndStageIdentity: String
}

nonisolated struct PlanningSwiftDataSourceDescriptor: Codable, Equatable, Sendable {
    let schemaVersion: String
    let sourceKind: PlanningSwiftDataLegacySourceKind
    let sourceId: String
    let sourceFingerprint: String
    let candidateSetFingerprint: String
    let eventHistoryFingerprint: String
    let eventCount: Int
    let lastEventAggregateVersion: Int?
    let goalId: String
    let goalStatus: PlanningGoalStatus
    let aggregateVersion: Int
    let validity: String
    let semanticIdentity: PlanningSwiftDataSemanticIdentity
}

nonisolated struct PlanningSwiftDataImportRequest: Codable, Equatable, Sendable {
    let schemaVersion: String
    let migrationId: String
    let source: PlanningSwiftDataSourceDescriptor
    let aggregate: PlanningContractAggregate
    let expectedDestinationFingerprint: String
    let rowOwnershipField: String
}

nonisolated struct PlanningSwiftDataFailedImportRequest: Codable, Equatable, Sendable {
    let schemaVersion: String
    let migrationId: String
    let sourceFingerprint: String
    let destinationFingerprint: String
    let selectedGoalId: String
    let candidateSetFingerprint: String
    let preparedAt: String
    let failure: PlanningSwiftDataRedactedError
}

nonisolated struct PlanningSwiftDataCompletedSourceConflictRequest: Codable, Equatable, Sendable {
    let schemaVersion: String
    let migrationId: String
    let observedSourceFingerprint: String
}

nonisolated struct PlanningSwiftDataImportPlan: Codable, Equatable, Sendable {
    let migrationId: String
    let selectedGoalId: String
    let sourceFingerprint: String
    let destinationFingerprint: String
    let candidateSetFingerprint: String
    let preserveAggregateVersion: Bool
    let preserveEventHistory: Bool
    let immutableCollisionPolicy: String
    let collisionOutcome: String
    let operations: [String]
}

nonisolated struct PlanningSwiftDataMigrationSourceConflict: Codable, Equatable, Sendable {
    let migrationId: String
    let selectedGoalId: String
    let completedAt: String
    let completedSourceFingerprint: String
    let observedSourceFingerprint: String
    let candidateSetFingerprint: String
    let blocking: Bool
    let readOnly: Bool
    let overwriteAllowed: Bool
}

nonisolated struct PlanningSwiftDataRedactedError: Codable, Equatable, Sendable {
    let category: String
    let code: String
    let retryable: Bool
    let messageKey: String
}

nonisolated struct PlanningSwiftDataMigrationLedger: Codable, Equatable, Sendable {
    let schemaVersion: String
    let migrationId: String
    let status: PlanningSwiftDataMigrationStatus
    let sourceFingerprint: String
    let destinationFingerprint: String
    let selectedGoalId: String
    let candidateSetFingerprint: String
    let ownedRecordIds: [String]
    let preparedAt: String
    let verifiedAt: String?
    let completedAt: String?
    let failure: PlanningSwiftDataRedactedError?
    let conflict: PlanningSwiftDataMigrationSourceConflict?
}

nonisolated struct PlanningSwiftDataSourceSelectionPayload: Codable, Equatable, Sendable {
    let kind: String
    let blocking: Bool?
    let selected: PlanningSwiftDataSourceDescriptor?
    let candidateSourceIds: [String]?
    let candidateSetFingerprint: String?
    let legacySourceId: String?
}

nonisolated struct PlanningSwiftDataBootstrapState: Codable, Equatable, Sendable {
    let kind: PlanningSwiftDataBootstrapStateKind
    let migrationId: String?
    let ledgerStatus: String?
    let selectedGoalId: String?
    let retryPending: Bool?
    let deterministicGoalId: String?
    let reason: String?
    let error: PlanningSwiftDataRedactedError?
}

nonisolated struct PlanningSwiftDataImportReceipt: Codable, Equatable, Sendable {
    let kind: String
    let migrationId: String
    let destinationFingerprint: String?
    let ownedRecordIds: [String]?
    let verifiedFingerprint: String?
    let verificationContext: String?
    let completedFingerprint: String?
    let discardedOwnedRecordIds: [String]?
    let retryAllowed: Bool?
}

nonisolated struct PlanningSwiftDataContractFixtureExpectation: Codable, Equatable, Sendable {
    let valid: Bool
    let reasonCode: String?
}

nonisolated struct PlanningSwiftDataContractFixture: Codable, Equatable, Sendable {
    let fixtureVersion: String
    let caseId: String
    let expected: PlanningSwiftDataContractFixtureExpectation
    let payload: PlanningJSONValue
}

nonisolated struct PlanningSwiftDataContractValidation: Codable, Equatable, Sendable {
    let ok: Bool
    let errors: [String]
}

nonisolated struct PlanningSwiftDataMigrationFixtureSummary: Codable, Equatable, Sendable {
    let criticalPassed: Int
    let validPassed: Int
    let invalidRejected: Int
    let failures: [String]
}

nonisolated enum PlanningSwiftDataMigrationContractValidator {
    private static let schemaVersion = "1.0.0"
    private static let shaPattern = "^[a-f0-9]{64}$"
    private static let isoPattern = "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}\\.[0-9]{3}Z$"
    private static let sourceKinds = Set(["verified_swiftdata", "file_repository", "user_defaults_expedition"])
    private static let goalStatuses = Set(["draft", "analyzing", "ready_for_positioning", "active", "paused", "completed"])
    private static let eligibleGoalStatuses = Set(["draft", "analyzing", "ready_for_positioning", "active", "paused"])
    private static let errorCategories = Set(["bootstrapFailure", "migrationFailure", "contractFailure", "persistenceFailure"])

    static func validateImportRequest(
        _ request: PlanningSwiftDataImportRequest
    ) -> PlanningSwiftDataContractValidation {
        var errors: [String] = []
        if request.schemaVersion != schemaVersion || request.source.schemaVersion != schemaVersion {
            errors.append("UNSUPPORTED_SCHEMA_VERSION")
        }
        if nonblank(request.migrationId) == nil || nonblank(request.source.sourceId) == nil
            || nonblank(request.source.goalId) == nil {
            errors.append("INVALID_ID")
        }
        if ![request.source.sourceFingerprint, request.source.candidateSetFingerprint,
             request.source.eventHistoryFingerprint,
             request.source.semanticIdentity.goalFingerprint,
             request.expectedDestinationFingerprint]
            .allSatisfy({ fingerprint($0) }) {
            errors.append("INVALID_FINGERPRINT")
        }
        if request.source.validity != "valid" { errors.append("SOURCE_NOT_VALIDATED") }
        if !eligibleGoalStatuses.contains(request.source.goalStatus.rawValue) {
            errors.append("SOURCE_INELIGIBLE")
        }
        if request.source.eventCount < 0
            || request.source.eventCount == 0 && request.source.lastEventAggregateVersion != nil
            || request.source.eventCount > 0 && (request.source.lastEventAggregateVersion ?? 0) < 1
            || (request.source.lastEventAggregateVersion ?? 0) > request.source.aggregateVersion {
            errors.append("INVALID_EVENT_CONTINUITY")
        }
        if request.rowOwnershipField != "migrationId" {
            errors.append("MIGRATION_OWNERSHIP_REQUIRED")
        }
        guard basicAggregateValid(request.aggregate) else {
            return finish(errors + ["CBP1_AGGREGATE_INVALID"])
        }
        if request.source.goalId != request.aggregate.id
            || request.aggregate.goal.id != request.aggregate.id {
            errors.append("AGGREGATE_ID_MISMATCH")
        }
        if request.source.aggregateVersion != request.aggregate.aggregateVersion {
            errors.append("AGGREGATE_VERSION_MISMATCH")
        }
        if request.source.goalStatus != request.aggregate.goal.status {
            errors.append("GOAL_STATUS_MISMATCH")
        }
        if request.source.semanticIdentity.normalizedGoalText
            != request.aggregate.goal.normalizedText {
            errors.append("NORMALIZED_GOAL_TEXT_MISMATCH")
        }
        if let data = try? JSONEncoder().encode(request.aggregate),
           let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
          if request.source.semanticIdentity.architectureAndStageIdentity
              != deriveArchitectureAndStageIdentity(aggregate: object) {
            errors.append("ARCHITECTURE_STAGE_IDENTITY_MISMATCH")
          }
        } else {
          errors.append("ARCHITECTURE_STAGE_IDENTITY_MISMATCH")
        }
        let lastVersion = request.aggregate.events.last.flatMap(eventAggregateVersion)
        if request.source.eventCount != request.aggregate.events.count
            || request.source.lastEventAggregateVersion != lastVersion {
            errors.append("EVENT_CONTINUITY_MISMATCH")
        }
        return finish(errors)
    }

    static func validateFailedImportRequest(
        _ request: PlanningSwiftDataFailedImportRequest
    ) -> PlanningSwiftDataContractValidation {
        validateMigrationLedger(
            PlanningSwiftDataMigrationLedger(
                schemaVersion: request.schemaVersion,
                migrationId: request.migrationId,
                status: .failed,
                sourceFingerprint: request.sourceFingerprint,
                destinationFingerprint: request.destinationFingerprint,
                selectedGoalId: request.selectedGoalId,
                candidateSetFingerprint: request.candidateSetFingerprint,
                ownedRecordIds: [],
                preparedAt: request.preparedAt,
                verifiedAt: nil,
                completedAt: nil,
                failure: request.failure,
                conflict: nil))
    }

    static func validateCompletedSourceConflictRequest(
        _ request: PlanningSwiftDataCompletedSourceConflictRequest
    ) -> PlanningSwiftDataContractValidation {
        var errors: [String] = []
        if request.schemaVersion != schemaVersion { errors.append("UNSUPPORTED_SCHEMA_VERSION") }
        if nonblank(request.migrationId) == nil { errors.append("INVALID_ID") }
        if !fingerprint(request.observedSourceFingerprint) {
            errors.append("INVALID_FINGERPRINT")
        }
        return finish(errors)
    }

    static func validateMigrationLedger(
        _ ledger: PlanningSwiftDataMigrationLedger
    ) -> PlanningSwiftDataContractValidation {
        var errors: [String] = []
        if ledger.schemaVersion != schemaVersion { errors.append("UNSUPPORTED_SCHEMA_VERSION") }
        if nonblank(ledger.migrationId) == nil || nonblank(ledger.selectedGoalId) == nil {
            errors.append("INVALID_ID")
        }
        if ![ledger.sourceFingerprint, ledger.destinationFingerprint,
             ledger.candidateSetFingerprint].allSatisfy({ fingerprint($0) }) {
            errors.append("INVALID_FINGERPRINT")
        }
        if !timestamp(ledger.preparedAt) { errors.append("INVALID_TIMESTAMP") }
        if ledger.ownedRecordIds.contains(where: { nonblank($0) == nil }) {
            errors.append("INVALID_ID")
        }
        if Set(ledger.ownedRecordIds).count != ledger.ownedRecordIds.count {
            errors.append("DUPLICATE_IDS")
        }
        if ledger.status != .failed && ledger.ownedRecordIds.isEmpty {
            errors.append("INVALID_ID_ARRAY")
        }

        switch ledger.status {
        case .started:
            if ledger.verifiedAt != nil || ledger.completedAt != nil
                || ledger.failure != nil || ledger.conflict != nil {
                errors.append("INVALID_STARTED_FIELDS")
            }
        case .completed:
            errors += validateTypedCompletedTimes(ledger)
            if ledger.failure != nil || ledger.conflict != nil {
                errors.append("INVALID_COMPLETED_FIELDS")
            }
        case .failed:
            if ledger.verifiedAt != nil || ledger.completedAt != nil || ledger.conflict != nil {
                errors.append("INVALID_FAILED_FIELDS")
            }
            guard let failure = ledger.failure else {
                errors.append("INVALID_FAILURE")
                return finish(errors)
            }
            if !typedRedactedErrorValid(failure) { errors.append("INVALID_FAILURE") }
        case .conflict:
            errors += validateTypedCompletedTimes(ledger)
            if ledger.failure != nil { errors.append("INVALID_CONFLICT_FIELDS") }
            guard let conflict = ledger.conflict else {
                errors.append("INVALID_SOURCE_CONFLICT")
                return finish(errors)
            }
            if !typedConflictValid(conflict)
                || conflict.migrationId != ledger.migrationId
                || conflict.selectedGoalId != ledger.selectedGoalId
                || conflict.completedAt != ledger.completedAt
                || conflict.completedSourceFingerprint != ledger.sourceFingerprint
                || conflict.candidateSetFingerprint != ledger.candidateSetFingerprint {
                errors.append("INVALID_SOURCE_CONFLICT")
            }
        }
        return finish(errors)
    }

    private static func validateTypedCompletedTimes(
        _ ledger: PlanningSwiftDataMigrationLedger
    ) -> [String] {
        guard let verifiedAt = ledger.verifiedAt, let completedAt = ledger.completedAt,
              timestamp(verifiedAt), timestamp(completedAt), timestamp(ledger.preparedAt),
              ledger.preparedAt <= verifiedAt, verifiedAt <= completedAt else {
            return ["INVALID_TIMESTAMP"]
        }
        return []
    }

    private static func typedRedactedErrorValid(
        _ error: PlanningSwiftDataRedactedError
    ) -> Bool {
        errorCategories.contains(error.category)
            && nonblank(error.code) != nil && nonblank(error.messageKey) != nil
    }

    private static func typedConflictValid(
        _ conflict: PlanningSwiftDataMigrationSourceConflict
    ) -> Bool {
        nonblank(conflict.migrationId) != nil
            && nonblank(conflict.selectedGoalId) != nil
            && timestamp(conflict.completedAt)
            && [conflict.completedSourceFingerprint, conflict.observedSourceFingerprint,
                conflict.candidateSetFingerprint].allSatisfy({ fingerprint($0) })
            && conflict.completedSourceFingerprint != conflict.observedSourceFingerprint
            && conflict.blocking && conflict.readOnly && !conflict.overwriteAllowed
    }

    static func validatePayload(_ value: Any) -> PlanningSwiftDataContractValidation {
        guard let object = value as? [String: Any], let contractType = nonblank(object["contractType"]) else {
            return finish(["CONTRACT_TYPE_REQUIRED"])
        }
        var payload = object
        payload.removeValue(forKey: "contractType")
        switch contractType {
        case "sourceDescriptor": return finish(validateSourceDescriptor(payload))
        case "importRequest": return finish(validateImportRequest(payload))
        case "failedImportRequest": return finish(validateFailedImportRequest(payload))
        case "completedSourceConflictRequest":
            return finish(validateCompletedSourceConflictRequest(payload))
        case "selectionResult": return finish(validateSelectionResult(payload))
        case "importPlan": return finish(validateImportPlan(payload))
        case "migrationLedger": return finish(validateMigrationLedger(payload))
        case "migrationSourceConflict": return finish(validateMigrationSourceConflict(payload))
        case "bootstrapState": return finish(validateBootstrapState(payload))
        case "redactedError": return finish(validateRedactedError(payload))
        case "importReceipt": return finish(validateImportReceipt(payload))
        default: return finish(["UNSUPPORTED_CONTRACT_TYPE"])
        }
    }

    static func validateFixture(_ value: Any) -> PlanningSwiftDataContractValidation {
        guard let object = value as? [String: Any] else { return finish(["INVALID_OBJECT"]) }
        var errors = exact(object, ["fixtureVersion", "caseId", "expected", "payload"])
        if object["fixtureVersion"] as? String != schemaVersion { errors.append("UNSUPPORTED_SCHEMA_VERSION") }
        if nonblank(object["caseId"]) == nil { errors.append("INVALID_ID") }
        guard let expected = object["expected"] as? [String: Any] else {
            return finish(errors + ["INVALID_FIXTURE_EXPECTATION"])
        }
        errors += exact(expected, ["valid", "reasonCode"])
        guard let expectedValid = bool(expected["valid"]) else {
            return finish(errors + ["INVALID_FIXTURE_EXPECTATION"])
        }
        let reasonIsNull = expected["reasonCode"] is NSNull
        let reasonCode = nonblank(expected["reasonCode"])
        guard expectedValid ? reasonIsNull : reasonCode != nil else {
            return finish(errors + ["INVALID_FIXTURE_EXPECTATION"])
        }
        let payloadValidation = validatePayload(object["payload"] as Any)
        if payloadValidation.ok != expectedValid { errors.append("FIXTURE_EXPECTATION_MISMATCH") }
        else if !expectedValid, let reasonCode, !payloadValidation.errors.contains(reasonCode) {
            errors.append("FIXTURE_REASON_MISMATCH")
        }
        return finish(errors)
    }

    static func deriveArchitectureAndStageIdentity(aggregate: [String: Any]) -> String {
        guard let goal = aggregate["goal"] as? [String: Any],
              let activeVersionId = goal["activeRoadmapVersionId"] as? String,
              let roadmaps = aggregate["roadmaps"] as? [[String: Any]],
              let activeRoadmap = roadmaps.first(where: { $0["versionId"] as? String == activeVersionId }),
              let roadmapId = activeRoadmap["id"] as? String,
              let pathType = activeRoadmap["pathType"] as? String,
              let allStages = aggregate["stages"] as? [[String: Any]] else {
            return "{\"pathType\":null,\"stages\":[],\"currentStageOrder\":null}"
        }
        let stages = allStages
            .filter { $0["roadmapId"] as? String == roadmapId }
            .sorted { (integer($0["order"]) ?? 0) < (integer($1["order"]) ?? 0) }
        let stageJSON = stages.map { stage in
            "{\"order\":\(integer(stage["order"]) ?? 0),\"title\":\(quote(stage["title"] as? String ?? "")),\"stateBefore\":\(quote(stage["stateBefore"] as? String ?? "")),\"stateAfter\":\(quote(stage["stateAfter"] as? String ?? "")),\"status\":\(quote(stage["status"] as? String ?? ""))}"
        }.joined(separator: ",")
        let activeStageId = activeRoadmap["activeStageId"] as? String
        let currentOrder = stages.first(where: { $0["id"] as? String == activeStageId }).flatMap { integer($0["order"]) }
        let currentJSON = currentOrder.map(String.init) ?? "null"
        return "{\"pathType\":\(quote(pathType)),\"stages\":[\(stageJSON)],\"currentStageOrder\":\(currentJSON)}"
    }

    private static func validateSourceDescriptor(_ object: [String: Any]) -> [String] {
        var errors = exact(object, [
            "schemaVersion", "sourceKind", "sourceId", "sourceFingerprint", "candidateSetFingerprint",
            "eventHistoryFingerprint", "eventCount", "lastEventAggregateVersion", "goalId", "goalStatus",
            "aggregateVersion", "validity", "semanticIdentity",
        ])
        version(object["schemaVersion"], &errors)
        guard let sourceKind = object["sourceKind"] as? String, sourceKinds.contains(sourceKind) else {
            errors.append("INVALID_SOURCE_KIND")
            return validateSourceRemainder(object, errors)
        }
        return validateSourceRemainder(object, errors)
    }

    private static func validateSourceRemainder(_ object: [String: Any], _ initial: [String]) -> [String] {
        var errors = initial
        if nonblank(object["sourceId"]) == nil || nonblank(object["goalId"]) == nil { errors.append("INVALID_ID") }
        if !["sourceFingerprint", "candidateSetFingerprint", "eventHistoryFingerprint"].allSatisfy({ fingerprint(object[$0]) }) {
            errors.append("INVALID_FINGERPRINT")
        }
        let count = integer(object["eventCount"])
        let aggregateVersion = integer(object["aggregateVersion"])
        let lastIsNull = object["lastEventAggregateVersion"] is NSNull
        let last = integer(object["lastEventAggregateVersion"])
        if count == nil || count! < 0
            || count == 0 && !lastIsNull
            || count != nil && count! > 0 && (last == nil || last! < 1)
            || last != nil && aggregateVersion != nil && last! > aggregateVersion! {
            errors.append("INVALID_EVENT_CONTINUITY")
        }
        if aggregateVersion == nil || aggregateVersion! < 1 { errors.append("INVALID_AGGREGATE_VERSION") }
        if object["validity"] as? String != "valid" { errors.append("SOURCE_NOT_VALIDATED") }
        if let status = object["goalStatus"] as? String, goalStatuses.contains(status) {
            if !eligibleGoalStatuses.contains(status) { errors.append("SOURCE_INELIGIBLE") }
        } else { errors.append("INVALID_GOAL_STATUS") }
        guard let semantic = object["semanticIdentity"] as? [String: Any] else {
            errors.append("INVALID_SEMANTIC_IDENTITY")
            return errors
        }
        errors += exact(semantic, ["normalizedGoalText", "goalFingerprint", "architectureAndStageIdentity"])
        if nonblank(semantic["normalizedGoalText"]) == nil
            || nonblank(semantic["architectureAndStageIdentity"]) == nil
            || !fingerprint(semantic["goalFingerprint"]) {
            errors.append("INVALID_SEMANTIC_IDENTITY")
        }
        return errors
    }

    private static func validateImportRequest(_ object: [String: Any]) -> [String] {
        var errors = exact(object, ["schemaVersion", "migrationId", "source", "aggregate", "expectedDestinationFingerprint", "rowOwnershipField"])
        version(object["schemaVersion"], &errors)
        if nonblank(object["migrationId"]) == nil { errors.append("INVALID_ID") }
        guard let source = object["source"] as? [String: Any] else { return errors + ["INVALID_OBJECT"] }
        errors += validateSourceDescriptor(source)
        if !fingerprint(object["expectedDestinationFingerprint"]) { errors.append("INVALID_FINGERPRINT") }
        if object["rowOwnershipField"] as? String != "migrationId" { errors.append("MIGRATION_OWNERSHIP_REQUIRED") }
        guard let aggregateObject = object["aggregate"] as? [String: Any],
              aggregateSchemaValid(aggregateObject),
              let aggregate = decodeAggregate(aggregateObject), basicAggregateValid(aggregate) else {
            return errors + ["CBP1_AGGREGATE_INVALID"]
        }
        if source["goalId"] as? String != aggregate.id || aggregate.goal.id != aggregate.id { errors.append("AGGREGATE_ID_MISMATCH") }
        if integer(source["aggregateVersion"]) != aggregate.aggregateVersion { errors.append("AGGREGATE_VERSION_MISMATCH") }
        if source["goalStatus"] as? String != aggregate.goal.status.rawValue { errors.append("GOAL_STATUS_MISMATCH") }
        if let semantic = source["semanticIdentity"] as? [String: Any] {
            if semantic["normalizedGoalText"] as? String != aggregate.goal.normalizedText { errors.append("NORMALIZED_GOAL_TEXT_MISMATCH") }
            if semantic["architectureAndStageIdentity"] as? String != deriveArchitectureAndStageIdentity(aggregate: aggregateObject) {
                errors.append("ARCHITECTURE_STAGE_IDENTITY_MISMATCH")
            }
        }
        let lastVersion: Any
        if let lastEvent = aggregate.events.last,
           case let .object(event) = lastEvent,
           case let .number(version)? = event["aggregateVersion"],
           version.isFinite,
           version.rounded() == version {
            lastVersion = Int(version)
        } else {
            lastVersion = NSNull()
        }
        if integer(source["eventCount"]) != aggregate.events.count || !jsonScalarEqual(source["lastEventAggregateVersion"], lastVersion) {
            errors.append("EVENT_CONTINUITY_MISMATCH")
        }
        return errors
    }

    private static func validateFailedImportRequest(_ object: [String: Any]) -> [String] {
        var errors = exact(object, [
            "schemaVersion", "migrationId", "sourceFingerprint", "destinationFingerprint",
            "selectedGoalId", "candidateSetFingerprint", "preparedAt", "failure",
        ])
        var ledger = object
        ledger["status"] = "failed"
        ledger["ownedRecordIds"] = [String]()
        ledger["verifiedAt"] = NSNull()
        ledger["completedAt"] = NSNull()
        ledger["conflict"] = NSNull()
        errors += validateMigrationLedger(ledger)
        return errors
    }

    private static func validateCompletedSourceConflictRequest(
        _ object: [String: Any]
    ) -> [String] {
        var errors = exact(object, [
            "schemaVersion", "migrationId", "observedSourceFingerprint",
        ])
        if object["schemaVersion"] as? String != schemaVersion {
            errors.append("UNSUPPORTED_SCHEMA_VERSION")
        }
        if nonblank(object["migrationId"]) == nil { errors.append("INVALID_ID") }
        if !fingerprint(object["observedSourceFingerprint"]) {
            errors.append("INVALID_FINGERPRINT")
        }
        return errors
    }

    private static func validateSelectionResult(_ object: [String: Any]) -> [String] {
        guard let kind = object["kind"] as? String else { return ["INVALID_SELECTION_KIND"] }
        var errors: [String] = []
        switch kind {
        case "eligible":
            errors += exact(object, ["kind", "selected"])
            guard let selected = object["selected"] as? [String: Any] else { return errors + ["INVALID_OBJECT"] }
            errors += validateSourceDescriptor(selected)
        case "selectionConflict":
            errors += exact(object, ["kind", "blocking", "candidateSourceIds", "candidateSetFingerprint"])
            if bool(object["blocking"]) != true { errors.append("CONFLICT_MUST_BLOCK") }
            errors += validateIds(object["candidateSourceIds"], allowEmpty: false)
            if let candidates = object["candidateSourceIds"] as? [Any], candidates.count < 2 { errors.append("SELECTION_TIE_REQUIRED") }
            if !fingerprint(object["candidateSetFingerprint"]) { errors.append("INVALID_FINGERPRINT") }
        case "legacyReconciliationWarning":
            errors += exact(object, ["kind", "blocking", "selected", "legacySourceId"])
            if bool(object["blocking"]) != false { errors.append("WARNING_MUST_NOT_BLOCK") }
            guard let selected = object["selected"] as? [String: Any] else { return errors + ["INVALID_OBJECT"] }
            errors += validateSourceDescriptor(selected)
            guard let legacy = nonblank(object["legacySourceId"]) else { return errors + ["INVALID_ID"] }
            if selected["sourceId"] as? String == legacy { errors.append("SOURCES_MUST_DIFFER") }
        default: errors.append("INVALID_SELECTION_KIND")
        }
        return errors
    }

    private static func validateImportPlan(_ object: [String: Any]) -> [String] {
        var errors = exact(object, [
            "migrationId", "selectedGoalId", "sourceFingerprint", "destinationFingerprint", "candidateSetFingerprint",
            "preserveAggregateVersion", "preserveEventHistory", "immutableCollisionPolicy", "collisionOutcome", "operations",
        ])
        if nonblank(object["migrationId"]) == nil || nonblank(object["selectedGoalId"]) == nil { errors.append("INVALID_ID") }
        if !["sourceFingerprint", "destinationFingerprint", "candidateSetFingerprint"].allSatisfy({ fingerprint(object[$0]) }) {
            errors.append("INVALID_FINGERPRINT")
        }
        if bool(object["preserveAggregateVersion"]) != true || bool(object["preserveEventHistory"]) != true { errors.append("CONTINUITY_REQUIRED") }
        if object["immutableCollisionPolicy"] as? String != "reject" || object["collisionOutcome"] as? String != "atomic_rollback" {
            errors.append("IMMUTABLE_COLLISION_POLICY")
        }
        if strings(object["operations"]) != ["validate", "insert_owned_rows", "write_started_ledger"] { errors.append("INVALID_IMPORT_OPERATIONS") }
        return errors
    }

    private static func validateMigrationSourceConflict(_ object: [String: Any]) -> [String] {
        var errors = exact(object, [
            "migrationId", "selectedGoalId", "completedAt", "completedSourceFingerprint", "observedSourceFingerprint",
            "candidateSetFingerprint", "blocking", "readOnly", "overwriteAllowed",
        ])
        if nonblank(object["migrationId"]) == nil || nonblank(object["selectedGoalId"]) == nil { errors.append("INVALID_ID") }
        if !timestamp(object["completedAt"]) { errors.append("INVALID_TIMESTAMP") }
        if !["completedSourceFingerprint", "observedSourceFingerprint", "candidateSetFingerprint"].allSatisfy({ fingerprint(object[$0]) }) {
            errors.append("INVALID_FINGERPRINT")
        }
        if object["completedSourceFingerprint"] as? String == object["observedSourceFingerprint"] as? String { errors.append("SOURCE_NOT_CHANGED") }
        if bool(object["blocking"]) != true || bool(object["readOnly"]) != true || bool(object["overwriteAllowed"]) != false {
            errors.append("SOURCE_CONFLICT_MUST_BLOCK_READ_ONLY")
        }
        return errors
    }

    private static func validateRedactedError(_ object: [String: Any]) -> [String] {
        var errors = exact(object, ["category", "code", "retryable", "messageKey"])
        if let category = object["category"] as? String, errorCategories.contains(category) {} else { errors.append("INVALID_ERROR_CATEGORY") }
        if nonblank(object["code"]) == nil || nonblank(object["messageKey"]) == nil || bool(object["retryable"]) == nil {
            errors.append("INVALID_REDACTED_ERROR")
        }
        return errors
    }

    private static func validateMigrationLedger(_ object: [String: Any]) -> [String] {
        var errors = exact(object, [
            "schemaVersion", "migrationId", "status", "sourceFingerprint", "destinationFingerprint", "selectedGoalId",
            "candidateSetFingerprint", "ownedRecordIds", "preparedAt", "verifiedAt", "completedAt", "failure", "conflict",
        ])
        version(object["schemaVersion"], &errors)
        if nonblank(object["migrationId"]) == nil || nonblank(object["selectedGoalId"]) == nil { errors.append("INVALID_ID") }
        guard let status = object["status"] as? String, ["started", "completed", "failed", "conflict"].contains(status) else {
            return errors + ["INVALID_LEDGER_STATUS"]
        }
        if !["sourceFingerprint", "destinationFingerprint", "candidateSetFingerprint"].allSatisfy({ fingerprint(object[$0]) }) {
            errors.append("INVALID_FINGERPRINT")
        }
        if !timestamp(object["preparedAt"]) { errors.append("INVALID_TIMESTAMP") }
        errors += validateIds(object["ownedRecordIds"], allowEmpty: status == "failed")
        switch status {
        case "started":
            if !(object["verifiedAt"] is NSNull) || !(object["completedAt"] is NSNull)
                || !(object["failure"] is NSNull) || !(object["conflict"] is NSNull) { errors.append("INVALID_STARTED_FIELDS") }
        case "completed":
            errors += validateCompletedTimes(object)
            if !(object["failure"] is NSNull) || !(object["conflict"] is NSNull) { errors.append("INVALID_COMPLETED_FIELDS") }
        case "failed":
            if !(object["verifiedAt"] is NSNull) || !(object["completedAt"] is NSNull) || !(object["conflict"] is NSNull) {
                errors.append("INVALID_FAILED_FIELDS")
            }
            guard let failure = object["failure"] as? [String: Any] else { return errors + ["INVALID_FAILURE", "INVALID_OBJECT"] }
            let nested = validateRedactedError(failure)
            if !nested.isEmpty { errors += ["INVALID_FAILURE"] + nested }
        case "conflict":
            errors += validateCompletedTimes(object)
            if !(object["failure"] is NSNull) { errors.append("INVALID_CONFLICT_FIELDS") }
            guard let conflict = object["conflict"] as? [String: Any] else { return errors + ["INVALID_SOURCE_CONFLICT", "INVALID_OBJECT"] }
            let nested = validateMigrationSourceConflict(conflict)
            if !nested.isEmpty { errors += ["INVALID_SOURCE_CONFLICT"] + nested }
            if conflict["migrationId"] as? String != object["migrationId"] as? String
                || conflict["selectedGoalId"] as? String != object["selectedGoalId"] as? String
                || conflict["completedAt"] as? String != object["completedAt"] as? String
                || conflict["completedSourceFingerprint"] as? String != object["sourceFingerprint"] as? String
                || conflict["candidateSetFingerprint"] as? String != object["candidateSetFingerprint"] as? String {
                errors.append("CONFLICT_LEDGER_MISMATCH")
            }
        default: break
        }
        return errors
    }

    private static func validateCompletedTimes(_ object: [String: Any]) -> [String] {
        guard timestamp(object["verifiedAt"]), timestamp(object["completedAt"]),
              let prepared = object["preparedAt"] as? String,
              let verified = object["verifiedAt"] as? String,
              let completed = object["completedAt"] as? String else { return ["INVALID_TIMESTAMP"] }
        return prepared <= verified && verified <= completed ? [] : ["INVALID_TIMESTAMP_ORDER"]
    }

    private static func validateBootstrapState(_ object: [String: Any]) -> [String] {
        guard let kind = object["kind"] as? String else { return ["INVALID_BOOTSTRAP_KIND"] }
        var errors: [String] = []
        switch kind {
        case "bootstrapping": errors += exact(object, ["kind"])
        case "swiftdata_ready":
            errors += exact(object, ["kind", "migrationId", "ledgerStatus"])
            if nonblank(object["migrationId"]) == nil { errors.append("INVALID_ID") }
            if object["ledgerStatus"] as? String != "completed" { errors.append("READY_REQUIRES_COMPLETED") }
        case "file_repository_fallback":
            errors += exact(object, ["kind", "selectedGoalId", "retryPending"])
            if nonblank(object["selectedGoalId"]) == nil { errors.append("INVALID_ID") }
            if bool(object["retryPending"]) != true { errors.append("RETRY_PENDING_REQUIRED") }
        case "user_defaults_read_only":
            errors += exact(object, ["kind", "deterministicGoalId"])
            if nonblank(object["deterministicGoalId"]) == nil { errors.append("INVALID_ID") }
        case "read_only_recovery":
            errors += exact(object, ["kind", "reason"])
            if let reason = object["reason"] as? String,
               ["selectionConflict", "integrityConflict", "migrationSourceConflict"].contains(reason) {} else {
                errors.append("INVALID_RECOVERY_REASON")
            }
        case "unavailable":
            errors += exact(object, ["kind", "error"])
            guard let error = object["error"] as? [String: Any] else { return errors + ["INVALID_UNAVAILABLE_ERROR", "INVALID_OBJECT"] }
            let nested = validateRedactedError(error)
            if !nested.isEmpty { errors += ["INVALID_UNAVAILABLE_ERROR"] + nested }
        default: errors.append("INVALID_BOOTSTRAP_KIND")
        }
        return errors
    }

    private static func validateImportReceipt(_ object: [String: Any]) -> [String] {
        guard let kind = object["kind"] as? String else { return ["INVALID_RECEIPT_KIND"] }
        var errors: [String] = []
        switch kind {
        case "prepared":
            errors += exact(object, ["kind", "migrationId", "destinationFingerprint", "ownedRecordIds"])
            if nonblank(object["migrationId"]) == nil { errors.append("INVALID_ID") }
            if !fingerprint(object["destinationFingerprint"]) { errors.append("INVALID_FINGERPRINT") }
            errors += validateIds(object["ownedRecordIds"], allowEmpty: false)
        case "verified":
            errors += exact(object, ["kind", "migrationId", "verifiedFingerprint", "verificationContext"])
            if nonblank(object["migrationId"]) == nil { errors.append("INVALID_ID") }
            if !fingerprint(object["verifiedFingerprint"]) { errors.append("INVALID_FINGERPRINT") }
            if object["verificationContext"] as? String != "fresh_context" { errors.append("FRESH_CONTEXT_REQUIRED") }
        case "completed":
            errors += exact(object, ["kind", "migrationId", "verifiedFingerprint", "completedFingerprint"])
            if nonblank(object["migrationId"]) == nil { errors.append("INVALID_ID") }
            if !fingerprint(object["verifiedFingerprint"]) || !fingerprint(object["completedFingerprint"]) { errors.append("INVALID_FINGERPRINT") }
            if object["verifiedFingerprint"] as? String != object["completedFingerprint"] as? String { errors.append("FINGERPRINT_MISMATCH") }
        case "discarded":
            errors += exact(object, ["kind", "migrationId", "discardedOwnedRecordIds", "retryAllowed"])
            if nonblank(object["migrationId"]) == nil { errors.append("INVALID_ID") }
            errors += validateIds(object["discardedOwnedRecordIds"], allowEmpty: true)
            if bool(object["retryAllowed"]) != true { errors.append("RETRY_MUST_BE_ALLOWED") }
        default: errors.append("INVALID_RECEIPT_KIND")
        }
        return errors
    }

    private static func finish(_ errors: [String]) -> PlanningSwiftDataContractValidation {
        let unique = Array(Set(errors)).sorted()
        return PlanningSwiftDataContractValidation(ok: unique.isEmpty, errors: unique)
    }

    private static func exact(_ object: [String: Any], _ keys: [String]) -> [String] {
        Set(object.keys) == Set(keys) ? [] : ["UNKNOWN_KEYS"]
    }

    private static func version(_ value: Any?, _ errors: inout [String]) {
        if value as? String != schemaVersion { errors.append("UNSUPPORTED_SCHEMA_VERSION") }
    }

    private static func nonblank(_ value: Any?) -> String? {
        guard let string = value as? String, !string.isEmpty,
              string.trimmingCharacters(in: .whitespacesAndNewlines) == string else { return nil }
        return string
    }

    private static func bool(_ value: Any?) -> Bool? {
        guard let value, CFGetTypeID(value as AnyObject) == CFBooleanGetTypeID() else { return nil }
        return value as? Bool
    }

    private static func integer(_ value: Any?) -> Int? {
        guard bool(value) == nil, let number = value as? NSNumber else { return nil }
        let double = number.doubleValue
        guard double.isFinite, double.rounded() == double,
              double >= Double(Int.min), double <= Double(Int.max) else { return nil }
        return Int(double)
    }

    private static func strings(_ value: Any?) -> [String]? {
        guard let values = value as? [Any] else { return nil }
        let result = values.compactMap { $0 as? String }
        return result.count == values.count ? result : nil
    }

    private static func fingerprint(_ value: Any?) -> Bool {
        guard let value = value as? String else { return false }
        return value.range(of: shaPattern, options: .regularExpression) != nil
    }

    private static func timestamp(_ value: Any?) -> Bool {
        guard let value = value as? String,
              value.range(of: isoPattern, options: .regularExpression) != nil else { return false }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = formatter.date(from: value) else { return false }
        return formatter.string(from: date) == value
    }

    private static func validateIds(_ value: Any?, allowEmpty: Bool) -> [String] {
        guard let values = value as? [Any], allowEmpty || !values.isEmpty else { return ["INVALID_ID_ARRAY"] }
        var ids: [String] = []
        for value in values {
            guard let id = nonblank(value) else { return ["INVALID_ID"] }
            ids.append(id)
        }
        if Set(ids).count != ids.count { return ["DUPLICATE_IDS"] }
        return []
    }

    private static func decodeAggregate(_ value: [String: Any]) -> PlanningContractAggregate? {
        guard JSONSerialization.isValidJSONObject(value),
              let data = try? JSONSerialization.data(withJSONObject: value) else { return nil }
        return try? JSONDecoder().decode(PlanningContractAggregate.self, from: data)
    }

    private static func aggregateSchemaValid(_ object: [String: Any]) -> Bool {
        let collectionKeys = [
            "roadmapVersions", "roadmaps", "stages", "quests", "milestones", "steps",
            "positioningSessions", "aiGenerations", "userCorrections", "events", "todayActionLinks",
        ]
        let aggregateKeys = ["id", "schemaVersion", "aggregateVersion", "goal"]
            + collectionKeys + ["processedCommandIds"]
        guard exact(object, aggregateKeys).isEmpty,
              nonemptyString(object["id"]),
              nonemptyString(object["schemaVersion"]),
              let aggregateVersion = integer(object["aggregateVersion"]), aggregateVersion >= 0,
              let goal = object["goal"] as? [String: Any], goalSchemaValid(goal),
              let processedCommandIds = object["processedCommandIds"] as? [Any],
              processedCommandIds.allSatisfy({ nonemptyString($0) }) else { return false }
        for key in collectionKeys {
            guard let records = object[key] as? [Any],
                  records.allSatisfy({ value in
                      guard let record = value as? [String: Any] else { return false }
                      return persistedRecordMetadataValid(record)
                  }) else { return false }
        }
        return true
    }

    private static func goalSchemaValid(_ goal: [String: Any]) -> Bool {
        let keys = [
            "id", "schemaVersion", "entityVersion", "createdAt", "updatedAt", "originalText",
            "normalizedText", "successDefinition", "deadline", "optionalContext", "status",
            "activeRoadmapVersionId",
        ]
        guard exact(goal, keys).isEmpty,
              persistedRecordMetadataValid(goal),
              ["originalText", "normalizedText", "successDefinition", "deadline"]
                .allSatisfy({ nonemptyString(goal[$0]) }),
              goal["optionalContext"] is NSNull || goal["optionalContext"] is String,
              goal["activeRoadmapVersionId"] is NSNull || goal["activeRoadmapVersionId"] is String else { return false }
        return true
    }

    private static func persistedRecordMetadataValid(_ record: [String: Any]) -> Bool {
        nonemptyString(record["id"])
            && nonemptyString(record["schemaVersion"])
            && integer(record["entityVersion"]).map { $0 >= 1 } == true
            && nonemptyString(record["createdAt"])
            && nonemptyString(record["updatedAt"])
    }

    private static func nonemptyString(_ value: Any?) -> Bool {
        guard let value = value as? String else { return false }
        return !value.isEmpty
    }

    private static func basicAggregateValid(_ aggregate: PlanningContractAggregate) -> Bool {
        guard aggregate.schemaVersion == schemaVersion,
              aggregate.aggregateVersion >= 1,
              nonblank(aggregate.id) != nil,
              aggregate.id == aggregate.goal.id,
              aggregate.goal.schemaVersion == schemaVersion,
              aggregate.goal.entityVersion >= 1,
              nonblank(aggregate.goal.normalizedText) != nil,
              aggregate.processedCommandIds.allSatisfy({ nonblank($0) != nil }),
              Set(aggregate.processedCommandIds).count == aggregate.processedCommandIds.count,
              typedEntityMetadataValid(aggregate),
              let dynamicIds = dynamicEntityIDs(aggregate) else { return false }

        var entityIds = [aggregate.goal.id]
        entityIds.append(contentsOf: aggregate.roadmapVersions.map(\.id))
        entityIds.append(contentsOf: aggregate.roadmaps.map(\.id))
        entityIds.append(contentsOf: aggregate.stages.map(\.id))
        entityIds.append(contentsOf: aggregate.quests.map(\.id))
        entityIds.append(contentsOf: aggregate.milestones.map(\.id))
        entityIds.append(contentsOf: aggregate.steps.map(\.id))
        entityIds.append(contentsOf: aggregate.positioningSessions.map(\.id))
        entityIds.append(contentsOf: dynamicIds)
        guard entityIds.allSatisfy({ nonblank($0) != nil }),
              Set(entityIds).count == entityIds.count else { return false }

        let roadmapIds = Set(aggregate.roadmaps.map(\.id))
        let versionIds = Set(aggregate.roadmapVersions.map(\.id))
        let stageIds = Set(aggregate.stages.map(\.id))
        let questIds = Set(aggregate.quests.map(\.id))
        let milestoneIds = Set(aggregate.milestones.map(\.id))
        let stepIds = Set(aggregate.steps.map(\.id))
        if let activeVersionId = aggregate.goal.activeRoadmapVersionId, !versionIds.contains(activeVersionId) { return false }
        if aggregate.roadmaps.contains(where: {
            !versionIds.contains($0.versionId) || ($0.activeStageId.map { !stageIds.contains($0) } ?? false)
        }) { return false }
        if aggregate.stages.contains(where: {
            !roadmapIds.contains($0.roadmapId)
                || ($0.dependencyIds + $0.parallelStageIds).contains(where: { !stageIds.contains($0) })
        }) { return false }
        if aggregate.quests.contains(where: { !versionIds.contains($0.roadmapVersionId) || !stageIds.contains($0.stageId) }) { return false }
        if aggregate.milestones.contains(where: {
            !questIds.contains($0.questId) || $0.dependencyIds.contains(where: { !milestoneIds.contains($0) })
        }) { return false }
        if aggregate.steps.contains(where: { !milestoneIds.contains($0.milestoneId) }) { return false }
        if aggregate.positioningSessions.contains(where: {
            !versionIds.contains($0.roadmapVersionId)
                || ($0.completedStageIds + $0.upcomingStageIds + ($0.currentStageId.map { [$0] } ?? []))
                    .contains(where: { !stageIds.contains($0) })
        }) { return false }
        if aggregate.todayActionLinks.contains(where: { value in
            guard case let .object(link) = value,
                  case let .string(stepId)? = link["stepId"] else { return true }
            return !stepIds.contains(stepId)
        }) { return false }

        if hasCycle(aggregate.stages.map { ($0.id, $0.dependencyIds) })
            || hasCycle(aggregate.milestones.map { ($0.id, $0.dependencyIds) }) { return false }
        if aggregate.roadmaps.contains(where: { roadmap in
            let stages = aggregate.stages.filter { $0.roadmapId == roadmap.id }
            return stages.count < 3 || stages.count > 8 || !contiguous(stages.map(\.order))
        }) { return false }
        if aggregate.quests.contains(where: { quest in
            let milestones = aggregate.milestones.filter { $0.questId == quest.id }
            return (!milestones.isEmpty && !(3...6).contains(milestones.count)) || !contiguous(milestones.map(\.order))
        }) { return false }
        if aggregate.milestones.contains(where: { milestone in
            let steps = aggregate.steps.filter { $0.milestoneId == milestone.id }
            return !contiguous(steps.map(\.order))
                || (!steps.isEmpty && steps.filter(\.isRecommended).count != 1)
        }) { return false }
        if aggregate.roadmaps.filter({ $0.status == .active }).contains(where: { roadmap in
            let current = aggregate.stages.filter { $0.roadmapId == roadmap.id && $0.status == .current }
            return current.count != 1 || roadmap.activeStageId != current.first?.id
        }) { return false }
        let currentQuestStatuses: Set<PlanningQuestStatus> = [.generating, .ready, .active, .blocked]
        return aggregate.quests.filter { currentQuestStatuses.contains($0.status) }.count <= 1
    }

    private static func typedEntityMetadataValid(_ aggregate: PlanningContractAggregate) -> Bool {
        let metadata = aggregate.roadmapVersions.map { ($0.id, $0.schemaVersion, $0.entityVersion) }
            + aggregate.roadmaps.map { ($0.id, $0.schemaVersion, $0.entityVersion) }
            + aggregate.stages.map { ($0.id, $0.schemaVersion, $0.entityVersion) }
            + aggregate.quests.map { ($0.id, $0.schemaVersion, $0.entityVersion) }
            + aggregate.milestones.map { ($0.id, $0.schemaVersion, $0.entityVersion) }
            + aggregate.steps.map { ($0.id, $0.schemaVersion, $0.entityVersion) }
            + aggregate.positioningSessions.map { ($0.id, $0.schemaVersion, $0.entityVersion) }
        return metadata.allSatisfy { nonblank($0.0) != nil && $0.1 == schemaVersion && $0.2 >= 1 }
    }

    private static func dynamicEntityIDs(_ aggregate: PlanningContractAggregate) -> [String]? {
        var ids: [String] = []
        for value in aggregate.aiGenerations + aggregate.userCorrections + aggregate.events + aggregate.todayActionLinks {
            guard case let .object(object) = value,
                  case let .string(id)? = object["id"],
                  nonblank(id) != nil else { return nil }
            ids.append(id)
        }
        return ids
    }

    private static func contiguous(_ values: [Int]) -> Bool {
        values.isEmpty || values.sorted() == Array(1...values.count)
    }

    private static func hasCycle(_ nodes: [(String, [String])]) -> Bool {
        let graph = Dictionary(nodes, uniquingKeysWith: { first, _ in first })
        var visiting = Set<String>()
        var visited = Set<String>()
        func visit(_ id: String) -> Bool {
            if visiting.contains(id) { return true }
            if visited.contains(id) { return false }
            visiting.insert(id)
            for dependency in graph[id] ?? [] where graph[dependency] != nil {
                if visit(dependency) { return true }
            }
            visiting.remove(id)
            visited.insert(id)
            return false
        }
        return graph.keys.contains(where: visit)
    }

    private static func nonblank(_ value: String) -> String? {
        nonblank(value as Any)
    }

    private static func jsonScalarEqual(_ left: Any?, _ right: Any) -> Bool {
        if left is NSNull, right is NSNull { return true }
        if let left = integer(left), let right = integer(right) { return left == right }
        return left as? String == right as? String
    }

    private static func eventAggregateVersion(_ value: PlanningJSONValue) -> Int? {
        guard case let .object(object) = value,
              case let .number(raw)? = object["aggregateVersion"],
              raw.isFinite, raw.rounded() == raw else { return nil }
        return Int(raw)
    }

    private static func quote(_ value: String) -> String {
        guard let data = try? JSONSerialization.data(withJSONObject: [value], options: [.withoutEscapingSlashes]),
              let array = String(data: data, encoding: .utf8) else { return "\"\"" }
        return String(array.dropFirst().dropLast())
    }
}
