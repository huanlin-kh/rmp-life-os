# Planning Fresh-Install Submission Recovery Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make “让 AI 理解目标” reliably submit on a fresh or repeated launch, expose persistence/AI failures, and make retry complete the missing persistence step without duplicate goals.

**Architecture:** Keep `PlanningApplicationSession` and `PlanningCoordinator` as the unique entry and coordinator. Resolve the normal empty-install migration result to the existing writable SwiftData repository, publish accepted loading state before asynchronous effects, convert thrown saves into the existing failed flow presentation, and teach goal-analysis retry to recreate the initial aggregate only when no aggregate version was persisted.

**Tech Stack:** Swift 6/Swift Concurrency, SwiftData, SwiftUI observable state, existing Planning Mock Flow state machine, shell-driven Swift regression harness, Vitest governance checks, Xcode iOS Debug build.

---

## File map

- Create `docs/EngineeringFoundation/Planning-Fresh-Install-Submission-Recovery-Exception-Human-Authorization-Record.md`: exact frozen exception boundary and approval record.
- Create `scripts/test-planning-fresh-install-submission-recovery.swift`: behavioral regression harness for bootstrap, retry effects, coordinator loading/failure/recovery, and migration preservation.
- Create `scripts/run-planning-fresh-install-submission-recovery-tests.sh`: isolated macOS Swift compiler/test runner.
- Modify `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift`: make `.noEligibleSource` a writable empty-store result.
- Modify `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift`: recreate the initial aggregate before retrying goal analysis only when it was never persisted.
- Modify `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`: publish loading, preserve retry inputs, surface save failure, and execute a correct retry.
- No view, bridge, schema, migration source, composition, prompt, asset, or Action Expedition file changes are allowed.

### Task 1: Record the exact frozen exception

**Files:**
- Create: `docs/EngineeringFoundation/Planning-Fresh-Install-Submission-Recovery-Exception-Human-Authorization-Record.md`

- [ ] **Step 1: Write the authorization record**

```markdown
# Planning Fresh-Install Submission Recovery Exception Human Authorization Record

## Decision

- Decision date: 2026-08-11
- Human decision: APPROVED
- Source: active Codex task; user explicitly answered “批准” and approved the written design.
- Design authority: `docs/superpowers/specs/2026-08-11-planning-fresh-install-submission-recovery-design.md`

## Authorized production paths

1. `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift`
2. `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift`
3. `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`

## Authorized validation and governance paths

1. `scripts/test-planning-fresh-install-submission-recovery.swift`
2. `scripts/run-planning-fresh-install-submission-recovery-tests.sh`
3. This authorization record, the approved design, its implementation plan, and the final verification record.

## Boundaries

- Purpose: empty SwiftData startup, visible submit state, visible retryable failure, and correct initial-save retry only.
- No Planning entry bypass, direct UI persistence, schema/migration-source change, prompt change, or unrelated refactor.
- Any additional production path requires a new human scope decision before modification.
- Validation must include focused red-green tests, iOS Debug Build, repeated cold launches, and full-suite regression comparison.
```

- [ ] **Step 2: Verify the record contains the approved allowlist**

Run:

```bash
rg -n "APPROVED|PlanningPersistenceBootstrap|PlanningMockFlowEngine|PlanningCoordinator|No Planning entry bypass" docs/EngineeringFoundation/Planning-Fresh-Install-Submission-Recovery-Exception-Human-Authorization-Record.md
```

Expected: all five required authority/boundary lines are present.

- [ ] **Step 3: Commit only the authorization record**

```bash
git add docs/EngineeringFoundation/Planning-Fresh-Install-Submission-Recovery-Exception-Human-Authorization-Record.md
git commit --only docs/EngineeringFoundation/Planning-Fresh-Install-Submission-Recovery-Exception-Human-Authorization-Record.md -m "docs: authorize planning fresh-install recovery"
```

### Task 2: Build the focused regression harness

**Files:**
- Create: `scripts/test-planning-fresh-install-submission-recovery.swift`
- Create: `scripts/run-planning-fresh-install-submission-recovery-tests.sh`

- [ ] **Step 1: Create the Swift harness with real repository and migration doubles**

