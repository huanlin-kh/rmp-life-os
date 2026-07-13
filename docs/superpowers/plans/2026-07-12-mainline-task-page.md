# Mainline Task Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rename the expedition home action-card entry to 「主线任务」and open a pixel-matched, `458`-backed page driven by the current mainline task and SOP state.

**Architecture:** Add a focused `ActionMainlineTaskPage.swift` presentational component with an immutable nested model. Keep navigation, task selection, SOP loading, progress derivation, and focus mutations in `ActionPageLayout`; the new page receives callbacks for back, help, island map, and starting the current action.

**Tech Stack:** SwiftUI, Swift 5, existing `TaskItem`/`ActionSOPAssistPersistedPayload`, Vitest source-contract tests, Xcode synchronized file groups

---

## File Map

- Create `mylifeos/mylifeos/Views/ActionMainlineTaskPage.swift`: page model, pixel-matched layout, state rows, help alert, and callbacks.
- Modify `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`: rename the home tool entry from 「行动卡」to「主线任务」and invoke its supplied callback directly.
- Modify `mylifeos/mylifeos/Views/ActionPageLayout.swift`: own presentation state, construct the page model from the current mainline/SOP, and bridge start-focus/back interactions.
- Create `app/action-mainline-task-page.test.ts`: lock the entry, visual sections, real-data builder, and callback wiring.

### Task 1: Specify the home entry and page contract

**Files:**
- Create: `app/action-mainline-task-page.test.ts`

- [ ] **Step 1: Write the failing contract test**

Create a source-contract test that reads the three Swift files and asserts:

```ts
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const homeSource = readFileSync("mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift", "utf8");
const layoutSource = readFileSync("mylifeos/mylifeos/Views/ActionPageLayout.swift", "utf8");
const pagePath = "mylifeos/mylifeos/Views/ActionMainlineTaskPage.swift";

describe("action mainline task page", () => {
  it("renames the home tool and opens a dedicated page", () => {
    expect(homeSource).toContain('toolButton(asset: AEHR.actionCard, label: "主线任务"');
    expect(homeSource).toContain("action: onOpenActionCard");
    expect(layoutSource).toContain("@State private var showMainlineTaskPage = false");
    expect(layoutSource).toContain("showMainlineTaskPage = true");
    expect(layoutSource).toContain("ActionMainlineTaskPage(");
  });

  it("uses the supplied background and all reference sections", () => {
    const pageSource = readFileSync(pagePath, "utf8");
    expect(pageSource).toContain('Image("458")');
    for (const text of ["主线任务", "帮助", "岛屿地图", "里程碑任务", "执行动作", "开始执行", "返回岛屿"]) {
      expect(pageSource).toContain(text);
    }
    expect(pageSource).toContain("let onBack: () -> Void");
    expect(pageSource).toContain("let onOpenIslandMap: () -> Void");
    expect(pageSource).toContain("let onStartCurrentAction: () -> Void");
  });

  it("builds the page from live mainline and SOP data", () => {
    expect(layoutSource).toContain("private func mainlineTaskPageModel() -> ActionMainlineTaskPage.Model");
    expect(layoutSource).toContain("ActionSOPAssistPersistence.load(taskId: task.id)");
    expect(layoutSource).toContain("payload.steps");
    expect(layoutSource).toContain("payload.stages");
    expect(layoutSource).not.toContain('targetTitle: "完成并上架 RMP Life OS App"');
  });
});
```

- [ ] **Step 2: Run and verify RED**

Run `npx vitest run app/action-mainline-task-page.test.ts`.

Expected: FAIL because the page file, presentation state, and renamed entry do not exist.

### Task 2: Add the immutable page model and pixel-matched view

**Files:**
- Create: `mylifeos/mylifeos/Views/ActionMainlineTaskPage.swift`
- Test: `app/action-mainline-task-page.test.ts`

- [ ] **Step 1: Define the display model**

Create these nested types:

```swift
struct ActionMainlineTaskPage: View {
    enum RowState: Equatable { case completed, active, pending, locked }

    struct Milestone: Identifiable, Equatable {
        let id: String
        let number: Int
        let title: String
        let state: RowState
    }

    struct ActionStep: Identifiable, Equatable {
        let id: String
        let number: Int
        let title: String
        let minutes: Int
        let completionStandard: String?
        let state: RowState
    }

    struct Model: Equatable {
        let targetTitle: String
        let deadlineText: String
        let overallProgress: Double
        let currentStageNumber: Int
        let stageCount: Int
        let currentStageTitle: String
        let currentStageSubtitle: String
        let milestones: [Milestone]
        let actions: [ActionStep]
        let currentActionNumber: Int
        let rewardCoins: Int
        let rewardXP: Int
        let rewardChestProgress: Int
    }

    let model: Model
    let onBack: () -> Void
    let onOpenIslandMap: () -> Void
    let onStartCurrentAction: () -> Void
}
```

- [ ] **Step 2: Implement the full scroll hierarchy**

Use `GeometryReader` and a width scale based on the 393pt reference width. Render `Image("458").resizable().scaledToFill().ignoresSafeArea()` behind a `ScrollView`, then render, in order:

```swift
VStack(spacing: 12 * s) {
    topBar(scale: s)
    titleHeader(scale: s)
    targetCard(scale: s)
    stageCard(scale: s)
    rewardFooter(scale: s)
}
.padding(.horizontal, 18 * s)
.padding(.bottom, 28 * s)
```

`stageCard` contains both `milestoneSection` and `actionSection`. Use warm-white cards (`Color(red: 1, green: 0.99, blue: 0.96).opacity(0.96)`), 18–22pt scaled corners, soft shadows, blue active borders, green completed indicators, gray pending indicators, and lock symbols for locked rows. Every row uses a fixed 42–56pt scaled minimum height and a shared 44pt timeline column so circles and vertical rules remain aligned.

- [ ] **Step 3: Implement interactions and empty states**

The back button and both island-map buttons invoke their callbacks. The help button toggles a local `@State private var showHelp = false` alert explaining goal, milestone, action, and lock semantics. Only the active action renders the blue 「开始执行」button. Empty milestones/actions render 「尚未生成里程碑」/「尚未生成执行动作」.

- [ ] **Step 4: Run the visual contract test**

Run `npx vitest run app/action-mainline-task-page.test.ts -t "uses the supplied background"`.

Expected: PASS for the page structure test while routing/data tests remain red.

### Task 3: Rename and rewire the expedition-home entry

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`

- [ ] **Step 1: Change the home tool**

Replace the existing action-card tool call with:

```swift
toolButton(
    asset: AEHR.actionCard,
    label: "主线任务",
    showsDot: true,
    action: onOpenActionCard
)
```

This removes the first-step dialog detour for this entry.

- [ ] **Step 2: Add the full-screen presentation owner**

Add `@State private var showMainlineTaskPage = false`. Change the replica callback to close conflicting covers and set it true. Add:

```swift
.fullScreenCover(isPresented: $showMainlineTaskPage) {
    ActionMainlineTaskPage(
        model: mainlineTaskPageModel(),
        onBack: { showMainlineTaskPage = false },
        onOpenIslandMap: { showMainlineTaskPage = false },
        onStartCurrentAction: startCurrentMainlineActionFromPage
    )
}
```

- [ ] **Step 3: Run the entry test**

Run `npx vitest run app/action-mainline-task-page.test.ts -t "renames the home tool"`.

Expected: PASS.

### Task 4: Build the model from current mainline/SOP state

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- Test: `app/action-mainline-task-page.test.ts`

- [ ] **Step 1: Add the model builder**

Select `expeditionReplicaMainTask`, load `ActionSOPAssistPersistence.load(taskId:)`, and map actual stages/steps. Use `.done` as completed, `.active` as active, the first non-done stage as current, future rows as pending/locked, and compute progress as `doneCount / totalCount`. When no mainline exists, return a real empty model titled 「暂无主线任务」with empty arrays. Deadline is 「未设置期限」because `TaskItem` currently has no deadline field.

- [ ] **Step 2: Add the focus bridge**

Implement:

```swift
private func startCurrentMainlineActionFromPage() {
    guard let task = expeditionReplicaMainTask else { return }
    showMainlineTaskPage = false
    selectedExpeditionListTaskID = task.id
    presentFocusStepEntrySurface(for: task)
}
```

This uses the existing focus entry and does not mutate SOP state in the page.

- [ ] **Step 3: Run the complete feature test**

Run `npx vitest run app/action-mainline-task-page.test.ts`.

Expected: all tests PASS.

### Task 5: Verify behavior, compilation, and visuals

**Files:**
- Verify all four feature files.

- [ ] **Step 1: Run adjacent regression tests**

Run:

```bash
npx vitest run app/action-mainline-task-page.test.ts app/action-expedition-route-animation.test.ts -t "mainline task page|shows the current rank badge"
npx vitest run app/action-open-world-route.test.ts app/my-world-overview-routing.test.ts
```

Expected: feature/rank tests and 4 adjacent navigation tests PASS.

- [ ] **Step 2: Build with an isolated database**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-mainline-task-page-derived CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`. The isolated DerivedData path prevents the shared `build.db` lock seen previously.

