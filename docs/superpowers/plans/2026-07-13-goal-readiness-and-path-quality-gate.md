# Goal Readiness and Path Quality Gate Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Prevent underspecified goals and generic fallbacks from reaching the growth-path success screen by adding structured clarification, explicit stage transitions, independent quality review, and accepted-only persistence.

**Architecture:** A fact-only profile analyzer produces a structured patch; a deterministic readiness engine selects missing dimensions; a clarification service generates one option question at a time. Only a ready profile reaches the Architect, whose output passes deterministic validation and a fresh-context Critic before one atomic store write and frontend projection.

**Tech Stack:** Swift 5, SwiftUI, Foundation URLSession, Codable JSON contracts, Swift command-line contract tests, Vitest source-integration tests, Xcode simulator build.

---

## File Structure

- Create `docs/GoalReadinessKnowledgeLibrary.md`: readiness dimensions, domain profiles, question priority, and forbidden inference rules.
- Create `docs/GoalReadinessContract.md`: profile, patch, question, state, and permission contracts.
- Create `mylifeos/mylifeos/Models/GoalReadinessModels.swift`: Codable value types and strict parsers.
- Create `mylifeos/mylifeos/Models/GoalReadinessEngine.swift`: deterministic patch merge, missing-dimension selection, and readiness decision.
- Create `mylifeos/mylifeos/Models/GoalProfileAnalysisAIService.swift`: fact-only extraction from the original goal.
- Create `mylifeos/mylifeos/Models/GoalClarificationAIService.swift`: one-question generation and custom-answer normalization.
- Modify `mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift`: explicit state transitions and evidence mappings.
- Create `mylifeos/mylifeos/Models/GoalPathCriticAIService.swift`: fresh-context semantic review contract.
- Create `mylifeos/mylifeos/Models/GoalPathQualityGate.swift`: deterministic validation, one repair, and critic orchestration.
- Modify `mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift`: ready-profile input and repair instructions.
- Create `mylifeos/mylifeos/Views/StarterGuideGoalClarificationView.swift`: inline one-question UI.
- Modify `mylifeos/mylifeos/Views/StarterGuidePage.swift`: closed state machine and removal of formal fallback success.
- Modify `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`: accepted-only atomic persistence and goal fingerprint.
- Modify `mylifeos/mylifeos/Models/StarterGuideRouteGenerationPolicy.swift`: remove architecture fallback from formal understanding.
- Create `scripts/test-goal-readiness.swift` and `scripts/run-goal-readiness-tests.sh`: unit contract runner.
- Create `scripts/test-goal-path-quality-gate.swift` and `scripts/run-goal-path-quality-gate-tests.sh`: architecture-quality runner.
- Create `scripts/goal-path-golden-dataset.json`: cross-domain acceptance and rejection fixtures.
- Create `app/starter-guide-goal-readiness.test.ts`: single-entry and state-closure integration checks.
- Update existing starter-guide integration tests that currently assert fallback success or the 2.2-second architecture timeout.

### Task 1: Knowledge Library and Contract

**Files:**
- Create: `docs/GoalReadinessKnowledgeLibrary.md`
- Create: `docs/GoalReadinessContract.md`
- Test: `scripts/test-goal-readiness.swift`
- Create: `scripts/run-goal-readiness-tests.sh`

- [ ] **Step 1: Write the knowledge and contract assertions first**

Create a Swift test that requires these public APIs before they exist:

```swift
let profile = GoalReadinessProfile.seed(goal: "学会编程", deadline: "30天")
let decision = GoalReadinessEngine.evaluate(profile)
expect(decision.status == .needsClarification, "vague learning goal must clarify")
expect(decision.nextDimension == .applicationContext, "ask purpose before path")
expectThrows("cannot invent success evidence") {
    try GoalReadinessEngine.merge(
        GoalProfilePatch(successEvidence: ["独立发布一个 App"], source: .modelInference),
        into: profile
    )
}
```

- [ ] **Step 2: Run the readiness test and verify RED**

Run: `./scripts/run-goal-readiness-tests.sh`

Expected: compiler failure because `GoalReadinessProfile` and `GoalReadinessEngine` do not exist.

- [ ] **Step 3: Document the fixed knowledge and contract**

The knowledge library must define:

```text
Required dimensions: intendedOutcome, applicationContext, successEvidence
Optional constraints: deadline, resources
Question priority: intendedOutcome → applicationContext → successEvidence
Forbidden: model-inferred facts satisfying readiness
Question maximum: 5
```

The contract must define input, patch permissions, question structure, readiness decision, and legal state transitions.

- [ ] **Step 4: Commit the documentation and red test**

```bash
git add docs/GoalReadinessKnowledgeLibrary.md docs/GoalReadinessContract.md scripts/test-goal-readiness.swift scripts/run-goal-readiness-tests.sh
git commit -m "test: define goal readiness contract"
```

### Task 2: Readiness Models and Deterministic Engine

**Files:**
- Create: `mylifeos/mylifeos/Models/GoalReadinessModels.swift`
- Create: `mylifeos/mylifeos/Models/GoalReadinessEngine.swift`
- Test: `scripts/test-goal-readiness.swift`

- [ ] **Step 1: Extend the failing test with patch and limit behavior**

```swift
var profile = GoalReadinessProfile.seed(goal: "学会编程", deadline: "30天")
profile = try GoalReadinessEngine.merge(.userAnswer(
    dimension: .intendedOutcome,
    values: ["独立完成一个可运行的记账 App"]
), into: profile)
profile = try GoalReadinessEngine.merge(.userAnswer(
    dimension: .applicationContext,
    values: ["iPhone 个人记账"]
), into: profile)
profile = try GoalReadinessEngine.merge(.userAnswer(
    dimension: .successEvidence,
    values: ["真机可以完成一次记账和查询"]
), into: profile)
expect(GoalReadinessEngine.evaluate(profile).status == .readyForArchitecture, "explicit evidence makes goal ready")

let exhausted = profile.withQuestionCount(5).clearing(.successEvidence)
expect(GoalReadinessEngine.evaluate(exhausted).status == .clarificationLimitReached, "stop after five questions")
```

- [ ] **Step 2: Run and verify RED on the new API**

Run: `./scripts/run-goal-readiness-tests.sh`

Expected: compiler failure for missing merge and evaluation APIs.

- [ ] **Step 3: Implement minimal strict value types and engine**

Define:

```swift
enum GoalReadinessDimension: String, Codable, CaseIterable, Sendable {
    case intendedOutcome, applicationContext, successEvidence
}

enum GoalReadinessStatus: String, Codable, Sendable {
    case needsClarification, readyForArchitecture, clarificationLimitReached
}

struct GoalReadinessDecision: Equatable, Sendable {
    let status: GoalReadinessStatus
    let nextDimension: GoalReadinessDimension?
}
```

Merge only `.explicitGoal` and `.userAnswer` patches into readiness-bearing fields. Deduplicate normalized values and select the first unresolved dimension in library order.

- [ ] **Step 4: Run unit tests and verify GREEN**

Run: `./scripts/run-goal-readiness-tests.sh`

Expected: `goal readiness assertions passed`.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/GoalReadinessModels.swift mylifeos/mylifeos/Models/GoalReadinessEngine.swift scripts/test-goal-readiness.swift
git commit -m "feat: add deterministic goal readiness engine"
```

### Task 3: Fact Extraction and Clarification Services

**Files:**
- Create: `mylifeos/mylifeos/Models/GoalProfileAnalysisAIService.swift`
- Create: `mylifeos/mylifeos/Models/GoalClarificationAIService.swift`
- Modify: `scripts/test-goal-readiness.swift`

- [ ] **Step 1: Add failing prompt and parser assertions**

```swift
expect(GoalProfileAnalysisPrompt.system.contains("只提取用户明确表达"), "analysis cannot invent facts")
expect(GoalProfileAnalysisPrompt.system.contains("不得生成成长路径"), "analysis boundary")
expect(GoalClarificationPrompt.system.contains("只询问一个缺口"), "one dimension per question")

