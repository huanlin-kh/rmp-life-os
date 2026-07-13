# Mission Director AI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在 Starting Point AI 定位完成后生成并展示唯一当前主线关卡，并且只允许真实 Action 完成且 Evidence 验证通过后结算奖励、推进或结束主线。

**Architecture:** 新建独立的 Swift `MissionDirector` 模块，依次实现 Knowledge Library、Contract、纯 Engine、Store/Pipeline 和 UI Integration；AI 只产生候选 Proposal，Engine 只读知识并返回合法 Patch。模块不写 `ConversationState`、不修改 M1–M6 Engine；`HomeView.finishStartingPointPositioning(_:)` 是首次生成唯一入口，`ActionPageContent` 的既有任务结算是后续 Evidence 唯一入口。

**Tech Stack:** Swift 5.9、SwiftUI、Foundation/URLSession、Combine/UserDefaults、Vitest 源码集成测试、`xcrun swiftc` 原生 Engine 单元测试、Xcode iOS Simulator Debug build。

---

## File map

- Create `docs/MissionDirectorKnowledgeLibrary.md`: 当前关、修正关、完成态、奖励档位和禁用知识的正式说明。
- Create `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorKnowledge.swift`: Knowledge 类型、静态 Library 与纯校验器。
- Create `mylifeos/mylifeos/Models/StartingPointModels.swift`: 把 Starting Point 纯数据类型与网络 Service 分离，供纯 Engine 编译。
- Modify `mylifeos/mylifeos/Models/StartingPointAIService.swift`: 仅删除已迁移的数据类型定义，不改请求行为。
- Create `tests/fixtures/mission-director-knowledge-tests.swift`: 实际编译执行 Knowledge Library 测试。
- Create `tests/ios/mission-director-knowledge.test.ts`: 从 Vitest 调用 Swift 测试程序，并审计无 LLM/状态写入。
- Create `docs/MissionDirectorContract.md`: Input、Proposal、Patch、权限、错误与 Evidence Receipt 合同。
- Create `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorContract.swift`: Codable wire types 和纯 Contract validator。
- Create `tests/fixtures/mission-director-contract-tests.swift`: 实际编译执行 Contract 测试。
- Create `tests/ios/mission-director-contract.test.ts`: Contract 编译测试与权限审计。
- Create `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorEngine.swift`: 纯 Proposal→Patch、fallback、终止、Evidence 进度与奖励封顶 Engine。
- Create `tests/fixtures/mission-director-engine-tests.swift`: Engine 行为单元测试。
- Create `tests/ios/mission-director-engine.test.ts`: 只编译 Library/Contract/Engine 和测试程序。
- Create `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorAIService.swift`: Prompt、请求、JSON 解析；不保存状态。
- Create `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorStore.swift`: 独立持久化 current/history/request/settlement journal。
- Create `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorPipeline.swift`: Request ID/输入指纹、AI→Engine→Store 编排。
- Create `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorActionBridge.swift`: Action 请求和 Evidence Receipt 通知载荷。
- Create `mylifeos/mylifeos/Views/MissionDirectorCurrentQuestPage.swift`: 只展示当前关的详情页。
- Modify `mylifeos/mylifeos/Views/HomeView.swift`: 起点持久化后调用 Pipeline，成功后打开当前关。
- Modify `mylifeos/mylifeos/Views/ActionPageLayout.swift`: 主页主线入口优先新 Store；“开始挑战”进入现有 Action；真实结算后提交 Evidence Receipt。
- Modify `app/starter-guide-starting-point-ai.test.ts`: 断言旧的蓝图直跳被替换为 Mission 唯一入口。
- Modify `app/action-mainline-task-page.test.ts`: 断言 Mission 优先、legacy fallback 和不泄露未来关卡。
- Create `app/mission-director-integration.test.ts`: 自动打开、Action/Evidence、幂等奖励和重新生成集成测试。
- Create `tests/kernel/mission-director-architecture.acceptance.test.ts`: MDS、单一知识源、Engine 纯度和冻结边界审计。
- Modify `package.json`: 增加 `test:mission-director`，先跑 M6 回归再跑新模块测试。
- Create `docs/ArchitectureReview/MissionDirector.md`: 架构审查结论。
- Create `docs/ClosedBeta/MissionDirector.md`: Closed Beta 模块记录，不占用 M7。
- Modify `docs/FreezePolicy.md`, `docs/RMP-Roadmap.md`, `docs/CHANGELOG.md`: 记录模块冻结与回归命令；不改 Dashboard 的 M7 锁定状态。

### Task 1: Mission Director Knowledge Library

**Files:**
- Create: `docs/MissionDirectorKnowledgeLibrary.md`
- Create: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorKnowledge.swift`
- Create: `tests/fixtures/mission-director-knowledge-tests.swift`
- Create: `tests/ios/mission-director-knowledge.test.ts`

- [ ] **Step 1: Write the failing Knowledge Library test**

Create a Swift executable fixture that asserts the exact knowledge boundaries:

```swift
import Foundation