- [ ] **Step 3: Perform visual verification**

Launch the Debug simulator, open 「主线任务」, and compare against the supplied reference at the same device width. Verify background crop, safe-area spacing, card widths, section order, timeline alignment, active-row border, and footer placement. Adjust only view constants in `ActionMainlineTaskPage.swift`, rerun the build, and repeat until no visible structural mismatch remains.

- [ ] **Step 4: Check formatting and ownership**

Run whitespace checks for the new test, new Swift file, and two modified Swift files. Inspect `git status --short`; do not stage the pre-existing untracked source files without explicit authorization.

### Task 6: Match the 853×1844 reference while preserving live data

**Files:**
- Modify: `app/action-mainline-task-page.test.ts`
- Modify: `mylifeos/mylifeos/Views/ActionMainlineTaskPage.swift`

- [ ] **Step 1: Add a failing structural visual contract**

Require five independent layers and forbid the obsolete reward footer:

```ts
for (const symbol of ["topBar(scale:", "targetCard(scale:", "phaseOverviewCard(scale:", "currentStageCard(scale:", "actionCard(scale:", "bottomActions(scale:"]) {
  expect(pageSource).toContain(symbol);
}
expect(pageSource).not.toContain("rewardFooter(scale:");
expect(pageSource).not.toContain("rewardItem(");
```

- [ ] **Step 2: Verify RED**

Run `npx vitest run app/action-mainline-task-page.test.ts -t "matches the latest reference card hierarchy"`.

Expected: FAIL because milestones and actions are still nested in `stageCard`, and reward footer code remains.

- [ ] **Step 3: Split and restyle the cards**

Change the scroll hierarchy to `topBar`, `targetCard`, `phaseOverviewCard`, `currentStageCard`, `actionCard`, and `bottomActions`. Keep all text and row state driven by `model`; remove `rewardFooter` and `rewardItem`. Match the reference with 18pt horizontal margins, 10–12pt gaps, warm-white 18pt cards, 52pt task rows, a blue active outline, and a 61pt bottom action row.

- [ ] **Step 4: Verify tests and compile**

Run:

```bash
npx vitest run app/action-mainline-task-page.test.ts
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath tmp/DerivedData-mainline-reference CODE_SIGNING_ALLOWED=NO build
```

Expected: 4 feature tests PASS and `** BUILD SUCCEEDED **`.

- [ ] **Step 5: Capture and compare**

Open the page on the iPhone simulator, capture a screenshot, and compare it with the 853×1844 reference. Iterate only spacing, sizes, colors, and crop constants in `ActionMainlineTaskPage.swift`; do not change live-data mapping.
