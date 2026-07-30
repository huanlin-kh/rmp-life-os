import Foundation

@main
enum PlanningSwiftDataMigrationContractTestMain {
    static let a = String(repeating: "a", count: 64)
    static let b = String(repeating: "b", count: 64)
    static let c = String(repeating: "c", count: 64)
    static let d = String(repeating: "d", count: 64)

    static func sourceDescriptor() -> [String: Any] {
        [
            "schemaVersion": "1.0.0",
            "sourceKind": "file_repository",
            "sourceId": "goal-1",
            "sourceFingerprint": a,
            "candidateSetFingerprint": b,
            "eventHistoryFingerprint": c,
            "eventCount": 0,
            "lastEventAggregateVersion": NSNull(),
            "goalId": "goal-1",
            "goalStatus": "active",
            "aggregateVersion": 8,
            "validity": "valid",
            "semanticIdentity": [
                "normalizedGoalText": "在 180 天内上架应用",
                "goalFingerprint": d,
                "architectureAndStageIdentity": "placeholder",
            ],
        ]
    }

    static func completedLedger() -> [String: Any] {
        [
            "schemaVersion": "1.0.0",
            "migrationId": "migration-1",
            "status": "completed",
            "sourceFingerprint": a,
            "destinationFingerprint": b,
            "selectedGoalId": "goal-1",
            "candidateSetFingerprint": c,
            "ownedRecordIds": ["goal-1"],
            "preparedAt": "2026-07-22T00:00:00.000Z",
            "verifiedAt": "2026-07-22T00:01:00.000Z",
            "completedAt": "2026-07-22T00:02:00.000Z",
            "failure": NSNull(),
            "conflict": NSNull(),
        ]
    }

    static func assertCase(
        _ name: String,
        _ expected: Bool,
        _ payload: [String: Any],
        passed: inout Int,
        failures: inout [String]
    ) {
        let result = PlanningSwiftDataMigrationContractValidator.validatePayload(payload)
        if result.ok == expected { passed += 1 }
        else { failures.append("\(name): \(result.errors.sorted().joined(separator: ","))") }
    }

