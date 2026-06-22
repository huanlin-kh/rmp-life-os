# RMP Result Clarification Goal Session State Machine Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the RMP result-clarification decision maze with one pure reducer that exclusively owns goal identity, domain lock, candidates, switching, convergence, and validation handoff.

**Architecture:** Build a Foundation-only state-machine core with typed events, effects, output intents, and invariants. Keep local classification and strong-result selection deterministic; use AI only through a revision-bound domain-classification protocol. Introduce a thin facade and legacy DTO adapter, switch the UIKit page to the facade, then retire old decision paths after contract regressions pass.

**Tech Stack:** Swift 5/Foundation, UIKit integration, `Codable`, injected `UserDefaults`, shell-driven `swiftc` tests, existing RMP JSON regression corpora.

---

## Scope and file map

New production files:

- `mylifeos/mylifeos/Models/ResultClarificationSessionModels.swift` — domains, state, stages, events, effects, candidates, output intents, invariant errors.
- `mylifeos/mylifeos/Models/ResultClarificationDomainClassifierV2.swift` — deterministic local classification and revision-bound AI classification contract.
- `mylifeos/mylifeos/Models/ResultClarificationStrongResultLibrary.swift` — 20-domain strong-result whitelist and weak-result gaps.
- `mylifeos/mylifeos/Models/ResultClarificationGoalSwitchDetectorV2.swift` — same-domain and cross-domain goal identity detection.
- `mylifeos/mylifeos/Models/ResultClarificationSessionReducer.swift` — the only business-state writer.
- `mylifeos/mylifeos/Models/ResultClarificationOutputGuardV2.swift` — validates typed state/output pairs before rendering.
- `mylifeos/mylifeos/Models/PendingGoalDraftRepository.swift` — draft protocol, `UserDefaults` implementation, and in-memory implementation.
- `mylifeos/mylifeos/Models/ResultClarificationSessionRuntime.swift` — executes effects and feeds resulting events back to the reducer.
- `mylifeos/mylifeos/Models/ResultClarificationSessionFacade.swift` — page-facing API and legacy DTO mapping.

Modified production files:

- `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift` — expose only low-confidence structured domain classification to the new runtime.
- `mylifeos/mylifeos/Models/ResultClarificationAIService.swift` — delegate current page entry points to the facade.
- `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift` — hold the new session state and render guarded output.
- `mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift` — become a compatibility adapter during migration.
- `scripts/result-clarification-test-sources.zsh` — include the new core for mixed compatibility tests.

New test infrastructure:

- `scripts/result-clarification-state-machine-test-sources.zsh`
- `scripts/run-result-clarification-session-models-test.sh`
- `scripts/run-result-clarification-domain-classifier-v2-test.sh`
- `scripts/run-result-clarification-strong-library-test.sh`
- `scripts/run-result-clarification-session-reducer-test.sh`
- `scripts/run-result-clarification-output-guard-v2-test.sh`
- `scripts/run-result-clarification-draft-repository-test.sh`
- `scripts/run-result-clarification-session-runtime-test.sh`
- `scripts/run-result-clarification-session-facade-test.sh`
- corresponding `*-main.swift` files for each runner.

Do not modify unrelated staged or unstaged work. Use path-limited `git add` and path-limited commits for every task.

### Task 1: Define the single source-of-truth model and invariants

**Files:**

- Create: `mylifeos/mylifeos/Models/ResultClarificationSessionModels.swift`
- Create: `scripts/result-clarification-session-models-test-main.swift`
- Create: `scripts/result-clarification-state-machine-test-sources.zsh`
- Create: `scripts/run-result-clarification-session-models-test.sh`

- [ ] **Step 1: Write the failing model contract test**

Create `scripts/result-clarification-session-models-test-main.swift`:

```swift
import Foundation

@main
enum ResultClarificationSessionModelsTests {
    static func main() {
        let state = GoalSessionState.fresh(input: "我想赚钱")
        precondition(state.currentGoalText == "我想赚钱")
        precondition(state.stage == .classifyingDomain)
        precondition(state.currentDomain == nil)
        precondition(state.currentResult == nil)
        precondition(state.pendingSwitch == nil)
        precondition(state.revision == 0)
        precondition(state.validateInvariants().isEmpty)

        var invalid = state
        invalid.stage = .converged
        precondition(invalid.validateInvariants() == [.convergedWithoutResult])

        invalid = state
        invalid.stage = .goalSwitchPending
        precondition(invalid.validateInvariants() == [.pendingStageWithoutPendingSwitch])

        print("PASS result clarification session models")
    }
}
```

Create `scripts/result-clarification-state-machine-test-sources.zsh`:

```zsh
#!/bin/zsh
ROOT="${RC_TEST_ROOT:-$(cd "$(dirname "${(%):-%x}")/.." && pwd)}"
export RC_STATE_MACHINE_SOURCES=(
  "$ROOT/mylifeos/mylifeos/Models/ResultClarificationSessionModels.swift"
)
```

Create `scripts/run-result-clarification-session-models-test.sh`:

```zsh
#!/bin/zsh
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export RC_TEST_ROOT="$ROOT"
BUILD_DIR="$ROOT/.build/result-clarification-state-machine"
mkdir -p "$BUILD_DIR"
source "$ROOT/scripts/result-clarification-state-machine-test-sources.zsh"
swiftc "${RC_STATE_MACHINE_SOURCES[@]}" \
  "$ROOT/scripts/result-clarification-session-models-test-main.swift" \
  -o "$BUILD_DIR/session-models-test"
"$BUILD_DIR/session-models-test"
```

- [ ] **Step 2: Run the model test and verify RED**

Run:

```bash
chmod +x scripts/run-result-clarification-session-models-test.sh
bash scripts/run-result-clarification-session-models-test.sh
```

Expected: compilation fails because `GoalSessionState` is undefined.

- [ ] **Step 3: Implement the typed state model**

Create `ResultClarificationSessionModels.swift` with these public contracts:

```swift
import Foundation

enum ResultDomain: String, Codable, CaseIterable {
    case wealthIncome, startupCareer, learningGrowth, jobHunting
    case healthManagement, appearance, dating, marriageFamily
    case social, emotionPsychology, discipline, timeManagement
    case contentCreation, selfMedia, hobby, lifeDirection
    case wealthFreedom, spirituality, livingEnvironment, dreamAchievement
}

enum GoalSessionStage: String, Codable {
    case idle, classifyingDomain, domainConfirmation, exploring
    case choosingResult, confirmingResult, goalSwitchPending, converged
}

enum ResultCompletionKind: String, Codable {
    case count, amount, status, relationship, qualification, milestone
}

struct ResultCandidateID: Hashable, Codable {
    let rawValue: String
}

struct ResultCandidate: Equatable, Codable, Identifiable {
    let id: ResultCandidateID
    let domain: ResultDomain
    let text: String
    let completionKind: ResultCompletionKind
}

struct ResultChoice: Equatable, Codable {
    let candidateID: ResultCandidateID?
    let text: String
}

struct PendingGoalSwitch: Equatable, Codable {
    let preservedStage: GoalSessionStage
    let preservedCandidates: [ResultCandidate]
    let preservedPath: [ResultChoice]
    var pendingNewGoal: String
    var suggestedDomain: ResultDomain?
    var updateCount: Int
}

struct GoalSessionState: Equatable, Codable {
    let goalId: UUID
    var originalInput: String
    var currentGoalText: String
    var currentDomain: ResultDomain?
    var currentResult: String?
    var confirmedPath: [ResultChoice]
    var stage: GoalSessionStage
    var pendingSwitch: PendingGoalSwitch?
    var candidates: [ResultCandidate]
    var roundCount: Int
    var revision: Int

    static func fresh(input: String) -> Self {
        let normalized = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return Self(
            goalId: UUID(),
            originalInput: normalized,
            currentGoalText: normalized,
            currentDomain: nil,
            currentResult: nil,
            confirmedPath: [],
            stage: normalized.isEmpty ? .idle : .classifyingDomain,
            pendingSwitch: nil,
            candidates: [],
            roundCount: 0,
            revision: 0
        )
    }

    func validateInvariants() -> [GoalSessionInvariantError] {
        var errors: [GoalSessionInvariantError] = []
        if stage == .converged && currentResult?.isEmpty != false {
            errors.append(.convergedWithoutResult)
        }
        if stage == .goalSwitchPending && pendingSwitch == nil {
            errors.append(.pendingStageWithoutPendingSwitch)
        }
        if stage != .goalSwitchPending && pendingSwitch != nil {
            errors.append(.pendingSwitchOutsidePendingStage)
        }
        if let domain = currentDomain,
           candidates.contains(where: { $0.domain != domain }) {
            errors.append(.candidateDomainMismatch)
        }
        return errors
    }
}

enum GoalSessionInvariantError: String, Equatable {
    case convergedWithoutResult
    case pendingStageWithoutPendingSwitch
    case pendingSwitchOutsidePendingStage
    case candidateDomainMismatch
}

typealias Stage = GoalSessionStage
```

- [ ] **Step 4: Run the model test and verify GREEN**

Run:

```bash
bash scripts/run-result-clarification-session-models-test.sh
```

Expected: `PASS result clarification session models`.

- [ ] **Step 5: Commit only Task 1 files**

```bash
git add -- \
  mylifeos/mylifeos/Models/ResultClarificationSessionModels.swift \
  scripts/result-clarification-session-models-test-main.swift \
  scripts/result-clarification-state-machine-test-sources.zsh \
  scripts/run-result-clarification-session-models-test.sh
git commit -m "feat: add result clarification session model"
```

### Task 2: Add deterministic domain classification and AI fallback contract

**Files:**

- Create: `mylifeos/mylifeos/Models/ResultClarificationDomainClassifierV2.swift`
- Create: `scripts/result-clarification-domain-classifier-v2-test-main.swift`
- Create: `scripts/run-result-clarification-domain-classifier-v2-test.sh`
- Modify: `scripts/result-clarification-state-machine-test-sources.zsh`

- [ ] **Step 1: Write failing classification tests**

The test must assert:

```swift
let beauty = ResultClarificationDomainClassifierV2.classifyLocally("我想变美")
precondition(beauty.primary == .appearance && beauty.confidence == .high)

let money = ResultClarificationDomainClassifierV2.classifyLocally("我想赚钱")
precondition(money.primary == .wealthIncome && money.confidence == .high)

let unknown = ResultClarificationDomainClassifierV2.classifyLocally("我想让人生不一样")
precondition(unknown.confidence == .low)
precondition(!unknown.alternatives.isEmpty)

let request = DomainAIClassificationRequest(
    text: unknown.normalizedText,
    revision: 7,
    allowedDomains: ResultDomain.allCases
)
precondition(request.revision == 7)

let response = DomainAIClassificationResponse(
    domain: .lifeDirection,
    confidence: 0.61,
    reason: "表达指向人生选择",
    revision: 6
)
precondition(!response.matches(currentRevision: 7))
```

- [ ] **Step 2: Run and verify RED**

Run `bash scripts/run-result-clarification-domain-classifier-v2-test.sh`.

Expected: compilation fails because `ResultClarificationDomainClassifierV2` is undefined.

- [ ] **Step 3: Implement local classification**

Implement:

```swift
enum DomainConfidence: String, Codable { case high, medium, low }

struct DomainClassification: Equatable, Codable {
    let primary: ResultDomain?
    let confidence: DomainConfidence
    let alternatives: [ResultDomain]
    let normalizedText: String
    let reasons: [String]
}

struct DomainAIClassificationRequest: Equatable, Codable {
    let text: String
    let revision: Int
    let allowedDomains: [ResultDomain]
}

struct DomainAIClassificationResponse: Equatable, Codable {
    let domain: ResultDomain
    let confidence: Double
    let reason: String
    let revision: Int

    func matches(currentRevision: Int) -> Bool {
        revision == currentRevision
    }
}
```

Use ordered keyword tables for all 20 domains. Score exact goal phrases above generic words. Return `.high` only when the best score is at least 3 and exceeds the second score by at least 2; otherwise return up to four alternatives and `.low`/`.medium`.

- [ ] **Step 4: Run and verify GREEN**

Run:

```bash
bash scripts/run-result-clarification-domain-classifier-v2-test.sh
```

Expected: `PASS result clarification domain classifier v2`.

- [ ] **Step 5: Commit only Task 2 files**

```bash
git add -- \
  mylifeos/mylifeos/Models/ResultClarificationDomainClassifierV2.swift \
  scripts/result-clarification-domain-classifier-v2-test-main.swift \
  scripts/run-result-clarification-domain-classifier-v2-test.sh \
  scripts/result-clarification-state-machine-test-sources.zsh
git commit -m "feat: add deterministic result domain classifier"
```

### Task 3: Replace the candidate corpus with a strong-result whitelist

**Files:**

- Create: `mylifeos/mylifeos/Models/ResultClarificationStrongResultLibrary.swift`
- Create: `scripts/result-clarification-strong-library-test-main.swift`
- Create: `scripts/run-result-clarification-strong-library-test.sh`
- Modify: `scripts/result-clarification-state-machine-test-sources.zsh`

- [ ] **Step 1: Write the failing 20-domain contract test**

The test loops through `ResultDomain.allCases` and requires at least four candidates per domain. It also asserts:

```swift
let beauty = ResultClarificationStrongResultLibrary.candidates(for: .appearance)
precondition(beauty.map(\.text).contains("改善皮肤至无需治疗的稳定状态"))
precondition(beauty.allSatisfy { $0.domain == .appearance })
precondition(!beauty.map(\.text).contains("获得副业收入"))

let wealth = ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)
precondition(wealth.map(\.text).contains("获得第一笔副业收入"))
precondition(!wealth.map(\.text).contains("找到赚钱方向"))
precondition(!wealth.map(\.text).contains("获得收入"))

let health = ResultClarificationStrongResultLibrary.candidates(for: .healthManagement)
precondition(health.map(\.text).contains("减重10斤"))
precondition(!health.map(\.text).contains("达到目标体重"))

for forbidden in ["创业", "考研", "做自媒体", "健身", "成功", "改变命运", "提升能力", "改善状态"] {
    precondition(!ResultClarificationStrongResultLibrary.containsCandidateText(forbidden))
}
```

- [ ] **Step 2: Run and verify RED**

Run `bash scripts/run-result-clarification-strong-library-test.sh`.

Expected: compilation fails because the strong library is undefined.

- [ ] **Step 3: Implement the strong library**

Define `static let candidatesByDomain: [ResultDomain: [ResultCandidate]]` with 4–8 strong results per domain. Every entry must carry a stable ID (`"<domain raw value>.<slug>"`) and a completion kind. Implement:

```swift
static func candidates(for domain: ResultDomain) -> [ResultCandidate]
static func candidate(id: ResultCandidateID, in domain: ResultDomain) -> ResultCandidate?
static func containsCandidateText(_ text: String) -> Bool
static func gap(for weakText: String, domain: ResultDomain) -> ClarificationGap?
```

Add:

```swift
struct ClarificationGap: Equatable, Codable {
    let weakText: String
    let question: String
    let candidates: [ResultCandidate]
}
```

The library must reject exact and normalized matches for method, vision, emotion, problem, and weak-result deny lists at initialization through `precondition`.

- [ ] **Step 4: Run and verify GREEN**

Run the strong-library test and the model test.

Expected: both print `PASS`.

- [ ] **Step 5: Commit only Task 3 files**

