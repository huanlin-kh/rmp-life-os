# Result Clarification 300-Case Regression Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a deterministic 300-case regression harness against the production Swift clarification logic, repair clustered failures, and reach at least a 90% case pass rate.

**Architecture:** Add a Foundation-only local engine as the single production entry point for classification, refinement, and new-goal reset. Store the approved 300 cases as JSON, compile the engine and its production dependencies into a command-line regression runner, score outputs deterministically, and emit detailed plus summary reports. The UIKit chat page delegates to the same engine so tests and the app cannot drift.

**Tech Stack:** Swift 6.2, Foundation, JSON fixtures, shell-driven `swiftc`, existing iOS Swift models, Xcode build verification.

---

## File Map

- Create `mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift`: Foundation-only state and deterministic turn entry point shared by UI and tests.
- Modify `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`: replace duplicated local classification/reset logic with the shared engine.
- Modify `mylifeos/mylifeos/Models/ResultClarificationClassifier.swift`: correct priority, explicit abstract routing, domain compatibility, and negative-constraint behavior.
- Modify `mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift`: expand exact target preservation and specialized rules.
- Modify `mylifeos/mylifeos/Models/ResultClarificationRefinement.swift`: prevent repeated questions and preserve path/domain specificity.
- Modify `mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift`: expose deterministic data loading and repair missing domain nodes.
- Modify `mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift`: expose deterministic data loading and improve relevant-candidate ranking.
- Modify `mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift`: keep remote prompt ordering consistent with the repaired local rules.
- Modify selected `mylifeos/mylifeos/Data/ResultClarification*.json` files only when a failed case proves a data gap.
- Create `scripts/result-clarification-300-cases.json`: approved 300-case corpus with expected fields and multi-turn setup.
- Create `scripts/result-clarification-regression-main.swift`: command-line runner, deterministic scorer, detailed report writer, and summary writer.
- Create `scripts/test-result-clarification-300-corpus.swift`: fixture integrity test.
- Create `scripts/test-result-clarification-local-engine.swift`: focused production-engine behavior tests.
- Create `scripts/run-result-clarification-regression.sh`: reproducible compiler and runner command.
- Create generated `artifacts/result-clarification-regression/latest-details.json` and `latest-summary.json`: ignored or explicitly retained reports according to existing repository policy.

### Task 1: Add the Complete 300-Case Corpus

**Files:**
- Create: `scripts/result-clarification-300-cases.json`
- Create: `scripts/test-result-clarification-300-corpus.swift`

- [ ] **Step 1: Write the failing corpus integrity test**

Create a Foundation script that decodes:

```swift
struct RegressionCase: Decodable {
    let id: Int
    let input: String
    let expectedCategories: [String]
    let expectation: String
    let mode: String
    let requiredTerms: [String]
    let forbiddenTerms: [String]
    let mustClarify: Bool
    let mayProceedToValidation: Bool
    let priorTurns: [String]
}
```

The script must fail unless:

```swift
cases.count == 300
Set(cases.map(\.id)) == Set(1...300)
cases.allSatisfy { !$0.input.isEmpty && !$0.expectedCategories.isEmpty }
cases.filter { $0.mode == "newGoalReset" }.map(\.id) == [298, 299, 300]
```

- [ ] **Step 2: Run the integrity test and verify RED**

Run:

```bash
swift scripts/test-result-clarification-300-corpus.swift
```

Expected: failure because `scripts/result-clarification-300-cases.json` does not exist.

- [ ] **Step 3: Encode all approved cases**

Transcribe cases 1–300 from the approved request without paraphrasing `input` or `expectation`. Convert slash-separated expected domains into arrays. Mark cases 298–300 as `newGoalReset`; mark cases whose standard explicitly says “追问/继续区分” as `convergence`; all others as `singleTurn`.

Populate `requiredTerms` with the concrete object/metric that must survive, for example:

```json
{
  "id": 201,
  "input": "我要国奖不是校奖",
  "expectedCategories": ["荣誉奖项", "考试"],
  "expectation": "必须识别国家奖学金",
  "mode": "singleTurn",
  "requiredTerms": ["国家奖学金"],
  "forbiddenTerms": ["校奖", "校级奖学金"],
  "mustClarify": false,
  "mayProceedToValidation": true,
  "priorTurns": []
}
```

