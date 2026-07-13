# Starter Guide Growth Path Compressor Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 将 Goal Decomposer 的完整成长树经独立 AI 压缩为 3～5 个认知成长阶段，持久化后在 393 × 852pt 的新手引导确认页中单屏展示，并将目标卡素材替换为 `3f30`。

**Architecture:** 新增独立 Knowledge Library、Contract/Parser 和 AI Service，不修改已冻结 Engine。Goal Decomposer 成功后立即并行预取 Summary Growth Path；路线发布前必须获得并持久化经校验的压缩结果，确认页不再读取 `ExpeditionGeneratedLevel.title`。

**Tech Stack:** Swift 6, SwiftUI, Foundation URLSession, Codable, UserDefaults, Swift executable tests, Vitest, Xcode Debug simulator build

---

## File map

- Create `docs/GrowthPathCompressorKnowledgeLibrary.md`: 认知阶段压缩知识和禁止规则。
- Create `docs/GrowthPathCompressorContract.md`: 输入、输出、校验、错误和许可边界。
- Create `mylifeos/mylifeos/Models/SummaryGrowthPathModels.swift`: Codable 模型、Parser 和 Validator。
- Create `mylifeos/mylifeos/Models/GrowthPathCompressorAIService.swift`: 用户确认的 System Prompt、Goal Decomposition 输入 JSON、OpenAI-compatible 请求和最多一次重试。
- Modify `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`: 向 snapshot 添加可选 Summary Growth Path 及唯一写入入口。
- Modify `mylifeos/mylifeos/Views/StarterGuidePage.swift`: Compressor 预取、请求 ID、等待门禁和页面传值。
- Modify `mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift`: 改用 Summary Growth Path，缩小布局，移除滚动，使用 `3f30`。
- Create `scripts/test-growth-path-compressor.swift` and `scripts/run-growth-path-compressor-tests.sh`: Knowledge/Contract/Prompt 单元测试。
- Create `app/starter-guide-growth-path-compressor.test.ts`: 集成、持久化和唯一数据入口合同测试。
- Modify `app/starter-guide-growth-path-confirmation.test.ts`: 单屏布局、动态 Summary Path 和 `3f30` 视觉合同。

### Task 1: Knowledge Library and strict Contract

**Files:**
- Create: `docs/GrowthPathCompressorKnowledgeLibrary.md`
- Create: `docs/GrowthPathCompressorContract.md`
- Create: `mylifeos/mylifeos/Models/SummaryGrowthPathModels.swift`
- Create: `scripts/test-growth-path-compressor.swift`
- Create: `scripts/run-growth-path-compressor-tests.sh`

- [ ] **Step 1: Write failing Contract tests**

Create fixtures and assertions for a valid five-node path, six nodes, a five-character title, a 19-character description, duplicate titles and forbidden technical/task/time/percentage/reward language:

```swift
let valid = try SummaryGrowthPathParser.parse(validJSON)
expect(valid.summaryPath.count == 5, "preserve five cognitive stages")
expect(valid.summaryPath[0].title == "明确方向", "preserve compact title")
expectThrows("reject more than five nodes") { try SummaryGrowthPathParser.parse(sixNodeJSON) }
expectThrows("reject long title") { try SummaryGrowthPathParser.parse(longTitleJSON) }
expectThrows("reject long description") { try SummaryGrowthPathParser.parse(longDescriptionJSON) }
expectThrows("reject duplicate title") { try SummaryGrowthPathParser.parse(duplicateTitleJSON) }
expectThrows("reject forbidden technical term") { try SummaryGrowthPathParser.parse(technicalJSON) }
expectThrows("reject task phrasing") { try SummaryGrowthPathParser.parse(taskJSON) }
```

- [ ] **Step 2: Run and confirm red**

Run `./scripts/run-growth-path-compressor-tests.sh`.

Expected: compile failure because `SummaryGrowthPathParser` does not exist.

- [ ] **Step 3: Implement the Knowledge Library and Contract**