The harness must define these concrete doubles and helpers, then execute named async cases from `@main`:

```swift
import Foundation
import SwiftData

private struct RecoveryTestFailure: Error, CustomStringConvertible {
    let description: String
}

private func require(_ condition: @autoclosure () -> Bool, _ message: String) throws {
    guard condition() else { throw RecoveryTestFailure(description: message) }
}

private actor RecoveryRepository: PlanningAggregateRepository {
    private var aggregate: PlanningContractAggregate?
    private var remainingSaveFailures: Int
    private(set) var saveCalls = 0

    init(aggregate: PlanningContractAggregate? = nil, failFirstSaves: Int = 0) {
        self.aggregate = aggregate
        remainingSaveFailures = failFirstSaves
    }

    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt {
        saveCalls += 1
        if remainingSaveFailures > 0 {
            remainingSaveFailures -= 1
            throw PlanningPersistenceError(
                code: .ioOperationFailed,
                context: PlanningPersistenceSafeContext(
                    goalId: request.aggregate.id, artifactId: nil,
                    expectedVersion: request.expectedStoredVersion,
                    actualVersion: nil, recoveredFromVersion: nil))
        }
        aggregate = request.aggregate
        return PlanningCommitReceipt(
            goalId: request.aggregate.id,
            storedVersion: request.aggregate.aggregateVersion,
            commitHash: "recovery-test",
            committedAt: request.savedAt,
            warnings: [])
    }

    func load(goalId: String) async throws -> PlanningLoadResult {
        guard let aggregate, aggregate.id == goalId else {
            throw PlanningPersistenceError(code: .goalNotFound, context: nil)
        }
        return PlanningLoadResult(
            aggregate: aggregate, source: .primary,
            recoveredFromVersion: nil, warnings: [])
    }

    func list() async throws -> [PlanningStoredGoalSummary] {
        guard let aggregate else { return [] }
        return [PlanningStoredGoalSummary(
            goalId: aggregate.id,
            aggregateVersion: aggregate.aggregateVersion,
            normalizedText: aggregate.goal.normalizedText,
            goalStatus: aggregate.goal.status,
            updatedAt: aggregate.goal.updatedAt)]
    }

    func recover(goalId: String) async throws -> PlanningRecoveryResult {
        PlanningRecoveryResult(
            goalId: goalId,
            restoredVersion: aggregate?.aggregateVersion ?? 0,
            quarantinedArtifactIds: [], indexRebuilt: false, warnings: [])
    }

    func saves() -> Int { saveCalls }
}

private actor RecoveryMigrationRunner: PlanningLegacyMigrationRunning {
    let run: PlanningLegacyMigrationBootstrapRun
    init(_ outcome: PlanningLegacyMigrationOutcome) {
        run = PlanningLegacyMigrationBootstrapRun(
            outcome: outcome,
            selectedFallbackEvidence: nil,
            readOnlyRecoveryEvidence: nil)
    }
    func runForBootstrap() async throws -> PlanningLegacyMigrationBootstrapRun { run }
}

private struct RecoveryClock: PlanningClock {
    func nowISO8601() -> String { "2026-08-11T00:00:00Z" }
    func wait(milliseconds: Int) async throws {}
}

private func fixtureAggregate(_ path: String) throws -> PlanningContractAggregate {
    let data = try Data(contentsOf: URL(fileURLWithPath: path))
    let envelope = try JSONSerialization.jsonObject(with: data) as! [String: Any]
    let value = try JSONSerialization.data(withJSONObject: envelope["value"]!)
    return try JSONDecoder().decode(PlanningContractAggregate.self, from: value)
}
```

The completed harness will add the individual cases in Tasks 3–5 and print sorted JSON:

```swift
let output: [String: Any] = ["failures": failures.sorted(), "passed": passed]
let data = try JSONSerialization.data(withJSONObject: output, options: [.sortedKeys])
print(String(decoding: data, as: UTF8.self))
if !failures.isEmpty { exit(1) }
```

- [ ] **Step 2: Create the isolated runner**