@main
enum MissionDirectorKnowledgeTests {
    static func require(_ condition: @autoclosure () -> Bool, _ message: String) {
        guard condition() else { fatalError(message) }
    }

    static func main() {
        let validation = MissionDirectorKnowledgeValidator.validate(.standard)
        require(validation.isValid, validation.failures.joined(separator: "; "))
        require(MissionDirectorKnowledge.standard.allowedQuestKinds == [.milestone, .correction, .terminal], "quest kinds")
        require(MissionDirectorKnowledge.standard.rewardBands[.small] == .init(gold: 20...60, exp: 20...80, glory: 0...5), "small band")
        require(MissionDirectorKnowledge.standard.rewardBands[.medium] == .init(gold: 61...120, exp: 81...180, glory: 6...12), "medium band")
        require(MissionDirectorKnowledge.standard.rewardBands[.large] == .init(gold: 121...200, exp: 181...300, glory: 13...20), "large band")
        require(MissionDirectorKnowledge.standard.forbiddenOutputKeys.contains("futureQuests"), "future output forbidden")
        require(MissionDirectorKnowledge.standard.forbiddenOutputKeys.contains("roadmap"), "roadmap forbidden")
        print("MissionDirectorKnowledgeTests PASS")
    }
}
```

Create the Vitest wrapper with `execFileSync("xcrun", ["swiftc", ...])`, run the produced binary under `mkdtempSync`, and assert stdout contains `MissionDirectorKnowledgeTests PASS`. Also read the Swift source and assert it contains neither `URLSession` nor `UserDefaults` nor `ConversationState`.

- [ ] **Step 2: Run the test to verify it fails**

Run:

```bash
npx vitest run tests/ios/mission-director-knowledge.test.ts
```

Expected: FAIL because `MissionDirectorKnowledge.swift` does not exist.

- [ ] **Step 3: Write the Knowledge Library document and minimal implementation**

Document these rules in `docs/MissionDirectorKnowledgeLibrary.md` and implement:

```swift
import Foundation

enum MissionQuestKind: String, Codable, CaseIterable { case milestone, correction, terminal }
enum MissionRewardBand: String, Codable, CaseIterable { case small, medium, large }

struct MissionRewardRange: Equatable {
    let gold: ClosedRange<Int>
    let exp: ClosedRange<Int>
    let glory: ClosedRange<Int>
}

struct MissionDirectorKnowledge: Equatable {
    let allowedQuestKinds: Set<MissionQuestKind>
    let rewardBands: [MissionRewardBand: MissionRewardRange]
    let forbiddenOutputKeys: Set<String>
    let vagueCriteriaTerms: Set<String>
    let maximumVisibleDescriptionCharacters: Int
    let maximumCriteriaCount: Int

    static let standard = MissionDirectorKnowledge(
        allowedQuestKinds: [.milestone, .correction, .terminal],
        rewardBands: [
            .small: .init(gold: 20...60, exp: 20...80, glory: 0...5),
            .medium: .init(gold: 61...120, exp: 81...180, glory: 6...12),
            .large: .init(gold: 121...200, exp: 181...300, glory: 13...20),
        ],
        forbiddenOutputKeys: ["quests", "futureQuests", "roadmap", "taskList", "futureTasks", "levels"],
        vagueCriteriaTerms: ["基本完成", "差不多", "尽量", "大概"],
        maximumVisibleDescriptionCharacters: 30,
        maximumCriteriaCount: 8
    )
}

struct MissionKnowledgeValidation: Equatable { let failures: [String]; var isValid: Bool { failures.isEmpty } }

enum MissionDirectorKnowledgeValidator {
    static func validate(_ knowledge: MissionDirectorKnowledge) -> MissionKnowledgeValidation {
        var failures: [String] = []
        if knowledge.allowedQuestKinds != Set(MissionQuestKind.allCases) { failures.append("quest kinds incomplete") }
        if Set(knowledge.rewardBands.keys) != Set(MissionRewardBand.allCases) { failures.append("reward bands incomplete") }
        if knowledge.rewardBands.values.contains(where: { $0.gold.lowerBound < 0 || $0.exp.lowerBound < 0 || $0.glory.lowerBound < 0 }) { failures.append("negative reward") }
        if knowledge.maximumVisibleDescriptionCharacters != 30 { failures.append("description limit") }
        if knowledge.maximumCriteriaCount < 1 { failures.append("criteria limit") }
        return MissionKnowledgeValidation(failures: failures)
    }
}
```

- [ ] **Step 4: Run the Knowledge tests**

Run:

```bash
npx vitest run tests/ios/mission-director-knowledge.test.ts
```

Expected: PASS and output includes `MissionDirectorKnowledgeTests PASS`.

- [ ] **Step 5: Commit Knowledge Library only**

```bash
git add docs/MissionDirectorKnowledgeLibrary.md mylifeos/mylifeos/Models/MissionDirector/MissionDirectorKnowledge.swift tests/fixtures/mission-director-knowledge-tests.swift tests/ios/mission-director-knowledge.test.ts
git commit -m "feat: add mission director knowledge library"
```

### Task 2: Mission Director Contract

**Files:**
- Create: `docs/MissionDirectorContract.md`
- Create: `mylifeos/mylifeos/Models/StartingPointModels.swift`
- Modify: `mylifeos/mylifeos/Models/StartingPointAIService.swift`
- Create: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorContract.swift`
- Create: `tests/fixtures/mission-director-contract-tests.swift`
- Create: `tests/ios/mission-director-contract.test.ts`

