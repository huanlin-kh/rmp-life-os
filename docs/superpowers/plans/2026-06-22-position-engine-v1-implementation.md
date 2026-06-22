# Position Engine V1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace fixed/user-selected positioning with a goal-bound 3–5 stage engine that locates users from evidence and always returns location, reason, gap, and next action.

**Architecture:** Build a pure Foundation domain core first: stage contracts, evidence, deterministic continuity evaluation, and output gate. Add AI adapters around that core for stage generation and evidence interpretation, then migrate the planning draft and minimally reconnect the existing SwiftUI flow so users can supplement evidence but cannot set their own stage.

**Tech Stack:** Swift 6, Foundation, Swift Concurrency, existing OpenAI-compatible `APIConfig`, shell-driven `swiftc` regression tests, SwiftUI integration, Xcode 26 project build.

---

## Repository safety

The working tree already contains unrelated staged and unstaged user changes. Every task must:

- edit only the paths listed by that task;
- stage only those paths;
- commit with `git commit --only <task paths> -m "..."`;
- never reset, restore, clean, or reformat unrelated files.

## File map

- Create `mylifeos/mylifeos/Models/PositionEngineModels.swift`: Codable domain contracts and compatibility projections.
- Create `mylifeos/mylifeos/Models/PositionStageMapValidator.swift`: deterministic 3–5 stage contract validation and goal fingerprints.
- Create `mylifeos/mylifeos/Models/PositionContinuityEvaluator.swift`: highest-continuously-satisfied-stage calculation.
- Create `mylifeos/mylifeos/Models/PositionOutputGate.swift`: four-answer completeness and reference-integrity gate.
- Create `mylifeos/mylifeos/Models/PositionEvidenceCollector.swift`: system-first evidence normalization, plan/wish rejection, and deduplication.
- Create `mylifeos/mylifeos/Models/PositionEngineAIService.swift`: stage-map generation, AI evidence matching, gap/action generation, one directed retry.
- Create `mylifeos/mylifeos/Models/PositionEngine.swift`: orchestration, invalidation, assessment persistence result, and `needsMoreEvidence`.
- Modify `mylifeos/mylifeos/Models/TerritoryPlanningDraft.swift`: persist the new stage map, evidence, and assessment.
- Modify `mylifeos/mylifeos/Models/TerritoryPlanningStageAIService.swift`: retire fixed four-stage generation from the active positioning path.
- Modify `mylifeos/mylifeos/Models/TerritoryPlanningPositionAnalysisAIService.swift`: make chat collect evidence and return a full assessment rather than a user-confirmable stage.
- Modify `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`: run the engine automatically and gate progression on a valid assessment.
- Modify `mylifeos/mylifeos/Views/TerritoryPlanningLocatePositionPage.swift`: consume a read-only assessment and remove stage mutation.
- Modify `mylifeos/mylifeos/Views/TerritoryPlanningPositionAnalysisChatPage.swift`: submit evidence for reassessment; no stage-confirm action.
- Create `scripts/position-engine-v1-test-main.swift`: pure Swift regression suite.
- Create `scripts/run-position-engine-v1-tests.sh`: compile and run the focused suite.

## Task 1: Add the Position Engine domain contracts

**Files:**

- Create: `mylifeos/mylifeos/Models/PositionEngineModels.swift`
- Create: `scripts/position-engine-v1-test-main.swift`
- Create: `scripts/run-position-engine-v1-tests.sh`

- [ ] **Step 1: Write the failing model contract test**

Start `scripts/position-engine-v1-test-main.swift` with a compile-time and round-trip contract:

```swift
import Foundation

@main
enum PositionEngineV1Tests {
    static func main() throws {
        try testDomainModelsRoundTrip()
        print("PASS Position Engine V1")
    }

    private static func testDomainModelsRoundTrip() throws {
        let criterion = PositionCriterion(id: "income-source-exists", description: "已有可产生收入的来源", required: true)
        let stage = PositionStage(
            id: "build-source",
            order: 2,
            name: "建立收入来源",
            objective: "建立首个可收费的收入来源",
            entryConditions: [criterion],
            exitConditions: [
                .init(id: "first-payment", description: "产生第一笔真实收入", required: true)
            ],
            evidenceRequirements: [
                .init(
                    id: "payment-proof",
                    description: "可核对的付款或入账记录",
                    acceptedEvidenceKinds: [.externalValidation, .measurement],
                    satisfiesCriterionIDs: ["first-payment"]
                )
            ]
        )
        let map = PositionStageMap(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111111")!,
            verificationGoal: "获得足以覆盖生活费的被动收入",
            goalFingerprint: "获得足以覆盖生活费的被动收入",
            version: 1,
            stages: [stage],
            generatedAt: Date(timeIntervalSince1970: 0)
        )

        let data = try JSONEncoder().encode(map)
        let decoded = try JSONDecoder().decode(PositionStageMap.self, from: data)
        expect(decoded == map, "domain models must round-trip through Codable")
    }

    private static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else {
            fputs("FAIL: \(message)\n", stderr)
            exit(1)
        }
    }
}
```

