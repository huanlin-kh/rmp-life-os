# Starter Guide Growth Path Confirmation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在新手引导路线生成成功后展示像素级成长路径确认页，展示基于 Goal Decomposer 与路线 AI 的真实动态内容，再由用户主动进入现有 Position AI。

**Architecture:** 保留 `StarterGuidePage` 作为唯一路由入口，在其状态机中新增成长路径步骤，并用一个独立 SwiftUI View 承载视觉实现。`publishStarterGuideRoute` 先持久化已生成路线，再将本次目标、周期和关卡快照传入确认页；底部 CTA 是后续 `onRouteGenerated()` 的唯一入口。

**Tech Stack:** Swift 6, SwiftUI, Foundation, Vitest source-contract tests, Xcode Debug simulator build

---

## File map

- Create `mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift`: 页面数据契约、深蓝海岛视觉、动态成长路径节点与 CTA。
- Modify `mylifeos/mylifeos/Views/StarterGuidePage.swift`: 新增路由步骤和页面快照，将路线发布与 Position AI 入口分成两个完整状态。
- Create `app/starter-guide-growth-path-confirmation.test.ts`: 锁定页面布局、动态数据来源、持久化顺序和唯一路由入口。
- Modify `app/starter-guide-position-entry-dialog.test.ts`: 将旧的“发布后立即进入 Position AI”合同更新为“确认页 CTA 后进入”。

### Task 1: Lock the dynamic page and route contract

**Files:**
- Create: `app/starter-guide-growth-path-confirmation.test.ts`
- Modify: `app/starter-guide-position-entry-dialog.test.ts`

- [ ] **Step 1: Write the failing page contract test**

Create a test that reads the new view and `StarterGuidePage` sources and asserts the real data boundary:

```ts
expect(existsSync(viewPath)).toBe(true);
expect(viewSource).toContain("let goal: String");
expect(viewSource).toContain("let completionPeriod: String");
expect(viewSource).toContain("let levels: [ExpeditionGeneratedLevel]");
expect(viewSource).toContain("ForEach(Array(levels.enumerated())");
expect(viewSource).toContain("level.title");
expect(viewSource).not.toContain("产品设计");
expect(viewSource).not.toContain("核心开发");
expect(viewSource).not.toContain("正式发布");
```

Assert the primary visual regions:

```ts
expect(viewSource).toContain('Text("AI 已理解你的目标")');
expect(viewSource).toContain('Text("你的目标")');
expect(viewSource).toContain('Text("AI 理解的成长路径")');
expect(viewSource).toContain('Text("下一步")');
expect(viewSource).toContain('Text("开始定位我的起点")');
expect(viewSource).toContain('Image("7f11")');
expect(viewSource).toContain("ScrollView(.vertical");
```

- [ ] **Step 2: Update the existing Position AI route expectation**

Extract `publishStarterGuideRoute` and assert that persistence happens before `presentGrowthPathConfirmation`, and that it no longer invokes `onRouteGenerated()`:

```ts
expect(publishBody.indexOf("setGeneratedLevels("))
  .toBeLessThan(publishBody.indexOf("presentGrowthPathConfirmation("));
expect(publishBody).not.toContain("onRouteGenerated()");
```

Extract `startPositioningFromGrowthPath` and assert it guards the page state, prevents duplicate taps, then calls `onRouteGenerated()`.

- [ ] **Step 3: Run focused tests and confirm red**

Run:

```bash
npx vitest run app/starter-guide-growth-path-confirmation.test.ts app/starter-guide-position-entry-dialog.test.ts --reporter=dot
```

Expected: FAIL because the view, route state and CTA entry do not exist and `publishStarterGuideRoute` still calls `onRouteGenerated()` directly.

### Task 2: Close the route state lifecycle

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Test: `app/starter-guide-growth-path-confirmation.test.ts`
- Test: `app/starter-guide-position-entry-dialog.test.ts`

- [ ] **Step 1: Add page snapshot state**

Add state owned by `StarterGuidePage`:

```swift
@State private var growthPathGoal = ""
@State private var growthPathCompletionPeriod = ""
@State private var growthPathLevels: [ExpeditionGeneratedLevel] = []
@State private var isStartingPositioning = false
```

Render the new page at a dedicated step without changing the existing beginner-expedition step:

```swift
} else if currentStep == 5 {
    StarterGuideGrowthPathConfirmationView(
        goal: growthPathGoal,
        completionPeriod: growthPathCompletionPeriod,
        levels: growthPathLevels,
        isStartingPositioning: isStartingPositioning,
        onStartPositioning: startPositioningFromGrowthPath
    )
```

- [ ] **Step 2: Split route publication from Position AI entry**

After `setGeneratedLevels`, call:

```swift
presentGrowthPathConfirmation(
    goal: goal,
    completionPeriod: period,
    levels: levels
)
```

Implement the transition with a non-empty guard and an immutable copy of the current request data:

```swift
private func presentGrowthPathConfirmation(
    goal: String,
    completionPeriod: String,
    levels: [ExpeditionGeneratedLevel]
) {
    guard !levels.isEmpty else { return }
    growthPathGoal = goal
    growthPathCompletionPeriod = completionPeriod
    growthPathLevels = levels.sorted { $0.order < $1.order }
    isStartingPositioning = false
    withAnimation(.easeInOut(duration: 0.28)) {
        currentStep = 5
    }
}
```

- [ ] **Step 3: Add the unique CTA entry**

```swift
private func startPositioningFromGrowthPath() {
    guard currentStep == 5,
          !isStartingPositioning,
          !growthPathLevels.isEmpty
    else { return }
    isStartingPositioning = true
    onRouteGenerated()
}
```

The method must be the only new call site for `onRouteGenerated()` in the generated-route flow.

- [ ] **Step 4: Run route tests and confirm green**

Run the focused Vitest command from Task 1. Expected: route assertions pass; visual assertions may remain red until Task 3.

### Task 3: Build the pixel-matched dynamic growth path page

**Files:**
- Create: `mylifeos/mylifeos/Views/StarterGuideGrowthPathConfirmationView.swift`
- Test: `app/starter-guide-growth-path-confirmation.test.ts`

- [ ] **Step 1: Define the focused page interface**

```swift
struct StarterGuideGrowthPathConfirmationView: View {
    let goal: String
    let completionPeriod: String
    let levels: [ExpeditionGeneratedLevel]
    let isStartingPositioning: Bool
    let onStartPositioning: () -> Void
}
```

Use `GeometryReader` with `s = width / 393` and a vertical `ScrollView` so 5～10 nodes remain visible.

- [ ] **Step 2: Implement the reference background and typography**

Use `Image("7f11")` as a full-screen, blurred/cropped sea-island layer, then overlay deep-blue top and bottom gradients. Build the title block with the exact copy:

```swift
Text("AI 已理解你的目标")
Text("✦")
Text("终点已经确定，\n接下来让我们找到真正的起点。")
```

Scale the design from the 393pt reference width and keep content under safe-area status elements.

- [ ] **Step 3: Implement reusable glass cards**

Create a private card background helper using a translucent navy fill, cyan stroke and cyan shadow. Build:

1. Goal card: dynamic `goal`, calendar icon and `completionPeriod`, with a clipped island image decoration.
2. Growth path card: dynamic `levels`, a vertical cyan connection line and circular glowing SF Symbol nodes.
3. Next-step card: the Position AI explanation and a compass made from SwiftUI circles and `location.north.fill`.

- [ ] **Step 4: Render every AI node without demo copy**

```swift
ForEach(Array(levels.enumerated()), id: \.element.id) { index, level in
    growthPathNode(
        title: level.title,
        symbol: pathSymbols[index % pathSymbols.count],
        isLast: index == levels.count - 1,
        scale: s
    )
}
```

Do not cap the collection at five and do not write domain-specific fallback labels in the view.

- [ ] **Step 5: Implement the Position AI CTA**

Create the cyan-blue glowing capsule with the exact title and arrow. Disable it while `isStartingPositioning` is true, and show `ProgressView` during the transition. Add the footer `预计回答 2～5 个问题`.

- [ ] **Step 6: Run focused tests and confirm green**

Run:

```bash
npx vitest run app/starter-guide-growth-path-confirmation.test.ts app/starter-guide-position-entry-dialog.test.ts --reporter=dot
```

Expected: all page and route tests pass.

### Task 4: Regression and build verification

**Files:**
- Test: `app/starter-guide-growth-path-confirmation.test.ts`
- Test: `app/starter-guide-position-entry-dialog.test.ts`
- Test: `app/starter-guide-route-generation-latency.test.ts`
- Test: `app/starter-guide-goal-decomposer-flow.test.ts`
- Test: `app/starter-guide-goal-decomposition-persistence.test.ts`

- [ ] **Step 1: Run the starter-guide regression set**

```bash
npx vitest run \
  app/starter-guide-growth-path-confirmation.test.ts \
  app/starter-guide-position-entry-dialog.test.ts \
  app/starter-guide-route-generation-latency.test.ts \
  app/starter-guide-goal-decomposer-flow.test.ts \
  app/starter-guide-goal-decomposition-persistence.test.ts \
  app/starter-guide-expedition-direction.test.ts \
  --reporter=dot
```

Expected: all selected test files pass with zero failures.

- [ ] **Step 2: Run the Goal Decomposition contract test**

```bash
./scripts/run-goal-decomposition-contract-test.sh
```

Expected: `goal decomposition contract assertions passed`.

- [ ] **Step 3: Build the iOS Debug simulator target in an isolated DerivedData path**

```bash
xcodebuild -quiet \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /Volumes/SSD/Xcode_Build-growth-path-confirmation \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: exit code 0. Asset-name warnings may remain, but there must be no Swift compiler errors.

- [ ] **Step 4: Review the final diff**

Confirm that only the new page, the starter-guide route seam, the updated Position AI test and the new page test are part of this feature. Verify that `publishStarterGuideRoute` still persists before presentation, the view has no demo growth-path labels, and the CTA remains the only Position AI route entry.