```bash
git add -- \
  mylifeos/mylifeos/Models/ResultClarificationStrongResultLibrary.swift \
  scripts/result-clarification-strong-library-test-main.swift \
  scripts/run-result-clarification-strong-library-test.sh \
  scripts/result-clarification-state-machine-test-sources.zsh
git commit -m "feat: add strong result candidate library"
```

### Task 4: Implement goal identity switching and the reducer skeleton

**Files:**

- Create: `mylifeos/mylifeos/Models/ResultClarificationGoalSwitchDetectorV2.swift`
- Create: `mylifeos/mylifeos/Models/ResultClarificationSessionReducer.swift`
- Create: `scripts/result-clarification-session-reducer-test-main.swift`
- Create: `scripts/run-result-clarification-session-reducer-test.sh`
- Modify: `scripts/result-clarification-state-machine-test-sources.zsh`

- [ ] **Step 1: Write failing switch and reducer tests**

Cover these event sequences:

```swift
var state = GoalSessionState.fresh(input: "我想获得副业收入")
state.currentDomain = .wealthIncome
state.stage = .choosingResult
state.candidates = ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)

let sameDomainSwitch = reducer.reduce(state, .userSubmitted("我想摆脱负债"))
precondition(sameDomainSwitch.state.stage == .goalSwitchPending)
precondition(sameDomainSwitch.state.pendingSwitch?.pendingNewGoal == "我想摆脱负债")

let updated = reducer.reduce(sameDomainSwitch.state, .userSubmitted("我想财富自由"))
precondition(updated.state.pendingSwitch?.pendingNewGoal == "我想财富自由")
precondition(updated.state.pendingSwitch?.updateCount == 2)

let continued = reducer.reduce(updated.state, .switchChoice(.continueCurrent))
precondition(continued.state.stage == .choosingResult)
precondition(continued.state.pendingSwitch == nil)
precondition(continued.state.candidates == state.candidates)

let switched = reducer.reduce(updated.state, .switchChoice(.discardAndSwitch))
precondition(switched.state.goalId != state.goalId)
precondition(switched.state.currentGoalText == "我想财富自由")
precondition(switched.state.stage == .classifyingDomain)
```

Also test `"换成这个"`, `"改成这个"`, `"就这个"`, `"不要原来的"`, and `"直接切换"` as B while pending.

- [ ] **Step 2: Run and verify RED**

Run `bash scripts/run-result-clarification-session-reducer-test.sh`.

Expected: compilation fails because reducer and switch detector are undefined.

- [ ] **Step 3: Implement switch detection**

Define:

```swift
enum GoalSwitchDecision: Equatable {
    case continueCurrent
    case updatePending(goal: String, domain: ResultDomain?)
    case requestConfirmation(goal: String, domain: ResultDomain?)
    case directSwitch(goal: String)
}
```

Detection order:

1. pending direct-switch phrases;
2. pending A/B/C tokens;
3. explicit goal markers;
4. domain change;
5. same-domain result-identity change;
6. current-result refinement.

Treat numeric/detail refinements such as `"改成减重8斤"` as current-result adjustment only when the normalized result family matches the active candidate/result.

- [ ] **Step 4: Implement the reducer skeleton**

Define `GoalSessionEvent`, `SwitchChoice`, `GoalSessionEffect`, `OutputIntent`, and `GoalSessionTransition` in the models file, then implement:

```swift
enum SwitchChoice: String, Codable {
    case continueCurrent
    case discardAndSwitch
    case saveAndCreate
}

enum EffectKind: String, Codable {
    case classifyDomainWithAI
    case savePendingDraft
    case proceedToValidation
    case recordDiagnostic
}

struct PendingGoalDraft: Equatable, Codable, Identifiable {
    let id: UUID
    let sourceGoalId: UUID
    let originalInput: String
    let currentGoalText: String
    let currentDomain: ResultDomain?
    let confirmedPath: [ResultChoice]
    let stage: GoalSessionStage
    let savedAt: Date
}

enum GoalSessionEvent: Equatable {
    case userSubmitted(String)
    case domainClassified(DomainAIClassificationResponse)
    case domainSelected(ResultDomain)
    case candidateSelected(ResultCandidateID)
    case convergenceApproved(String)
    case convergenceRejected(ClarificationGap)
    case switchChoice(SwitchChoice)
    case draftSaved(UUID)
    case sideEffectFailed(EffectKind, message: String)
}

enum GoalSessionEffect: Equatable {
    case classifyDomainWithAI(DomainAIClassificationRequest)
    case savePendingDraft(PendingGoalDraft)
    case proceedToValidation(String)
    case recordDiagnostic(String)
}

enum OutputIntent: Equatable {
    case askDomainConfirmation(question: String, domains: [ResultDomain])
    case offerResultCandidates(question: String, candidates: [ResultCandidate])
    case askForSpecificResult(question: String, candidates: [ResultCandidate])
    case confirmGoalSwitch(currentGoal: String, pendingGoal: String, updated: Bool)
    case confirmResult(String)
    case proceedToValidation(String)
    case recoverableError(String)
}

struct GoalSessionTransition: Equatable {
    let state: GoalSessionState
    let effects: [GoalSessionEffect]
    let output: OutputIntent?
}

struct ResultClarificationSessionReducer {
    let domainClassifier: ResultClarificationDomainClassifierV2
    let switchDetector: ResultClarificationGoalSwitchDetectorV2

    func reduce(_ state: GoalSessionState, _ event: GoalSessionEvent) -> GoalSessionTransition
}
```