Create `scripts/run-position-engine-v1-tests.sh`:

```zsh
#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$ROOT/.build/position-engine-v1"
mkdir -p "$BUILD_DIR"

swiftc \
  "$ROOT/mylifeos/mylifeos/Models/PositionEngineModels.swift" \
  "$ROOT/scripts/position-engine-v1-test-main.swift" \
  -o "$BUILD_DIR/position-engine-v1-tests"

"$BUILD_DIR/position-engine-v1-tests"
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
zsh scripts/run-position-engine-v1-tests.sh
```

Expected: compilation fails because `PositionCriterion`, `PositionStage`, and `PositionStageMap` do not exist.

- [ ] **Step 3: Implement the domain contracts**

Create `PositionEngineModels.swift` with these exact public shapes:

```swift
import Foundation

enum PositionEvidenceKind: String, Codable, CaseIterable {
    case artifact
    case behavior
    case measurement
    case externalValidation
    case systemRecord
}

enum PositionEvidenceSource: String, Codable {
    case system
    case userStatement
    case aiExtracted
}

struct PositionCriterion: Identifiable, Equatable, Codable {
    let id: String
    let description: String
    let required: Bool
}

struct PositionEvidenceRequirement: Identifiable, Equatable, Codable {
    let id: String
    let description: String
    let acceptedEvidenceKinds: [PositionEvidenceKind]
    let satisfiesCriterionIDs: [String]
}

struct PositionStage: Identifiable, Equatable, Codable {
    let id: String
    let order: Int
    let name: String
    let objective: String
    let entryConditions: [PositionCriterion]
    let exitConditions: [PositionCriterion]
    let evidenceRequirements: [PositionEvidenceRequirement]
}

struct PositionStageMap: Equatable, Codable {
    let id: UUID
    let verificationGoal: String
    let goalFingerprint: String
    let version: Int
    let stages: [PositionStage]
    let generatedAt: Date
}

struct PositionEvidence: Identifiable, Equatable, Codable {
    let id: UUID
    let fact: String
    let kind: PositionEvidenceKind
    let source: PositionEvidenceSource
    let occurredAt: Date?
    let collectedAt: Date
    let confidence: Double
}

struct PositionEvidenceMatch: Equatable, Codable {
    let evidenceID: UUID
    let criterionID: String
    let explanation: String
}

struct PositionCriterionGap: Equatable, Codable {
    let criterionID: String
    let description: String
}

struct PositionNextStageGap: Equatable, Codable {
    let targetStageID: String?
    let summary: String
    let missingCriteria: [PositionCriterionGap]
    let goalAlreadyCompleted: Bool
}

struct PositionNextAction: Equatable, Codable {
    let title: String
    let action: String
    let closesCriterionID: String
    let expectedEvidence: String
}

enum PositionAssessmentStatus: String, Codable {
    case located
    case needsMoreEvidence
    case goalCompleted
    case invalidStageMap
}

struct PositionAssessment: Equatable, Codable {
    let stageMapID: UUID
    let stageMapVersion: Int
    let status: PositionAssessmentStatus
    let currentStageID: String?
    let currentStageOrder: Int?
    let currentStageName: String?
    let satisfiedEvidence: [PositionEvidenceMatch]
    let unmetCriteria: [PositionCriterionGap]
    let reason: String?
    let nextStageGap: PositionNextStageGap?
    let nextAction: PositionNextAction?
    let confidence: Double
    let followUpQuestion: String?
}
```

- [ ] **Step 4: Run the test and verify GREEN**

Run `zsh scripts/run-position-engine-v1-tests.sh`.

Expected: `PASS Position Engine V1`.

- [ ] **Step 5: Commit only Task 1 files**

```bash
git add mylifeos/mylifeos/Models/PositionEngineModels.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh
git commit --only mylifeos/mylifeos/Models/PositionEngineModels.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh -m "feat: add position engine domain contracts"
```

## Task 2: Validate dynamic stage maps and goal identity

**Files:**

- Create: `mylifeos/mylifeos/Models/PositionStageMapValidator.swift`
- Modify: `scripts/position-engine-v1-test-main.swift`
- Modify: `scripts/run-position-engine-v1-tests.sh`

- [ ] **Step 1: Add failing validator tests**

Add calls from `main()` and these tests:

```swift
try testStageMapRequiresThreeToFiveStages()
try testStageMapRequiresContinuousOrdersAndBoundEvidence()
testGoalFingerprintInvalidatesOldMap()
```

Use helpers:

```swift
private static func testStageMapRequiresThreeToFiveStages() throws {
    let invalid = makeStageMap(stageCount: 2)
    let result = PositionStageMapValidator.validate(invalid)
    expect(result.errors.contains(.stageCountOutOfRange), "two stages must be rejected")
}

private static func testStageMapRequiresContinuousOrdersAndBoundEvidence() throws {
    var stages = makeStages(count: 3)
    stages[1] = PositionStage(
        id: stages[1].id,
        order: 4,
        name: stages[1].name,
        objective: stages[1].objective,
        entryConditions: stages[1].entryConditions,
        exitConditions: stages[1].exitConditions,
        evidenceRequirements: [
            .init(id: "broken", description: "无绑定", acceptedEvidenceKinds: [.artifact], satisfiesCriterionIDs: ["missing"])
        ]
    )
    let result = PositionStageMapValidator.validate(makeStageMap(stages: stages))
    expect(result.errors.contains(.nonContinuousOrder), "orders must be continuous")
    expect(result.errors.contains(.unknownCriterionReference), "evidence must bind a real criterion")
}

private static func testGoalFingerprintInvalidatesOldMap() {
    let old = PositionGoalFingerprint.make("获得第一份程序员 Offer")
    let changed = PositionGoalFingerprint.make("减重 10 公斤")
    expect(old != changed, "different goals must invalidate the old map")
    expect(
        PositionGoalFingerprint.make("  获得第一份程序员 OFFER  ") == old,
        "fingerprint must normalize whitespace and case"
    )
}
```

Add `makeStages`, `makeStageMap(stageCount:)`, and `makeStageMap(stages:)` test factories with three complete conditions per generated map.

- [ ] **Step 2: Run and verify RED**

Run `zsh scripts/run-position-engine-v1-tests.sh`.

Expected: compilation fails because `PositionStageMapValidator` and `PositionGoalFingerprint` do not exist.

- [ ] **Step 3: Implement deterministic validation**

Implement:

```swift
import Foundation

enum PositionStageMapValidationError: String, Equatable, Hashable {
    case emptyGoal
    case fingerprintMismatch
    case stageCountOutOfRange
    case duplicateStageID
    case nonContinuousOrder
    case emptyStageContract
    case duplicateCriterionID
    case unknownCriterionReference
}

struct PositionStageMapValidationResult: Equatable {
    let errors: [PositionStageMapValidationError]
    var isValid: Bool { errors.isEmpty }
}

enum PositionGoalFingerprint {
    static func make(_ goal: String) -> String {
        goal
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}

enum PositionStageMapValidator {
    static func validate(_ map: PositionStageMap) -> PositionStageMapValidationResult {
        var errors: [PositionStageMapValidationError] = []
        let goal = map.verificationGoal.trimmingCharacters(in: .whitespacesAndNewlines)
        if goal.isEmpty { errors.append(.emptyGoal) }
        if map.goalFingerprint != PositionGoalFingerprint.make(goal) {
            errors.append(.fingerprintMismatch)
        }
        if !(3 ... 5).contains(map.stages.count) {
            errors.append(.stageCountOutOfRange)
        }
        if Set(map.stages.map(\.id)).count != map.stages.count {
            errors.append(.duplicateStageID)
        }
        let expectedOrders = map.stages.indices.map { $0 + 1 }
        if map.stages.sorted(by: { $0.order < $1.order }).map(\.order) != expectedOrders {
            errors.append(.nonContinuousOrder)
        }

        var criterionIDs = Set<String>()
        for stage in map.stages {
            if stage.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || stage.objective.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                || stage.entryConditions.isEmpty
                || stage.exitConditions.isEmpty
                || stage.evidenceRequirements.isEmpty {
                errors.append(.emptyStageContract)
            }
            let stageCriteria = stage.entryConditions + stage.exitConditions
            for criterion in stageCriteria where !criterionIDs.insert(criterion.id).inserted {
                errors.append(.duplicateCriterionID)
            }
            let localIDs = Set(stageCriteria.map(\.id))
            if stage.evidenceRequirements
                .flatMap(\.satisfiesCriterionIDs)
                .contains(where: { !localIDs.contains($0) }) {
                errors.append(.unknownCriterionReference)
            }
        }
        return .init(errors: Array(Set(errors)).sorted { $0.rawValue < $1.rawValue })
    }
}
```

- [ ] **Step 4: Include the validator in the test runner and verify GREEN**

Add `PositionStageMapValidator.swift` to `swiftc`, then run the script.

Expected: all focused tests pass.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/PositionStageMapValidator.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh
git commit --only mylifeos/mylifeos/Models/PositionStageMapValidator.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh -m "feat: validate dynamic position stage maps"
```

## Task 3: Implement the continuity evaluator

**Files:**

- Create: `mylifeos/mylifeos/Models/PositionContinuityEvaluator.swift`
- Modify: `scripts/position-engine-v1-test-main.swift`
- Modify: `scripts/run-position-engine-v1-tests.sh`

- [ ] **Step 1: Add failing behavior tests**

Add:

```swift
testExperienceUsersWithoutPaymentStayBeforePaidStage()
testLateKeywordCannotSkipRequiredEarlierEvidence()
testAllExitConditionsReturnGoalCompleted()
testMissingFirstEntryEvidenceRequestsMoreEvidence()
```

The key assertions:

```swift
let result = PositionContinuityEvaluator.evaluate(
    stageMap: passiveIncomeMap(),
    matches: [
        match("product-exists", evidence: "product"),
        match("trial-users-exist", evidence: "users")
    ],
    evidence: evidenceFixtures(["product", "users"])
)
expect(result.status == .located, "user must be locatable")
expect(result.currentStageID == "build-source", "no payment means stay in source-building stage")
expect(result.unmetCriterionIDs.contains("first-payment"), "first payment must remain the gap")
```

For the jump test, provide only an evidence fact containing “月入” matched to a late-stage criterion but omit earlier required criterion matches; assert the evaluator does not return the late stage.

- [ ] **Step 2: Run and verify RED**

Expected: compilation fails because `PositionContinuityEvaluator` does not exist.

- [ ] **Step 3: Implement continuity evaluation**

Create:

```swift
import Foundation