let question = try GoalClarificationQuestionParser.parse(validQuestionJSON)
expect(question.options.count == 3, "three options accepted")
expect(question.customAnswerAllowed, "custom answer required")
expectThrows("reject wrong target dimension") {
    try GoalClarificationQuestionParser.validate(question, expectedDimension: .successEvidence)
}
```

- [ ] **Step 2: Run and verify RED**

Run: `./scripts/run-goal-readiness-tests.sh`

Expected: missing prompt, parser, and service symbols.

- [ ] **Step 3: Implement fact-only extraction**

Use the premium route and return a `GoalProfilePatch` with per-field provenance. The system prompt must require empty fields when facts are absent. Validate that only `.explicitGoal` is returned by this service.

- [ ] **Step 4: Implement one-question generation**

Generate exactly one `GoalClarificationQuestion` for the dimension chosen by the engine. Require 3–5 unique options, one structured patch per option, and `customAnswerAllowed == true`.

- [ ] **Step 5: Run tests and commit**

Run: `./scripts/run-goal-readiness-tests.sh`

Expected: PASS.

```bash
git add mylifeos/mylifeos/Models/GoalProfileAnalysisAIService.swift mylifeos/mylifeos/Models/GoalClarificationAIService.swift mylifeos/mylifeos/Models/GoalReadinessModels.swift scripts/test-goal-readiness.swift
git commit -m "feat: add goal fact extraction and clarification services"
```

### Task 4: Extend the Path Contract with State Transitions

**Files:**
- Modify: `mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift`
- Modify: `mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift`
- Modify: `scripts/test-goal-path-architecture.swift`

- [ ] **Step 1: Write failing state-transition tests**

Require every stage to include:

```swift
GoalPathStage(
    id: "stage_1",
    title: "独立构建",
    summary: "脱离教程完成可运行作品",
    stateBefore: "只能跟随教程完成练习",
    stateAfter: "可以独立完成可运行作品",
    goalContribution: "形成独立构建应用的能力",
    entryEvidence: ["能读懂目标方向的基础代码"],
    completionEvidence: ["作品可在真机完成核心流程"],
    coveredSuccessEvidence: ["真机可以完成一次记账和查询"],
    dependsOn: [],
    canRunInParallelWith: []
)
```

Add rejection tests for missing state changes, identical before/after states, uncovered success evidence, and generic screenshot nodes.

- [ ] **Step 2: Run and verify RED**

Run: `./scripts/run-goal-path-architecture-tests.sh`

Expected: initializer/compiler failures for new fields.

- [ ] **Step 3: Implement the extended contract**

Add the fields, normalize them, reject empty or identical state transitions, and add `validate(_:against profile:)` so all profile success evidence is covered. Extend `GoalPathSummaryNode` with non-empty `evidenceIds`, and validate every ID against evidence owned by its `sourceStageIds`.

- [ ] **Step 4: Update the Architect prompt and input**

Change Architect input from raw strings to `GoalReadinessProfile`. Require state transitions, goal contribution, and explicit evidence coverage. Add repair instructions as an optional second input without changing persistence.

- [ ] **Step 5: Run tests and commit**

Run: `./scripts/run-goal-path-architecture-tests.sh`

Expected: PASS.

```bash
git add mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift scripts/test-goal-path-architecture.swift
git commit -m "feat: require observable path state transitions"
```

### Task 5: Independent Critic and Quality Gate

**Files:**
- Create: `mylifeos/mylifeos/Models/GoalPathCriticAIService.swift`
- Create: `mylifeos/mylifeos/Models/GoalPathQualityGate.swift`
- Create: `scripts/test-goal-path-quality-gate.swift`
- Create: `scripts/run-goal-path-quality-gate-tests.sh`

- [ ] **Step 1: Write failing critic contract tests**

```swift
let rejected = try GoalPathCriticParser.parse(genericCriticJSON)
expect(rejected.decision == .repair, "generic path requests repair")
expect(rejected.issues.first?.type == .genericStage, "issue is typed")