Every accepted transition increments `revision` exactly once. Every returned state must pass `validateInvariants`; invariant failure returns the prior state plus `.recoverableError`.

- [ ] **Step 5: Run and verify GREEN**

Run:

```bash
bash scripts/run-result-clarification-session-reducer-test.sh
bash scripts/run-result-clarification-session-models-test.sh
```

Expected: both pass.

- [ ] **Step 6: Commit only Task 4 files**

```bash
git add -- \
  mylifeos/mylifeos/Models/ResultClarificationGoalSwitchDetectorV2.swift \
  mylifeos/mylifeos/Models/ResultClarificationSessionReducer.swift \
  mylifeos/mylifeos/Models/ResultClarificationSessionModels.swift \
  scripts/result-clarification-session-reducer-test-main.swift \
  scripts/run-result-clarification-session-reducer-test.sh \
  scripts/result-clarification-state-machine-test-sources.zsh
git commit -m "feat: add goal session reducer and switching"
```

### Task 5: Add candidate selection, convergence audit, and typed output guard

**Files:**

- Create: `mylifeos/mylifeos/Models/ResultClarificationOutputGuardV2.swift`
- Create: `scripts/result-clarification-output-guard-v2-test-main.swift`
- Create: `scripts/run-result-clarification-output-guard-v2-test.sh`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationSessionReducer.swift`
- Modify: `scripts/result-clarification-state-machine-test-sources.zsh`

- [ ] **Step 1: Write failing convergence and guard tests**

Assert:

```swift
let guardV2 = ResultClarificationOutputGuardV2()
let crossDomain = OutputIntent.offerResultCandidates(
    question: "你更想获得哪种结果？",
    candidates: ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)
)
let appearanceState = lockedState(domain: .appearance)
precondition(guardV2.review(state: appearanceState, intent: crossDomain).isAllowed == false)

let weakConfirm = OutputIntent.confirmResult("获得收入")
precondition(guardV2.review(state: lockedState(domain: .wealthIncome), intent: weakConfirm).isAllowed == false)

let result = ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)
    .first { $0.text == "获得第一笔副业收入" }!
var selecting = lockedState(domain: .wealthIncome)
selecting.stage = .choosingResult
selecting.candidates = ResultClarificationStrongResultLibrary.candidates(for: .wealthIncome)
let selected = reducer.reduce(selecting, .candidateSelected(result.id))
precondition(selected.state.stage == .confirmingResult)
precondition(selected.state.currentResult == result.text)

let approved = reducer.reduce(selected.state, .convergenceApproved(result.text))
precondition(approved.state.stage == .converged)
precondition(approved.effects == [.proceedToValidation(result.text)])
```

Add a test proving `roundCount = 99` cannot converge `"获得收入"`.

- [ ] **Step 2: Run and verify RED**

Run `bash scripts/run-result-clarification-output-guard-v2-test.sh`.

Expected: compilation fails because `ResultClarificationOutputGuardV2` is undefined.

- [ ] **Step 3: Implement the typed guard**

Define:

```swift
struct OutputGuardReport: Equatable {
    let isAllowed: Bool
    let failures: [OutputGuardFailure]
}

enum OutputGuardFailure: String, Equatable {
    case stageMismatch, missingDomain, crossDomainCandidate, staleGoal
    case weakResult, forbiddenResultType, emptyResult, invalidSentence
    case pendingSwitchMismatch, validationBeforeConvergence
}
```

Review the typed payload, not rendered strings. `proceedToValidation` is allowed only for `.converged`; candidate intents require one locked domain and all candidates in that domain.

- [ ] **Step 4: Complete reducer candidate and convergence transitions**

`candidateSelected` must resolve IDs only from the state’s current candidates. Unknown IDs produce `.recoverableError`. `convergenceApproved` must re-check the strong library/accepted natural-result validator, domain, and guard before entering `.converged`.

- [ ] **Step 5: Run and verify GREEN**

Run reducer, guard, library, and model tests.

Expected: all pass without warnings.

- [ ] **Step 6: Commit only Task 5 files**

```bash
git add -- \
  mylifeos/mylifeos/Models/ResultClarificationOutputGuardV2.swift \
  mylifeos/mylifeos/Models/ResultClarificationSessionReducer.swift \
  scripts/result-clarification-output-guard-v2-test-main.swift \
  scripts/run-result-clarification-output-guard-v2-test.sh \
  scripts/result-clarification-state-machine-test-sources.zsh
git commit -m "feat: guard result convergence by typed state"
```

### Task 6: Implement pending-goal draft persistence and C semantics

**Files:**

- Create: `mylifeos/mylifeos/Models/PendingGoalDraftRepository.swift`
- Create: `scripts/result-clarification-draft-repository-test-main.swift`
- Create: `scripts/run-result-clarification-draft-repository-test.sh`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationSessionReducer.swift`
- Modify: `scripts/result-clarification-state-machine-test-sources.zsh`

- [ ] **Step 1: Write failing repository and C-flow tests**