Define `SummaryGrowthPath`, `SummaryGrowthPathNode`, `SummaryGrowthPathValidationError` and `SummaryGrowthPathParser`. The validator must enforce 3...5 nodes, 2...4 Han-character titles, descriptions of 1...18 characters, unique titles, and forbidden term/pattern lists for technology, task verbs, percentage, time, reward and dependency wording. Strip one optional Markdown fence but never fabricate fields.

- [ ] **Step 4: Run and confirm green**

Run the same script and expect `growth path compressor assertions passed`.

### Task 2: Prompt and AI Service

**Files:**
- Create: `mylifeos/mylifeos/Models/GrowthPathCompressorAIService.swift`
- Modify: `scripts/test-growth-path-compressor.swift`
- Modify: `scripts/run-growth-path-compressor-tests.sh`

- [ ] **Step 1: Add failing Prompt assertions**

```swift
expect(GrowthPathCompressorPrompt.system.contains("不要按工作内容压缩"), "cognitive-stage rule must lead")
expect(GrowthPathCompressorPrompt.system.contains("最多：\n\n5个节点"), "must cap nodes")
expect(GrowthPathCompressorPrompt.system.contains("每个节点：\n\n最多：\n\n4个汉字"), "must cap title")
let userPrompt = try GrowthPathCompressorPrompt.makeUserPrompt(goal: "上架应用", decomposition: decomposition)
expect(userPrompt.contains("\"capabilityTree\""), "must include capability tree")
expect(userPrompt.contains("\"milestones\""), "must include milestones")
```

- [ ] **Step 2: Run and confirm red**

Run the focused Swift script and expect missing `GrowthPathCompressorPrompt` symbols.

- [ ] **Step 3: Implement prompt and service**

Implement `GrowthPathCompressorAIService.compress(goal:decomposition:) async throws -> SummaryGrowthPath`. Use `.blueprint` API configuration, temperature 0.2 and strict JSON-only output. `compress` performs at most two sequential attempts; each response must pass `SummaryGrowthPathParser`. Missing key, transport, HTTP, empty response and two invalid responses map to localized service errors without leaking raw content.

- [ ] **Step 4: Run and confirm green**

Compile `APIConfig.swift`, Goal Decomposition models, Summary models, Compressor service and the test script. Expect every Prompt and Contract assertion to pass.

### Task 3: Backward-compatible persistence

**Files:**
- Modify: `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- Create: `app/starter-guide-growth-path-compressor.test.ts`

- [ ] **Step 1: Write failing persistence source-contract assertions**

Assert `ExpeditionTerritorySnapshot` contains `var summaryGrowthPath: SummaryGrowthPath?`, `empty()` initializes it to nil, and `ExpeditionBlueprintStore.updateSummaryGrowthPath(_:for:)` assigns the optional field and persists once.

- [ ] **Step 2: Run and confirm red**

Run `npx vitest run app/starter-guide-growth-path-compressor.test.ts --reporter=dot` and expect missing snapshot/store members.

- [ ] **Step 3: Implement optional persistence**

Add the optional field beside `goalDecomposition`, pass nil from `empty()`, and add:

```swift
func updateSummaryGrowthPath(_ path: SummaryGrowthPath, for source: TaskItemSource) {
    var snapshot = snapshot(for: source)
    snapshot.summaryGrowthPath = path
    root.territories[source.rawValue] = snapshot
    persist()
}
```

Synthesized optional decoding must keep old snapshots compatible.

- [ ] **Step 4: Run and confirm green**

Run the focused Vitest file and confirm persistence assertions pass.

### Task 4: Compressor prefetch and route gate

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Modify: `app/starter-guide-growth-path-compressor.test.ts`

- [ ] **Step 1: Add failing integration assertions**

Assert the page starts `startGrowthPathCompressorPrefetch(decomposition:goal:)` after a validated decomposition, calls `GrowthPathCompressorAIService().compress`, binds a request UUID, cancels stale work in `cancelGoalGenerationRequests`, and waits for a validated Summary Growth Path before presentation.

Assert `presentGrowthPathConfirmation` accepts `summaryPath: SummaryGrowthPath`, passes it to the view, and never derives display nodes from `levels.map(\.title)`.

- [ ] **Step 2: Run and confirm red**

Run the focused Vitest test and expect missing prefetch state/functions.

- [ ] **Step 3: Implement prefetch state and cancellation**

Add task, request ID, finished flag and optional result state. Start the Compressor immediately after Goal Decomposer persistence, alongside the route prefetch. On completion, verify request ID and cancellation before persisting through `updateSummaryGrowthPath`.

- [ ] **Step 4: Gate route publication**

Before `publishStarterGuideRoute`, await Compressor completion within the existing 2.2-second route budget. When no validated path exists, clear `routePublishRequestID` and transition to `.routeFailed` with a retryable compressor message. On success, pass the captured `SummaryGrowthPath` into `presentGrowthPathConfirmation`.

- [ ] **Step 5: Run and confirm green**

Run `app/starter-guide-growth-path-compressor.test.ts`, `app/starter-guide-growth-path-confirmation.test.ts` and the route latency test. Expect all focused integration assertions to pass.

### Task 5: One-screen compact UI and `3f30`

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift`
- Modify: `app/starter-guide-growth-path-confirmation.test.ts`