```bash
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD_DIR="$(mktemp -d "${TMPDIR:-/tmp}/planning-fresh-install-recovery.XXXXXX")"
trap 'rm -rf "$BUILD_DIR"' EXIT INT TERM
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"

xcrun --sdk macosx swiftc \
  -parse-as-library \
  -swift-version 5 \
  -warnings-as-errors \
  -default-isolation MainActor \
  -enable-upcoming-feature DisableOutwardActorInference \
  -enable-upcoming-feature InferSendableFromCaptures \
  -enable-upcoming-feature GlobalActorIsolatedTypesUsability \
  -enable-upcoming-feature MemberImportVisibility \
  -enable-upcoming-feature InferIsolatedConformances \
  -enable-upcoming-feature NonisolatedNonsendingByDefault \
  -sdk "$SDK_PATH" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalReadinessEngine.swift" \
  "$ROOT/mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningPersistence/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/PlanningMockFlow/"*.swift \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataMigrationContract.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRecords.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataSchema.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataContainer.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataCodec.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataFreshVerifier.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyFileSource.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyUserDefaultsSource.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyReadOnlyRepository.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyMigration.swift" \
  "$ROOT/mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift" \
  "$ROOT/scripts/test-planning-fresh-install-submission-recovery.swift" \
  -o "$BUILD_DIR/planning-fresh-install-recovery-tests"

"$BUILD_DIR/planning-fresh-install-recovery-tests" \
  "$ROOT/tests/fixtures/planning/valid/full-aggregate.json" \
  "$ROOT/mylifeos/mylifeos/Resources/PlanningMockFlow"
```

- [ ] **Step 3: Make the runner executable and verify the empty harness compiles**

Run:

```bash
chmod +x scripts/run-planning-fresh-install-submission-recovery-tests.sh
./scripts/run-planning-fresh-install-submission-recovery-tests.sh
```

Expected before cases are added: `{"failures":[],"passed":0}`.

### Task 3: Repair empty-store bootstrap with TDD

**Files:**
- Modify: `scripts/test-planning-fresh-install-submission-recovery.swift`
- Modify: `mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift:264`

- [ ] **Step 1: Add the failing fresh-install bootstrap case**

```swift
await run("empty install uses writable SwiftData") {
    let aggregate = try fixtureAggregate(fixturePath)
    let repository = RecoveryRepository()
    let bootstrap = PlanningPersistenceBootstrap(
        swiftDataRepository: repository,
        migrationRunner: RecoveryMigrationRunner(
            .noEligibleSource(completedFileGoalIds: [])))

    _ = try await bootstrap.save(PlanningSaveRequest(
        aggregate: aggregate,
        expectedStoredVersion: 0,
        savedAt: aggregate.goal.updatedAt))
    let listed = try await bootstrap.list()
    let state = await bootstrap.bootstrapState()

    try require(state.kind == .swiftDataReady, "empty install was not ready")
    try require(state.migrationId == "fresh-install-empty-store-v1", "wrong fresh marker")
    try require(listed.map(\.goalId) == [aggregate.id], "save did not reach SwiftData")
}
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
./scripts/run-planning-fresh-install-submission-recovery-tests.sh
```

Expected: FAIL in `empty install uses writable SwiftData` with `PlanningPersistenceBootstrapError`/`UNAVAILABLE` because `.noEligibleSource` still selects `PlanningPersistenceRejectedRepository`.

- [ ] **Step 3: Make the minimal bootstrap change**

Replace only the `.noEligibleSource` branch with:

```swift
case .noEligibleSource:
  return Resolution(
    state: readyState(migrationId: "fresh-install-empty-store-v1"),
    repository: swiftDataRepository)
```

- [ ] **Step 4: Run the focused test and verify GREEN**

Run:

```bash
./scripts/run-planning-fresh-install-submission-recovery-tests.sh
```

Expected: `{"failures":[],"passed":1}`.

### Task 4: Make initial-save retry state-machine correct with TDD

