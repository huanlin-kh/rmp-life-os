# Result Clarification V1 Execution Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make result clarification converge immediately on valid result sentences, re-diagnose every synthesized node, generate safe next-layer result candidates, automatically audit system content, and apply the same behavior to live user input and all 1000 regression cases.

**Architecture:** Keep `GoalClarificationStopGate` as the single semantic gate. The orchestrated turn loop becomes selection → state update → node synthesis → V2 diagnosis → convergence → result-candidate generation only when continuing → output review. A separate content auditor scans loaded JSON and generated candidates, marks terminal outcomes, quarantines unsafe entries, and emits an audit report without allowing the case library to become a decision engine.

**Tech Stack:** Swift, Foundation, shell-based Swift regression drivers, JSON fixtures, existing deterministic result-clarification engines.

---

## File map

- Modify `mylifeos/mylifeos/Models/GoalClarificationStopGate.swift`: unified result-sentence semantics.
- Modify `mylifeos/mylifeos/Models/ResultClarificationUncertaintyDiagnosisEngine.swift`: V2 single-gap and sub-gap diagnosis.
- Modify `mylifeos/mylifeos/Models/ResultClarificationCurrentNodeSynthesizer.swift`: deterministic path-to-node synthesis.
- Modify `mylifeos/mylifeos/Models/ResultClarificationGapProgressionEngine.swift`: selection-first multi-round control flow.
- Modify `mylifeos/mylifeos/Models/ResultClarificationResultCandidateGenerator.swift`: safe candidates keyed by current node and gap.
- Modify `mylifeos/mylifeos/Models/ResultClarificationOutputReviewEngine.swift`: independent outcome/partial-result and architecture checks.
- Modify `mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift`: enforce layer order and regeneration ownership.
- Create `mylifeos/mylifeos/Models/ResultClarificationContentAudit.swift`: content-role audit and normalized runtime view.
- Create `scripts/result-clarification-v1-critical-flow-test-main.swift`: focused end-to-end regression.
- Create `scripts/run-result-clarification-v1-critical-flow-test.sh`: compile/run focused regression.
- Create `scripts/result-clarification-content-audit-main.swift`: scan system JSON and emit report.
- Create `scripts/run-result-clarification-content-audit.sh`: run audit twice and verify idempotence.
- Modify `scripts/result-clarification-1000-multipath-regression-main.swift`: assert full multi-round traces.

### Task 1: Lock the result-sentence boundary

**Files:**
- Modify: `mylifeos/mylifeos/Models/GoalClarificationStopGate.swift`
- Modify: `scripts/result-clarification-goal-stop-gate-test-main.swift`

- [ ] **Step 1: Add failing boundary assertions**

Add these inputs to the pass/fail tables:

```swift
assertStopPasses([
    "被动收入覆盖生活费",
    "收入覆盖基本生活费",
    "获得稳定副业收入",
])

assertStopFails([
    "收入增加",
    "存款增加",
    "资产增加",
])
```

- [ ] **Step 2: Run the focused test and verify RED**

Run:

```bash
./scripts/run-result-clarification-goal-stop-gate-test.sh
```

Expected: FAIL on `被动收入覆盖生活费`.

- [ ] **Step 3: Implement the minimal semantic rule**

In `isResultSentence`, accept a clear coverage relationship while preserving vague comparisons:

```swift
if corpus.contains("覆盖"),
   (corpus.contains("收入") || corpus.contains("现金流")),
   ["生活费", "基本生活", "房租", "支出", "开销"].contains(where: corpus.contains) {
    return true
}
```

Keep `收入增加`, `存款增加`, and `资产增加` blocked by the existing vague-outcome checks.

- [ ] **Step 4: Run the test and verify GREEN**

Run the same command. Expected: PASS.

### Task 2: Add the critical live-flow regression

**Files:**
- Create: `scripts/result-clarification-v1-critical-flow-test-main.swift`
- Create: `scripts/run-result-clarification-v1-critical-flow-test.sh`