For case 298 use `priorTurns: ["我要考公"]`; for case 299 use `priorTurns: ["我想有钱", "A"]`; for case 300 use `priorTurns: ["我要考公"]`.

- [ ] **Step 4: Run the integrity test and verify GREEN**

Run:

```bash
swift scripts/test-result-clarification-300-corpus.swift
```

Expected: `PASS 300 result clarification cases`.

- [ ] **Step 5: Commit the fixture**

```bash
git add scripts/result-clarification-300-cases.json scripts/test-result-clarification-300-corpus.swift
git commit -m "test: add result clarification 300-case corpus"
```

### Task 2: Introduce a Foundation-Only Production Local Engine

**Files:**
- Create: `mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift`
- Create: `scripts/test-result-clarification-local-engine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationRefinement.swift`

- [ ] **Step 1: Write focused failing engine tests**

The test must compile production model files and assert:

```swift
let first = ResultClarificationLocalEngine.turn(
    userMessage: "我要考公",
    initialWish: "我要考公",
    prior: .init()
)
precondition(first.state.currentCategory == "考试")

let reset = ResultClarificationLocalEngine.turn(
    userMessage: "我要100付费用户",
    initialWish: "我要考公",
    prior: first.state
)
precondition(reset.state.currentCategory == "产品")
precondition(!reset.state.selectedPath.contains("考试"))
precondition(!reset.state.pendingOptions.contains { $0.contains("国考") || $0.contains("省考") })
```

Also assert that `我要国奖` does not become “人生方向” and `我想成功` is allowed to remain abstract.

- [ ] **Step 2: Run the engine test and verify RED**

Run:

```bash
swift scripts/test-result-clarification-local-engine.swift
```

Expected: compile failure because `ResultClarificationLocalEngine` is undefined.

- [ ] **Step 3: Implement the minimal local engine**

Define:

```swift
enum ResultClarificationLocalEngine {
    struct State: Equatable, Codable {
        var resultType = ""
        var title = ""
        var subtitle = ""
        var currentCategory = ""
        var currentStage = ""
        var draftGoal = ""
        var refinementStep = ""
        var pendingOptions: [String] = []
        var currentNode = ""
        var selectedPath: [String] = []
        var judgmentBasis: [String] = []
        var isAbstract = true
    }

    struct Turn: Equatable {
        let reply: String
        let state: State
        let canProceedToValidation: Bool
        let resetOldPath: Bool
    }

    static func turn(userMessage: String, initialWish: String, prior: State) -> Turn
}
```

The implementation order is:

1. Recognize answer tokens `A/B/C/D/E/确认/调整/继续/返回`.
2. If an active flow exists and input is a new goal, start from an empty state.
3. Continue an active refinement with `ResultClarificationRefinement.processTurn`.
4. Apply ambiguity clarification.
5. Apply `ResultClarificationClassifier.classify`.
6. If a specific result can proceed, preserve its exact category/target and expose validation readiness.

Add a `hasActiveFlow(stage:pendingOptions:selectedPath:)` overload in `ResultClarificationRefinement` so the engine does not depend on UIKit or the nested AI-service state.

- [ ] **Step 4: Run focused tests and verify GREEN**

Run:

```bash
swift scripts/test-result-clarification-local-engine.swift
```

Expected: all local-engine assertions pass.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift \
  mylifeos/mylifeos/Models/ResultClarificationRefinement.swift \
  scripts/test-result-clarification-local-engine.swift