**Files:**
- Modify: `scripts/test-planning-fresh-install-submission-recovery.swift`
- Modify: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift:267`

- [ ] **Step 1: Add failing retry-effect cases**

Construct a failed goal-analysis state whose active request is retained, then assert both branches:

```swift
func failedGoalAnalysisState(version: Int?) -> PlanningMockFlowState {
    PlanningMockFlowState(
        schemaVersion: "1.0.0", route: .goalInput, status: .failed,
        aggregateVersion: version, presentationBackStack: [],
        activeRequest: PlanningMockRequestMetadata(
            requestId: "request-original", requestFingerprint: "fingerprint-original",
            responsibility: .goalAnalysis, goalId: "goal-original",
            targetId: nil, issuedAt: "2026-08-11T00:00:00Z"),
        processedCommandIds: ["submit-original"],
        facts: PlanningMockFlowFacts(
            hasGoal: nil, hasGoalUnderstanding: nil,
            goalUnderstandingConfirmed: nil, hasStageSkeleton: nil,
            selectedStageId: nil, positioningStatus: nil,
            questGenerationStatus: nil, hasCurrentQuest: nil,
            hasMilestones: nil, openedMilestoneId: nil,
            hasOpenedMilestoneSteps: nil, hasTodayActionLink: nil),
        error: PlanningMockFlowError(
            code: .saveFailed, message: "无法保存目标，请重试。", retryable: true))
}

let retry = PlanningMockFlowCommand(
    schemaVersion: "1.0.0", commandId: "retry-1", goalId: nil,
    expectedAggregateVersion: nil, occurredAt: "2026-08-11T00:00:00Z",
    type: .retryActiveRequest, payload: .object([:]))

let missing = PlanningMockFlowEngine.transition(
    state: failedGoalAnalysisState(version: nil), command: retry)
try require(missing.accepted, "fresh retry rejected")
try require(missing.effects.count == 2, "fresh retry did not recreate goal")
guard case .createGoal = missing.effects[0],
      case .requestGoalAnalysis = missing.effects[1] else {
    throw RecoveryTestFailure(description: "fresh retry effects are out of order")
}

let persisted = PlanningMockFlowEngine.transition(
    state: failedGoalAnalysisState(version: 1), command: retry)
try require(persisted.effects.count == 1, "AI retry recreated persisted goal")
guard case .requestGoalAnalysis = persisted.effects[0] else {
    throw RecoveryTestFailure(description: "persisted retry has wrong effect")
}
```

- [ ] **Step 2: Run the test and verify RED**

Expected: FAIL with `fresh retry did not recreate goal` because current retry emits only the request effect.

- [ ] **Step 3: Implement the minimum retry distinction**

In `PlanningMockFlowEngine.retry`, build effects as follows:

```swift
var effects: [PlanningMockFlowEffect] = []
if request.responsibility == .goalAnalysis, state.aggregateVersion == nil {
    effects.append(.createGoal(requestId: request.requestId))
}
effects.append(requestEffect(request))
if request.responsibility == .currentQuest {
    effects.append(.waitForMinimumTransition(milliseconds: 3000))
}
```

Leave request identity/fingerprint generation and all other retry rules unchanged.

- [ ] **Step 4: Run focused tests and verify GREEN**

Expected: `{"failures":[],"passed":3}`.

### Task 5: Publish loading and visible retryable save failure with TDD

**Files:**
- Modify: `scripts/test-planning-fresh-install-submission-recovery.swift`
- Modify: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift:108-130,190-220,818-830`

- [ ] **Step 1: Add the failing save-failure recovery case**

Load the `happy-path` scenario, inject one failed save, and submit the scenario goal:

```swift
let catalog = PlanningMockScenarioCatalog(loader: .directory(resourcesURL))
let scenario = try catalog.scenario(id: "happy-path")
let repository = RecoveryRepository(failFirstSaves: 1)
let coordinator = PlanningCoordinator(
    repository: repository,
    generator: PlanningMockAdapter(scenario: scenario),
    clock: RecoveryClock(),
    todayLinker: PlanningMockTodayActionLinker(),
    goalInput: scenario.goalInput)

await coordinator.send(submitCommand(input: scenario.goalInput, id: "submit-fails"))
try require(coordinator.viewState.route == .goalInput, "save failure changed route")
try require(coordinator.viewState.status == .failed, "save failure stayed invisible")
try require(coordinator.viewState.error?.code == .saveFailed, "wrong save error code")
try require(coordinator.viewState.error?.retryable == true, "save failure cannot retry")

await coordinator.send(retryCommand(id: "retry-succeeds"))
try require(coordinator.viewState.route == .goalUnderstanding, "retry did not advance")
try require((try await repository.list()).count == 1, "retry created duplicate goals")
try require(await repository.saves() == 3, "expected failed create, saved create, generated save")
```

