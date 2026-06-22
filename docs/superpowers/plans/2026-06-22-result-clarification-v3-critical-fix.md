# Result Clarification V3 Critical Fix Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Repair the production result-clarification pipeline so every normal selection synthesizes a clearer natural-language `currentNode`, converges immediately on strong result sentences, continues with result-shaped candidates for weak nodes, and never exposes rejected output.

**Architecture:** Keep `GoalClarificationStopGate` as the single result-sentence gate. Add deterministic synthesis and weak-node candidate rules, then make the orchestrator execute selection → synthesis → convergence → candidates → output review in that order. Expand output review into a structured blocking contract and remove the UI path that renders internal review failures.

**Tech Stack:** Swift 6.2, Foundation, UIKit, shell-driven `swiftc` regression tests, existing deterministic RMP clarification engines.

---

## File Map

- Modify `mylifeos/mylifeos/Models/ResultClarificationCurrentNodeSynthesizer.swift`: synthesize vision, method, identity, relationship, and dilemma selections into natural result nodes.
- Modify `mylifeos/mylifeos/Models/GoalClarificationStopGate.swift`: lock strong/weak V3 result boundaries.
- Modify `mylifeos/mylifeos/Models/ResultClarificationConvergence.swift`: preserve immediate convergence and third-round `partial_result`.
- Modify `mylifeos/mylifeos/Models/ResultClarificationResultCandidateGenerator.swift`: add deterministic result candidates for six weak nodes.
- Modify `mylifeos/mylifeos/Models/ResultClarificationOutputReviewEngine.swift`: return structured blocking ownership and detect unknown/malformed nodes, empty candidates, and illegal fallback.
- Modify `mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift`: enforce synthesis-first ordering and targeted regeneration without unconditional fallback.
- Modify `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift`: map only reviewed output to the page and retain blocked diagnostics internally.
- Modify `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`: stop displaying internal output-review failures.
- Modify `.cursor/rules/result-clarification-state-machine.mdc`: synchronize V3 synthesis rules.
- Modify `.cursor/rules/result-clarification-converger.mdc`: synchronize strong/weak result rules.
- Modify `.cursor/rules/result-clarification-candidate-fallback.mdc`: synchronize result-shaped candidate and fallback rules.
- Modify `.cursor/rules/result-clarification-output-review.mdc`: synchronize the hard-block contract.
- Create `scripts/result-clarification-v3-critical-fix-test-main.swift`: focused synthesis, convergence, candidate, review, and end-to-end assertions.
- Create `scripts/run-result-clarification-v3-critical-fix-test.sh`: compile and run the focused regression.
- Modify `scripts/result-clarification-v1-critical-flow-test-main.swift`: update the canonical wealth result sentence expectation.
- Modify `scripts/test-result-clarification-chat-controls.swift`: assert internal review failures are not rendered.

### Task 1: Lock V3 Current-Node Synthesis

**Files:**

- Create: `scripts/result-clarification-v3-critical-fix-test-main.swift`
- Create: `scripts/run-result-clarification-v3-critical-fix-test.sh`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationCurrentNodeSynthesizer.swift`

- [ ] **Step 1: Write failing synthesis assertions**

Create the focused test runner with reusable assertions:

```swift
import Foundation

@main
enum ResultClarificationV3CriticalFixTests {
    static func expectEqual(_ actual: String, _ expected: String, _ message: String) {
        precondition(actual == expected, "\(message)\nexpected: \(expected)\nactual: \(actual)")
    }

