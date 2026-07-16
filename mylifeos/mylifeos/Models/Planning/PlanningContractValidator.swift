import Foundation

struct PlanningContractFixtureSummary: Codable, Equatable {
    let validPassed: Int
    let invalidRejected: Int
    let failures: [String]
}

enum PlanningContractFixtureValidator {
    static func validate(root: URL) -> PlanningContractFixtureSummary {
        var validPassed = 0
        var invalidRejected = 0
        var failures: [String] = []

        for group in ["valid", "invalid"] {
            let folder = root.appendingPathComponent(group)
            let files = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
                .filter { $0.pathExtension == "json" }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            for file in files {
                do {
                    let data = try Data(contentsOf: file)
                    guard let envelope = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                          let schema = envelope["schema"] as? String,
                          let expected = envelope["expected"] as? String,
                          let value = envelope["value"] else {
                        failures.append("\(group)/\(file.lastPathComponent): malformed envelope")
                        continue
                    }
                    let codes = validate(schema: schema, value: value)
                    if expected == "valid" && codes.isEmpty { validPassed += 1 }
                    else if expected == "invalid" && !codes.isEmpty { invalidRejected += 1 }
                    else { failures.append("\(group)/\(file.lastPathComponent): \(codes.sorted().joined(separator: ","))") }
                } catch {
                    failures.append("\(group)/\(file.lastPathComponent): \(error)")
                }
            }
        }
        return PlanningContractFixtureSummary(validPassed: validPassed, invalidRejected: invalidRejected, failures: failures.sorted())
    }

    private static func validate(schema: String, value: Any) -> [String] {
        switch schema {
        case "planning-aggregate": return validateAggregate(value)
        case "planning-view-state": return validateViewState(value)
        case "planning-patch": return validatePatch(value)
        case "planning-command-list", "planning-event-list", "planning-view-state-list", "planning-ai-candidate-list":
            guard let list = value as? [Any], !list.isEmpty else { return ["SCHEMA_VALIDATION"] }
            return list.allSatisfy { $0 is [String: Any] } ? [] : ["SCHEMA_VALIDATION"]
        default: return ["UNKNOWN_FIXTURE_SCHEMA"]
        }
    }

    private static func validateAggregate(_ value: Any) -> [String] {
        guard JSONSerialization.isValidJSONObject(value),
              let data = try? JSONSerialization.data(withJSONObject: value),
              let aggregate = try? JSONDecoder().decode(PlanningContractAggregate.self, from: data) else {
            return ["SCHEMA_VALIDATION"]
        }
        var codes: [String] = []
        let entityIds = aggregate.roadmapVersions.map(\.id) + aggregate.roadmaps.map(\.id)
            + aggregate.stages.map(\.id) + aggregate.quests.map(\.id)
            + aggregate.milestones.map(\.id) + aggregate.steps.map(\.id)
            + aggregate.positioningSessions.map(\.id)
        if Set(entityIds).count != entityIds.count { codes.append("DUPLICATE_ID") }

        let stageIds = Set(aggregate.stages.map(\.id))
        let milestoneIds = Set(aggregate.milestones.map(\.id))
        if aggregate.stages.flatMap(\.dependencyIds).contains(where: { !stageIds.contains($0) })
            || aggregate.milestones.flatMap(\.dependencyIds).contains(where: { !milestoneIds.contains($0) }) {
            codes.append("DANGLING_REFERENCE")
        }
        if hasCycle(aggregate.stages.map { ($0.id, $0.dependencyIds) })
            || hasCycle(aggregate.milestones.map { ($0.id, $0.dependencyIds) }) {
            codes.append("DEPENDENCY_CYCLE")
        }
        if aggregate.stages.filter({ $0.status == .current }).count > 1 { codes.append("CURRENT_STAGE_COUNT") }
        let currentQuestCount = aggregate.quests.filter { ![.completed, .replaced].contains($0.status) }.count
        if currentQuestCount > 1 { codes.append("CURRENT_QUEST_COUNT") }
        if !contiguous(aggregate.stages.map(\.order))
            || !groupedContiguous(aggregate.milestones.map { ($0.questId, $0.order) })
            || !groupedContiguous(aggregate.steps.map { ($0.milestoneId, $0.order) }) {
            codes.append("NON_CONTIGUOUS_ORDER")
        }
        return Array(Set(codes)).sorted()
    }

    private static func validateViewState(_ value: Any) -> [String] {
        guard let object = value as? [String: Any] else { return ["PUBLIC_VIEW_STATE_INVALID"] }
        let forbidden = ["rawResponse", "promptVersion", "model", "validationResult", "providerRequestId"]
        return containsAnyKey(object, keys: Set(forbidden)) ? ["PUBLIC_VIEW_STATE_INVALID"] : []
    }

    private static func validatePatch(_ value: Any) -> [String] {
        guard let object = value as? [String: Any], let patch = object["patch"] as? [String: Any] else { return ["PATCH_INVALID"] }
        let allowed = Set(["candidate", "generationId", "requestFingerprint"])
        return Set(patch.keys) == allowed ? [] : ["PATCH_INVALID"]
    }

    private static func contiguous(_ values: [Int]) -> Bool {
        values.isEmpty || values.sorted() == Array(1...values.count)
    }

    private static func groupedContiguous(_ values: [(String, Int)]) -> Bool {
        Dictionary(grouping: values, by: \.0).values.allSatisfy { contiguous($0.map(\.1)) }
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

    private static func containsAnyKey(_ value: Any, keys: Set<String>) -> Bool {
        if let object = value as? [String: Any] {
            if !keys.isDisjoint(with: object.keys) { return true }
            return object.values.contains { containsAnyKey($0, keys: keys) }
        }
        if let list = value as? [Any] { return list.contains { containsAnyKey($0, keys: keys) } }
        return false
    }
}
