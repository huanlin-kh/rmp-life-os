import Foundation

nonisolated enum PlanningPersistenceFixtureScenario: String, Codable {
    case firstCommit = "first_commit", sequentialCommit = "sequential_commit"
    case twoGoalSortedIndex = "two_goal_sorted_index", recoveredLoad = "recovered_load"
    case versionConflictError = "version_conflict_error", unsafePath = "unsafe_path"
    case goalMismatch = "goal_mismatch", versionGap = "version_gap"
    case malformedHash = "malformed_hash", eventGap = "event_gap"
    case unsupportedFormat = "unsupported_format", absolutePublicPath = "absolute_public_path"
    case duplicateIndexGoal = "duplicate_index_goal", unsortedIndex = "unsorted_index"
    case silentResetRecovery = "silent_reset_recovery"
}

nonisolated struct PlanningPersistenceFixtureExpected: Codable {
    let valid: Bool
    let code: PlanningPersistenceErrorCode?
}

nonisolated struct PlanningPersistenceFixtureDocuments: Codable {
    let head: PlanningPersistenceHead?
    let metadata: PlanningPersistenceMetadata?
    let index: PlanningPersistenceIndex?
    let saveRequest: PlanningSaveRequest?
    let commitPlan: PlanningCommitPlan?
    let receipt: PlanningCommitReceipt?
    let loadResult: PlanningLoadResult?
    let recoveryResult: PlanningRecoveryResult?
    let error: PlanningPersistenceError?
}

nonisolated struct PlanningPersistenceFixtureEvidence: Codable {
    let storedVersion: Int?
    let eventVersions: [Int]
    let recoverySelectedVersion: Int?
    let createdEmptyReplacement: Bool
}

nonisolated struct PlanningPersistenceFixtureEnvelope: Codable {
    let fixtureVersion: Int
    let caseId: String
    let scenario: PlanningPersistenceFixtureScenario
    let expected: PlanningPersistenceFixtureExpected
    let documents: PlanningPersistenceFixtureDocuments
    let evidence: PlanningPersistenceFixtureEvidence
}