expectThrows("accept requires no blocking issues") {
    try GoalPathCriticParser.validate(.init(decision: .accept, issues: [blockingIssue], missingSuccessEvidence: [], repairInstructions: []))
}
```

- [ ] **Step 2: Run and verify RED**

Run: `./scripts/run-goal-path-quality-gate-tests.sh`

Expected: missing critic and quality-gate symbols.

- [ ] **Step 3: Implement strict critic types and service**

Define `accept | repair | clarify`, typed issues, missing evidence, and repair instructions. Send the ready profile and candidate architecture in a fresh request; never include the Architect conversation history.

- [ ] **Step 4: Implement one-repair orchestration**

The gate sequence is:

```swift
try GoalPathArchitectureParser.validate(candidate, against: profile)
let review = try await critic.review(profile: profile, architecture: candidate)
switch review.decision {
case .accept: return .accepted(candidate)
case .clarify: return .needsClarification(review)
case .repair where repairCount == 0: regenerate once
case .repair: return .rejected(review)
}
```

- [ ] **Step 5: Run tests and commit**

Run: `./scripts/run-goal-path-quality-gate-tests.sh`

Expected: PASS.

```bash
git add mylifeos/mylifeos/Models/GoalPathCriticAIService.swift mylifeos/mylifeos/Models/GoalPathQualityGate.swift scripts/test-goal-path-quality-gate.swift scripts/run-goal-path-quality-gate-tests.sh
git commit -m "feat: add independent goal path quality gate"
```

### Task 6: Closed Starter-Guide State Machine and Inline UI

**Files:**
- Create: `mylifeos/mylifeos/Views/StarterGuideGoalClarificationView.swift`
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Create: `app/starter-guide-goal-readiness.test.ts`
- Modify: `app/starter-guide-four-step-ai-understanding.test.ts`
- Modify: `app/starter-guide-route-generation-latency.test.ts`

- [ ] **Step 1: Write failing integration assertions**

```typescript
expect(starterSource).toContain("case clarifying(GoalReadinessProfile, GoalClarificationQuestion)");
expect(starterSource).toContain("case reviewingArchitecture");
expect(starterSource).not.toContain("fallbackSummaryPath(from:");
expect(starterSource).not.toContain("fallbackDecomposition(goal:");
expect(starterSource).not.toMatch(/else\s*\{[\s\S]*goalDecompositionState = \.succeeded/);
expect(starterSource).toContain("StarterGuideGoalClarificationView(");
```

- [ ] **Step 2: Run and verify RED**

Run: `npx vitest run app/starter-guide-goal-readiness.test.ts`

Expected: failures for missing states and existing fallback branch.

- [ ] **Step 3: Implement the state transitions**

Replace false-success flow with:

```text
evaluatingGoal → clarifying → readyForArchitecture
readyForArchitecture → generatingArchitecture → reviewingArchitecture
reviewingArchitecture → succeeded | clarifying | failed
```

Bind every async result to the current goal fingerprint and request ID. Goal edits cancel tasks and invalidate profile, question, candidate architecture, and summary.

- [ ] **Step 4: Add inline clarification UI**

Render one question under the goal input, 3–5 option buttons, and a custom-answer field. Disable the path-generation action while a patch is being normalized. After readiness passes, label the action “生成我的成长路径”.

- [ ] **Step 5: Remove formal fallback success**

Architect, Critic, parsing, timeout, and second-review failures transition to visible retry states. Do not call or persist `fallbackDecomposition` or `fallbackSummaryPath` in this flow.

- [ ] **Step 6: Run integration tests and commit**

Run: `npx vitest run app/starter-guide-*.test.ts`

Expected: all starter-guide tests pass.

```bash
git add mylifeos/mylifeos/Views/StarterGuideGoalClarificationView.swift mylifeos/mylifeos/Views/StarterGuidePage.swift app/starter-guide-goal-readiness.test.ts app/starter-guide-four-step-ai-understanding.test.ts app/starter-guide-route-generation-latency.test.ts
git commit -m "feat: clarify goals before path generation"
```

### Task 7: Accepted-Only Atomic Persistence

**Files:**
- Modify: `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- Modify: `app/starter-guide-goal-decomposition-persistence.test.ts`

- [ ] **Step 1: Write a failing persistence test**

Require `updateAcceptedGoalPathArchitecture` to store one matching goal fingerprint, profile, architecture, compatibility decomposition, summary, and milestones before one `persist()` call. Assert that no fallback branch invokes it.

- [ ] **Step 2: Run and verify RED**

Run: `npx vitest run app/starter-guide-goal-decomposition-persistence.test.ts`

Expected: missing accepted-only method and fingerprint fields.

- [ ] **Step 3: Implement minimal accepted persistence**

Add optional `goalReadinessProfile` and `goalFingerprint` to the snapshot and implement:

```swift
func updateAcceptedGoalPathArchitecture(
    _ architecture: GoalPathArchitecture,
    profile: GoalReadinessProfile,
    goalFingerprint: String,
    for source: TaskItemSource
)
```

Compatibility projections remain pure adapter calls inside this single mutation.

- [ ] **Step 4: Run tests and commit**

Run: `npx vitest run app/starter-guide-goal-decomposition-persistence.test.ts app/starter-guide-goal-readiness.test.ts`

Expected: PASS.

```bash
git add mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift app/starter-guide-goal-decomposition-persistence.test.ts app/starter-guide-goal-readiness.test.ts
git commit -m "feat: persist only accepted goal paths"
```

### Task 8: Golden Dataset and Regression

**Files:**
- Create: `scripts/goal-path-golden-dataset.json`
- Create: `scripts/test-goal-path-golden-dataset.swift`
- Create: `scripts/run-goal-path-golden-dataset-tests.sh`

- [ ] **Step 1: Add representative fixtures**

Include at minimum:

```json
[
  {"goal":"学会编程","expected":"needsClarification"},
  {"goal":"学会编程并独立发布一个记账 App","expected":"readyForArchitecture"},
  {"goal":"减重 10 公斤并维持三个月","expectedPathType":"maintenance"},
  {"goal":"找到适合自己的职业方向","expectedPathType":"exploratory"},
  {"goal":"建立稳定副业收入","expected":"needsClarification"},
  {"summaryTitles":["边界确认","路径成形","首果验证","核心达成","最终验收"],"expected":"reject"}
]
```

Expand to cover all domains, six path types, unsupported invention, generic-stage substitution, and evidence gaps.

- [ ] **Step 2: Run and verify RED**

Run: `./scripts/run-goal-path-golden-dataset-tests.sh`

Expected: at least the screenshot fallback fixture fails before the full gate is wired.

- [ ] **Step 3: Wire the dataset runner to the real deterministic gates**

The runner must decode the same production models and call the same readiness and architecture validators. It must not duplicate production rules in the test.

- [ ] **Step 4: Run all regressions**

```bash
./scripts/run-goal-readiness-tests.sh
./scripts/run-goal-path-architecture-tests.sh
./scripts/run-goal-path-quality-gate-tests.sh
./scripts/run-goal-path-golden-dataset-tests.sh
./scripts/run-growth-path-compressor-tests.sh
npx vitest run app/starter-guide-*.test.ts
```

Expected: all commands pass.

- [ ] **Step 5: Commit**

```bash
git add scripts/goal-path-golden-dataset.json scripts/test-goal-path-golden-dataset.swift scripts/run-goal-path-golden-dataset-tests.sh
git commit -m "test: add goal path quality golden dataset"
```

### Task 9: Architecture Review, Freeze Record, and Build

**Files:**
- Modify: `docs/Audit/GoalPathArchitectureReview.md`
- Modify: `docs/GoalReadinessKnowledgeLibrary.md`
- Modify: `docs/GoalReadinessContract.md`

- [ ] **Step 1: Run the MDS architecture review**

Confirm and record:

```text
Knowledge library is authoritative for readiness dimensions.
Readiness engine does not call AI or save state.
AI services do not save state.
Starter guide has no formal architecture fallback.
Only accepted architecture reaches the store.
Goal fingerprint closes stale-request and stale-persistence paths.
Frontend nodes trace to backend stages and evidence.
```

- [ ] **Step 2: Run a real premium-model smoke test**

Test both “学会编程” and one fully specified goal. The first must request clarification; the second must produce an architecture accepted by the Critic. Do not print credentials.

- [ ] **Step 3: Run a fresh Debug build**

```bash
xcodebuild -quiet \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -sdk iphonesimulator \
  -derivedDataPath /Volumes/SSD/Xcode_Build-goal-readiness \
  CODE_SIGNING_ALLOWED=NO build
```

Expected: exit code 0; existing unrelated warnings may remain.

- [ ] **Step 4: Update review and freeze record**

Record all commands, pass counts, real-model result shape, removed fallback, and the frozen accepted-only persistence rule.

- [ ] **Step 5: Commit**

```bash
git add docs/Audit/GoalPathArchitectureReview.md docs/GoalReadinessKnowledgeLibrary.md docs/GoalReadinessContract.md
git commit -m "docs: freeze goal readiness and quality gate"
```