- [ ] **Step 1: Write the failing Contract test**

The Swift fixture must construct one valid active proposal and assert:

```swift
let valid = MissionProposal.active(.init(
    sourceMilestoneId: "m2",
    kind: .milestone,
    title: "完成可验证 MVP",
    description: "让用户完成一次核心流程",
    whyNow: "当前位置已完成方向与原型验证",
    completionCriteria: ["用户可独立完成一次核心流程"],
    progress: 20,
    nextAction: "接通核心流程的首个入口",
    reward: .init(gold: 100, exp: 120, glory: 8, unlock: "下一片海域"),
    worldChanges: ["山路继续延伸"],
    unlockHint: "完成本关后，AI 才会生成下一关"
))
require(MissionDirectorContract.validateProposal(valid, input: fixtureInput).isValid, "valid proposal")
```

Add invalid cases for: missing decomposition, missing starting point, unknown `sourceMilestoneId`, description >30 characters, progress outside `0...100`, empty/vague criteria, zero or multiple next actions, negative reward, active/completed collision, and raw JSON containing any forbidden future key.

The TypeScript wrapper compiles `MissionDirectorKnowledge.swift`, `MissionDirectorContract.swift`, and the fixture, then runs it. It also asserts the Contract source does not import Combine, call URLSession, use UserDefaults, or mention ConversationState.

- [ ] **Step 2: Run the Contract test to verify it fails**

Run:

```bash
npx vitest run tests/ios/mission-director-contract.test.ts
```

Expected: FAIL because Contract types and validator do not exist.

- [ ] **Step 3: Write the Contract document and Codable wire types**

First move `StartingPointOption`, `StartingPointAnswer`, `StartingPointCurrentPosition` and `StartingPointTurn` unchanged into `StartingPointModels.swift`; delete only those four duplicate definitions from `StartingPointAIService.swift`. This makes the Contract/Engine compile independently from URLSession and `APIConfig` without changing Starting Point behavior.

Implement these exact public shapes:

```swift
struct MissionDirectorInput: Codable, Equatable {
    let goal: String
    let goalDomain: String
    let goalType: String
    let capabilityTree: [GoalCapabilityNode]
    let milestones: [GoalMilestone]
    let currentPosition: StartingPointCurrentPosition
    let completionTime: String
    let verifiedMissionHistory: [VerifiedMissionRecord]
}

struct MissionReward: Codable, Equatable { let gold: Int; let exp: Int; let glory: Int; let unlock: String }
struct MissionCompletion: Codable, Equatable { let title: String; let message: String; let worldChanges: [String] }
struct VerifiedMissionRecord: Codable, Equatable {
    let missionId: String; let sourceMilestoneId: String; let settlementId: String
    let verifiedCriteria: [String]; let completedAt: TimeInterval
}
struct MissionQuestProposal: Codable, Equatable {
    let sourceMilestoneId: String; let kind: MissionQuestKind; let title: String; let description: String
    let whyNow: String; let completionCriteria: [String]; let progress: Int; let nextAction: String
    let reward: MissionReward; let worldChanges: [String]; let unlockHint: String
}
enum MissionProposal: Equatable { case active(MissionQuestProposal); case completed(MissionCompletion) }
struct ActiveMission: Codable, Equatable {
    let id: String; let sourceMilestoneId: String; let kind: MissionQuestKind
    let title: String; let description: String; let whyNow: String
    let completionCriteria: [String]; let verifiedCriteria: [String]; let progress: Int
    let nextAction: String; let reward: MissionReward; let worldChanges: [String]; let unlockHint: String
}
enum MissionState: Equatable { case active(ActiveMission); case completed(MissionCompletion) }
struct MissionPatch: Codable, Equatable { let requestId: UUID; let inputFingerprint: String; let state: MissionState }
struct MissionEvidenceReceipt: Codable, Equatable {
    let settlementId: String; let missionId: String; let actionId: String; let actionCompletedAt: TimeInterval
    let actualFocusedSeconds: Int; let completionStandard: String; let proofToken: String?
    let competitivePointsAlreadyAwarded: Int
}
enum MissionEvidenceDecision: Equatable {
    case rejected(reason: String)
    case progress(MissionPatch)
    case readyToSettle(mission: ActiveMission, receipt: MissionEvidenceReceipt)
}
```