- [ ] **Step 1: Write the failing end-to-end test**

The Swift driver must configure the data directory, run:

```swift
let first = ResultClarificationFiveLayerOrchestrator.turn(
    userMessage: "我想发财",
    initialWish: "我想发财"
)
precondition(first.localState.pendingOptions.contains("被动收入覆盖生活费"))

let index = first.localState.pendingOptions.firstIndex(of: "被动收入覆盖生活费")!
let token = ["A", "B", "C", "D"][index]
let second = ResultClarificationFiveLayerOrchestrator.turn(
    userMessage: token,
    initialWish: "我想发财",
    priorLocal: first.localState
)

precondition(second.localState.currentNode == "被动收入覆盖生活费")
precondition(second.canProceedToValidation)
precondition(second.localState.pendingOptions.isEmpty)
precondition(!second.reply.contains("重新描述目标"))
precondition(!second.reply.contains("换一个同领域方向"))
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-v1-critical-flow-test.sh
```

Expected: FAIL because the selected node continues into fallback.

- [ ] **Step 3: Keep this test red until Tasks 3–5 fix the flow**

Do not weaken assertions or special-case the test.

### Task 3: Implement V2 diagnosis for synthesized nodes

**Files:**
- Modify: `mylifeos/mylifeos/Models/ResultClarificationUncertaintyDiagnosisEngine.swift`
- Modify: `scripts/result-clarification-three-engine-test-main.swift`

- [ ] **Step 1: Add failing single-gap tests**

Assert:

```swift
diagnose("我想成功").currentGap == "不知道是什么意思"
diagnose("我想做自媒体").currentGap == "不知道为什么"
diagnose("我想创业").currentGap == "不知道选哪条路"
diagnose("我想成为健身教练").currentGap == "不知道最终想成为什么样"
diagnose("我很焦虑").currentGap == "不知道想变成什么状态"
diagnose("我没有技能，不知道做什么").currentGap == "不知道先解决什么"
diagnose("获得100个付费用户").canStop == true
diagnose("通过自媒体获得收入").currentGap == "收入形式不清"
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-three-engine-test.sh
```

Expected: FAIL on the V2 labels or income sub-gap.

- [ ] **Step 3: Add a structured V2 result**

Expose fields equivalent to:

```swift
struct Diagnosis {
    let currentGap: String
    let reason: String
    let missingInformation: String
    let nextQuestionGoal: String
    let canStop: Bool
}
```

Map existing internal uncertainty enums to the seven V2 labels. Before broad top-level rules, detect sub-gaps from the latest `currentNode`, including:

```swift
if text.contains("获得收入") || text.contains("通过自媒体获得收入") {
    return Diagnosis(
        currentGap: "收入形式不清",
        reason: "已经确认想获得收入，但收入类型仍未确定",
        missingInformation: "想获得哪一种收入",
        nextQuestionGoal: "澄清收入类型",
        canStop: false
    )
}
```

Use `GoalClarificationStopGate` only to identify “没有缺口”; do not let diagnosis set final convergence state.

- [ ] **Step 4: Run focused tests and verify GREEN**

Run the same command and the StopGate test.

### Task 4: Synthesize the selected result before navigation

**Files:**
- Modify: `mylifeos/mylifeos/Models/ResultClarificationCurrentNodeSynthesizer.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationStateMachine.swift`
- Modify: `scripts/test-result-clarification-v5-state-machine.swift`

- [ ] **Step 1: Add failing synthesis assertions**

Assert exact mappings:

```swift
["做自媒体", "获得收入"] -> "通过自媒体获得收入"
["做自媒体", "获得收入", "副业收入"] -> "通过自媒体获得副业收入"
["成功", "事业结果", "获得稳定收入"] -> "通过事业获得稳定收入"
["学英语", "工作机会", "外企面试机会"] -> "通过英语获得外企面试机会"
["健身教练", "私教接单教练"] -> "成为可接单的私教健身教练"
["发财", "被动收入覆盖生活费"] -> "被动收入覆盖生活费"
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
swift scripts/test-result-clarification-v5-state-machine.swift
```