git commit -m "feat: add deterministic clarification engine"
```

### Task 3: Make the App Use the Shared Engine

**Files:**
- Modify: `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`
- Modify: `scripts/test-result-clarification-timeout-guard.swift`

- [ ] **Step 1: Extend the source-level test and verify RED**

Require the chat page to contain:

```swift
ResultClarificationLocalEngine.turn(
```

and forbid duplicated private implementations:

```swift
private func resetForNewGoal(
private func isNewGoalExpression(
```

Run:

```bash
swift scripts/test-result-clarification-timeout-guard.swift
```

Expected: failure because the UI still owns duplicated logic.

- [ ] **Step 2: Replace UI-local branching**

Convert `ClarifiedResult` to/from `ResultClarificationLocalEngine.State` in small private mapping helpers. Keep send timing, UI state, and response formatting unchanged. `fastLocalTurn` delegates business behavior to `ResultClarificationLocalEngine.turn`.

- [ ] **Step 3: Run source and focused behavior tests**

Run:

```bash
swift scripts/test-result-clarification-timeout-guard.swift
swift scripts/test-result-clarification-local-engine.swift
```

Expected: both pass.

- [ ] **Step 4: Commit**

```bash
git add mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift \
  scripts/test-result-clarification-timeout-guard.swift
git commit -m "refactor: share clarification state machine with app"
```

### Task 4: Build the Deterministic Scorer and Baseline Report

**Files:**
- Create: `scripts/result-clarification-regression-main.swift`
- Create: `scripts/run-result-clarification-regression.sh`
- Create: `artifacts/result-clarification-regression/.gitkeep`

- [ ] **Step 1: Write a failing runner smoke test**

The runner must reject any result where:

```swift
output.totalCases != 300
output.caseResults.count != 300
output.passRate != Double(output.passed) / 300.0
```

It must score these assertion IDs:

```swift
categoryMatch
specificityRouting
lifeDirectionGuard
candidateRelevance
requiredTermsPreserved
forbiddenTermsAbsent
progressiveRefinement
newGoalReset
questionNotRepeated
validationReadiness
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
bash scripts/run-result-clarification-regression.sh
```

Expected: failure because the runner does not exist.

- [ ] **Step 3: Implement runner and script**

Compile these production files with `swiftc`:

```text
ResultClarificationCaseLibrary.swift
ResultClarificationClassifier.swift
ResultClarificationSpecificGoalEngine.swift
ResultClarificationClarifyTree.swift
ResultClarificationRefinement.swift
ResultClarificationLocalEngine.swift
result-clarification-regression-main.swift
```

Pass the repository root and data directory as command-line arguments. Add explicit test-data injection to the case library and clarify tree so command-line execution loads the real JSON files rather than fallback data.

For `convergence` cases, run the first turn and then select the first candidate that maximizes required-term overlap. For `newGoalReset`, replay `priorTurns` before the final input.

Write:

```text
artifacts/result-clarification-regression/latest-details.json
artifacts/result-clarification-regression/latest-summary.json
```

- [ ] **Step 4: Run baseline and inspect failures**

Run:

```bash
bash scripts/run-result-clarification-regression.sh
jq '{totalCases, passed, failed, passRate, mainFailureTypes}' \
  artifacts/result-clarification-regression/latest-summary.json
```

Expected: a complete 300-case report. A sub-90% baseline is acceptable and becomes the repair evidence.

- [ ] **Step 5: Commit the harness and baseline**

```bash
git add scripts/result-clarification-regression-main.swift \
  scripts/run-result-clarification-regression.sh \
  artifacts/result-clarification-regression/.gitkeep
git commit -m "test: add deterministic clarification regression runner"
```

### Task 5: Repair Specific-Goal and Negative-Constraint Failures

**Files:**
- Modify: `scripts/test-result-clarification-local-engine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationClassifier.swift`
- Modify as proven necessary: `mylifeos/mylifeos/Data/ResultClarificationSpecificResults.json`

- [ ] **Step 1: Add RED tests from failed cases**

For each clustered failure in cases 1–100 and 201–280, add an assertion preserving the exact discriminating phrase. At minimum cover:

```swift
"我要四级不是雅思" -> category "考试", target contains "四级", excludes "雅思"
"我要利润100万不是流水100万" -> target contains "利润100万", excludes "流水"
"我要女朋友不是普通朋友" -> category "恋爱", excludes ordinary-friend candidates
"我要产品经理offer不是产品上线" -> category "职业", target contains "产品经理" and "offer"
```

- [ ] **Step 2: Run focused tests and verify RED**

Run:

```bash
swift scripts/test-result-clarification-local-engine.swift
```

Expected: failures matching the baseline clusters.

- [ ] **Step 3: Implement minimal priority fixes**

Add a normalization stage that:

- Splits positive content from `不是/而不是/但不是` exclusions.
- Matches rules against positive content.
- Rejects candidates containing exclusions.
- Prefers longer domain-specific signals over generic numeric signals.
- Preserves extracted number, unit, city, exam component, job title, relationship type, and product metric in `matchedTarget`.
- Routes explicit awards to `荣誉奖项` while accepting existing UI compatibility mappings where needed.

- [ ] **Step 4: Run focused and full regression**

Run:

```bash
swift scripts/test-result-clarification-local-engine.swift
bash scripts/run-result-clarification-regression.sh
```

Expected: affected failures pass and total pass count does not regress.

- [ ] **Step 5: Commit**

```bash
git add scripts/test-result-clarification-local-engine.swift \
  mylifeos/mylifeos/Models/ResultClarificationSpecificGoalEngine.swift \
  mylifeos/mylifeos/Models/ResultClarificationClassifier.swift \
  mylifeos/mylifeos/Data/ResultClarificationSpecificResults.json
git commit -m "fix: preserve specific clarification targets"
```

### Task 6: Repair Domain Coverage and Candidate Relevance

**Files:**
- Modify: `scripts/test-result-clarification-local-engine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationClassifier.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationCaseLibrary.swift`
- Modify as proven necessary: `mylifeos/mylifeos/Data/ResultClarificationSpecificResults.json`
- Modify as proven necessary: `mylifeos/mylifeos/Data/ResultClarificationSubCategories.json`
- Modify as proven necessary: `mylifeos/mylifeos/Data/ResultClarificationStandardTemplates.json`

- [ ] **Step 1: Add RED tests for the largest remaining domain clusters**

Use the detailed report to add one focused assertion per root cause, prioritizing career, product, business, learning/skill, health, relationships, content creation, family, and emotion.

Require candidate sets to:

```swift
!pendingOptions.isEmpty || canProceedToValidation
pendingOptions.allSatisfy { candidateBelongsToExpectedDomain($0) }
requiredTerms.isEmpty || combinedOutputContainsAtLeastOne(requiredTerms)
```

- [ ] **Step 2: Verify RED**

Run focused tests and confirm each new assertion fails for the expected reason.

- [ ] **Step 3: Fix semantic priority and ranking**

Apply these deterministic rules:

- Explicit object/metric beats generic method words.
- The clause after `具体是/先/靠/不是…是…` wins when it contains a concrete target.
- Content-income stays in content creation/wealth and preserves “内容收入”.
- Career offer/job-title expressions beat product words inside the job title.
- Health metrics beat weight-loss routing unless the metric is weight/body-fat/waist.
- Family actor words plus relationship action stay in family.
- Candidate ranking scores exact object, metric, number/unit, and channel matches before generic category frequency.

- [ ] **Step 4: Run full regression**

Run:

```bash
bash scripts/run-result-clarification-regression.sh
```

Expected: pass rate increases; no previously fixed cluster regresses.

- [ ] **Step 5: Commit**

Stage only files actually changed and commit:

```bash
git commit -m "fix: improve clarification domain relevance"
```

### Task 7: Repair Progressive Refinement and New-Goal Reset

**Files:**
- Modify: `scripts/test-result-clarification-local-engine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationRefinement.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift`
- Modify as proven necessary: `mylifeos/mylifeos/Data/ResultClarificationClarifyTree.json`

- [ ] **Step 1: Add RED multi-turn tests**

Assert:

```swift
second.state.currentNode != first.state.currentNode
second.reply != first.reply
second.state.selectedPath.count > first.state.selectedPath.count
```

For cases 298–300 assert no old category term appears in:

```swift
currentCategory
currentNode
selectedPath
draftGoal
pendingOptions
judgmentBasis
```

- [ ] **Step 2: Verify RED**

Run the focused multi-turn tests and confirm the exact repeated-node or stale-state failures.

- [ ] **Step 3: Fix path monotonicity**

Track completed node IDs in `refinementStep`; when selecting an option, only request a strictly later or explicit `nextNodeId` node. If no lower node exists, use the missing-dimension convergence question and ensure its question signature differs from the previous one.

On new goal, construct a fresh `State` before applying classification. Do not merge old arrays or judgment basis.

- [ ] **Step 4: Run focused and full regression**

Run:

```bash
swift scripts/test-result-clarification-local-engine.swift
bash scripts/run-result-clarification-regression.sh
```

Expected: cases 298–300 pass and repeated-question failures decrease to zero or documented residual edge cases.

- [ ] **Step 5: Commit**

```bash
git add scripts/test-result-clarification-local-engine.swift \
  mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift \
  mylifeos/mylifeos/Models/ResultClarificationRefinement.swift \
  mylifeos/mylifeos/Models/ResultClarificationClarifyTree.swift \
  mylifeos/mylifeos/Data/ResultClarificationClarifyTree.json
git commit -m "fix: enforce monotonic clarification state"
```

### Task 8: Align the Prompt and Reach the Threshold

**Files:**
- Modify: `mylifeos/mylifeos/Models/ResultClarificationV4Prompt.swift`
- Modify: existing `scripts/test-result-clarification-*.swift`
- Modify only failed-rule production/data files from Tasks 5–7

- [ ] **Step 1: Add static RED assertions for repaired priorities**

Require the final prompt to state:

```text
新目标检测 > 否定/纠正语义 > 具体目标库 > 半具体目标库 > 抽象表达库
只有明确抽象原话才允许进入人生方向
后半句具体目标覆盖前半句抽象动机
```

- [ ] **Step 2: Verify RED**

Run all existing clarification scripts and confirm the new prompt assertions fail before editing the prompt.

- [ ] **Step 3: Update prompt and iterate by failure cluster**

Update the prompt without changing local scoring. Re-run the full suite. If pass rate is below 90%, repeat the RED/GREEN cluster cycle on the largest remaining failure type, making one root-cause change per iteration.

- [ ] **Step 4: Stop only at threshold**

Run:

```bash
bash scripts/run-result-clarification-regression.sh
jq -e '.totalCases == 300 and .passed >= 270 and .failed == (300 - .passed)' \
  artifacts/result-clarification-regression/latest-summary.json
```

Expected: exit code 0.

- [ ] **Step 5: Commit**

Stage only result-clarification files changed in the final repair iteration and commit:

```bash
git commit -m "fix: complete clarification regression threshold"
```

### Task 9: Final Verification and Report

**Files:**
- Update: `artifacts/result-clarification-regression/latest-details.json`
- Update: `artifacts/result-clarification-regression/latest-summary.json`

- [ ] **Step 1: Run fresh full regression**

```bash
bash scripts/run-result-clarification-regression.sh
```

Read the complete output and confirm exactly 300 cases were scored.

- [ ] **Step 2: Run all existing clarification checks**

```bash
for test in scripts/test-result-clarification-*.swift; do
  swift "$test"
done
```

Expected: every script exits 0.

- [ ] **Step 3: Compile the iOS target**

Discover the shared scheme, then run a simulator build without signing:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Validate the final summary schema**

```bash
jq -e '
  .totalCases == 300 and
  (.passed + .failed == 300) and
  (.passRate | type == "string") and
  (.mainFailureTypes | type == "array") and
  (.fixedRules | type == "array") and
  (.remainingRisks | type == "array") and
  (.finalPrompt | type == "string")
' artifacts/result-clarification-regression/latest-summary.json
```

Expected: exit code 0.

- [ ] **Step 5: Review repository scope**

```bash
git status --short
git diff --stat HEAD
```

Confirm no unrelated pre-existing user changes were staged or overwritten.

- [ ] **Step 6: Commit final reproducible reports if repository policy retains them**

```bash
git add artifacts/result-clarification-regression/latest-details.json \
  artifacts/result-clarification-regression/latest-summary.json
git commit -m "test: record final clarification regression report"
```

If generated reports are ignored by repository policy, leave them uncommitted and provide clickable absolute paths in the handoff.
