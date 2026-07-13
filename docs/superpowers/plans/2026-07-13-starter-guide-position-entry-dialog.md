# Starter Guide Position Entry Dialog Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show a one-time original-copy popup on Home after starter-guide route generation succeeds, then route its CTA into the existing current-position page with the persisted starter-guide goal data.

**Architecture:** Rename the starter guide's generic success closure to a route-generated closure and let Home own the persistent one-time popup state. Home passes an optional UUID entry token into the Blueprint view; Blueprint consumes it once, restores `TerritoryPlanningDraft` from the `.expedition` snapshot, adapts decomposition milestones into existing position-stage presentation data, and opens `.locatePosition` without changing Position Engine.

**Tech Stack:** SwiftUI, AppStorage/UserDefaults, existing ExpeditionBlueprintStore and Blueprint planning flow, Vitest source-contract tests, Xcode simulator build.

---

### Task 1: Lock the success-only popup contract

**Files:**
- Create: `app/starter-guide-position-entry-dialog.test.ts`
- Inspect: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Inspect: `mylifeos/mylifeos/Views/HomeView.swift`

- [ ] **Step 1: Write failing source-contract tests**

Create tests that assert the intended public flow:

```ts
expect(starterSource).toContain("let onRouteGenerated: () -> Void");
expect(starterSource).toContain("onRouteGenerated()\n    }");
expect(homeSource).toContain("onRouteGenerated: completeStarterGuideRouteGeneration");
```

Extract `generatePathPlanningMapWithAI()` and verify `onRouteGenerated()` appears after `setGeneratedLevels`, while its failure branch returns before the callback. Extract `deferBeginnerExpeditionRouteGeneration()` and verify it does not set the new pending-position-dialog state.

Assert Home declares a dedicated storage key and renders `starterGuidePositionEntryDialog`, with the original copy:

```ts
expect(homeSource).toContain('"pendingStarterGuidePositionEntryDialogV1"');
expect(homeSource).toContain("航向已经清晰");
expect(homeSource).toContain("你的目标与关键里程碑已经整理完成");
expect(homeSource).toContain("真正适合你的路线，要从此刻所在的位置出发。");
expect(homeSource).toContain("开始定位当前位置");
```

Also assert the reference wording is absent.

- [ ] **Step 2: Run the focused test and verify RED**

Run:

```bash
npx vitest run app/starter-guide-position-entry-dialog.test.ts
```

Expected: FAIL because the dedicated callback, popup state, copy, and CTA route do not exist.

### Task 2: Implement the success callback and one-time Home popup

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Modify: `mylifeos/mylifeos/Views/HomeView.swift`
- Test: `app/starter-guide-position-entry-dialog.test.ts`

- [ ] **Step 1: Replace the ambiguous starter-guide success closure**

In `StarterGuidePage`, replace `onSkip` with:

```swift
let onRouteGenerated: () -> Void
```

Update the initializer and call `onRouteGenerated()` only after `setGeneratedLevels(levels, for: .expedition)` succeeds. Keep all failure returns unchanged.

- [ ] **Step 2: Add the independent Home state**

Add:

```swift
private static let pendingStarterGuidePositionEntryDialogKey = "pendingStarterGuidePositionEntryDialogV1"
@AppStorage(Self.pendingStarterGuidePositionEntryDialogKey)
private var pendingStarterGuidePositionEntryDialog = false
@State private var starterGuidePositionEntryID: UUID?
```

Wire `onRouteGenerated` to `completeStarterGuideRouteGeneration()`. That method closes the starter guide/focus state and sets the pending flag only after the successful callback.

- [ ] **Step 3: Render the popup above Home**

In the non-starter-guide Home ZStack, render a full-screen popup when `pendingStarterGuidePositionEntryDialog` is true. Build `starterGuidePositionEntryDialog(width:height:)` with:

- a non-dismissible dimming layer;
- a light translucent rounded card;
- the four approved original strings;
- a separate gold gradient capsule CTA;
- a high z-index above Home.