or its existing wrapper if the script compiles model sources itself.

- [ ] **Step 3: Implement deterministic terminal-choice preservation**

Before generic path concatenation:

```swift
if GoalClarificationStopGate.passesResultSentenceGate(currentNode: selection) {
    return selection
}
```

Then preserve existing explicit synthesis patterns for means + outcome paths.

- [ ] **Step 4: Ensure state transition order**

`applySelection` must:

```text
append path
→ synthesize node
→ increment round
→ call convergence
→ store status
```

It must not generate questions or candidates.

- [ ] **Step 5: Run state-machine and StopGate tests**

Expected: all pass.

### Task 5: Re-diagnose and generate result candidates only when continuing

**Files:**
- Modify: `mylifeos/mylifeos/Models/ResultClarificationGapProgressionEngine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationResultCandidateGenerator.swift`
- Modify: `scripts/result-clarification-progress-chain-main.swift`

- [ ] **Step 1: Add failing multi-round tests**

Cover:

```text
做自媒体 → 获得收入
currentNode = 通过自媒体获得收入
gap = 收入形式不清
options include 副业收入 / 全职收入 / 知识付费收入 / 带货或广告收入
```

and:

```text
成功 → 事业结果
currentNode = 获得事业上的成功
gap = 事业结果类型不清
options include 稳定收入 / 产品或项目 / 稳定客户 / 职业晋升
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-progress-chain-test.sh
```

- [ ] **Step 3: Enforce progression order**

In `advanceAfterSelection`:

```swift
let node = synthesize(...)
let diagnosis = ResultClarificationUncertaintyDiagnosisEngine.diagnose(userInput: node)
let convergence = ResultClarificationConvergence.evaluateConvergence(
    currentNode: node,
    roundCount: prior.roundCount + 1
)

switch convergence.status {
case .converged, .partialResult:
    return convergeTurn(...)
case .continue:
    return planNextTurn(... diagnosis: diagnosis)
}
```

- [ ] **Step 4: Key candidate generation by node and gap**

Add deterministic result candidates for the required examples. Filter every option through:

```swift
!ResultClarificationGoalStructure.containsExecutionTerm(option)
&& !GoalClarificationStopGate.isVerificationTargetCandidate(option)
```

Use existing equivalent helpers if available; do not add duplicate semantic lists.

- [ ] **Step 5: Run progression and critical-flow tests**

Expected: both pass.

### Task 6: Make output review independent of upstream flags

**Files:**
- Modify: `mylifeos/mylifeos/Models/ResultClarificationOutputReviewEngine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift`
- Modify: `scripts/result-clarification-four-engine-test-main.swift`

- [ ] **Step 1: Add failing review assertions**

Construct contexts where:

```swift
currentNode = "被动收入覆盖生活费"
canProceedToValidation = false
options = ResultClarificationGlobalRules.fallbackMenuOptions
```

Expected failure type: `ContinueAfterOutcome`.