    static func main() {
        expectEqual(
            ResultClarificationCurrentNodeSynthesizer.synthesize(
                originalInput: "我想成功",
                confirmedPath: ["成功", "实现某个具体目标"]
            ),
            "待澄清的具体目标方向",
            "抽象具体目标不得机械拼成病句"
        )
        expectEqual(
            ResultClarificationCurrentNodeSynthesizer.synthesize(
                originalInput: "我想发财",
                confirmedPath: ["发财", "被动收入覆盖生活费"]
            ),
            "获得足以覆盖生活费的被动收入",
            "财富终点必须成为自然结果句"
        )
        expectEqual(
            ResultClarificationCurrentNodeSynthesizer.synthesize(
                originalInput: "我想做自媒体",
                confirmedPath: ["做自媒体", "获得收入"]
            ),
            "通过自媒体获得收入",
            "手段与目的必须语义合成"
        )
        expectEqual(
            ResultClarificationCurrentNodeSynthesizer.synthesize(
                originalInput: "我想做自媒体",
                confirmedPath: ["做自媒体", "获得收入", "副业收入"]
            ),
            "通过自媒体获得副业收入",
            "具体收入类型必须保留"
        )
        expectEqual(
            ResultClarificationCurrentNodeSynthesizer.synthesize(
                originalInput: "我想成为健身教练",
                confirmedPath: ["成为健身教练", "私教接单教练"]
            ),
            "成为可接单的私教健身教练",
            "身份结果必须表达可接单状态"
        )
        expectEqual(
            ResultClarificationCurrentNodeSynthesizer.synthesize(
                originalInput: "我想结婚但没有对象",
                confirmedPath: ["结婚但没有对象", "找到长期伴侣"]
            ),
            "找到长期伴侣并建立稳定关系",
            "无对象时不得跳到领证或婚礼"
        )
        expectEqual(
            ResultClarificationCurrentNodeSynthesizer.synthesize(
                originalInput: "我想赚钱但不知道做什么",
                confirmedPath: ["赚钱但不知道做什么", "找到赚钱方向"]
            ),
            "找到适合自己的赚钱方向",
            "困境选择必须合成可交接结果"
        )
    }
}
```

- [ ] **Step 2: Add the focused compile script**

Create:

```zsh
#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-tests"
mkdir -p "$BUILD_DIR"
source "$ROOT/scripts/result-clarification-test-sources.zsh"

swiftc "${RC_TEST_SOURCES[@]}" \
  "$ROOT/scripts/result-clarification-v3-critical-fix-test-main.swift" \
  -o "$BUILD_DIR/v3-critical-fix-test"
"$BUILD_DIR/v3-critical-fix-test"
```

- [ ] **Step 3: Run the test and verify RED**

Run:

```bash
chmod +x scripts/run-result-clarification-v3-critical-fix-test.sh
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: FAIL because “成功 + 实现某个具体目标” currently becomes
`获得实现某个具体目标`, and the relationship and wealth normalizations are missing.

- [ ] **Step 4: Implement minimal semantic synthesis**

In `ResultClarificationCurrentNodeSynthesizer.synthesize`, call the specific matchers in this order:

```swift
if let examNode = synthesizeExamPath(original: original, path: path) { return examNode }
if let relationshipNode = synthesizeRelationshipPath(original: original, path: path) { return relationshipNode }
if let identityNode = synthesizeIdentityPath(original: original, path: path) { return identityNode }
if let repairNode = synthesizeRepairPath(original: original, path: path) { return repairNode }
if let methodNode = synthesizeMethodPath(original: original, path: path) { return methodNode }
if let visionNode = synthesizeVisionPath(original: original, path: path) { return visionNode }
```

Add exact weak-node mappings before generic vision composition:

```swift
if last.contains("实现某个具体目标") || last == "具体目标" {
    return "待澄清的具体目标方向"
}
if last.contains("财富") { return "获得财富结果" }
if last.contains("事业") { return "获得事业结果" }
if last == "认可" || last == "获得认可" { return "获得认可" }
if last == "能力" || last == "获得能力" { return "获得能力" }
if last == "机会" || last == "获得机会" { return "获得机会" }
```

Add relationship and dilemma matchers:

```swift
private static func synthesizeRelationshipPath(original: String, path: [String]) -> String? {
    let corpus = original + " " + path.joined(separator: " ")
    let last = normalizeSelectionLabel(path.last ?? "")
    guard corpus.contains("结婚"), corpus.contains("没有对象") || corpus.contains("没对象") else {
        return nil
    }
    if last.contains("长期伴侣") || last.contains("稳定亲密关系") {
        return "找到长期伴侣并建立稳定关系"
    }
    return nil
}

private static func synthesizeRepairPath(original: String, path: [String]) -> String? {
    let corpus = original + " " + path.joined(separator: " ")
    let last = normalizeSelectionLabel(path.last ?? "")
    if last.contains("找到赚钱方向") || (last.contains("找到方向") && corpus.contains("赚钱")) {
        return "找到适合自己的赚钱方向"
    }
    if last.contains("第一笔") && last.contains("收入") {
        return "获得第一笔可验证收入"
    }
    // Preserve the existing freelance-specific branches below these rules.
}
```

Normalize coverage and identity outcomes explicitly. Remove the generic
`return "获得\(last)"` fallback for known abstract placeholders.

- [ ] **Step 5: Run the focused test and verify GREEN**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: all synthesis assertions pass.

- [ ] **Step 6: Commit**

```bash
git add scripts/result-clarification-v3-critical-fix-test-main.swift \
  scripts/run-result-clarification-v3-critical-fix-test.sh \
  mylifeos/mylifeos/Models/ResultClarificationCurrentNodeSynthesizer.swift
git commit -m "fix: synthesize natural result clarification nodes"
```

### Task 2: Lock Strong and Weak Convergence Boundaries

**Files:**

- Modify: `scripts/result-clarification-v3-critical-fix-test-main.swift`
- Modify: `mylifeos/mylifeos/Models/GoalClarificationStopGate.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationConvergence.swift`
- Modify: `scripts/result-clarification-v1-critical-flow-test-main.swift`

- [ ] **Step 1: Add failing convergence assertions**

Append:

```swift
let strongResults = [
    "获得足以覆盖生活费的被动收入",
    "通过自媒体获得副业收入",
    "通过创业获得稳定收入",
    "获得第一份程序员Offer",
    "获得广东省考录取资格",
    "成为可接单的健身教练",
    "找到长期伴侣并建立稳定关系",
    "减到目标体重",
    "获得100个付费用户",
    "找到适合自己的赚钱方向",
]

for node in strongResults {
    let decision = ResultClarificationConvergence.evaluateConvergence(
        currentNode: node,
        roundCount: 1
    )
    precondition(decision.canConverge, "强结果句必须立即收敛：\(node)")
    precondition(decision.status == .converged, "强结果句状态必须是 converged：\(node)")
}

let weakResults = [
    "通过自媒体获得收入",
    "获得事业结果",
    "获得认可",
    "待澄清的具体目标方向",
    "获得能力",
    "获得机会",
]
for node in weakResults {
    precondition(
        ResultClarificationConvergence.evaluateConvergence(
            currentNode: node,
            roundCount: 2
        ).status == .continue,
        "弱结果句第三轮前必须继续：\(node)"
    )
    precondition(
        ResultClarificationConvergence.evaluateConvergence(
            currentNode: node,
            roundCount: 3
        ).status == .partialResult,
        "弱结果句第三轮必须 partial_result：\(node)"
    )
}
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: at least relationship, target-weight, and赚钱方向 boundaries fail.

- [ ] **Step 3: Implement minimal stop-gate rules**

In `GoalClarificationStopGate.evaluate`, ensure weak placeholders are rejected
before the generic result-sentence checks:

```swift
let weakResultNodes = [
    "获得事业结果", "获得财富结果", "获得认可",
    "待澄清的具体目标方向", "获得能力", "获得机会",
]
if weakResultNodes.contains(text) || text == "通过自媒体获得收入" {
    return Verdict(
        isFinalResult: false,
        layer: .direction,
        reason: "弱结果句仍需澄清结果类型"
    )
}
```

Accept strong observable relationships without adding verification-level time
or quantity requirements:

```swift
if corpus.contains("找到长期伴侣") && corpus.contains("稳定关系") { return true }
if corpus.contains("找到适合自己的赚钱方向") { return true }
if corpus.contains("减到目标体重") { return true }
```

Keep `evaluateConvergence` ordering unchanged: gate first, then
`roundCount >= 3` for `partial_result`.

- [ ] **Step 4: Update the canonical wealth flow expectation**

Change the V1 critical-flow assertion from:

```swift
second.localState.currentNode == "被动收入覆盖生活费"
```

to:

```swift
second.localState.currentNode == "获得足以覆盖生活费的被动收入"
```

- [ ] **Step 5: Run focused and stop-gate tests**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
./scripts/run-result-clarification-goal-stop-gate-test.sh
./scripts/run-result-clarification-v1-critical-flow-test.sh
```

Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add scripts/result-clarification-v3-critical-fix-test-main.swift \
  scripts/result-clarification-v1-critical-flow-test-main.swift \
  mylifeos/mylifeos/Models/GoalClarificationStopGate.swift \
  mylifeos/mylifeos/Models/ResultClarificationConvergence.swift