    static func criticalCases(fixtureRoot: URL) throws -> (Int, [String]) {
        var passed = 0
        var failures: [String] = []

        var source = sourceDescriptor()
        assertCase("source-valid", true, ["contractType": "sourceDescriptor"].merging(source) { _, new in new }, passed: &passed, failures: &failures)
        source["sourceFingerprint"] = String(repeating: "A", count: 64)
        assertCase("source-uppercase-fingerprint", false, ["contractType": "sourceDescriptor"].merging(source) { _, new in new }, passed: &passed, failures: &failures)

        let eligible: [String: Any] = ["contractType": "selectionResult", "kind": "eligible", "selected": sourceDescriptor()]
        assertCase("selection-eligible", true, eligible, passed: &passed, failures: &failures)
        assertCase("selection-conflict-single", false, [
            "contractType": "selectionResult", "kind": "selectionConflict", "blocking": true,
            "candidateSourceIds": ["one"], "candidateSetFingerprint": b,
        ], passed: &passed, failures: &failures)

        let importPlan: [String: Any] = [
            "contractType": "importPlan", "migrationId": "migration-1", "selectedGoalId": "goal-1",
            "sourceFingerprint": a, "destinationFingerprint": b, "candidateSetFingerprint": c,
            "preserveAggregateVersion": true, "preserveEventHistory": true,
            "immutableCollisionPolicy": "reject", "collisionOutcome": "atomic_rollback",
            "operations": ["validate", "insert_owned_rows", "write_started_ledger"],
        ]
        assertCase("import-plan", true, importPlan, passed: &passed, failures: &failures)

        let completed = completedLedger()
        assertCase("ledger-completed", true, ["contractType": "migrationLedger"].merging(completed) { _, new in new }, passed: &passed, failures: &failures)
        var invalidDate = completed
        invalidDate["preparedAt"] = "2026-99-22T00:00:00.000Z"
        assertCase("ledger-invalid-date", false, ["contractType": "migrationLedger"].merging(invalidDate) { _, new in new }, passed: &passed, failures: &failures)
        var invalidCompleted = completed
        invalidCompleted["failure"] = ["category": "migrationFailure", "code": "X", "retryable": true, "messageKey": "x"]
        assertCase("ledger-cross-fields", false, ["contractType": "migrationLedger"].merging(invalidCompleted) { _, new in new }, passed: &passed, failures: &failures)

        let sourceConflict: [String: Any] = [
            "contractType": "migrationSourceConflict", "migrationId": "migration-1", "selectedGoalId": "goal-1",
            "completedAt": "2026-07-22T00:02:00.000Z", "completedSourceFingerprint": a,
            "observedSourceFingerprint": d, "candidateSetFingerprint": c,
            "blocking": true, "readOnly": true, "overwriteAllowed": false,
        ]
        assertCase("source-conflict", true, sourceConflict, passed: &passed, failures: &failures)

        assertCase("bootstrap-unavailable", true, [
            "contractType": "bootstrapState", "kind": "unavailable",
            "error": ["category": "migrationFailure", "code": "FAILED", "retryable": true, "messageKey": "planning.failed"],
        ], passed: &passed, failures: &failures)
        assertCase("bootstrap-extra-key", false, [
            "contractType": "bootstrapState", "kind": "user_defaults_read_only",
            "deterministicGoalId": "goal-legacy", "writable": true,
        ], passed: &passed, failures: &failures)

        assertCase("receipt-verified", true, [
            "contractType": "importReceipt", "kind": "verified", "migrationId": "migration-1",
            "verifiedFingerprint": b, "verificationContext": "fresh_context",
        ], passed: &passed, failures: &failures)
        assertCase("receipt-completed-mismatch", false, [
            "contractType": "importReceipt", "kind": "completed", "migrationId": "migration-1",
            "verifiedFingerprint": a, "completedFingerprint": b,
        ], passed: &passed, failures: &failures)

        let aggregateURL = fixtureRoot.deletingLastPathComponent().appendingPathComponent("planning/valid/full-aggregate.json")
        let aggregateEnvelope = try JSONSerialization.jsonObject(with: Data(contentsOf: aggregateURL)) as! [String: Any]
        let aggregate = aggregateEnvelope["value"] as! [String: Any]
        var boundSource = sourceDescriptor()
        boundSource["semanticIdentity"] = [
            "normalizedGoalText": "在 180 天内上架应用",
            "goalFingerprint": d,
            "architectureAndStageIdentity": PlanningSwiftDataMigrationContractValidator.deriveArchitectureAndStageIdentity(aggregate: aggregate),
        ]
        assertCase("import-request", true, [
            "contractType": "importRequest", "schemaVersion": "1.0.0", "migrationId": "migration-1",
            "source": boundSource, "aggregate": aggregate, "expectedDestinationFingerprint": b,
            "rowOwnershipField": "migrationId",
        ], passed: &passed, failures: &failures)

        func invalidImportRequest(_ aggregate: [String: Any]) -> [String: Any] {
            [
                "contractType": "importRequest", "schemaVersion": "1.0.0", "migrationId": "migration-1",
                "source": boundSource, "aggregate": aggregate, "expectedDestinationFingerprint": b,
                "rowOwnershipField": "migrationId",
            ]
        }
        var duplicateEntityAggregate = aggregate
        var duplicateMilestones = duplicateEntityAggregate["milestones"] as! [[String: Any]]
        duplicateMilestones[1]["id"] = duplicateMilestones[0]["id"]
        duplicateEntityAggregate["milestones"] = duplicateMilestones
        assertCase("import-request-duplicate-entity-id", false, invalidImportRequest(duplicateEntityAggregate), passed: &passed, failures: &failures)

        var danglingReferenceAggregate = aggregate
        var danglingSteps = danglingReferenceAggregate["steps"] as! [[String: Any]]
        danglingSteps[0]["milestoneId"] = "missing-milestone"
        danglingReferenceAggregate["steps"] = danglingSteps
        assertCase("import-request-dangling-reference", false, invalidImportRequest(danglingReferenceAggregate), passed: &passed, failures: &failures)

        var invalidRecommendationAggregate = aggregate
        var invalidRecommendationSteps = invalidRecommendationAggregate["steps"] as! [[String: Any]]
        let firstMilestoneId = invalidRecommendationSteps[0]["milestoneId"] as! String
        for index in invalidRecommendationSteps.indices where invalidRecommendationSteps[index]["milestoneId"] as? String == firstMilestoneId {
            invalidRecommendationSteps[index]["isRecommended"] = false
        }
        invalidRecommendationAggregate["steps"] = invalidRecommendationSteps
        assertCase("import-request-recommended-step-count", false, invalidImportRequest(invalidRecommendationAggregate), passed: &passed, failures: &failures)

        var emptyRequiredTextAggregate = aggregate
        var emptyRequiredTextGoal = emptyRequiredTextAggregate["goal"] as! [String: Any]
        emptyRequiredTextGoal["originalText"] = ""
        emptyRequiredTextAggregate["goal"] = emptyRequiredTextGoal
        assertCase("import-request-empty-required-text", false, invalidImportRequest(emptyRequiredTextAggregate), passed: &passed, failures: &failures)

        var incompleteDynamicRecordAggregate = aggregate
        incompleteDynamicRecordAggregate["aiGenerations"] = [[
            "id": "generation-incomplete", "schemaVersion": "1.0.0", "entityVersion": 1,
            "updatedAt": "2026-07-22T00:00:00.000Z",
        ]]
        assertCase("import-request-incomplete-dynamic-record", false, invalidImportRequest(incompleteDynamicRecordAggregate), passed: &passed, failures: &failures)

        let escapedIdentityAggregate: [String: Any] = [
            "goal": ["activeRoadmapVersionId": "version-1"],
            "roadmaps": [[
                "id": "roadmap-1", "versionId": "version-1", "pathType": "linear", "activeStageId": "stage-1",
            ]],
            "stages": [[
                "id": "stage-1", "roadmapId": "roadmap-1", "order": 1,
                "title": "MVP/\"alpha\"\\beta", "stateBefore": "A/B", "stateAfter": "C\\D", "status": "current",
            ]],
        ]
        let escapedIdentity = PlanningSwiftDataMigrationContractValidator.deriveArchitectureAndStageIdentity(
            aggregate: escapedIdentityAggregate
        )
        let expectedEscapedIdentity = #"{"pathType":"linear","stages":[{"order":1,"title":"MVP/\"alpha\"\\beta","stateBefore":"A/B","stateAfter":"C\\D","status":"current"}],"currentStageOrder":1}"#
        if escapedIdentity == expectedEscapedIdentity { passed += 1 }
        else { failures.append("semantic-identity-js-escaping: \(escapedIdentity)") }

        let malformedFixture: [String: Any] = [
            "fixtureVersion": "1.0.0", "caseId": "mismatch",
            "expected": ["valid": true, "reasonCode": NSNull()],
            "payload": ["contractType": "bootstrapState", "kind": "bootstrapping", "extra": true],
        ]
        let fixtureResult = PlanningSwiftDataMigrationContractValidator.validateFixture(malformedFixture)
        if !fixtureResult.ok && fixtureResult.errors.contains("FIXTURE_EXPECTATION_MISMATCH") { passed += 1 }
        else { failures.append("fixture-expectation-mismatch: \(fixtureResult.errors.sorted().joined(separator: ","))") }

        return (passed, failures)
    }