Also test `partial_result` with non-empty options as `ContinueAfterPartialResult`.

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-four-engine-test.sh
```

- [ ] **Step 3: Review the node directly**

`checkNoContinueAfterOutcome` must evaluate the effective current node regardless of `canProceedToValidation`. If the gate passes and ordinary options remain, fail.

- [ ] **Step 4: Regenerate from the responsible layer**

The orchestrator must map:

```text
ContinueAfterOutcome → preserve convergence, clear options
ContinueAfterPartialResult → preserve partial result, clear options
EnteredActionLayer → regenerate candidates/question
StateMachineBreak → rebuild from confirmedPath
```

The review engine returns a report only; it must not author replacement questions.

- [ ] **Step 5: Run review, critical-flow, and premature-verification tests**

Expected: all pass.

### Task 7: Add automatic system-content audit

**Files:**
- Create: `mylifeos/mylifeos/Models/ResultClarificationContentAudit.swift`
- Create: `scripts/result-clarification-content-audit-main.swift`
- Create: `scripts/run-result-clarification-content-audit.sh`
- Modify: `scripts/result-clarification-test-sources.zsh`

- [ ] **Step 1: Write a failing audit test**

Load all six `mylifeos/mylifeos/Data/*.json` files and assert the audit detects:

```text
被动收入覆盖生活费 used as a navigable child → mark_terminal
execution candidate → remove_candidate
unknown unsafe entry → quarantine
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-content-audit.sh
```

Expected: compilation failure because the auditor does not exist.

- [ ] **Step 3: Implement the smallest audit model**

Use:

```swift
enum Action: String, Codable {
    case keep
    case markTerminal = "mark_terminal"
    case removeCandidate = "remove_candidate"
    case moveToVerification = "move_to_verification"
    case quarantine
}

struct Finding: Codable, Equatable {
    let sourceFile: String
    let sourcePath: String
    let text: String
    let originalRole: String
    let detectedRole: String
    let action: Action
    let reasonCode: String
    let reason: String
}
```

Classification must delegate to `GoalClarificationStopGate` and existing execution/verification helpers.

- [ ] **Step 4: Emit the report**

Write to:

```text
artifacts/result-clarification-content-audit/latest-report.json
```

Include scan count, keep count, corrected count, quarantine count, role totals, source totals, and findings.

- [ ] **Step 5: Verify idempotence**

Run the auditor twice and compare normalized report payloads excluding generated timestamps. Expected: identical.

### Task 8: Apply the architecture to all 1000 cases

**Files:**
- Modify: `scripts/result-clarification-1000-multipath-regression-main.swift`
- Modify: `scripts/run-result-clarification-1000-multipath-regression.sh`

- [ ] **Step 1: Add per-turn trace assertions**

For every case and every simulated choice, record:

```swift
struct TurnTrace: Codable {
    let originalInput: String
    let confirmedPath: [String]
    let currentNode: String
    let currentGap: String
    let options: [String]
    let convergenceStatus: String
    let outputReviewPassed: Bool
}
```

- [ ] **Step 2: Add architecture invariants**

Assert:

```text
every selection changes path or performs an explicit fallback/reset
every nonterminal synthesized node has one gap
every next option is same-scope and non-execution
every terminal node has no ordinary follow-up options
partial_result ends the trace
```

- [ ] **Step 3: Run and verify failures are actionable**

Run:

```bash
./scripts/run-result-clarification-1000-multipath-regression.sh
```

Expected before final fixes: failures grouped by synthesis, diagnosis, candidate, convergence, or review.

- [ ] **Step 4: Fix only shared rules**

For each failure cluster, modify the shared semantic rule or candidate mapping. Do not add case-ID-specific branches.

- [ ] **Step 5: Re-run until GREEN**

Expected: 1000 cases pass all architecture invariants.

### Task 9: Full verification

**Files:**
- No new production files.

- [ ] **Step 1: Run focused suites**

```bash
./scripts/run-result-clarification-goal-stop-gate-test.sh
./scripts/run-result-clarification-three-engine-test.sh
./scripts/run-result-clarification-progress-chain-test.sh
./scripts/run-result-clarification-four-engine-test.sh
./scripts/run-result-clarification-premature-verification-test.sh
./scripts/run-result-clarification-v1-critical-flow-test.sh
./scripts/run-result-clarification-content-audit.sh
```

Expected: all exit 0.

- [ ] **Step 2: Run the full 1000-case multipath suite**

```bash
./scripts/run-result-clarification-1000-multipath-regression.sh
```

Expected: exit 0 with no architecture failures.

- [ ] **Step 3: Inspect the final diff**

```bash
git diff --check
git status --short
```

Confirm every modified line traces to the approved specification and unrelated dirty files remain untouched.
