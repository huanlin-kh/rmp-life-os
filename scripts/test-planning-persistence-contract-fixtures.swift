import Foundation

@main
enum PlanningPersistenceContractFixtureMain {
    static func main() throws {
        let root = CommandLine.arguments.dropFirst().first ?? "tests/fixtures/planning-persistence"
        var validPassed = 0
        var invalidRejected = 0
        var failures: [String] = []
        for group in ["valid", "invalid"] {
            let folder = URL(fileURLWithPath: root).appendingPathComponent(group)
            let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
                .filter { $0.pathExtension == "json" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
            for file in files {
                let value = try JSONSerialization.jsonObject(with: Data(contentsOf: file))
                guard let fixture = value as? [String: Any], let expected = fixture["expected"] as? [String: Any], let valid = expected["valid"] as? Bool else {
                    failures.append("\(group)/\(file.lastPathComponent): malformed envelope")
                    continue
                }
                let actualCode = PlanningPersistenceFixtureValidator.validationCode(for: value)
                if valid && actualCode == nil { validPassed += 1 }
                else if !valid, actualCode == expected["code"] as? String { invalidRejected += 1 }
                else { failures.append("\(group)/\(file.lastPathComponent): expected \(String(describing: expected["code"])) got \(String(describing: actualCode))") }
            }
        }
        let firstCommit = try fixture(root: root, group: "valid", file: "first-commit.json")
        let missingScenario = firstCommit
        missingScenario.removeObject(forKey: "scenario")
        requireRejected(missingScenario, code: "AGGREGATE_INVALID", probe: "missing scenario", failures: &failures)

        let missingHeadHash = firstCommit
        ((missingHeadHash["documents"] as? NSMutableDictionary)?["head"] as? NSMutableDictionary)?.removeObject(forKey: "commitHash")
        requireRejected(missingHeadHash, code: "AGGREGATE_INVALID", probe: "missing head commitHash", failures: &failures)

        let recoveredLoad = try fixture(root: root, group: "valid", file: "recovered-load.json")
        let loadGoalMismatch = recoveredLoad
        let loadDocuments = loadGoalMismatch["documents"] as? NSMutableDictionary
        let loadResult = loadDocuments?["loadResult"] as? NSMutableDictionary
        let loadAggregate = loadResult?["aggregate"] as? NSMutableDictionary
        (loadAggregate?["goal"] as? NSMutableDictionary)?["id"] = "goal-b"
        requireRejected(loadGoalMismatch, code: "AGGREGATE_INVALID", probe: "load aggregate Goal mismatch", failures: &failures)

        let saveGoalMismatch = try fixture(root: root, group: "valid", file: "recovered-load.json")
        let saveDocuments = saveGoalMismatch["documents"] as? NSMutableDictionary
        let saveAggregate = (saveDocuments?["loadResult"] as? NSMutableDictionary)?["aggregate"] as? NSMutableDictionary
        let copiedAggregate = try mutableDictionary(from: saveAggregate ?? [:])
        (copiedAggregate["goal"] as? NSMutableDictionary)?["id"] = "goal-b"
        saveDocuments?["saveRequest"] = NSMutableDictionary(dictionary: ["aggregate": copiedAggregate, "expectedStoredVersion": 0, "savedAt": "2026-07-13T03:00:00.000Z"])
        requireRejected(saveGoalMismatch, code: "AGGREGATE_INVALID", probe: "save aggregate Goal mismatch", failures: &failures)

        let subsecondUnsorted = try fixture(root: root, group: "valid", file: "two-goal-sorted-index.json")
        let index = (subsecondUnsorted["documents"] as? NSMutableDictionary)?["index"] as? NSMutableDictionary
        let entries = index?["entries"] as? NSMutableArray
        (entries?[0] as? NSMutableDictionary)?["updatedAt"] = "2026-07-13T03:00:00Z"
        (entries?[1] as? NSMutableDictionary)?["updatedAt"] = "2026-07-13T03:00:00.100Z"
        requireRejected(subsecondUnsorted, code: "AGGREGATE_INVALID", probe: "subsecond index ordering", failures: &failures)

        try probe(root, "sequential-commit.json", "receipt storedVersion bound", "AGGREGATE_INVALID", &failures) { dictionary(documents($0)["receipt"])?["storedVersion"] = 0 }
        try probe(root, "sequential-commit.json", "offset committedAt", "AGGREGATE_INVALID", &failures) { dictionary(documents($0)["receipt"])?["committedAt"] = "2026-07-13T10:00:00+08:00" }
        try probe(root, "sequential-commit.json", "invalid calendar date", "AGGREGATE_INVALID", &failures) { dictionary(documents($0)["receipt"])?["committedAt"] = "2026-02-30T00:00:00Z" }
        try probe(root, "first-commit.json", "present document null", "AGGREGATE_INVALID", &failures) { documents($0)["head"] = NSNull() }
        try probe(root, "first-commit.json", "empty goalId", "AGGREGATE_INVALID", &failures) { dictionary(documents($0)["head"])?["goalId"] = "" }
        try probe(root, "first-commit.json", "empty normalizedText", "AGGREGATE_INVALID", &failures) { dictionary(documents($0)["metadata"])?["normalizedText"] = "" }
        try probe(root, "first-commit.json", "extra production key", "AGGREGATE_INVALID", &failures) { dictionary(documents($0)["head"])?["extra"] = true }
        try probe(root, "first-commit.json", "plan summary normalizedText", "AGGREGATE_INVALID", &failures) { planEntry($0)["normalizedText"] = "Other" }
        try probe(root, "first-commit.json", "plan summary goalStatus", "AGGREGATE_INVALID", &failures) { planEntry($0)["goalStatus"] = "paused" }
        try probe(root, "first-commit.json", "plan summary updatedAt", "AGGREGATE_INVALID", &failures) { planEntry($0)["updatedAt"] = "2026-07-13T01:00:00.100Z" }
        try probe(root, "first-commit.json", "empty event evidence", "EVENT_SEQUENCE_INVALID", &failures) { ($0["evidence"] as? NSMutableDictionary)?["eventVersions"] = [] }
        try probe(root, "first-commit.json", "event range inverted", "EVENT_SEQUENCE_INVALID", &failures) { dictionary(documents($0)["metadata"])?["eventVersionStart"] = 2 }
        try probe(root, "first-commit.json", "event end not aggregate", "EVENT_SEQUENCE_INVALID", &failures) { dictionary(documents($0)["metadata"])?["eventVersionEnd"] = 2 }
        for artifact in ["quarantine/%2e%2e/private", "quarantine/%2F", "quarantine/%aa"] {
            try probe(root, "recovered-load.json", "percent artifact \(artifact)", "ENCODING_FAILED", &failures) {
                documents($0)["recoveryResult"] = NSMutableDictionary(dictionary: ["goalId": "goal-a", "restoredVersion": 2, "quarantinedArtifactIds": [artifact], "indexRebuilt": false, "warnings": []])
            }
        }
        try probe(root, "first-commit.json", "all metadata candidates", "EVENT_SEQUENCE_INVALID", &failures) {
            let plan = dictionary(documents($0)["commitPlan"])
            let metadata = dictionary(plan?["metadata"])
            metadata?["eventVersionStart"] = 2
            metadata?["eventVersionEnd"] = 2
            plan?["eventVersionStart"] = 2
            plan?["eventVersionEnd"] = 2
        }
        for (name, scalar): (String, Any) in [("string", "1"), ("bool", true), ("null", NSNull()), ("integer", 2)] {
            try probe(root, "first-commit.json", "storage format \(name)", "UNSUPPORTED_SCHEMA_VERSION", &failures) {
                dictionary(documents($0)["head"])?["storageFormatVersion"] = scalar
            }
        }

        let summary = Summary(failures: failures, invalidRejected: invalidRejected, validPassed: validPassed)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        print(String(decoding: try encoder.encode(summary), as: UTF8.self))
    }
}

private func dictionary(_ value: Any?) -> NSMutableDictionary? { value as? NSMutableDictionary }

private func documents(_ fixture: NSMutableDictionary) -> NSMutableDictionary {
    fixture["documents"] as? NSMutableDictionary ?? [:]
}

private func planEntry(_ fixture: NSMutableDictionary) -> NSMutableDictionary {
    dictionary(dictionary(documents(fixture)["commitPlan"])?["indexEntry"]) ?? [:]
}

private func probe(_ root: String, _ file: String, _ name: String, _ code: String, _ failures: inout [String], mutate: (NSMutableDictionary) -> Void) throws {
    let value = try fixture(root: root, group: "valid", file: file)
    mutate(value)
    requireRejected(value, code: code, probe: name, failures: &failures)
}

private func fixture(root: String, group: String, file: String) throws -> NSMutableDictionary {
    let url = URL(fileURLWithPath: root).appendingPathComponent(group).appendingPathComponent(file)
    return try mutableDictionary(from: JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any] ?? [:])
}

private func mutableDictionary(from value: Any) throws -> NSMutableDictionary {
    let data = try JSONSerialization.data(withJSONObject: value)
    return try JSONSerialization.jsonObject(with: data, options: [.mutableContainers]) as? NSMutableDictionary ?? [:]
}

private func requireRejected(_ fixture: Any, code: String, probe: String, failures: inout [String]) {
    let actual = PlanningPersistenceFixtureValidator.validationCode(for: fixture)
    if actual != code { failures.append("probe/\(probe): expected \(code) got \(String(describing: actual))") }
}

private struct Summary: Codable {
    let failures: [String]
    let invalidRejected: Int
    let validPassed: Int
}