Test in-memory save/load/list, injected `UserDefaults(suiteName:)`, and this reducer flow:

```swift
let requested = reducer.reduce(pendingState, .switchChoice(.saveAndCreate))
precondition(requested.state.stage == .goalSwitchPending)
precondition(requested.effects.count == 1)

let draft = requested.effects.first!.pendingDraft!
let saved = reducer.reduce(requested.state, .draftSaved(draft.id))
precondition(saved.state.goalId != pendingState.goalId)
precondition(saved.state.currentGoalText == pendingState.pendingSwitch!.pendingNewGoal)

let failed = reducer.reduce(
    requested.state,
    .sideEffectFailed(.savePendingDraft, message: "disk full")
)
precondition(failed.state == requested.state)
precondition(failed.output == .recoverableError("旧目标保存失败，请重试或选择 A/B。"))
```

- [ ] **Step 2: Run and verify RED**

Run `bash scripts/run-result-clarification-draft-repository-test.sh`.

Expected: compilation fails because `PendingGoalDraftRepository` is undefined.

- [ ] **Step 3: Implement repository types**

Implement the repository protocol, `UserDefaultsPendingGoalDraftRepository`, and `InMemoryPendingGoalDraftRepository`. `PendingGoalDraft` already lives in `ResultClarificationSessionModels.swift`; do not duplicate it. Use one versioned storage key and JSON encode the whole array atomically.

```swift
protocol PendingGoalDraftRepository {
    func save(_ draft: PendingGoalDraft) throws
    func load(id: UUID) throws -> PendingGoalDraft?
    func list() throws -> [PendingGoalDraft]
}
```

- [ ] **Step 4: Implement reducer C semantics**

On `.saveAndCreate`, preserve the pending state and emit `.savePendingDraft(draft)`. Only `.draftSaved` may create the new session. Failure must leave state byte-for-byte equal.

- [ ] **Step 5: Run and verify GREEN**

Run draft, reducer, and model tests.

Expected: all pass.

- [ ] **Step 6: Commit only Task 6 files**

```bash
git add -- \
  mylifeos/mylifeos/Models/PendingGoalDraftRepository.swift \
  mylifeos/mylifeos/Models/ResultClarificationSessionReducer.swift \
  mylifeos/mylifeos/Models/ResultClarificationSessionModels.swift \
  scripts/result-clarification-draft-repository-test-main.swift \
  scripts/run-result-clarification-draft-repository-test.sh \
  scripts/result-clarification-state-machine-test-sources.zsh
git commit -m "feat: persist pending result clarification goals"
```

### Task 7: Add the effect runtime and revision-safe AI classification

**Files:**

- Create: `mylifeos/mylifeos/Models/ResultClarificationSessionRuntime.swift`
- Create: `scripts/result-clarification-session-runtime-test-main.swift`
- Create: `scripts/run-result-clarification-session-runtime-test.sh`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift`
- Modify: `scripts/result-clarification-state-machine-test-sources.zsh`

- [ ] **Step 1: Write failing runtime tests**

Use fake classifier and repository actors. Assert:

- low local confidence emits `.requestDomainAI`;
- a matching revision response locks the domain;
- a stale response leaves state unchanged;
- AI failure enters `domainConfirmation`;
- draft save feeds `.draftSaved`;
- validation effect is emitted only after `.converged`.

The stale-response assertion must compare full state equality before and after.

- [ ] **Step 2: Run and verify RED**

Run `bash scripts/run-result-clarification-session-runtime-test.sh`.

Expected: compilation fails because `ResultClarificationSessionRuntime` is undefined.

- [ ] **Step 3: Implement runtime protocols**

```swift
protocol DomainAIClassifying {
    func classify(_ request: DomainAIClassificationRequest) async throws
        -> DomainAIClassificationResponse
}

struct GuardedSessionOutput: Equatable {
    let intent: OutputIntent
    let stateRevision: Int
}

@MainActor
final class ResultClarificationSessionRuntime {
    private(set) var state: GoalSessionState
    private let reducer: ResultClarificationSessionReducer
    private let aiClassifier: DomainAIClassifying
    private let drafts: PendingGoalDraftRepository

    func send(_ event: GoalSessionEvent) async -> GuardedSessionOutput
}
```

`send` reduces once, executes effects in order, then recursively sends effect-result events. Cap one deterministic output rebuild; second guard failure returns the safe recovery intent.

- [ ] **Step 4: Add the AI pipeline adapter**

In `ResultClarificationAICallPipeline.swift`, add a small `DomainAIClassifying` implementation that requests JSON with only:

```json
{"domain":"wealthIncome","confidence":0.93,"reason":"收入意图","revision":4}
```

Reject domains outside `allowedDomains`, malformed JSON, and revision mismatch. Do not call the old uncertainty/navigation generation path from this adapter.

- [ ] **Step 5: Run and verify GREEN**

Run runtime and all preceding new-core tests.

Expected: all pass.

- [ ] **Step 6: Commit only Task 7 files**

```bash
git add -- \
  mylifeos/mylifeos/Models/ResultClarificationSessionRuntime.swift \
  mylifeos/mylifeos/Models/ResultClarificationAICallPipeline.swift \
  scripts/result-clarification-session-runtime-test-main.swift \
  scripts/run-result-clarification-session-runtime-test.sh \
  scripts/result-clarification-state-machine-test-sources.zsh