Use custom `Codable` for both active/completed tagged unions (`MissionProposal` and `MissionState`). `validateRawProposalJSON(_:)` must reject any top-level or nested key from `MissionDirectorKnowledge.forbiddenOutputKeys`. `validateProposal(_:input:)` must enforce all Knowledge limits but must not select a Milestone, cap reward, save state, or call AI.

- [ ] **Step 4: Run the Contract tests**

Run:

```bash
npx vitest run tests/ios/mission-director-contract.test.ts
```

Expected: PASS and output includes `MissionDirectorContractTests PASS`.

- [ ] **Step 5: Commit Contract only**

```bash
git add docs/MissionDirectorContract.md mylifeos/mylifeos/Models/StartingPointModels.swift mylifeos/mylifeos/Models/StartingPointAIService.swift mylifeos/mylifeos/Models/MissionDirector/MissionDirectorContract.swift tests/fixtures/mission-director-contract-tests.swift tests/ios/mission-director-contract.test.ts
git commit -m "feat: define mission director contract"
```

### Task 3: Pure Mission Director Engine

**Files:**
- Create: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorEngine.swift`

- [ ] **Step 1: Implement the minimal pure Engine after Library and Contract are green**

Expose only pure functions:

```swift
enum MissionDirectorEngine {
    static func buildPatch(
        input: MissionDirectorInput,
        proposal: MissionProposal?,
        requestId: UUID,
        inputFingerprint: String,
        knowledge: MissionDirectorKnowledge = .standard
    ) -> MissionPatch