git commit -m "fix: converge strong result sentences before fallback"
```

### Task 3: Generate Deterministic Result-Shaped Candidates

**Files:**

- Modify: `scripts/result-clarification-v3-critical-fix-test-main.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationResultCandidateGenerator.swift`

- [ ] **Step 1: Add failing candidate-table assertions**

Append a helper:

```swift
func context(for node: String) -> ResultClarificationNextStepMap.FollowUpContext {
    .init(
        currentDomain: "",
        currentNode: node,
        confirmedPath: [node],
        lastUserChoice: node,
        lastOptions: [],
        initialWish: node,
        lastSelection: node
    )
}

let candidateExpectations: [(String, [String])] = [
    ("获得事业结果", [
        "通过事业获得稳定收入",
        "做成一个真实项目/产品",
        "获得第一批客户/用户",
        "获得职业晋升/更好岗位",
    ]),
    ("获得财富结果", [
        "获得稳定收入",
        "获得副业收入",
        "获得足以覆盖生活费的被动收入",
        "积累可见资产/存款",
    ]),
    ("获得认可", [
        "通过作品获得认可",
        "通过收入结果证明自己",
        "通过能力结果证明自己",
        "通过事业结果证明自己",
    ]),
    ("获得能力", [
        "掌握一项可变现能力",
        "能独立完成一个项目",
        "能获得工作/接单机会",
        "能稳定完成关键行动",
    ]),
    ("获得机会", [
        "获得工作机会",
        "获得合作机会",
        "获得客户机会",
        "获得展示作品的机会",
    ]),
    ("待澄清的具体目标方向", [
        "实现一个收入目标",
        "实现一个事业目标",
        "实现一个作品/项目目标",
        "实现一个能力提升目标",
    ]),
]

for (node, expected) in candidateExpectations {
    let plan = ResultClarificationResultCandidateGenerator.generate(
        currentNode: node,
        context: context(for: node)
    )
    precondition(plan?.options == expected, "弱节点候选不符合 V3：\(node) → \(String(describing: plan?.options))")
}
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: candidate generation returns `nil` or old abstract options.

- [ ] **Step 3: Implement the weak-node table**

Add a matcher before existing specialized matchers:

```swift
private static func matchWeakResultNode(node: String) -> CandidatePlan? {
    let entries: [String: (String, String, [String])] = [
        "获得事业结果": (
            "事业结果类型不清",
            "你更想获得哪种事业结果？",
            ["通过事业获得稳定收入", "做成一个真实项目/产品", "获得第一批客户/用户", "获得职业晋升/更好岗位"]
        ),
        "获得财富结果": (
            "财富结果类型不清",
            "你更想获得哪种财富结果？",
            ["获得稳定收入", "获得副业收入", "获得足以覆盖生活费的被动收入", "积累可见资产/存款"]
        ),
        "获得认可": (
            "认可来源不清",
            "你更想通过哪种结果获得认可？",
            ["通过作品获得认可", "通过收入结果证明自己", "通过能力结果证明自己", "通过事业结果证明自己"]
        ),
        "获得能力": (
            "能力结果不清",
            "你更想获得哪种能力结果？",
            ["掌握一项可变现能力", "能独立完成一个项目", "能获得工作/接单机会", "能稳定完成关键行动"]
        ),
        "获得机会": (
            "机会类型不清",
            "你更想获得哪种机会？",
            ["获得工作机会", "获得合作机会", "获得客户机会", "获得展示作品的机会"]
        ),
        "待澄清的具体目标方向": (
            "具体目标类型不清",
            "你想实现哪类具体目标？",
            ["实现一个收入目标", "实现一个事业目标", "实现一个作品/项目目标", "实现一个能力提升目标"]
        ),
    ]
    guard let entry = entries[node] else { return nil }
    let options = sanitizeOptions(entry.2)
    guard options.count == 4 else { return nil }
    return CandidatePlan(
        gapLabel: entry.0,
        questionLead: entry.1,
        options: options,
        nextAction: "澄清弱结果类型",
        patternId: "v3_weak_result"
    )
}
```

Call it first in `generate`.

- [ ] **Step 4: Run the focused test**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: PASS through candidate assertions.

- [ ] **Step 5: Commit**

```bash
git add scripts/result-clarification-v3-critical-fix-test-main.swift \
  mylifeos/mylifeos/Models/ResultClarificationResultCandidateGenerator.swift
git commit -m "fix: add result-shaped candidates for weak nodes"
```

### Task 4: Make Output Review a Structured Hard Block

**Files:**

- Modify: `scripts/result-clarification-v3-critical-fix-test-main.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationOutputReviewEngine.swift`

- [ ] **Step 1: Add failing structured-report assertions**

Construct direct `Context` fixtures and assert:

```swift
let report = ResultClarificationOutputReviewEngine.review(
    .init(
        currentInput: "A",
        uncertainty: .route,
        reply: "没关系，我们继续",
        question: "请选择",
        options: ResultClarificationGlobalRules.fallbackMenuOptions,
        canProceedToValidation: false,
        draftGoal: "",
        dialogueState: .init(
            currentDomain: "财富事业",
            currentNode: "",
            confirmedPath: ["成功", "事业结果"],
            lastUserChoice: "事业结果",
            lastOptions: ResultClarificationGlobalRules.fallbackMenuOptions,
            roundCount: 1,
            initialWish: "我想成功"
        ),
        navigationNodeType: .direction,
        priorOptions: ["财富结果", "事业结果", "关系结果", "健康结果"]
    )
)
precondition(!report.allowOutput)
precondition(report.blocked)
precondition(report.regenerateFrom == .stateMachine)
precondition(!report.regenerationInstruction.isEmpty)
```

Also assert:

- empty `currentNode` → `UnknownCurrentNode` / `StateMachine`
- `获得实现某个具体目标` → `MalformedCurrentNode` / `StateMachine`
- empty or placeholder options during clarification → `EmptyCandidates` /
  `ResultCandidateLibrary`
- strong result plus continuing options → `ContinueAfterOutcome` /
  `ConvergenceChecker`

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: compile failure because `Report` does not expose the structured contract.

- [ ] **Step 3: Add structured block types**

Add:

```swift
enum BlockType: String, Codable, Equatable {
    case none
    case unknownCurrentNode = "UnknownCurrentNode"
    case malformedCurrentNode = "MalformedCurrentNode"
    case emptyCandidates = "EmptyCandidates"
    case placeholderCandidates = "PlaceholderCandidates"
    case fallbackAfterNormalSelection = "FallbackAfterNormalSelection"
    case continueAfterOutcome = "ContinueAfterOutcome"
    case enteredActionLayer = "EnteredActionLayer"
    case prematureVerification = "PrematureVerification"
    case visionAsResult = "VisionAsResult"
    case meansAsResult = "MeansAsResult"
    case domainJump = "DomainJump"
    case multipleQuestions = "MultipleQuestions"
    case gapMismatch = "GapMismatch"
}

enum RegenerationSource: String, Codable, Equatable {
    case none
    case stateMachine = "StateMachine"
    case resultCandidateLibrary = "ResultCandidateLibrary"
    case goalNavigationEngine = "GoalNavigationEngine"
    case convergenceChecker = "ConvergenceChecker"
}
```

Extend `Report` while preserving `passed`:

```swift
let allowOutput: Bool
let blocked: Bool
let blockReason: String
let blockType: BlockType
let regenerateFrom: RegenerationSource
let regenerationInstruction: String
```

Map the first failed check by priority. Unknown/malformed node and illegal fallback
checks run before the existing semantic checks.

- [ ] **Step 4: Add explicit hard checks**

Add checks for:

```swift
currentNode.isEmpty && !canProceedToValidation
currentNode.contains("获得实现")
ResultClarificationGlobalRules.isFallbackMenu(options) && isNormalABCDSelection(currentInput)
options.isEmpty && !canProceedToValidation && !reply.isEmpty
options.contains(where: isPlaceholderOption)
GoalClarificationStopGate.passesResultSentenceGate(currentNode: currentNode) && !options.isEmpty
```

`isNormalABCDSelection` must accept `A`, `B`, `C`, or `D`, but not `E`.

- [ ] **Step 5: Run focused tests**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
./scripts/run-result-clarification-content-audit.sh
```

Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add scripts/result-clarification-v3-critical-fix-test-main.swift \
  mylifeos/mylifeos/Models/ResultClarificationOutputReviewEngine.swift
git commit -m "fix: hard block invalid result clarification output"
```

### Task 5: Enforce Selection → Synthesis → Convergence → Candidates

**Files:**

- Modify: `scripts/result-clarification-v3-critical-fix-test-main.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift`

- [ ] **Step 1: Add failing end-to-end assertions**

Add flows:

```swift
func choose(_ label: String, from first: ResultClarificationFiveLayerOrchestrator.TurnOutcome, wish: String)
    -> ResultClarificationFiveLayerOrchestrator.TurnOutcome {
    let index = first.localState.pendingOptions.firstIndex(of: label)!
    return ResultClarificationFiveLayerOrchestrator.turn(
        userMessage: ["A", "B", "C", "D"][index],
        initialWish: wish,
        priorLocal: first.localState
    )
}

let wealthFirst = ResultClarificationFiveLayerOrchestrator.turn(
    userMessage: "我想发财",
    initialWish: "我想发财"
)
let wealthSecond = choose("被动收入覆盖生活费", from: wealthFirst, wish: "我想发财")
precondition(wealthSecond.localState.currentNode == "获得足以覆盖生活费的被动收入")
precondition(wealthSecond.canProceedToValidation)
precondition(wealthSecond.trace.outputReviewPassed)

let successFirst = ResultClarificationFiveLayerOrchestrator.turn(
    userMessage: "我想成功",
    initialWish: "我想成功"
)
let successSecond = choose("实现某个具体目标", from: successFirst, wish: "我想成功")
precondition(successSecond.localState.currentNode == "待澄清的具体目标方向")
precondition(!successSecond.canProceedToValidation)
precondition(successSecond.localState.pendingOptions == [
    "实现一个收入目标",
    "实现一个事业目标",
    "实现一个作品/项目目标",
    "实现一个能力提升目标",
])
precondition(!ResultClarificationGlobalRules.isFallbackMenu(successSecond.localState.pendingOptions))

let relationshipFirst = ResultClarificationFiveLayerOrchestrator.turn(
    userMessage: "我想结婚但没有对象",
    initialWish: "我想结婚但没有对象"
)
let relationshipSecond = choose("找到长期伴侣", from: relationshipFirst, wish: "我想结婚但没有对象")
precondition(relationshipSecond.localState.currentNode == "找到长期伴侣并建立稳定关系")
precondition(relationshipSecond.canProceedToValidation)
```

