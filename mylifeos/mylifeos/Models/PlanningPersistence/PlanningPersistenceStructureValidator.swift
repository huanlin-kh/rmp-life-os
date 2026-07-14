import Foundation

nonisolated enum PlanningPersistenceStructureValidator {
    private static let errors = PlanningPersistenceKnowledge.errorCodes
    private static let warnings = PlanningPersistenceKnowledge.warningCodes
    private static let goals: Set<String> = ["draft", "analyzing", "ready_for_positioning", "active", "paused", "completed"]
    private static let heads: Set<String> = ["storageFormatVersion", "goalId", "aggregateVersion", "commitDirectory", "commitHash"]
    private static let metadata: Set<String> = ["storageFormatVersion", "schemaVersion", "goalId", "aggregateVersion", "parentAggregateVersion", "parentCommitHash", "aggregateHash", "eventDeltaHash", "eventVersionStart", "eventVersionEnd", "normalizedText", "goalStatus", "updatedAt", "committedAt", "commitHash"]
    private static let entries: Set<String> = ["goalId", "aggregateVersion", "commitDirectory", "commitHash", "normalizedText", "goalStatus", "updatedAt"]
    private static let contexts: Set<String> = ["goalId", "artifactId", "expectedVersion", "actualVersion", "recoveredFromVersion"]

    static func isValid(_ value: Any) -> Bool {
        guard let root = object(value), exact(root, ["fixtureVersion", "caseId", "scenario", "expected", "documents", "evidence"]),
              integer(root["fixtureVersion"], minimum: 1) == 1, nonempty(root["caseId"]), root["scenario"] is String,
              let expected = object(root["expected"]), expectedValue(expected),
              let documents = object(root["documents"]), documentsValue(documents),
              let evidence = object(root["evidence"]), evidenceValue(evidence),
              let data = try? JSONSerialization.data(withJSONObject: value),
              (try? JSONDecoder().decode(PlanningPersistenceFixtureEnvelope.self, from: data)) != nil else { return false }
        return true
    }

    static func isoDate(_ value: String) -> Date? {
        guard value.range(of: "^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}(\\.[0-9]{3})?Z$", options: .regularExpression) != nil else { return nil }
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = value.contains(".") ? [.withInternetDateTime, .withFractionalSeconds] : [.withInternetDateTime]
        guard let date = formatter.date(from: value) else { return nil }
        let calendar = Calendar(identifier: .gregorian)
        let zone = TimeZone(secondsFromGMT: 0)!
        var utc = calendar
        utc.timeZone = zone
        let components = utc.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        let pattern = try? NSRegularExpression(pattern: "([0-9]{4})-([0-9]{2})-([0-9]{2})T([0-9]{2}):([0-9]{2}):([0-9]{2})(?:\\.([0-9]{3}))?Z")
        let match = pattern?.firstMatch(in: value, range: NSRange(value.startIndex..., in: value))
        func number(_ group: Int) -> Int? {
            guard let range = match?.range(at: group), range.location != NSNotFound, let swift = Range(range, in: value) else { return nil }
            return Int(value[swift])
        }
        guard components.year == number(1), components.month == number(2), components.day == number(3), components.hour == number(4), components.minute == number(5), components.second == number(6) else { return nil }
        return date
    }

    static func isStorageFormatVersion(_ value: Any?) -> Bool {
        integer(value, minimum: 1) == 1
    }

    private static func expectedValue(_ value: [String: Any]) -> Bool {
        guard subset(value, ["valid", "code"], required: ["valid"]), let valid = boolean(value["valid"]) else { return false }
        if valid { return value["code"] == nil }
        return (value["code"] as? String).map(errors.contains) ?? false
    }

    private static func evidenceValue(_ value: [String: Any]) -> Bool {
        guard exact(value, ["storedVersion", "eventVersions", "recoverySelectedVersion", "createdEmptyReplacement"]),
              nullableInteger(value["storedVersion"], minimum: 0),
              nullableInteger(value["recoverySelectedVersion"], minimum: 1), boolean(value["createdEmptyReplacement"]) != nil,
              let events = value["eventVersions"] as? [Any] else { return false }
        return events.allSatisfy { integer($0, minimum: 1) != nil }
    }

    private static func documentsValue(_ value: [String: Any]) -> Bool {
        let allowed: Set<String> = ["head", "metadata", "index", "saveRequest", "commitPlan", "receipt", "loadResult", "recoveryResult", "error"]
        guard Set(value.keys).isSubset(of: allowed) else { return false }
        for (key, raw) in value {
            guard let document = object(raw) else { return false }
            switch key {
            case "head": if !head(document) { return false }
            case "metadata": if !metadataValue(document) { return false }
            case "index": if !index(document) { return false }
            case "saveRequest": if !save(document) { return false }
            case "commitPlan": if !plan(document) { return false }
            case "receipt": if !receipt(document) { return false }
            case "loadResult": if !load(document) { return false }
            case "recoveryResult": if !recovery(document) { return false }
            case "error": if !notice(document, codes: errors) { return false }
            default: return false
            }
        }
        return true
    }

    private static func head(_ value: [String: Any]) -> Bool {
        exact(value, heads) && integer(value["storageFormatVersion"], minimum: 1) == 1 && nonempty(value["goalId"])
            && integer(value["aggregateVersion"], minimum: 1) != nil && regex(value["commitDirectory"], "^v[0-9]{8}$") && hash(value["commitHash"])
    }

    private static func metadataValue(_ value: [String: Any]) -> Bool {
        exact(value, metadata) && integer(value["storageFormatVersion"], minimum: 1) == 1 && nonempty(value["schemaVersion"])
            && nonempty(value["goalId"]) && integer(value["aggregateVersion"], minimum: 1) != nil
            && nullableInteger(value["parentAggregateVersion"], minimum: 1) && nullableHash(value["parentCommitHash"])
            && hash(value["aggregateHash"]) && hash(value["eventDeltaHash"]) && integer(value["eventVersionStart"], minimum: 1) != nil
            && integer(value["eventVersionEnd"], minimum: 1) != nil && nonempty(value["normalizedText"])
            && (value["goalStatus"] as? String).map(goals.contains) == true && validDate(value["updatedAt"])
            && validDate(value["committedAt"]) && hash(value["commitHash"])
    }

    private static func entry(_ value: [String: Any]) -> Bool {
        exact(value, entries) && nonempty(value["goalId"]) && integer(value["aggregateVersion"], minimum: 1) != nil
            && regex(value["commitDirectory"], "^v[0-9]{8}$") && hash(value["commitHash"]) && nonempty(value["normalizedText"])
            && (value["goalStatus"] as? String).map(goals.contains) == true && validDate(value["updatedAt"])
    }

    private static func index(_ value: [String: Any]) -> Bool {
        exact(value, ["storageFormatVersion", "entries"]) && integer(value["storageFormatVersion"], minimum: 1) == 1
            && ((value["entries"] as? [[String: Any]])?.allSatisfy(entry) ?? false)
    }

    private static func save(_ value: [String: Any]) -> Bool {
        exact(value, ["aggregate", "expectedStoredVersion", "savedAt"]) && aggregate(value["aggregate"])
            && integer(value["expectedStoredVersion"], minimum: 0) != nil && validDate(value["savedAt"])
    }

    private static func plan(_ value: [String: Any]) -> Bool {
        let keys: Set<String> = ["storageFormatVersion", "goalId", "targetAggregateVersion", "parentAggregateVersion", "parentCommitHash", "aggregateHash", "eventDeltaHash", "eventVersionStart", "eventVersionEnd", "metadata", "head", "artifacts", "indexEntry"]
        let artifactKeys: Set<String> = ["commitDirectory", "aggregate", "events", "metadata", "primaryHead", "backupHead", "index", "backupIndex"]
        guard exact(value, keys), integer(value["storageFormatVersion"], minimum: 1) == 1, nonempty(value["goalId"]),
              integer(value["targetAggregateVersion"], minimum: 1) != nil, nullableInteger(value["parentAggregateVersion"], minimum: 1),
              nullableHash(value["parentCommitHash"]), hash(value["aggregateHash"]), hash(value["eventDeltaHash"]),
              integer(value["eventVersionStart"], minimum: 1) != nil, integer(value["eventVersionEnd"], minimum: 1) != nil,
              let meta = object(value["metadata"]), metadataValue(meta), let descriptor = object(value["head"]), head(descriptor),
              let artifacts = object(value["artifacts"]), exact(artifacts, artifactKeys), artifacts.values.allSatisfy(nonempty),
              let summary = object(value["indexEntry"]), entry(summary) else { return false }
        return true
    }

    private static func receipt(_ value: [String: Any]) -> Bool {
        exact(value, ["goalId", "storedVersion", "commitHash", "committedAt", "warnings"]) && nonempty(value["goalId"])
            && integer(value["storedVersion"], minimum: 1) != nil && hash(value["commitHash"]) && validDate(value["committedAt"]) && warningList(value["warnings"])
    }

    private static func load(_ value: [String: Any]) -> Bool {
        exact(value, ["aggregate", "source", "recoveredFromVersion", "warnings"]) && aggregate(value["aggregate"])
            && ["primary", "recovered"].contains(value["source"] as? String ?? "")
            && nullableInteger(value["recoveredFromVersion"], minimum: 1) && warningList(value["warnings"])
    }

    private static func recovery(_ value: [String: Any]) -> Bool {
        exact(value, ["goalId", "restoredVersion", "quarantinedArtifactIds", "indexRebuilt", "warnings"]) && nonempty(value["goalId"])
            && integer(value["restoredVersion"], minimum: 1) != nil && ((value["quarantinedArtifactIds"] as? [Any])?.allSatisfy(nonempty) ?? false)
            && boolean(value["indexRebuilt"]) != nil && warningList(value["warnings"])
    }

    private static func aggregate(_ raw: Any?) -> Bool {
        let keys: Set<String> = ["id", "schemaVersion", "aggregateVersion", "goal", "roadmapVersions", "roadmaps", "stages", "quests", "milestones", "steps", "positioningSessions", "aiGenerations", "userCorrections", "events", "todayActionLinks", "processedCommandIds"]
        let goalKeys: Set<String> = ["id", "schemaVersion", "entityVersion", "createdAt", "updatedAt", "originalText", "normalizedText", "successDefinition", "deadline", "optionalContext", "status", "activeRoadmapVersionId"]
        guard let value = object(raw), exact(value, keys), nonempty(value["id"]), nonempty(value["schemaVersion"]), integer(value["aggregateVersion"], minimum: 0) != nil,
              let goal = object(value["goal"]), exact(goal, goalKeys), ["id", "schemaVersion", "createdAt", "updatedAt", "originalText", "normalizedText", "successDefinition", "deadline"].allSatisfy({ nonempty(goal[$0]) }),
              integer(goal["entityVersion"], minimum: 1) != nil, (goal["goalStatus"] == nil), (goal["status"] as? String).map(goals.contains) == true,
              value["processedCommandIds"] as? [String] != nil, (value["processedCommandIds"] as? [String])?.allSatisfy({ !$0.isEmpty }) == true else { return false }
        for key in ["roadmapVersions", "roadmaps", "stages", "quests", "milestones", "steps", "positioningSessions", "aiGenerations", "userCorrections", "events", "todayActionLinks"] {
            guard let items = value[key] as? [Any], items.allSatisfy(persistedRecord) else { return false }
        }
        return true
    }

    private static func persistedRecord(_ raw: Any) -> Bool {
        guard let value = object(raw) else { return false }
        return ["id", "schemaVersion", "createdAt", "updatedAt"].allSatisfy { nonempty(value[$0]) } && integer(value["entityVersion"], minimum: 1) != nil
    }

    private static func warningList(_ raw: Any?) -> Bool { (raw as? [[String: Any]])?.allSatisfy { notice($0, codes: warnings) } ?? false }
    private static func notice(_ value: [String: Any], codes: Set<String>) -> Bool {
        guard exact(value, ["code", "context"]), (value["code"] as? String).map(codes.contains) == true else { return false }
        if value["context"] is NSNull { return true }
        guard let context = object(value["context"]), Set(context.keys).isSubset(of: contexts) else { return false }
        for (key, raw) in context {
            if key == "goalId" || key == "artifactId" { if !nonempty(raw) { return false } }
            else if integer(raw, minimum: key == "recoveredFromVersion" ? 1 : 0) == nil { return false }
        }
        return true
    }

    private static func object(_ value: Any?) -> [String: Any]? { value as? [String: Any] }
    private static func exact(_ value: [String: Any], _ keys: Set<String>) -> Bool { Set(value.keys) == keys }
    private static func subset(_ value: [String: Any], _ allowed: Set<String>, required: Set<String>) -> Bool { Set(value.keys).isSubset(of: allowed) && required.isSubset(of: Set(value.keys)) }
    private static func nonempty(_ value: Any?) -> Bool { (value as? String).map { !$0.isEmpty } ?? false }
    private static func integer(_ value: Any?, minimum: Int) -> Int? {
        guard let number = value as? NSNumber, String(cString: number.objCType) != "c", number.doubleValue.rounded() == number.doubleValue, number.intValue >= minimum else { return nil }
        return number.intValue
    }
    private static func boolean(_ value: Any?) -> Bool? {
        guard let number = value as? NSNumber, String(cString: number.objCType) == "c" else { return nil }
        return number.boolValue
    }
    private static func nullableInteger(_ value: Any?, minimum: Int) -> Bool { value is NSNull || integer(value, minimum: minimum) != nil }
    private static func regex(_ value: Any?, _ pattern: String) -> Bool { (value as? String)?.range(of: pattern, options: .regularExpression) != nil }
    private static func hash(_ value: Any?) -> Bool { regex(value, PlanningPersistenceKnowledge.sha256Pattern) }
    private static func nullableHash(_ value: Any?) -> Bool { value is NSNull || hash(value) }
    private static func validDate(_ value: Any?) -> Bool { (value as? String).flatMap(isoDate) != nil }
}