    static func evaluateEvidence(
        state: MissionState,
        receipt: MissionEvidenceReceipt,
        input: MissionDirectorInput,
        knowledge: MissionDirectorKnowledge = .standard
    ) -> MissionEvidenceDecision
}
```

Implementation rules:

- Determine terminal state locally before reading `proposal`.
- Resolve current Milestone by exact ID/title from Starting Point, then first dependency-eligible unverified Milestone.
- If Proposal is invalid, build fallback title/criteria/evidence from that Milestone only.
- Select reward band deterministically from criteria count plus Evidence count: 1–2 small, 3–4 medium, 5+ large.
- Clamp each AI reward component into that band; never accept a negative value.
- Create stable Mission ID from `inputFingerprint + sourceMilestoneId + kind + title` using an internal deterministic FNV-1a hex helper; no random mission identity.
- Verify receipts only when Mission ID matches, Action completed timestamp is positive, focus seconds >0, and the normalized completion standard contains each claimed criterion; require a proof token when a criterion explicitly requires screenshot/file/link evidence.
- Treat `competitivePointsAlreadyAwarded` as the only actual glory credit and cap the Mission result to `min(proposedGlory, competitivePointsAlreadyAwarded)`; never mutate competitive score in this Engine.
- Return progress based on verified criteria count; only all verified criteria produce `.readyToSettle`.
- Never import Combine, call URLSession, read/write UserDefaults, post notifications, mutate `GameState`, or reference `ConversationState`.

- [ ] **Step 2: Type-check the Engine without Pipeline or UI**

Run:

```bash
xcrun swiftc -typecheck mylifeos/mylifeos/Models/GoalDecompositionModels.swift mylifeos/mylifeos/Models/StartingPointModels.swift mylifeos/mylifeos/Models/MissionDirector/MissionDirectorKnowledge.swift mylifeos/mylifeos/Models/MissionDirector/MissionDirectorContract.swift mylifeos/mylifeos/Models/MissionDirector/MissionDirectorEngine.swift
```

Expected: exit 0 with no compiler errors.

- [ ] **Step 3: Run the Engine purity scan**

Run:

```bash
! rg -n 'URLSession|UserDefaults|NotificationCenter|GameState|ConversationState|import Combine' mylifeos/mylifeos/Models/MissionDirector/MissionDirectorEngine.swift
```

Expected: exit 0 because no forbidden dependency is found.

- [ ] **Step 4: Commit Engine implementation only**

```bash
git add mylifeos/mylifeos/Models/MissionDirector/MissionDirectorEngine.swift
git commit -m "feat: implement mission director engine"
```

### Task 4: Mission Director Engine Unit Tests

**Files:**
- Create: `tests/fixtures/mission-director-engine-tests.swift`
- Create: `tests/ios/mission-director-engine.test.ts`

- [ ] **Step 1: Write Engine unit tests after the Engine compiles**

Compile only Knowledge, Contract, Engine, Goal/Starting Point model dependencies and the Swift fixture. Test these named cases:

```swift
testValidProposalProducesOneActiveMission()
testInvalidProposalUsesCurrentMilestoneFallback()
testCorrectionQuestKeepsSourceMilestoneId()
testRewardsAreClampedToSelectedBand()
testEvidenceUpdatesCurrentQuestProgressOnly()
testIncompleteEvidenceDoesNotSettleOrUnlock()
testAllCriteriaVerifiedProducesSettlementIntent()
testAllMilestonesVerifiedReturnsCompletedWithoutProposal()
testStaleMissionEvidenceIsRejected()
```

Assert the resulting `MissionPatch` contains exactly one `.active` mission or one `.completed` state and has no future quest collection.

- [ ] **Step 2: Run Engine unit tests**

Run:

```bash
npx vitest run tests/ios/mission-director-engine.test.ts
```

Expected: PASS, all nine named cases pass, and purity scan reports no forbidden dependency. Fix only Engine defects exposed by these tests; do not add Pipeline behavior here.

- [ ] **Step 3: Commit Engine unit tests**

```bash
git add tests/fixtures/mission-director-engine-tests.swift tests/ios/mission-director-engine.test.ts mylifeos/mylifeos/Models/MissionDirector/MissionDirectorEngine.swift
git commit -m "test: cover mission director engine"
```

### Task 5: AI Adapter, Store, Pipeline, and First Unique Entry

**Files:**
- Create: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorAIService.swift`
- Create: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorStore.swift`
- Create: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorPipeline.swift`
- Create: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorActionBridge.swift`
- Modify: `mylifeos/mylifeos/Views/HomeView.swift`
- Modify: `app/starter-guide-starting-point-ai.test.ts`
- Create: `app/mission-director-integration.test.ts`

- [ ] **Step 1: Write failing pipeline and unique-entry integration tests**

Add source/behavior assertions that require:

```typescript
expect(homeFinishBody.indexOf("updateStartingPointPosition")).toBeLessThan(homeFinishBody.indexOf("MissionDirectorPipeline.shared.generateInitialMission"));
expect(homeFinishBody).not.toContain('openSecondaryPage(.blueprint, source: "starter_guide_position_entry_ai_located")');
expect(pipelineSource).toContain("requestId == store.currentRequestId");
expect(pipelineSource).toContain("inputFingerprint == store.inputFingerprint");
expect(aiServiceSource).toContain("RMP Life OS Mission Director");
expect(aiServiceSource).toContain("永远只生成当前应该挑战的关卡");
expect(aiServiceSource).toContain("whyNow");
expect(aiServiceSource).toContain("worldChanges");
expect(aiServiceSource).toContain("unlockHint");
```

The test must also assert only `MissionDirectorStore` references the `mission_director_state_v1` storage key and AI Service contains no `UserDefaults` or Store write.

- [ ] **Step 2: Run the integration test to verify it fails**

Run:

```bash
npx vitest run app/starter-guide-starting-point-ai.test.ts app/mission-director-integration.test.ts
```

Expected: FAIL because Pipeline/Store/Service do not exist and Home still opens Blueprint.

- [ ] **Step 3: Implement the AI Adapter**

Use the user-confirmed Mission Director prompt verbatim in responsibility and prohibitions, but extend the JSON schema with `kind`, `sourceMilestoneId`, `whyNow`, `worldChanges`, and `unlockHint`. Use `APIConfig` Blueprint provider, `temperature: 0.15`, and `timeoutInterval: 2.2` so the local fallback can keep the usable-page transition within 2–3 seconds.

The service method must be:

```swift
func propose(input: MissionDirectorInput) async throws -> MissionProposal
```

It serializes the verified input, calls the model, rejects future keys through `MissionDirectorContract.validateRawProposalJSON`, decodes the tagged union, and returns without persisting anything.

- [ ] **Step 4: Implement Store and Pipeline**

Store only one root object under `mission_director_state_v1`:

```swift
struct MissionDirectorStoreRoot: Codable, Equatable {
    var inputFingerprint: String
    var currentRequestId: UUID?
    var state: MissionState?
    var verifiedHistory: [VerifiedMissionRecord]
    var committedSettlementKeys: Set<String>
    var settlementJournal: MissionSettlementJournal?
}

enum MissionSettlementJournalStatus: String, Codable { case prepared, committed }
struct MissionSettlementJournal: Codable, Equatable {
    let key: String; let missionId: String; let settlementId: String
    let targetCoins: Int; let targetXP: Int; let creditedGlory: Int
    let nextPatch: MissionPatch; var status: MissionSettlementJournalStatus
}