Also assert that a normal A-D choice never returns fallback options, while an
`E` selection may enter fallback.

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: success flow falls through to fallback or fails to use weak-node candidates.

- [ ] **Step 3: Add a selection-first hard-gate branch**

In `applyHardGates`, after obtaining the core state:

1. Derive the synthesized node from `state.subtitle` and `state.selectedPath`.
2. Store it into `state.currentNode`, `state.draftGoal`, and session state.
3. Call `evaluateConvergence` unconditionally when the turn contains a normal
   A-D selection and a non-empty synthesized node.
4. On `.converged`, construct the final result and completion reply.
5. On `.partialResult`, construct a partial-result reply and do not create fallback options.
6. On `.continue`, call `ResultClarificationResultCandidateGenerator.generate`.
7. Only if candidate generation fails may the existing pipeline regeneration run.

Use a helper:

```swift
private static func normalSelectionToken(_ message: String) -> Bool {
    ["A", "B", "C", "D"].contains(
        message.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
    )
}
```

- [ ] **Step 4: Remove unconditional review-to-fallback behavior**

In `applyOutputReview`:

- Read `report.regenerateFrom`.
- Regenerate only from that owner.
- Re-run review once.
- Do not install `ResultClarificationGlobalRules.fallbackMenuOptions` after a
  normal A-D selection.
- Return an empty blocked result if targeted regeneration cannot produce a
  reviewed output.

Fallback menu generation remains legal only when the user input is `E`,
“以上都不是”, or an explicit rejection.

- [ ] **Step 5: Ensure page mapping never substitutes an unreviewed menu**

In `mapToTurnResult`, remove the generic:

```swift
"请从 A/B/C/D 继续选择，或补充一句你最希望看到的可验证现实变化。"
```

For a blocked outcome, map:

```swift
reply: ""
canConfirm: false
outputReviewPassed: false
```

Preserve internal `outputReviewFailures` for traces/tests only.

- [ ] **Step 6: Run focused and critical-flow tests**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
./scripts/run-result-clarification-v1-critical-flow-test.sh
./scripts/run-result-clarification-local-engine-test.sh
```

Expected: PASS.

- [ ] **Step 7: Commit**

```bash
git add scripts/result-clarification-v3-critical-fix-test-main.swift \
  mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift \
  mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift
git commit -m "fix: converge synthesized nodes before candidate fallback"
```

### Task 6: Hide Internal Review Failures in the UI

**Files:**

- Modify: `scripts/test-result-clarification-chat-controls.swift`
- Modify: `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`

- [ ] **Step 1: Add a failing source-level assertion**

Add:

```swift
let forbiddenReviewCopy = [
    "本轮输出未通过审查",
    "outputReviewFailures.joined",
]
for snippet in forbiddenReviewCopy {
    guard !chatSource.contains(snippet) else {
        fail("chat UI must not expose internal review failure: \(snippet)")
    }
}
```

- [ ] **Step 2: Run and verify RED**

Run:

```bash
swift scripts/test-result-clarification-chat-controls.swift
```

Expected: FAIL because `applyTurn` currently renders the internal review failure.

- [ ] **Step 3: Remove the user-visible review error**

Change `applyTurn` to:

```swift
if turn.outputReviewPassed, !turn.reply.isEmpty {
    messages.append(ExpeditionChatMessage(role: "assistant", content: turn.reply))
}
```

Do not call `setError` for review failures. Timeout/network errors remain user-visible.

- [ ] **Step 4: Run the source-level test**

Run:

```bash
swift scripts/test-result-clarification-chat-controls.swift
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add scripts/test-result-clarification-chat-controls.swift \
  mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift
git commit -m "fix: hide internal result review failures from users"
```

### Task 7: Synchronize Runtime Prompts and Rule Documents

**Files:**

- Modify: `mylifeos/mylifeos/Models/ResultClarificationStateMachine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationConvergence.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationGlobalRules.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationOutputReviewEngine.swift`
- Modify: `.cursor/rules/result-clarification-state-machine.mdc`
- Modify: `.cursor/rules/result-clarification-converger.mdc`
- Modify: `.cursor/rules/result-clarification-candidate-fallback.mdc`
- Modify: `.cursor/rules/result-clarification-output-review.mdc`
- Modify: `scripts/result-clarification-v3-critical-fix-test-main.swift`

- [ ] **Step 1: Add prompt-contract assertions**

Read the source files and assert they contain:

```text
待澄清的具体目标方向
获得足以覆盖生活费的被动收入
正常选择 A/B/C/D 后禁止兜底
roundCount >= 3 → partial_result
allowOutput
blocked
regenerateFrom
regenerationInstruction
```

Also assert stale examples such as `获得实现某个具体目标` do not occur.

- [ ] **Step 2: Run and verify RED**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: one or more prompt contract assertions fail.

- [ ] **Step 3: Update prompt strings and `.mdc` rules**

Synchronize all four module contracts with the implemented runtime behavior.
Do not add new runtime behavior in this task.

- [ ] **Step 4: Run the focused test**

Run:

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
```

Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/ResultClarificationStateMachine.swift \
  mylifeos/mylifeos/Models/ResultClarificationConvergence.swift \
  mylifeos/mylifeos/Models/ResultClarificationGlobalRules.swift \
  mylifeos/mylifeos/Models/ResultClarificationOutputReviewEngine.swift \
  .cursor/rules/result-clarification-state-machine.mdc \
  .cursor/rules/result-clarification-converger.mdc \
  .cursor/rules/result-clarification-candidate-fallback.mdc \
  .cursor/rules/result-clarification-output-review.mdc \
  scripts/result-clarification-v3-critical-fix-test-main.swift
git commit -m "docs: synchronize result clarification v3 runtime contracts"
```

### Task 8: Run the Regression Ladder

**Files:**

- Modify only files whose failing test proves a V3 regression.

- [ ] **Step 1: Run focused regressions**

```bash
./scripts/run-result-clarification-v3-critical-fix-test.sh
./scripts/run-result-clarification-goal-stop-gate-test.sh
./scripts/run-result-clarification-v1-critical-flow-test.sh
./scripts/run-result-clarification-local-engine-test.sh
./scripts/run-result-clarification-content-audit.sh
swift scripts/test-result-clarification-chat-controls.swift
```

Expected: all commands exit 0.

- [ ] **Step 2: Run architecture and multi-round regressions**

```bash
./scripts/run-result-clarification-three-engine-test.sh
./scripts/run-result-clarification-four-engine-test.sh
./scripts/run-result-clarification-progress-chain-test.sh
./scripts/run-result-clarification-1000-multipath-regression.sh
```

Expected: all commands exit 0; any changed corpus score must be explained by a
specific V3 rule rather than ignored.

- [ ] **Step 3: Run compiler/build verification**

Use the existing Xcode project and a non-signing build:

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Review the final diff**

```bash
git diff --check
git status --short
git diff --stat
git diff -- mylifeos/mylifeos/Models scripts .cursor/rules
```

Confirm every changed line traces to the V3 repair and no unrelated dirty
workspace file was staged or modified by this work.

- [ ] **Step 5: Commit any evidence-driven cleanup**

Only if verification required a small repair:

```bash
git add <only V3 files>
git commit -m "test: complete result clarification v3 regression"
```