    static func validateSharedFixtures(root: URL) -> (validPassed: Int, invalidRejected: Int, failures: [String]) {
        var validPassed = 0
        var invalidRejected = 0
        var failures: [String] = []
        for group in ["valid", "invalid"] {
            let folder = root.appendingPathComponent(group)
            let files = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
                .filter { $0.pathExtension == "json" }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            for file in files {
                guard let data = try? Data(contentsOf: file),
                      let fixture = try? JSONSerialization.jsonObject(with: data) else {
                    failures.append("\(group)/\(file.lastPathComponent): unreadable")
                    continue
                }
                let result = PlanningSwiftDataMigrationContractValidator.validateFixture(fixture)
                if result.ok {
                    if group == "valid" { validPassed += 1 }
                    else { invalidRejected += 1 }
                } else {
                    failures.append("\(group)/\(file.lastPathComponent): \(result.errors.sorted().joined(separator: ","))")
                }
            }
        }
        return (validPassed, invalidRejected, failures.sorted())
    }

    static func main() throws {
        let fixtureRoot = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? "tests/fixtures/planning-swiftdata")
        let fixtureSummary = validateSharedFixtures(root: fixtureRoot)
        let critical = try criticalCases(fixtureRoot: fixtureRoot)
        let output = PlanningSwiftDataMigrationFixtureSummary(
            criticalPassed: critical.0,
            validPassed: fixtureSummary.validPassed,
            invalidRejected: fixtureSummary.invalidRejected,
            failures: (fixtureSummary.failures + critical.1).sorted()
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(output)
        print(String(decoding: data, as: UTF8.self))
    }
}