git commit -m "feat: run result clarification effects safely"
```

### Task 8: Add the facade and legacy compatibility adapter

**Files:**

- Create: `mylifeos/mylifeos/Models/ResultClarificationSessionFacade.swift`
- Create: `scripts/result-clarification-session-facade-test-main.swift`
- Create: `scripts/run-result-clarification-session-facade-test.sh`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationAIService.swift`
- Modify: `scripts/result-clarification-test-sources.zsh`
- Modify: `scripts/result-clarification-state-machine-test-sources.zsh`

- [ ] **Step 1: Write failing facade tests**

Test the four acceptance conversations:

1. `"我想变美但是不知道做什么"` returns only appearance candidates.
2. `"我想赚钱但是不知道做什么"` excludes `"找到赚钱方向"` and weak `"获得收入"`.
3. `"我想减肥但是坚持不下来"` includes concrete weight/body metrics and excludes `"达到目标体重"`.
4. active `"减重10斤"` plus `"我想赚钱"` enters pending; another `"我想财富自由"` updates pending; B exits pending into a fresh session.

Also assert the mapped legacy `ClarifiedResult` cannot write state back into the reducer.

- [ ] **Step 2: Run and verify RED**

Run `bash scripts/run-result-clarification-session-facade-test.sh`.

Expected: compilation fails because the facade is undefined.

- [ ] **Step 3: Implement the facade**

Expose:

```swift
@MainActor
final class ResultClarificationSessionFacade {
    private let runtime: ResultClarificationSessionRuntime

    var state: GoalSessionState { runtime.state }

    func submit(_ text: String) async -> ResultClarificationPageTurn
    func selectCandidate(_ id: ResultCandidateID) async -> ResultClarificationPageTurn
    func chooseSwitch(_ choice: SwitchChoice) async -> ResultClarificationPageTurn
}
```

`ResultClarificationPageTurn` contains rendered reply, guarded candidate buttons, `canProceedToValidation`, result text, and a state snapshot. Rendering is a pure switch over `OutputIntent`.

```swift
struct ResultClarificationPageTurn: Equatable {
    let reply: String
    let candidates: [ResultCandidate]
    let canProceedToValidation: Bool
    let result: String?
    let state: GoalSessionState
}
```

- [ ] **Step 4: Convert old orchestrator/service entry points to adapters**

`FiveLayerOrchestrator.turn` may temporarily map legacy state into a fresh facade only for existing test callers, but it must not call `CoreEngine.turn` or `LocalEngine.turn`. `AIService.fiveLayerTurn` and `clarificationTurn` delegate to the facade/runtime path. Mark old remote full-response methods as legacy comparison only and remove them from page execution.

- [ ] **Step 5: Run and verify GREEN**

Run:

```bash
bash scripts/run-result-clarification-session-facade-test.sh
bash scripts/run-result-clarification-goal-session-manager-test.sh
bash scripts/run-result-clarification-v1-critical-flow-test.sh
```

Expected: facade test passes; compatibility tests compile and pass after assertions are updated to the new contract.

- [ ] **Step 6: Commit only Task 8 files**

```bash
git add -- \
  mylifeos/mylifeos/Models/ResultClarificationSessionFacade.swift \
  mylifeos/mylifeos/Models/ResultClarificationFiveLayerOrchestrator.swift \
  mylifeos/mylifeos/Models/ResultClarificationAIService.swift \
  scripts/result-clarification-session-facade-test-main.swift \
  scripts/run-result-clarification-session-facade-test.sh \
  scripts/result-clarification-test-sources.zsh \
  scripts/result-clarification-state-machine-test-sources.zsh \
  scripts/result-clarification-goal-session-manager-test-main.swift \
  scripts/result-clarification-v1-critical-flow-test-main.swift
git commit -m "refactor: route result clarification through session facade"
```

### Task 9: Switch the UIKit page to the new session runtime

**Files:**

- Modify: `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`
- Create: `scripts/test-result-clarification-page-session-source.swift`

- [ ] **Step 1: Write a failing page source contract**

Create a source-level test that reads `TerritoryPlanningAIChatPage.swift` and asserts:

- it stores `ResultClarificationSessionFacade`;
- send actions call `facade.submit`;
- candidate buttons use `ResultCandidateID`;
- `applyTurn` only accepts `ResultClarificationPageTurn`;
- it does not call `ResultClarificationAIService.fiveLayerTurn`;
- it does not use `ResultClarificationLocalEngine.State`.

- [ ] **Step 2: Run and verify RED**

Run:

```bash
swift scripts/test-result-clarification-page-session-source.swift
```

Expected: fails because the page still calls `AIService.fiveLayerTurn`.

- [ ] **Step 3: Replace page-owned legacy state**

Replace `clarifiedResult` as the decision source with a facade initialized from the first user message. Keep a derived `ClarifiedResult` only at the final `onComplete` bridge. Send text and button events through the facade, render only guarded page turns, and derive `canConfirm` from `state.stage == .converged`.

- [ ] **Step 4: Prevent stale UI updates**

Keep the existing `activeSendID` guard and additionally compare the returned state revision to the facade’s current revision before appending assistant output. A stale turn is discarded without modifying messages or controls.