struct PositionContinuityResult: Equatable {
    let status: PositionAssessmentStatus
    let currentStageID: String?
    let currentStageOrder: Int?
    let satisfiedMatches: [PositionEvidenceMatch]
    let unmetCriterionIDs: [String]
}

enum PositionContinuityEvaluator {
    static let minimumEvidenceConfidence = 0.70

    static func evaluate(
        stageMap: PositionStageMap,
        matches: [PositionEvidenceMatch],
        evidence: [PositionEvidence]
    ) -> PositionContinuityResult {
        let validEvidenceIDs = Set(
            evidence
                .filter { $0.confidence >= minimumEvidenceConfidence }
                .map(\.id)
        )
        let validMatches = matches.filter { validEvidenceIDs.contains($0.evidenceID) }
        let satisfied = Set(validMatches.map(\.criterionID))
        let stages = stageMap.stages.sorted { $0.order < $1.order }
        var current: PositionStage?

        for stage in stages {
            let requiredEntry = stage.entryConditions.filter(\.required).map(\.id)
            guard requiredEntry.allSatisfy(satisfied.contains) else {
                if current == nil {
                    return .init(
                        status: .needsMoreEvidence,
                        currentStageID: nil,
                        currentStageOrder: nil,
                        satisfiedMatches: validMatches,
                        unmetCriterionIDs: requiredEntry.filter { !satisfied.contains($0) }
                    )
                }
                break
            }
            current = stage
            let requiredExit = stage.exitConditions.filter(\.required).map(\.id)
            if !requiredExit.allSatisfy(satisfied.contains) {
                return .init(
                    status: .located,
                    currentStageID: stage.id,
                    currentStageOrder: stage.order,
                    satisfiedMatches: validMatches,
                    unmetCriterionIDs: requiredExit.filter { !satisfied.contains($0) }
                )
            }
        }

        guard let current else {
            return .init(status: .needsMoreEvidence, currentStageID: nil, currentStageOrder: nil, satisfiedMatches: validMatches, unmetCriterionIDs: [])
        }
        return .init(
            status: .goalCompleted,
            currentStageID: current.id,
            currentStageOrder: current.order,
            satisfiedMatches: validMatches,
            unmetCriterionIDs: []
        )
    }
}
```

- [ ] **Step 4: Update runner and verify GREEN**

Add the new source to `swiftc`; run `zsh scripts/run-position-engine-v1-tests.sh`.

Expected: all continuity tests pass.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/PositionContinuityEvaluator.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh
git commit --only mylifeos/mylifeos/Models/PositionContinuityEvaluator.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh -m "feat: enforce continuous position evaluation"
```

## Task 4: Add evidence collection and filtering

**Files:**

- Create: `mylifeos/mylifeos/Models/PositionEvidenceCollector.swift`
- Modify: `scripts/position-engine-v1-test-main.swift`
- Modify: `scripts/run-position-engine-v1-tests.sh`

- [ ] **Step 1: Add failing evidence tests**

Add tests proving:

```swift
let collected = PositionEvidenceCollector.collect(
    systemFacts: ["已完成产品开发"],
    userFacts: ["我计划下周联系客户", "已有 10 位体验用户"],
    now: Date(timeIntervalSince1970: 100)
)
expect(collected.count == 2, "future plans must be rejected")
expect(collected.first?.source == .system, "system evidence must remain first")
expect(collected.allSatisfy { !$0.fact.contains("计划") }, "plans cannot become evidence")
```

Also test exact-fact deduplication and confidence ordering: system `1.0`, user statement `0.80`, AI extracted `0.72`.

- [ ] **Step 2: Run and verify RED**

Expected: compilation fails because `PositionEvidenceCollector` does not exist.

- [ ] **Step 3: Implement the collector**

Implement:

```swift
import Foundation

enum PositionEvidenceCollector {
    private static let futureMarkers = [
        "计划", "准备", "打算", "想要", "希望", "预计", "下周", "以后", "将会", "应该"
    ]

    static func collect(
        systemFacts: [String],
        userFacts: [String],
        aiExtractedFacts: [String] = [],
        now: Date = Date()
    ) -> [PositionEvidence] {
        let groups: [(PositionEvidenceSource, Double, [String])] = [
            (.system, 1.00, systemFacts),
            (.userStatement, 0.80, userFacts),
            (.aiExtracted, 0.72, aiExtractedFacts)
        ]
        var seen = Set<String>()
        var output: [PositionEvidence] = []
        for (source, confidence, facts) in groups {
            for raw in facts {
                let fact = raw.trimmingCharacters(in: .whitespacesAndNewlines)
                let key = fact.lowercased()
                guard !fact.isEmpty,
                      !futureMarkers.contains(where: fact.contains),
                      seen.insert(key).inserted else { continue }
                output.append(
                    .init(
                        id: stableID(for: "\(source.rawValue)|\(key)"),
                        fact: fact,
                        kind: inferKind(fact),
                        source: source,
                        occurredAt: nil,
                        collectedAt: now,
                        confidence: confidence
                    )
                )
            }
        }
        return output
    }

    private static func inferKind(_ fact: String) -> PositionEvidenceKind {
        if ["付款", "offer", "反馈", "录取", "成交"].contains(where: { fact.localizedCaseInsensitiveContains($0) }) {
            return .externalValidation
        }
        if fact.range(of: #"\d+"#, options: .regularExpression) != nil {
            return .measurement
        }
        if ["产品", "作品", "文档", "原型"].contains(where: fact.contains) {
            return .artifact
        }
        return .behavior
    }

    private static func stableID(for text: String) -> UUID {
        var bytes = Array(text.utf8)
        bytes.append(contentsOf: repeatElement(0, count: max(0, 16 - bytes.count)))
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}
```

- [ ] **Step 4: Update runner and verify GREEN**

Run the focused suite and expect all evidence tests to pass.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/PositionEvidenceCollector.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh
git commit --only mylifeos/mylifeos/Models/PositionEvidenceCollector.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh -m "feat: collect position evidence from completed facts"
```

## Task 5: Enforce the four-answer output gate

**Files:**

- Create: `mylifeos/mylifeos/Models/PositionOutputGate.swift`
- Modify: `scripts/position-engine-v1-test-main.swift`
- Modify: `scripts/run-position-engine-v1-tests.sh`

- [ ] **Step 1: Add failing gate tests**

Create a valid located assessment, then independently remove current stage, reason, next gap, and next action. Assert each returns the corresponding error:

```swift
expect(PositionOutputGate.validate(valid, stageMap: map, evidence: evidence).isValid, "complete assessment must pass")
expect(PositionOutputGate.validate(withoutReason, stageMap: map, evidence: evidence).errors.contains(.missingReason), "reason is mandatory")
expect(PositionOutputGate.validate(withoutGap, stageMap: map, evidence: evidence).errors.contains(.missingGap), "gap is mandatory")
expect(PositionOutputGate.validate(withoutAction, stageMap: map, evidence: evidence).errors.contains(.missingNextAction), "action is mandatory")
```

Add invalid evidence-ID and criterion-ID reference cases.

- [ ] **Step 2: Run and verify RED**

Expected: compilation fails because `PositionOutputGate` does not exist.

- [ ] **Step 3: Implement the gate**

Implement error cases:

```swift
enum PositionOutputGateError: String, Equatable {
    case stageMapMismatch
    case missingCurrentStage
    case missingSatisfiedEvidence
    case missingReason
    case missingGap
    case missingNextAction
    case invalidEvidenceReference
    case invalidCriterionReference
    case invalidFollowUp
}
```

`validate(_:stageMap:evidence:)` must:

- Require all four answer fields for `.located`.
- Require completed stage, reason, completed gap marker, and maintenance/review action for `.goalCompleted`.
- Require no current stage and exactly one non-empty follow-up question for `.needsMoreEvidence`.
- Verify every `evidenceID` exists.
- Verify every criterion reference exists in the stage map.
- Verify `stageMapID` and `stageMapVersion` match.

- [ ] **Step 4: Run and verify GREEN**

Run the focused script and expect every omission test to pass.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/PositionOutputGate.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh
git commit --only mylifeos/mylifeos/Models/PositionOutputGate.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh -m "feat: gate incomplete position assessments"
```

## Task 6: Add AI stage generation and assessment orchestration

**Files:**

- Create: `mylifeos/mylifeos/Models/PositionEngineAIService.swift`
- Create: `mylifeos/mylifeos/Models/PositionEngine.swift`
- Modify: `mylifeos/mylifeos/Models/TerritoryPlanningStageAIService.swift`
- Modify: `mylifeos/mylifeos/Models/TerritoryPlanningPositionAnalysisAIService.swift`
- Modify: `scripts/position-engine-v1-test-main.swift`
- Modify: `scripts/run-position-engine-v1-tests.sh`

- [ ] **Step 1: Add failing orchestration tests with a fake AI client**

Define an injectable protocol:

```swift
protocol PositionEngineAIClient {
    func generateStageMap(input: PositionStageGenerationInput) async throws -> PositionStageMap
    func interpretEvidence(input: PositionEvidenceInterpretationInput) async throws -> PositionAIInterpretation
}
```

Tests must cover:

- Three different goals yield distinct 3–5 stage maps in fake responses.
- First invalid map triggers exactly one directed retry.
- Second invalid map returns `.invalidStageMap`.
- Valid evidence interpretation is passed through the continuity evaluator, so an AI-recommended jump is rejected.
- Insufficient evidence returns one follow-up question.
- Located output contains a real gap and one action bound to a missing criterion.

- [ ] **Step 2: Run and verify RED**