- [ ] **Step 2: Run and verify RED**

Expected: FAIL with `save failure stayed invisible` because `PlanningCoordinator.send` restores the prior content state.

- [ ] **Step 3: Publish the accepted transition before effects**

Move working state outside the `do`, present it before the first awaited effect, and keep the last confirmed aggregate for rollback:

```swift
var workingFlow = transition.state
var workingAggregate = aggregate
flowState = workingFlow
viewState = (try? PlanningMockFlowPresenter.present(
    state: workingFlow,
    aggregate: workingAggregate,
    goalInput: goalInput
)) ?? confirmedView

do {
    try await execute(
        transition.effects,
        command: command,
        flow: &workingFlow,
        aggregate: &workingAggregate)
    flowState = workingFlow
    aggregate = workingAggregate
    viewState = try PlanningMockFlowPresenter.present(
        state: workingFlow, aggregate: workingAggregate, goalInput: goalInput)
} catch is CancellationError {
    flowState = confirmedFlow
    aggregate = confirmedAggregate
    viewState = confirmedView
} catch {
    aggregate = confirmedAggregate
    guard let request = workingFlow.activeRequest else {
        flowState = confirmedFlow
        viewState = confirmedView
        return
    }
    let failed = PlanningMockFlowEngine.apply(
        state: workingFlow,
        event: .requestFailed(
            requestId: request.requestId,
            requestFingerprint: request.requestFingerprint,
            error: Self.flowError(error)))
    guard failed.accepted,
          let failedView = try? PlanningMockFlowPresenter.present(
              state: failed.state,
              aggregate: confirmedAggregate,
              goalInput: goalInput) else {
        flowState = confirmedFlow
        viewState = confirmedView
        return
    }
    flowState = failed.state
    viewState = failedView
}
```

- [ ] **Step 4: Let retry recreate the original goal from coordinator-owned input**

In `.createGoal`, accept submit payload when present and otherwise use `goalInput` only for `.retryActiveRequest`. Resolve the original request goal ID before constructing the aggregate:

```swift
let nextInput: PlanningMockScenarioGoalInput
if case let .object(payload) = command.payload,
   case let .string(goalText)? = payload["goal"],
   case let .string(deadline)? = payload["deadline"] {
    let context: String?
    if case let .string(value)? = payload["optionalContext"] { context = value }
    else { context = nil }
    nextInput = PlanningMockScenarioGoalInput(
        goal: goalText, deadline: deadline, optionalContext: context)
} else if command.type == .retryActiveRequest,
          !goalInput.goal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
          !goalInput.deadline.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
    nextInput = goalInput
} else {
    throw PlanningMockRuntimeError.malformedCandidate
}
goalInput = nextInput
let goalID = command.goalId ?? flow.activeRequest?.goalId ?? "goal:\(command.commandId)"
let created = Self.makeInitialAggregate(
    id: goalID,
    input: nextInput,
    commandId: command.commandId,
    occurredAt: command.occurredAt)
```

- [ ] **Step 5: Map persistence failures distinctly**

At the start of `flowError`:

```swift
if error is PlanningPersistenceError || error is PlanningPersistenceBootstrapError
    || (error as? PlanningMockRuntimeError) == .saveFailed {
    return PlanningMockFlowError(
        code: .saveFailed,
        message: "无法保存目标，请重试。",
        retryable: true)
}
```

- [ ] **Step 6: Run focused tests and verify GREEN**

Expected: all focused cases pass, including retry with exactly one listed goal.

- [ ] **Step 7: Add and verify the gated loading-state case**

Add a repository double whose first `save` waits on a checked continuation. Start `coordinator.send` in a task, wait until `save` starts, and assert:

```swift
try require(coordinator.viewState.status == .loading, "loading was not published")
guard case let .goalInput(presentation) = coordinator.viewState.presentation else {
    throw RecoveryTestFailure(description: "loading left goal input")
}
try require(!presentation.canSubmit, "duplicate submit remained enabled")
```