- [ ] **Step 5: Run page and build verification**

Run:

```bash
swift scripts/test-result-clarification-page-session-source.swift
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: source contract prints `PASS`; Xcode build ends with `BUILD SUCCEEDED`.

- [ ] **Step 6: Commit only Task 9 files**

```bash
git add -- \
  mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift \
  scripts/test-result-clarification-page-session-source.swift
git commit -m "refactor: bind result clarification page to reducer"
```

### Task 10: Migrate regressions and remove decision authority from legacy engines

**Files:**

- Create: `scripts/result-clarification-state-machine-acceptance-main.swift`
- Create: `scripts/run-result-clarification-state-machine-acceptance.sh`
- Modify: `scripts/run-result-clarification-v1-acceptance.sh`
- Modify: `scripts/result-clarification-1000-multipath-regression-main.swift`
- Modify: `scripts/result-clarification-generalization-regression-main.swift`
- Modify: `scripts/result-clarification-redteam-regression-main.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationCoreEngine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationStateMachine.swift`
- Modify: `mylifeos/mylifeos/Models/ResultClarificationGoalSessionManager.swift`

- [ ] **Step 1: Write the new architecture acceptance runner**

The runner must execute event-sequence assertions for:

- all 20 domain locks;
- all strong-library contracts;
- A/B/C switching;
- pending target replacement;
- direct B phrases;
- same-domain switching;
- domain confirmation fallback;
- stale AI response rejection;
- weak result rejection;
- guard rebuild and safe recovery;
- validation handoff only after convergence.

- [ ] **Step 2: Run and verify RED against remaining legacy authority**

Add source assertions that fail while `CoreEngine` or `LocalEngine` is still reachable from page/service production paths.

Expected: acceptance fails with a message naming the remaining legacy decision caller.

- [ ] **Step 3: Convert corpus runners to facade event sequences**

For each JSON case, initialize a facade, submit the input, then replay selections as candidate IDs/text. Score:

- domain equality;
- candidate domain purity;
- forbidden text absence;
- required strong-result presence;
- switch isolation;
- convergence validity;
- output guard pass.

Delete score rules that reward forced three-round convergence or old `currentNode` synthesis behavior.

- [ ] **Step 4: Remove legacy decision authority**

Keep deprecated wrappers only where a remaining non-page caller requires compilation. Their implementation must delegate to the new facade or return mapped snapshots. Remove direct production calls to:

- `ResultClarificationCoreEngine.turn`;
- `ResultClarificationLocalEngine.turn`;
- `ResultClarificationStateMachine.shouldResetForNewGoal`;
- `ResultClarificationGoalSessionManager.processPreTurn`.

Do not delete unrelated helper files until `rg` proves they have no production or test callers.

- [ ] **Step 5: Run full acceptance**

Run:

```bash
bash scripts/run-result-clarification-state-machine-acceptance.sh
bash scripts/run-result-clarification-v1-acceptance.sh
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected:

- all state-machine checks pass;
- migrated 1000/generalization/red-team suites pass their new-contract thresholds;
- no production path reaches old decision engines;
- Xcode ends with `BUILD SUCCEEDED`.

- [ ] **Step 6: Record final architecture evidence**

Run:

```bash
rg -n "ResultClarification(CoreEngine|LocalEngine)\\.turn|processPreTurn" \
  mylifeos/mylifeos/Models mylifeos/mylifeos/Views
```

Expected: only deprecated adapter definitions or test-only references remain; no page/service call site remains.

- [ ] **Step 7: Commit only Task 10 files**

```bash
git add -- \
  scripts/result-clarification-state-machine-acceptance-main.swift \
  scripts/run-result-clarification-state-machine-acceptance.sh \
  scripts/run-result-clarification-v1-acceptance.sh \
  scripts/result-clarification-1000-multipath-regression-main.swift \
  scripts/result-clarification-generalization-regression-main.swift \
  scripts/result-clarification-redteam-regression-main.swift \
  mylifeos/mylifeos/Models/ResultClarificationCoreEngine.swift \
  mylifeos/mylifeos/Models/ResultClarificationLocalEngine.swift \
  mylifeos/mylifeos/Models/ResultClarificationStateMachine.swift \
  mylifeos/mylifeos/Models/ResultClarificationGoalSessionManager.swift
git commit -m "refactor: retire legacy result clarification decisions"
```

## Final verification checklist

- [ ] `git diff --check` reports no whitespace errors in task files.
- [ ] Every new test was observed failing before its implementation.
- [ ] Every new-core runner passes independently.
- [ ] The four supplied conversations pass exactly under the new contract.
- [ ] `变美` cannot produce wealth candidates.
- [ ] `赚钱` cannot converge to `赚钱方向`.
- [ ] `减肥` cannot converge to `达到目标体重`.
- [ ] Same-domain different goals trigger pending switch.
- [ ] A restores exact state; B creates a clean session; C waits for successful draft save.
- [ ] Low-confidence classification enters `domainConfirmation` when AI is unavailable.
- [ ] Stale AI responses cannot change state or UI.
- [ ] Guard failures never expose rejected content.
- [ ] Only strong `RESULT` values produce validation effects.
- [ ] No page/service production caller invokes legacy decision engines.
- [ ] Simulator build succeeds.