Expected: compile failure for missing AI protocol/input/orchestrator types.

- [ ] **Step 3: Implement `PositionEngineAIService`**

Use the existing `APIConfig` request pattern, but require JSON shaped as:

```json
{
  "stages": [{
    "id": "stable-semantic-key",
    "order": 1,
    "name": "阶段名称",
    "objective": "阶段目标",
    "entry_conditions": [{"id":"...", "description":"...", "required":true}],
    "exit_conditions": [{"id":"...", "description":"...", "required":true}],
    "evidence_requirements": [{
      "id":"...",
      "description":"...",
      "accepted_evidence_kinds":["artifact"],
      "satisfies_criterion_ids":["..."]
    }]
  }]
}
```

The system prompt must explicitly require:

- Exactly 3–5 goal-specific stages.
- No shared generic phase template.
- Entry, exit, and evidence conditions for every stage.
- Final required exit conditions equivalent to the verification goal.
- No current-position input when generating the stage map.

Interpretation JSON must return only evidence-to-criterion matches, explanations, proposed reason, gap summary, next action, confidence, and optional follow-up. It must not be trusted to choose the final stage.

- [ ] **Step 4: Implement `PositionEngine`**

The orchestrator sequence must be:

```swift
let validation = PositionStageMapValidator.validate(stageMap)
guard validation.isValid else { retryOnceOrReturnInvalidStageMap() }
let evidence = PositionEvidenceCollector.collect(...)
let interpretation = try await ai.interpretEvidence(...)
let continuity = PositionContinuityEvaluator.evaluate(
    stageMap: stageMap,
    matches: interpretation.matches,
    evidence: evidence
)
let assessment = assessmentBuilder.build(
    continuity: continuity,
    interpretation: interpretation,
    stageMap: stageMap,
    evidence: evidence
)
guard PositionOutputGate.validate(assessment, stageMap: stageMap, evidence: evidence).isValid
else { return needsMoreEvidenceOrStructuredFailure() }
return assessment
```

Generate the follow-up from the first missing required criterion of the earliest unresolved stage. The question format must ask for a completed fact, for example:

```text
为了判断你是否已进入「获得首笔收入」，请补充：是否已经发生过一笔真实付款？只说已经发生的事实。
```

Remove `stageMappingGuide`, fixed domain evidence ladders, and local 1–4 stage keyword assignment from the active path in `TerritoryPlanningPositionAnalysisAIService`. Preserve only compatibility wrappers needed by callers until Task 8 reconnects them.

- [ ] **Step 5: Update runner and verify GREEN**

The pure test command must compile only Foundation-compatible Position Engine files and fake AI tests; do not include `APIConfig.swift` in this focused target. Keep HTTP code behind the concrete AI client so domain tests use the fake.

Run `zsh scripts/run-position-engine-v1-tests.sh`.

Expected: all orchestration tests pass.

- [ ] **Step 6: Commit**

```bash
git add mylifeos/mylifeos/Models/PositionEngineAIService.swift mylifeos/mylifeos/Models/PositionEngine.swift mylifeos/mylifeos/Models/TerritoryPlanningStageAIService.swift mylifeos/mylifeos/Models/TerritoryPlanningPositionAnalysisAIService.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh
git commit --only mylifeos/mylifeos/Models/PositionEngineAIService.swift mylifeos/mylifeos/Models/PositionEngine.swift mylifeos/mylifeos/Models/TerritoryPlanningStageAIService.swift mylifeos/mylifeos/Models/TerritoryPlanningPositionAnalysisAIService.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh -m "feat: orchestrate ai position assessment"
```

## Task 7: Migrate planning draft persistence and invalidation

**Files:**

- Modify: `mylifeos/mylifeos/Models/TerritoryPlanningDraft.swift`
- Modify: `scripts/position-engine-v1-test-main.swift`
- Modify: `scripts/run-position-engine-v1-tests.sh`

- [ ] **Step 1: Add failing invalidation tests**

Test a pure helper:

```swift
var state = PositionEngineDraftState(
    stageMap: passiveIncomeMap(),
    evidence: evidenceFixtures(["product"]),
    assessment: validAssessment()
)
state.invalidateIfGoalChanged(to: "减重 10 公斤")
expect(state.stageMap == nil, "goal change must invalidate stage map")
expect(state.assessment == nil, "goal change must invalidate assessment")
expect(!state.evidence.isEmpty, "raw evidence remains available for rematching")
```

Also test that changing only stage-map version invalidates the assessment.

- [ ] **Step 2: Run and verify RED**

Expected: missing `PositionEngineDraftState`.

- [ ] **Step 3: Add persisted draft state**

Add to `PositionEngineModels.swift`:

```swift
struct PositionEngineDraftState: Equatable, Codable {
    var stageMap: PositionStageMap?
    var evidence: [PositionEvidence]
    var assessment: PositionAssessment?

    mutating func invalidateIfGoalChanged(to verificationGoal: String) {
        let newFingerprint = PositionGoalFingerprint.make(verificationGoal)
        guard stageMap?.goalFingerprint != newFingerprint else { return }
        stageMap = nil
        assessment = nil
    }

    mutating func installStageMap(_ newMap: PositionStageMap) {
        if assessment?.stageMapID != newMap.id || assessment?.stageMapVersion != newMap.version {
            assessment = nil
        }
        stageMap = newMap
    }
}
```