nonisolated enum PlanningPersistenceFixtureValidator {
    static func validationCode(for value: Any) -> String? {
        if containsUnsupportedFormat(value) { return "UNSUPPORTED_SCHEMA_VERSION" }
        if containsMalformedHash(value) { return "INTEGRITY_MISMATCH" }
        if containsUnsafeArtifact(value) { return "ENCODING_FAILED" }
        guard PlanningPersistenceStructureValidator.isValid(value),
              let fixture = value as? [String: Any],
              let documents = fixture["documents"] as? [String: Any],
              let evidence = fixture["evidence"] as? [String: Any] else { return "AGGREGATE_INVALID" }
        if collectGoalIds(documents).count > 1 { return "AGGREGATE_INVALID" }

        let metadataCandidates = [
            documents["metadata"] as? [String: Any],
            (documents["commitPlan"] as? [String: Any])?["metadata"] as? [String: Any],
        ].compactMap { $0 }
        for metadata in metadataCandidates {
            let versions = evidence["eventVersions"] as? [Int] ?? []
            if !validEventRange(metadata, versions: versions) { return "EVENT_SEQUENCE_INVALID" }
            if !validVersionChain(metadata, storedVersion: evidence["storedVersion"] as? Int) { return "VERSION_CONFLICT" }
        }
        if let index = documents["index"] as? [String: Any], !validIndex(index) { return "AGGREGATE_INVALID" }
        if let plan = documents["commitPlan"] as? [String: Any], let code = validatePlan(plan) { return code }
        if let load = documents["loadResult"] as? [String: Any] {
            let source = load["source"] as? String
            let recovered = load["recoveredFromVersion"] as? Int
            if source == "primary" && recovered != nil { return "STORE_CORRUPTED" }
            if source == "recovered" {
                guard let recovered,
                      recovered == evidence["recoverySelectedVersion"] as? Int,
                      hasRecoveryWarning(load["warnings"] as? [[String: Any]] ?? []) else { return "STORE_CORRUPTED" }
            }
        }
        if evidence["createdEmptyReplacement"] as? Bool == true { return "STORE_CORRUPTED" }
        if let recovery = documents["recoveryResult"] as? [String: Any] {
            guard recovery["restoredVersion"] as? Int == evidence["recoverySelectedVersion"] as? Int else { return "STORE_CORRUPTED" }
            let artifacts = recovery["quarantinedArtifactIds"] as? [String] ?? []
            if !artifacts.allSatisfy(isCanonicalRelativeIdentifier) { return "ENCODING_FAILED" }
        }
        return nil
    }

    private static func validEventRange(_ metadata: [String: Any], versions: [Int]) -> Bool {
        guard let start = metadata["eventVersionStart"] as? Int,
              let end = metadata["eventVersionEnd"] as? Int,
              let aggregate = metadata["aggregateVersion"] as? Int,
              start > 0, end > 0, start <= end, !versions.isEmpty,
              versions.first == start, versions.last == end, end == aggregate else { return false }
        return zip(versions, versions.dropFirst()).allSatisfy { $1 == $0 + 1 }
    }

    private static func validVersionChain(_ metadata: [String: Any], storedVersion: Int?) -> Bool {
        guard let aggregate = metadata["aggregateVersion"] as? Int else { return false }
        let parentVersion = metadata["parentAggregateVersion"] as? Int
        let parentHash = metadata["parentCommitHash"] as? String
        if (parentVersion == nil) != (parentHash == nil) { return false }
        if let storedVersion { return parentVersion == storedVersion && aggregate == storedVersion + 1 }
        return aggregate == 1 && parentVersion == nil
    }

    private static func validatePlan(_ plan: [String: Any]) -> String? {
        guard let target = plan["targetAggregateVersion"] as? Int,
              let goal = plan["goalId"] as? String,
              let metadata = plan["metadata"] as? [String: Any],
              let head = plan["head"] as? [String: Any],
              let entry = plan["indexEntry"] as? [String: Any],
              let artifacts = plan["artifacts"] as? [String: Any] else { return "AGGREGATE_INVALID" }
        if [metadata["goalId"] as? String, head["goalId"] as? String, entry["goalId"] as? String].contains(where: { $0 != Optional(goal) }) { return "AGGREGATE_INVALID" }
        for key in ["normalizedText", "goalStatus", "updatedAt"] where !jsonEqual(metadata[key], entry[key]) { return "AGGREGATE_INVALID" }
        if metadata["aggregateVersion"] as? Int != target || head["aggregateVersion"] as? Int != target || entry["aggregateVersion"] as? Int != target { return "VERSION_CONFLICT" }
        for key in ["parentAggregateVersion", "parentCommitHash", "aggregateHash", "eventDeltaHash", "eventVersionStart", "eventVersionEnd"] where !jsonEqual(plan[key], metadata[key]) {
            return key.contains("Hash") && !key.hasPrefix("parent") ? "INTEGRITY_MISMATCH" : "VERSION_CONFLICT"
        }
        guard let commitHash = metadata["commitHash"] as? String,
              head["commitHash"] as? String == commitHash,
              entry["commitHash"] as? String == commitHash else { return "INTEGRITY_MISMATCH" }
        let directory = String(format: "v%08d", target)
        guard head["commitDirectory"] as? String == directory, entry["commitDirectory"] as? String == directory else { return "VERSION_CONFLICT" }
        let prefix = "commits/\(directory)"
        let expected = ["commitDirectory": prefix, "aggregate": "\(prefix)/aggregate.json", "events": "\(prefix)/events.jsonl", "metadata": "\(prefix)/metadata.json", "primaryHead": "HEAD.json", "backupHead": "HEAD.backup.json", "index": "index.json", "backupIndex": "index.backup.json"]
        return expected.allSatisfy { artifacts[$0.key] as? String == $0.value } ? nil : "ENCODING_FAILED"
    }

    private static func validIndex(_ index: [String: Any]) -> Bool {
        guard let entries = index["entries"] as? [[String: Any]] else { return false }
        var seen = Set<String>()
        for (offset, entry) in entries.enumerated() {
            guard let goal = entry["goalId"] as? String, seen.insert(goal).inserted else { return false }
            if offset > 0 {
                guard let priorValue = entries[offset - 1]["updatedAt"] as? String,
                      let value = entry["updatedAt"] as? String,
                      let priorDate = PlanningPersistenceStructureValidator.isoDate(priorValue), let date = PlanningPersistenceStructureValidator.isoDate(value) else { return false }
                if priorDate < date || (priorDate == date && (entries[offset - 1]["goalId"] as? String ?? "") > goal) { return false }
            }
        }
        return true
    }

    private static func hasRecoveryWarning(_ warnings: [[String: Any]]) -> Bool {
        warnings.contains { warning in
            let code = warning["code"] as? String
            return code == "RECOVERED_FROM_BACKUP_HEAD" || code == "RECOVERED_FROM_HISTORICAL_COMMIT"
        }
    }

    private static func collectGoalIds(_ value: Any) -> Set<String> {
        guard let object = value as? [String: Any] else { return [] }
        var result = Set<String>()
        for key in ["head", "metadata", "commitPlan", "receipt", "recoveryResult", "error"] {
            if let document = object[key] as? [String: Any], let goal = document["goalId"] as? String { result.insert(goal) }
            if key == "error", let document = object[key] as? [String: Any], let context = document["context"] as? [String: Any], let goal = context["goalId"] as? String { result.insert(goal) }
        }
        for key in ["saveRequest", "loadResult"] {
            guard let document = object[key] as? [String: Any], let aggregate = document["aggregate"] as? [String: Any] else { continue }
            if let id = aggregate["id"] as? String { result.insert(id) }
            if let goal = aggregate["goal"] as? [String: Any], let id = goal["id"] as? String { result.insert(id) }
        }
        return result
    }


    private static func containsUnsupportedFormat(_ value: Any) -> Bool {
        if let array = value as? [Any] { return array.contains(where: containsUnsupportedFormat) }
        guard let object = value as? [String: Any] else { return false }
        if object.keys.contains("storageFormatVersion"), !PlanningPersistenceStructureValidator.isStorageFormatVersion(object["storageFormatVersion"]) { return true }
        if let version = object["schemaVersion"] as? String, version != PlanningPersistenceKnowledge.schemaVersion { return true }
        return object.values.contains(where: containsUnsupportedFormat)
    }

    private static func containsMalformedHash(_ value: Any) -> Bool {
        if let array = value as? [Any] { return array.contains(where: containsMalformedHash) }
        guard let object = value as? [String: Any] else { return false }
        for (key, nested) in object {
            if key.lowercased().hasSuffix("hash"), !(nested is NSNull) {
                guard let hash = nested as? String, hash.range(of: PlanningPersistenceKnowledge.sha256Pattern, options: .regularExpression) != nil else { return true }
            }
            if containsMalformedHash(nested) { return true }
        }
        return false
    }

    private static func containsUnsafeArtifact(_ value: Any) -> Bool {
        if let array = value as? [Any] { return array.contains(where: containsUnsafeArtifact) }
        guard let object = value as? [String: Any] else { return false }
        let artifactKeys: Set<String> = ["artifactId", "commitDirectory", "aggregate", "events", "metadata", "primaryHead", "backupHead", "index", "backupIndex"]
        let forbiddenKeys: Set<String> = ["absolutePath", "underlyingError", "rawContents", "rawBytes", "message"]
        for (key, nested) in object {
            if forbiddenKeys.contains(key) { return true }
            if artifactKeys.contains(key), let artifact = nested as? String, !isCanonicalRelativeIdentifier(artifact) { return true }
            if containsUnsafeArtifact(nested) { return true }
        }
        return false
    }

    private static func isCanonicalRelativeIdentifier(_ value: String) -> Bool {
        if value.hasPrefix("/") || value.contains("\\") || value.split(separator: "/", omittingEmptySubsequences: false).contains(where: { $0.isEmpty || $0 == "." || $0 == ".." }) { return false }
        if ["HEAD.json", "HEAD.backup.json", "index.json", "index.backup.json"].contains(value) { return true }
        if value.range(of: PlanningPersistenceKnowledge.commitDirectoryPattern, options: .regularExpression) != nil { return true }
        return value.range(of: "^commits/v[0-9]{8}(/(aggregate\\.json|events\\.jsonl|metadata\\.json))?$", options: .regularExpression) != nil
            || value.range(of: "^quarantine/[A-Za-z0-9_~.-]+(/[A-Za-z0-9_~.-]+)*$", options: .regularExpression) != nil
    }

    private static func jsonEqual(_ lhs: Any?, _ rhs: Any?) -> Bool {
        switch (lhs, rhs) {
        case (nil, nil), (_ as NSNull, _ as NSNull): return true
        case let (left as NSObject, right as NSObject): return left == right
        default: return false
        }
    }
}
