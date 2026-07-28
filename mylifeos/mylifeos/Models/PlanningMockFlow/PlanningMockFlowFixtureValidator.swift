import Foundation

nonisolated struct PlanningMockFlowFixtureSummary: Codable, Equatable, Sendable {
    let failures: [String]
    let invalidRejected: Int
    let validPassed: Int
}

nonisolated enum PlanningMockFlowFixtureValidator {
    static func validate(validRoot: URL, invalidRoot: URL) -> PlanningMockFlowFixtureSummary {
        var validPassed = 0
        var invalidRejected = 0
        var failures: [String] = []

        for (root, expectedGroup) in [(validRoot, "valid"), (invalidRoot, "invalid")] {
            for file in jsonFiles(root) {
                do {
                    let data = try Data(contentsOf: file)
                    guard let envelope = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                          envelope["fixtureVersion"] as? String == "1.0.0",
                          envelope["schema"] as? String == "planning-mock-scenario",
                          let expected = envelope["expected"] as? String,
                          let value = envelope["value"] as? [String: Any] else {
                        failures.append("\(expectedGroup)/\(file.lastPathComponent): malformed envelope")
                        continue
                    }

                    let expectedCodes = Set(envelope["expectedErrorCodes"] as? [String] ?? [])
                    let codes = validateScenario(value)
                    if expectedGroup == "valid" && expected == "valid" && codes.isEmpty {
                        validPassed += 1
                    } else if expectedGroup == "invalid" && expected == "invalid" && !codes.isEmpty && expectedCodes.isSubset(of: codes) {
                        invalidRejected += 1
                    } else {
                        failures.append("\(expectedGroup)/\(file.lastPathComponent): \(codes.sorted().joined(separator: ","))")
                    }
                } catch {
                    failures.append("\(expectedGroup)/\(file.lastPathComponent): \(error)")
                }
            }
        }

        failures.append(contentsOf: validateEffectRoundTrips())

        return PlanningMockFlowFixtureSummary(
            failures: failures.sorted(),
            invalidRejected: invalidRejected,
            validPassed: validPassed
        )
    }

    private static func validateEffectRoundTrips() -> [String] {
        let effects: [PlanningMockFlowEffect] = [
            .createGoal(requestId: "request-1"),
            .requestGoalAnalysis(requestId: "request-2", requestFingerprint: "fingerprint-2"),
            .startPositioning(sessionId: "session-1"),
            .requestPositionResolution(requestId: "request-3", sessionId: "session-1"),
            .requestCurrentQuest(requestId: "request-4", requestFingerprint: "fingerprint-4"),
            .waitForMinimumTransition(milliseconds: 3000),
            .requestMilestones(requestId: "request-5", questId: "quest-1"),
            .requestSteps(requestId: "request-6", milestoneId: "milestone-1"),
            .linkMockTodayAction(requestId: "request-7", stepId: "step-1"),
            .persistConfirmedAggregate(expectedStoredVersion: 7),
        ]
        do {
            let encoder = JSONEncoder()
            let decoder = JSONDecoder()
            for effect in effects {
                let decoded = try decoder.decode(PlanningMockFlowEffect.self, from: encoder.encode(effect))
                if decoded != effect { return ["effect round trip mismatch"] }
            }
            return []
        } catch {
            return ["effect round trip failed: \(error)"]
        }
    }

    private static func validateScenario(_ value: [String: Any]) -> Set<String> {
        var codes = Set<String>()
        if let data = try? JSONSerialization.data(withJSONObject: value),
           (try? JSONDecoder().decode(PlanningMockScenario.self, from: data)) == nil {
            codes.insert("SCHEMA_VALIDATION")
        }

        let exchanges = value["exchanges"] as? [[String: Any]] ?? []
        var responsibilities: [String] = []
        var currentQuestCount = 0

        for exchange in exchanges {
            let request = exchange["request"] as? [String: Any] ?? [:]
            let response = exchange["response"] as? [String: Any] ?? [:]
            let responsibility = request["responsibility"] as? String ?? ""
            responsibilities.append(responsibility)
            if responsibility == "current_quest" { currentQuestCount += 1 }

            let requestFingerprint = request["requestFingerprint"] as? String ?? ""
            let responseFingerprint = response["requestFingerprint"] as? String ?? ""
            if requestFingerprint.isEmpty || responseFingerprint.isEmpty {
                codes.insert("MISSING_FINGERPRINT")
            } else if requestFingerprint != responseFingerprint
                        || request["requestId"] as? String != response["requestId"] as? String
                        || responsibility != response["responsibility"] as? String {
                codes.insert("STALE_RESPONSE")
            }

            let candidate = response["candidate"] as? [String: Any] ?? [:]
            if responsibility == "goal_analysis" {
                let stageCount = (candidate["stages"] as? [Any])?.count ?? 0
                if !(3...8).contains(stageCount) { codes.insert("STAGE_COUNT") }
                if ["quests", "milestones", "steps"].contains(where: { candidate[$0] != nil }) {
                    codes.insert("PROGRESSIVE_GENERATION")
                }
            }
            if responsibility == "milestones" {
                let milestoneCount = (candidate["milestones"] as? [Any])?.count ?? 0
                if !(3...6).contains(milestoneCount) { codes.insert("MILESTONE_COUNT") }
                if candidate["steps"] != nil { codes.insert("PROGRESSIVE_GENERATION") }
            }
            if responsibility == "steps" {
                let targetId = request["targetId"] as? String
                let steps = candidate["steps"] as? [[String: Any]] ?? []
                if targetId?.isEmpty != false || steps.contains(where: { $0["milestoneId"] as? String != targetId }) {
                    codes.insert("STEP_SCOPE")
                }
            }
        }

        if currentQuestCount > 1 { codes.insert("CURRENT_QUEST_COUNT") }
        let order = ["goal_analysis", "positioning", "current_quest", "milestones", "steps"]
        let positions = responsibilities.compactMap { order.firstIndex(of: $0) }
        let nonDecreasing = positions.enumerated().allSatisfy { index, position in
            index == 0 || position >= positions[index - 1]
        }
        if !nonDecreasing || !order.allSatisfy(responsibilities.contains) {
            codes.insert("PROGRESSIVE_GENERATION")
        }

        let checkpoints = value["checkpoints"] as? [[String: Any]] ?? []
        for checkpoint in checkpoints {
            let route = checkpoint["route"] as? String
            let presentation = checkpoint["presentation"] as? [String: Any] ?? [:]
            if route != presentation["route"] as? String {
                codes.insert("ROUTE_PRESENTATION_MISMATCH")
            }
            if containsAnyKey(checkpoint, keys: publicDiagnosticKeys) {
                codes.insert("PUBLIC_DIAGNOSTIC")
            }
            if containsAbsolutePath(checkpoint) {
                codes.insert("ABSOLUTE_PATH")
            }
        }

        return codes
    }

    private static let publicDiagnosticKeys = Set([
        "rawResponse", "rawResult", "model", "provider", "providerRequestId",
        "promptVersion", "validationResult", "validationDiagnostics", "repository",
        "repositoryHandle", "storageHandle",
    ])

    private static func jsonFiles(_ root: URL) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "json" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private static func containsAnyKey(_ value: Any, keys: Set<String>) -> Bool {
        if let object = value as? [String: Any] {
            if !keys.isDisjoint(with: object.keys) { return true }
            return object.values.contains { containsAnyKey($0, keys: keys) }
        }
        if let list = value as? [Any] {
            return list.contains { containsAnyKey($0, keys: keys) }
        }
        return false
    }

    private static func containsAbsolutePath(_ value: Any) -> Bool {
        if let string = value as? String {
            return string.hasPrefix("/") || string.range(of: #"^[A-Za-z]:[\\/]"#, options: .regularExpression) != nil
        }
        if let object = value as? [String: Any] {
            return object.values.contains(where: containsAbsolutePath)
        }
        if let list = value as? [Any] {
            return list.contains(where: containsAbsolutePath)
        }
        return false
    }
}