Add to `TerritoryPlanningDraft`:

```swift
var positionEngine: PositionEngineDraftState = .init(
    stageMap: nil,
    evidence: [],
    assessment: nil
)
```

Keep old fields temporarily as read-only compatibility projections populated from the new assessment. Do not let old `planningStageId`, `planningStageTitle`, `evidencePhaseLabel`, or `positionEvidenceSummary` feed engine decisions.

- [ ] **Step 4: Verify GREEN**

Run the focused suite.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/PositionEngineModels.swift mylifeos/mylifeos/Models/TerritoryPlanningDraft.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh
git commit --only mylifeos/mylifeos/Models/PositionEngineModels.swift mylifeos/mylifeos/Models/TerritoryPlanningDraft.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh -m "feat: persist position engine state"
```

## Task 8: Reconnect the planning flow without UI redesign

**Files:**

- Modify: `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`
- Modify: `mylifeos/mylifeos/Views/TerritoryPlanningLocatePositionPage.swift`
- Modify: `mylifeos/mylifeos/Views/TerritoryPlanningPositionAnalysisChatPage.swift`
- Modify: `scripts/position-engine-v1-test-main.swift`
- Modify: `scripts/run-position-engine-v1-tests.sh`

- [ ] **Step 1: Add failing source-level flow guards**

Add a source audit test that reads the three Swift files and asserts:

```swift
expect(!locatePage.contains("selectedStageId = stageId"), "page must not let users set stage")
expect(!locatePage.contains("确认位置：阶段"), "page must not offer user stage confirmation")
expect(!chatPage.contains("onConfirmStage"), "chat must submit evidence, not confirm a stage")
expect(blueprint.contains("PositionOutputGate.validate"), "flow must gate progression")
expect(blueprint.contains("positionEngine.assessment"), "flow must persist the full assessment")
```

Pass repository root through `POSITION_ENGINE_TEST_ROOT` in the runner.

- [ ] **Step 2: Run and verify RED**

Expected: source audit fails on current manual stage selection and confirmation code.

- [ ] **Step 3: Reconnect `BlueprintPageLayout`**

Replace:

- `applyInitialEvidencePositionIfNeeded()`
- `handleLocatePositionConfirm(stageId:stageTitle:)`
- `handlePositionAnalysisConfirm(...)`
- current-position input to stage generation

with:

```swift
@MainActor
private func refreshPositionAssessment(additionalUserFact: String? = nil) async {
    let goal = planningDraft.specificGoal.trimmingCharacters(in: .whitespacesAndNewlines)
    planningDraft.positionEngine.invalidateIfGoalChanged(to: goal)

    let result = await positionEngine.assess(
        verificationGoal: goal,
        endpoint: planningDraft.endpoint,
        northStar: planningNorthStarFromChat(),
        existingState: planningDraft.positionEngine,
        systemFacts: positionSystemFacts(),
        additionalUserFact: additionalUserFact
    )
    planningDraft.positionEngine = result.state
    syncLegacyPositionFieldsFromAssessment()
    showPositionAnalysisChat = result.state.assessment?.status == .needsMoreEvidence
}
```

Progression to `.obstacle` is allowed only when:

```swift
guard let map = planningDraft.positionEngine.stageMap,
      let assessment = planningDraft.positionEngine.assessment,
      [.located, .goalCompleted].contains(assessment.status),
      PositionOutputGate.validate(
          assessment,
          stageMap: map,
          evidence: planningDraft.positionEngine.evidence
      ).isValid