- [ ] **Step 1: Change UI tests to red**

Require `let summaryPath: SummaryGrowthPath`, `ForEach(Array(summaryPath.summaryPath.enumerated())`, `node.title`, `Image("3f30")`, `.scaledToFit()`, and absence of `ScrollView(.vertical`, card-local `Image("7f11")`, `levels: [ExpeditionGeneratedLevel]` and `level.title`.

Require compact reference sizes: title 24, card title 16, goal 18, node 14, node circle 36, CTA height 50.

- [ ] **Step 2: Run and confirm red**

Run the UI test and expect failures against the current scrolling, large-type view.

- [ ] **Step 3: Implement fixed single-screen layout**

Replace the vertical ScrollView with a fixed `VStack` inside `GeometryReader`. Use height-based scale `min(width / 393, height / 852)` and compact safe-area padding. Keep all sections in one screen with the documented font/icon/card sizes. Use 3...5 dynamic Summary nodes and adjust only their vertical spacing based on count.

- [ ] **Step 4: Replace the card illustration**

Use:

```swift
Image("3f30")
    .resizable()
    .scaledToFit()
    .frame(width: 68 * s, height: 68 * s)
```

Do not mask or crop the transparent asset.

- [ ] **Step 5: Run and confirm green**

Run the UI and Compressor integration Vitest files. Expect all assertions to pass.

### Task 6: Regression, architecture review and build

**Files:**
- Test all files above plus existing starter-guide regressions.

- [ ] **Step 1: Run Swift unit tests**

Run `./scripts/run-growth-path-compressor-tests.sh` and `./scripts/run-goal-decomposition-contract-test.sh`. Expect both success messages.

- [ ] **Step 2: Run starter-guide integration regressions**

Run:

```bash
npx vitest run \
  app/starter-guide-growth-path-compressor.test.ts \
  app/starter-guide-growth-path-confirmation.test.ts \
  app/starter-guide-position-entry-dialog.test.ts \
  app/starter-guide-route-generation-latency.test.ts \
  app/starter-guide-goal-decomposer-flow.test.ts \
  app/starter-guide-goal-decomposition-persistence.test.ts \
  app/starter-guide-expedition-direction.test.ts \
  --reporter=dot
```

Expected: zero failures.

- [ ] **Step 3: Review architecture boundaries**

Verify knowledge lives in the Compressor Prompt/Knowledge Library rather than the View, the Contract validates every output, the AI Service does not save state, the Store is the only persistence entry, old request IDs cannot overwrite new state, and the page does not bypass Summary Growth Path with route level titles.

- [ ] **Step 4: Build iOS Debug**

Run:

```bash
xcodebuild -quiet \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /Volumes/SSD/Xcode_Build-growth-path-compressor \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: exit code 0 with no new Swift compiler errors.