enum MissionDirectorPipelineResult: Equatable {
    case ready(MissionState)
    case missingInput(String)
}
```

Pipeline must:

1. Read the already-persisted Expedition Goal Decomposition and Starting Point.
2. Build and persist Request ID plus deterministic input fingerprint.
3. Start AI and a 2.2-second timeout race.
4. On valid AI response call Engine; on timeout/error call Engine with `proposal: nil`.
5. Before commit, re-check Request ID and fingerprint.
6. Persist Patch, then post `.missionDirectorCurrentQuestReady` with Mission ID.
7. For terminal inputs, skip AI entirely.

- [ ] **Step 5: Replace the first-entry callback in Home**

Change `finishStartingPointPositioning(_:)` to persist position first, clear dialog state, set a generating flag, then run:

```swift
Task {
    let result = await MissionDirectorPipeline.shared.generateInitialMission(source: .expedition)
    await MainActor.run {
        isMissionDirectorGenerating = false
        switch result {
        case .ready:
            presentedSecondaryPage = nil
            NotificationCenter.default.post(name: .missionDirectorRequestOpenCurrentQuest, object: nil)
        case .missingInput(let message):
            missionDirectorErrorText = message
        }
    }
}
```

Do not open Blueprint here. Keep a retry action that calls the same Pipeline entry; do not create a second generation function.

- [ ] **Step 6: Run pipeline integration tests**

Run:

```bash
npx vitest run app/starter-guide-starting-point-ai.test.ts app/mission-director-integration.test.ts app/starter-guide-route-generation-latency.test.ts
```

Expected: PASS; legacy latency test remains green because the Mission page becomes usable through fallback within the same budget.

- [ ] **Step 7: Commit integration core**

```bash
git add mylifeos/mylifeos/Models/MissionDirector mylifeos/mylifeos/Views/HomeView.swift app/starter-guide-starting-point-ai.test.ts app/mission-director-integration.test.ts
git commit -m "feat: generate current mission after positioning"
```

### Task 6: Current Quest UI and Home Mainline Routing

**Files:**
- Create: `mylifeos/mylifeos/Views/MissionDirectorCurrentQuestPage.swift`
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- Modify: `app/action-mainline-task-page.test.ts`
- Modify: `app/mission-director-integration.test.ts`

- [ ] **Step 1: Write failing UI routing tests**

Require `ActionPageContent` to observe the Store and open the new page both from the notification and the home “主线任务” button:

```typescript
expect(actionSource).toContain("@ObservedObject private var missionDirector = MissionDirectorStore.shared");
expect(actionSource).toContain(".missionDirectorRequestOpenCurrentQuest");
expect(actionCardBody).toContain("if missionDirector.state != nil");
expect(actionCardBody).toContain("showMissionDirectorQuestPage = true");
expect(actionCardBody).toContain("showMainlineTaskPage = true"); // legacy fallback
```

Read the new view source and assert it displays only `title`, `description`, `whyNow`, `completionCriteria`, `progress`, `nextAction`, `reward`, `worldChanges`, `unlockHint`; assert it does not contain `futureQuests`, Blueprint stage arrays, stage count, future Milestone iteration, or route map.

- [ ] **Step 2: Run UI tests to verify they fail**

Run:

```bash
npx vitest run app/action-mainline-task-page.test.ts app/mission-director-integration.test.ts
```

Expected: FAIL because the new page and routing state do not exist.

- [ ] **Step 3: Implement the current-only page**

Create a SwiftUI page with a dedicated `Model` derived from `MissionState`. Active state renders:

- “当前主线” header and close button.
- title plus <=30-character description.
- “为什么现在” text.
- criteria rows with verified/pending state.
- only the current quest progress bar.
- one “当前唯一下一步” card.
- gold/exp/glory/unlock reward panel.
- world change rows.
- unlock hint.
- one `开始挑战` button.

Completed state renders “恭喜完成主线 / 新的世界已经开启” and its world changes. Do not accept Milestone/route arrays in the View initializer.

- [ ] **Step 4: Wire Mission-first and legacy fallback routing**

Add `@ObservedObject private var missionDirector = MissionDirectorStore.shared` and `@State private var showMissionDirectorQuestPage = false` to `ActionPageContent`.

In `onOpenActionCard`, call a single helper:

```swift
private func openCurrentMainlinePage() {
    if missionDirector.state != nil {
        showMissionDirectorQuestPage = true
    } else {
        loadTasksIfNeeded()
        ensureDisplayableMainLineTask()
        showMainlineTaskPage = true
    }
}
```

Observe `.missionDirectorRequestOpenCurrentQuest` and call the same helper. Add a full-screen cover for `MissionDirectorCurrentQuestPage`. Its `onStart` posts `.missionDirectorRequestStartCurrentAction` containing Mission ID and the unique next action; it must not write `action_tasks_v2` itself.

- [ ] **Step 5: Run UI routing tests**

Run:

```bash
npx vitest run app/action-mainline-task-page.test.ts app/mission-director-integration.test.ts
```

Expected: PASS; tests prove new Store wins and the old mainline page remains fallback only.

- [ ] **Step 6: Build the iOS app**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 7: Commit UI and routing**

```bash
git add mylifeos/mylifeos/Views/MissionDirectorCurrentQuestPage.swift mylifeos/mylifeos/Views/ActionPageLayout.swift app/action-mainline-task-page.test.ts app/mission-director-integration.test.ts
git commit -m "feat: show the current mission quest"
```

### Task 7: Action + Evidence Settlement, Idempotent Rewards, and Regeneration

**Files:**
- Modify: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorActionBridge.swift`
- Modify: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorStore.swift`
- Modify: `mylifeos/mylifeos/Models/MissionDirector/MissionDirectorPipeline.swift`
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- Modify: `app/mission-director-integration.test.ts`
- Create: `tests/fixtures/mission-director-settlement-tests.swift`
- Create: `tests/ios/mission-director-settlement.test.ts`

- [ ] **Step 1: Write failing settlement tests**

Add actual Swift tests for:

```swift
testWrongMissionReceiptDoesNothing()
testIncompleteActionDoesNothing()
testMissingRequiredProofDoesNothing()
testPartialCriteriaUpdatesProgressWithoutReward()
testVerifiedCriteriaCreatesPendingJournal()
testCommittedJournalCannotCreditTwice()
testInterruptedJournalCanReplaySafely()
testSuccessfulSettlementTriggersExactlyOneRegeneration()
```

Add source integration assertions that every Action path assigning `.completed` and persisting the settled task calls one shared `submitMissionEvidenceIfApplicable(for:settlementResult:)` helper after `persistTasks()`. Assert no button named “完成本关” calls Pipeline or Store settlement.

- [ ] **Step 2: Run settlement tests to verify they fail**

Run:

```bash
npx vitest run tests/ios/mission-director-settlement.test.ts app/mission-director-integration.test.ts
```

Expected: FAIL because Evidence settlement is not wired.

- [ ] **Step 3: Handle the Start Action request inside the existing Action entry**

In `ActionPageContent`, observe `.missionDirectorRequestStartCurrentAction` and call one helper that:

1. Reads the current Mission from Store and verifies the notification Mission ID.
2. Reuses an unfinished `mainLine` Task whose `attachedModuleTag == "mission:<missionId>"`, or creates one Task through the existing local `tasks` collection and `persistTasks()` entry.
3. Sets name to `nextAction`, `completionStandard` to criteria joined as verifiable lines, `source = .expedition`, `type = .mainLine`, and `attachedModuleTag = "mission:<missionId>"`.
4. Closes the Mission page and calls the existing `presentFocusStepEntrySurface(for:)`.

The Mission AI Service, Engine, Store and quest View must contain no write to `action_tasks_v2`.

- [ ] **Step 4: Submit Evidence only after real Action settlement**

Implement one helper in `ActionPageContent`:

```swift
private func submitMissionEvidenceIfApplicable(
    for task: ActionTaskItem,
    actualFocusedSeconds: Int,
    proofToken: String?,
    competitivePointsAlreadyAwarded: Int
) {
    guard let tag = task.attachedModuleTag, tag.hasPrefix("mission:") else { return }
    let missionId = String(tag.dropFirst("mission:".count))
    guard !missionId.isEmpty else { return }
    let receipt = MissionEvidenceReceipt(
        settlementId: "\(task.id):\(Int(task.completedAtTimeInterval ?? 0))",
        missionId: missionId,
        actionId: task.id,
        actionCompletedAt: task.completedAtTimeInterval ?? 0,
        actualFocusedSeconds: actualFocusedSeconds,
        completionStandard: task.completionStandard ?? "",
        proofToken: proofToken,
        competitivePointsAlreadyAwarded: max(0, competitivePointsAlreadyAwarded)
    )
    MissionDirectorPipeline.shared.submitEvidence(receipt)
}
```

Call it after the settled task is persisted in the normal and Expedition step settlement functions, passing `settlementResult.pointsAwarded` from the existing `GameState.settleCompetitiveScoreFromTaskCompletion` result. Repeated victory presentation for an already completed task must not submit a new receipt.

- [ ] **Step 5: Implement crash-safe reward settlement journal**

`MissionDirectorPipeline.submitEvidence` calls the pure Engine. For `.readyToSettle`, Store writes a `.prepared` journal containing `missionId + settlementId`, coin/XP target totals, the already-awarded capped glory and Patch. `ActionPageContent` applies gold to `game_total_coins_v1` and exp to `game_total_xp_v1`; it does not add competitive score again because glory already came through the existing Action settlement entry. It then acknowledges the exact journal key. Store marks it committed and appends Verified History in one persisted root write.

On launch or Store initialization, a prepared journal is replayable using target totals, never deltas, so a crash cannot double-credit. A committed key returns `.alreadyCommitted` and cannot call regeneration.

- [ ] **Step 6: Regenerate only after committed settlement**

After journal acknowledgement:

1. Pipeline rebuilds input with updated Verified History.
2. If all Milestones are verified, Engine returns completed locally and skips AI.
3. Otherwise Pipeline calls AI for one new current quest; a correction quest must keep the current `sourceMilestoneId`.
4. Store replaces, never appends to, `currentMission`.
5. Post `.missionDirectorCurrentQuestReady` once.

- [ ] **Step 7: Run settlement, integration, and iOS build checks**

Run:

```bash
npx vitest run tests/ios/mission-director-settlement.test.ts app/mission-director-integration.test.ts app/action-focus-step-settlement-entry.test.ts app/action-mainline-task-page.test.ts
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: all Vitest tests PASS and `** BUILD SUCCEEDED **`.