Release the gate and await the send task. Expected: focused suite remains green.

### Task 6: Verify preserved semantics and unique entry

**Files:**
- Modify: `scripts/test-planning-fresh-install-submission-recovery.swift`

- [ ] **Step 1: Add bootstrap preservation cases**

Add assertions for these existing outcomes:

```swift
// `.alreadyCompleted` delegates writes and reports the original migration ID.
// `.sourceUnavailable` rejects save and reports `.unavailable`.
// `.sourceConflict` remains read-only recovery.
// `.failed` without valid fallback evidence remains unavailable.
```

Each case must perform a repository operation as well as inspect `bootstrapState`; state-only tests are insufficient.

- [ ] **Step 2: Run the complete focused suite**

Run:

```bash
./scripts/run-planning-fresh-install-submission-recovery-tests.sh
```

Expected: exit 0, no failures, and a stable explicit passed count recorded from the finished harness.

- [ ] **Step 3: Verify no unauthorized file was modified**

Run:

```bash
git diff --name-only HEAD -- \
  mylifeos/mylifeos/Models/PlanningSwiftData \
  mylifeos/mylifeos/Models/PlanningMockFlow \
  mylifeos/mylifeos/Views/PlanningMockFlow \
  mylifeos/mylifeos/Application/Planning
```

Expected production paths from this task: exactly the three authorized files. Existing unrelated worktree changes must be identified separately and preserved.

### Task 7: Product build and repeated-launch acceptance

**Files:**
- Create: `docs/EngineeringFoundation/Planning-Fresh-Install-Submission-Recovery-Verification-Record.md`

- [ ] **Step 1: Run applicable Planning and governance tests**

Run the focused test, Planning kernel suites discoverable in `package.json`/Vitest, and the governance gate. Record commands, totals, and any baseline-only failures.

- [ ] **Step 2: Run iOS Debug Build**

Run:

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeosPersonal \
  -configuration Debug \
  -sdk iphonesimulator \
  -derivedDataPath /tmp/codex-planning-fresh-install-build \
  CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 3: Verify clean install and four cold launches**

On one simulator:

1. Terminate and uninstall `com.hl.mylifeos.personal`.
2. Install the fresh Debug product.
3. Launch, open Planning, tap “让 AI 理解目标”, and observe loading then goal understanding or a visible retryable service error.
4. Terminate and cold-launch four times.
5. On every launch, verify the Planning page can resume and can still accept a new permitted submission; it must not alternate between one usable page and one inert page.
6. Capture accessibility state/log evidence for the primary button and resulting status on every round.

- [ ] **Step 4: Run the full repository test suite**

Run:

```bash
npm test
```

Expected: no new failures relative to the recorded worktree baseline. Report all existing failures by exact test name; do not describe a nonzero run as passing.

- [ ] **Step 5: Write the verification record**

Record:

```markdown
# Planning Fresh-Install Submission Recovery Verification Record

- Focused regression: command, passed count, exit code
- Planning/governance suites: command, totals, exit code
- iOS Debug Build: command and result
- Simulator clean install: result
- Cold launches 1–4: page, tap state, resulting route/status
- Injected persistence failure: visible message and retry result
- Injected AI failure: visible message and retry result
- Full repository baseline comparison: old failures, new failures
- Authorized production paths: exact three-file list
- Rollback: exact commit/path set
```

- [ ] **Step 6: Commit only the authorized implementation and evidence**

Stage explicit paths only. Inspect `git diff --cached --name-only` before commit and ensure unrelated user files are not included.

## Plan self-review

- Spec coverage: empty-store bootstrap, immediate loading, visible error, initial-save retry, AI-only retry, duplicate prevention, preserved migration states, build, repeated cold launches, and baseline comparison each map to a task.
- Scope: three production files only; view/bridge/schema/migration source/composition/prompt/assets are excluded.
- Type consistency: current repository API uses `PlanningStoredGoalSummary`; flow errors use `.saveFailed`; retry uses the retained `PlanningMockRequestMetadata.goalId`.
- Placeholder scan: no implementation step contains `TBD`, `TODO`, or an unspecified “handle errors” instruction.