- [ ] **Step 4: Implement the CTA state transition**

Add `beginStarterGuidePositioning()`:

```swift
private func beginStarterGuidePositioning() {
    guard pendingStarterGuidePositionEntryDialog else { return }
    pendingStarterGuidePositionEntryDialog = false
    starterGuidePositionEntryID = UUID()
    openSecondaryPage(.blueprint, source: "starter_guide_position_entry")
}
```

Pass the entry token and a consumed callback to `BlueprintPageOverlayContent`.

- [ ] **Step 5: Run the focused test**

Run:

```bash
npx vitest run app/starter-guide-position-entry-dialog.test.ts
```

Expected: popup/callback assertions pass; Blueprint consumption assertions remain RED until Task 3.

### Task 3: Consume the entry in the existing Blueprint position flow

**Files:**
- Modify: `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`
- Test: `app/starter-guide-position-entry-dialog.test.ts`

- [ ] **Step 1: Extend the Blueprint entry boundary**

Add optional, defaulted properties to `BlueprintPageOverlayContent` and pass them through to `BlueprintExpeditionLivePage`:

```swift
var starterGuidePositionEntryID: UUID?
var onStarterGuidePositionEntryConsumed: () -> Void = {}
```

The defaults preserve previews and existing callers.

- [ ] **Step 2: Restore the real starter-guide snapshot**

Add `presentStarterGuidePositionEntryIfNeeded()` to the live Blueprint page. It must:

1. Guard that the token exists.
2. Read `ExpeditionBlueprintStore.shared.snapshot(for: .expedition)`.
3. Require a non-empty `ultimateGoal`, non-nil `goalDecomposition`, and non-empty milestones.
4. Build a draft using `TerritoryPlanningDraft.from(snapshot:territoryName:)`.
5. Set `specificGoal` to the saved goal.
6. Adapt milestones to `TerritoryPlanningPersonalizedStage`, using title, completion criteria, and evidence.
7. Set `planningFlowStep = .locatePosition` and `isPlanningFlowCoverShown = true`.
8. Call the consumed callback on both valid and invalid paths so the token cannot replay.

The adapter shape is:

```swift
draft.aiPlanningStages = decomposition.milestones.enumerated().map { index, milestone in
    TerritoryPlanningPersonalizedStage(
        id: index + 1,
        phaseLabel: "阶段 \(index + 1)",
        cardTitle: milestone.title,
        subtitle: milestone.completionCriteria,
        goals: milestone.evidence,
        activities: []
    )
}
```

- [ ] **Step 3: Trigger consumption when the Blueprint view appears**

Use:

```swift
.task(id: starterGuidePositionEntryID) {
    presentStarterGuidePositionEntryIfNeeded()
}
```

The method returns immediately for a nil token. Invalid data leaves the Blueprint home visible rather than opening an empty positioning page.

- [ ] **Step 4: Run the focused test and verify GREEN**

Run:

```bash
npx vitest run app/starter-guide-position-entry-dialog.test.ts
```

Expected: all focused tests PASS.

### Task 4: Regression and build verification

**Files:**
- Test: `app/starter-guide-*.test.ts`
- Verify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Verify: `mylifeos/mylifeos/Views/HomeView.swift`
- Verify: `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`

- [ ] **Step 1: Update only stale legacy source assertions**

If legacy tests still assert `onSkip`, update them to the new `onRouteGenerated` name. Do not weaken unrelated assertions.

- [ ] **Step 2: Run all starter-guide tests**

Run:

```bash
tests=($(rg --files app | rg '^app/starter-guide-.*\\.test\\.ts$')); npx vitest run ${tests[@]}
```

Expected: all tests PASS.

- [ ] **Step 3: Run the iOS Debug build**

Run:

```bash
xcodebuild -quiet -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: exit code 0.

- [ ] **Step 4: Review the final change boundary**

Verify that no Position Engine, Position Contract, Prompt, rank, XP, focus settlement, or task settlement code changed. Confirm the old deferred-route welcome popup remains intact and the new popup can only be armed after route persistence.