else { return }
planningFlowStep = .obstacle
```

Do not pass `currentPosition` into stage-map generation.

- [ ] **Step 4: Make locate page read-only**

Change its input to:

```swift
let stageMap: PositionStageMap?
let assessment: PositionAssessment?
let onContinue: () -> Void
let onAddEvidence: () -> Void
```

The existing visual shell may remain, but:

- Stage markers derive from `stageMap.stages`.
- Current/completed state derives from `assessment.currentStageOrder`.
- Marker taps may inspect details but cannot mutate the current stage.
- The primary action says “继续规划” and invokes `onContinue`.
- The content binds the existing text areas to `reason`, `nextStageGap.summary`, and `nextAction.action`.
- No new visual system, colors, illustrations, or animations are introduced.

- [ ] **Step 5: Make evidence chat reassess instead of confirm**

Replace `onConfirmStage` with:

```swift
let onSubmitEvidence: (String) async -> PositionAssessment?
```

After each user message:

- Call `onSubmitEvidence(line)`.
- Append the returned reason or follow-up question.
- Close the overlay automatically only for `.located` or `.goalCompleted`.
- Never expose a stage-picker or “confirm stage” button.

- [ ] **Step 6: Run focused tests and source audit**

Run:

```bash
zsh scripts/run-position-engine-v1-tests.sh
```

Expected: all domain and source-guard tests pass.

- [ ] **Step 7: Build the iOS app**

Run:

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -derivedDataPath /Volumes/SSD/Xcode/DerivedData-position-engine-v1 \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 8: Commit**

```bash
git add mylifeos/mylifeos/Views/BlueprintPageLayout.swift mylifeos/mylifeos/Views/TerritoryPlanningLocatePositionPage.swift mylifeos/mylifeos/Views/TerritoryPlanningPositionAnalysisChatPage.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh
git commit --only mylifeos/mylifeos/Views/BlueprintPageLayout.swift mylifeos/mylifeos/Views/TerritoryPlanningLocatePositionPage.swift mylifeos/mylifeos/Views/TerritoryPlanningPositionAnalysisChatPage.swift scripts/position-engine-v1-test-main.swift scripts/run-position-engine-v1-tests.sh -m "refactor: make current position evidence driven"
```

## Task 9: Remove active fixed-stage fallbacks and run acceptance verification

**Files:**

- Modify: `mylifeos/mylifeos/Models/TerritoryPlanningPathPersonalizer.swift`
- Modify: `mylifeos/mylifeos/Models/TerritoryPlanningStageAIService.swift`
- Modify: `mylifeos/mylifeos/Models/TerritoryPlanningPositionAnalysisAIService.swift`
- Modify: `scripts/position-engine-v1-test-main.swift`

- [ ] **Step 1: Add failing anti-regression assertions**

Assert active Position Engine sources do not contain fixed positioning behavior:

```swift
let forbidden = [
    "阶段 1：想法期/准备期",
    "recommendedStageId must",
    "(1 ... 4).contains",
    "initialStageId: Int = 2",
    "确认路线阶段"
]
for phrase in forbidden {
    expect(!activeSources.contains(phrase), "active engine must not contain fixed stage rule: \(phrase)")
}
```

Also assert the three goal fixtures have different stage IDs/names and counts within 3–5.

- [ ] **Step 2: Run and verify RED**

Expected: current compatibility/fallback code still triggers at least one forbidden assertion.

- [ ] **Step 3: Remove active fallbacks**

- Ensure `TerritoryPlanningPathPersonalizer` only adapts a valid `PositionStageMap` for legacy display consumers; it must not invent a positioning map.
- Ensure `TerritoryPlanningStageAIService.localGoalStages` is not called by the Position Engine path.
- Delete fixed 1–4 position mapping, evidence ladders, and user-confirmable stage output from `TerritoryPlanningPositionAnalysisAIService`.
- Keep unrelated obstacle suggestions and downstream blueprint compatibility intact.

- [ ] **Step 4: Run all focused acceptance tests**

Run `zsh scripts/run-position-engine-v1-tests.sh`.

Expected: `PASS Position Engine V1`, including:

- Dynamic 3–5 stages.
- Target-specific contracts for passive income, programmer Offer, and 10 kg weight loss.
- Evidence confidence threshold.
- No keyword stage jumps.
- Goal completion.
- Evidence insufficiency.
- Four-answer gate.
- Goal/version invalidation.
- No manual stage override.

- [ ] **Step 5: Run final Xcode build**

Run the Task 8 `xcodebuild` command again with a fresh derived-data path suffix `-final`.

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 6: Inspect the exact diff**

Run:

```bash
git diff --check
git status --short
git diff --stat HEAD~9..HEAD
```

Verify every changed production line traces to Position Engine V1 and no UI styling files or unrelated modules were changed.

- [ ] **Step 7: Commit cleanup**

```bash
git add mylifeos/mylifeos/Models/TerritoryPlanningPathPersonalizer.swift mylifeos/mylifeos/Models/TerritoryPlanningStageAIService.swift mylifeos/mylifeos/Models/TerritoryPlanningPositionAnalysisAIService.swift scripts/position-engine-v1-test-main.swift
git commit --only mylifeos/mylifeos/Models/TerritoryPlanningPathPersonalizer.swift mylifeos/mylifeos/Models/TerritoryPlanningStageAIService.swift mylifeos/mylifeos/Models/TerritoryPlanningPositionAnalysisAIService.swift scripts/position-engine-v1-test-main.swift -m "refactor: remove fixed position stage fallbacks"
```

## Final acceptance checklist

- [ ] AI generates 3–5 stages from the verification goal.
- [ ] Every stage has entry, exit, and bound evidence requirements.
- [ ] Stage-map validation rejects malformed or generic incomplete contracts.
- [ ] System evidence is preferred; plans and wishes are rejected.
- [ ] Confidence below 0.70 cannot satisfy a required criterion alone.
- [ ] Highest continuously satisfied stage wins.
- [ ] Missing first-stage entry evidence produces `needsMoreEvidence`, not stage 1.
- [ ] AI cannot force a stage jump.
- [ ] Located output answers where, why, gap, and next action.
- [ ] Goal completion has no fake next stage.
- [ ] Goal or stage-map version changes invalidate the assessment.
- [ ] Users can correct evidence but cannot set their stage.
- [ ] Existing page styling is not redesigned.
- [ ] Focused Position Engine regression suite passes.
- [ ] iOS simulator build succeeds.