- [ ] **Step 8: Commit settlement closure**

```bash
git add mylifeos/mylifeos/Models/MissionDirector mylifeos/mylifeos/Views/ActionPageLayout.swift tests/fixtures/mission-director-settlement-tests.swift tests/ios/mission-director-settlement.test.ts app/mission-director-integration.test.ts
git commit -m "feat: settle and advance verified missions"
```

### Task 8: Architecture Review

**Files:**
- Create: `tests/kernel/mission-director-architecture.acceptance.test.ts`
- Create: `docs/ArchitectureReview/MissionDirector.md`
- Modify: `package.json`

- [ ] **Step 1: Write failing architecture acceptance tests**

Assert:

- Knowledge/Contract/Engine/Pipeline/Store/UI files all exist.
- Engine imports only Foundation and Mission types; no URLSession/UserDefaults/NotificationCenter/GameState/ConversationState.
- AI Service contains no Store/UserDefaults write.
- Quest View contains no future route arrays.
- Only Home finish callback invokes `generateInitialMission`.
- Only Pipeline handles `submitEvidence` and only Action settlement constructs `MissionEvidenceReceipt`.
- `docs/MilestoneDashboard.md` still says M7 locked and Allowed Next Step Closed Beta Preparation.
- `npm run test:m6` remains the first command in the new regression script.

- [ ] **Step 2: Run architecture test to verify it fails**

Run:

```bash
npx vitest run tests/kernel/mission-director-architecture.acceptance.test.ts
```

Expected: FAIL until governance documents and script exist.

- [ ] **Step 3: Add the regression script and Architecture Review document**

Add:

```json
"test:mission-director": "npm run test:m6 && vitest run tests/ios/mission-director-knowledge.test.ts tests/ios/mission-director-contract.test.ts tests/ios/mission-director-engine.test.ts tests/ios/mission-director-settlement.test.ts app/mission-director-integration.test.ts app/starter-guide-starting-point-ai.test.ts app/action-mainline-task-page.test.ts tests/kernel/mission-director-architecture.acceptance.test.ts"
```

Architecture Review must record PASS for: Library single source, legal Contract, pure Engine, no ConversationState pollution, AI isolated to Adapter, complete history/version, single initial entry, single Evidence entry, request/fingerprint stale-response protection, and idempotent rewards. The review must remain FAIL until the focused module regression is green.

- [ ] **Step 4: Run focused module regression**

Run:

```bash
npm run test:mission-director
```

Expected: PASS, including the complete M1–M6 chain first.

- [ ] **Step 5: Mark Architecture Review PASS and commit it**

After Step 4 passes, record the exact command, date and PASS evidence in `docs/ArchitectureReview/MissionDirector.md`.

```bash
git add package.json tests/kernel/mission-director-architecture.acceptance.test.ts docs/ArchitectureReview/MissionDirector.md
git commit -m "test: review mission director architecture"
```

### Task 9: Freeze and Full Regression

**Files:**
- Create: `docs/ClosedBeta/MissionDirector.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/CHANGELOG.md`

- [ ] **Step 1: Write the Closed Beta freeze record**

Record Mission Director as a frozen Closed Beta Preparation submodule with the exact Knowledge, Contract, Engine, Unit, Integration and Architecture Review paths. Do not create M7, change M7 status, or edit the auto-generated Dashboard manually.

- [ ] **Step 2: Update FreezePolicy, Roadmap and Changelog**

FreezePolicy must require `npm run test:mission-director` for future changes. Roadmap keeps `Closed Beta Preparation` current and lists Mission Director completed. Changelog records current-only quest generation, Evidence-gated settlement, idempotent rewards, AI timeout fallback, and the exact verification commands.

- [ ] **Step 3: Run gate, full test suite, and iOS build**

Run:

```bash
npm run gate
npm test
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: Dashboard gate PASS, all Vitest tests PASS, and `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Verify dirty-worktree scope and commit freeze records**

Run:

```bash
git status --short
git diff --check
git diff --stat
```

Inspect every changed path; stage only Mission Director files and the explicitly listed integration/governance files. Do not stage unrelated pre-existing changes.

```bash
git add docs/ClosedBeta/MissionDirector.md docs/FreezePolicy.md docs/RMP-Roadmap.md docs/CHANGELOG.md
git commit -m "docs: freeze mission director closed beta module"
```

## Final verification checklist

- [ ] Starting Point position is persisted before Mission generation begins.
- [ ] Initial generation has exactly one call site.
- [ ] AI timeout/invalid JSON still opens a complete usable current quest within 2–3 seconds.
- [ ] Home mainline entry and auto-open use the same Mission Store.
- [ ] UI never reveals future Milestones, quests, tasks, or route map.
- [ ] Start button uses the existing Action state/persistence entry.
- [ ] Only completed Action plus valid Evidence Receipt can progress or settle.
- [ ] Partial evidence changes only current quest progress and grants no reward.
- [ ] Reward proposal is locally clamped and committed once.
- [ ] Crash replay uses target totals and cannot double-credit.
- [ ] Completion skips AI and shows the completed-world state.
- [ ] M1–M6 frozen tests, Dashboard gate, full Vitest suite and iOS Debug build all pass.
