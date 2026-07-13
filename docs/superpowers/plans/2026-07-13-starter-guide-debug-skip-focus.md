# Starter Guide Debug Skip Focus Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use executing-plans to implement this plan task-by-task.

**Goal:** Add a Debug-only button on the starter-guide expedition page that skips the focus session and immediately enters the existing beginner-expedition completion/reward state.

**Architecture:** Keep the existing `starterGuideBeginnerExpeditionRewardRequested` notification as the single completion entry. The test button posts the same event with a `debugSkip` marker; `HomeView` continues to close focus presentation state, while `StarterGuidePage` interprets the marker and shows the existing reward visuals and completion dialog immediately. No focus settlement, XP, rank, or task state is written by the test path.

**Tech Stack:** SwiftUI, NotificationCenter, Vitest source-contract tests, Xcode simulator build.

---

### Task 1: Lock the Debug-only behavior with a failing test

**Files:**
- Create: `app/starter-guide-debug-skip-focus.test.ts`
- Inspect: `mylifeos/mylifeos/Views/StarterGuidePage.swift`

**Step 1: Write the failing test**

Add source-contract assertions that verify:

- `测试：跳过专注` and its button action are wrapped in `#if DEBUG`.
- The Debug action posts `starterGuideBeginnerExpeditionRewardRequested` with `debugSkip: true`.
- The notification listener reads the marker and calls the reward handler with an immediate-dialog option.
- The immediate branch activates the existing crystal, confetti, and completion-dialog state.
- The Debug action does not mutate known focus duration, XP, rank, game-state, or task-status fields.

**Step 2: Run the focused test and verify it fails**

Run: `npx vitest run app/starter-guide-debug-skip-focus.test.ts`

Expected: FAIL because the Debug button and `debugSkip` handling do not exist yet.

### Task 2: Implement the single-entry Debug skip flow

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Test: `app/starter-guide-debug-skip-focus.test.ts`

**Step 1: Add the Debug-only trigger**

Under `#if DEBUG`, add `skipBeginnerFocusForTesting()`. Guard against repeated reward presentation, then post the existing beginner-expedition reward notification with `crystals: 1` and `debugSkip: true`.

**Step 2: Add the Debug-only button**

Place a compact `测试：跳过专注` button below the existing beginner-expedition actions. Wrap the complete UI declaration in `#if DEBUG` and provide an accessibility label.

**Step 3: Interpret the marker at the existing notification listener**

Read `debugSkip` from the notification payload and pass it into `triggerBeginnerExpeditionRewardCelebration(showDialogImmediately:)`.

**Step 4: Preserve normal timing and add the immediate branch**

Keep the production completion animation delays unchanged when the flag is false. When true, immediately activate the existing reward crystal, confetti, character-arrival, and completion-dialog states without scheduling the normal delayed reward/dialog callbacks.

**Step 5: Run the focused test and verify it passes**

Run: `npx vitest run app/starter-guide-debug-skip-focus.test.ts`

Expected: PASS.

### Task 3: Verify regression safety and both build configurations

**Files:**
- Verify: `app/starter-guide-*.test.ts`
- Verify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`

**Step 1: Run all starter-guide tests**

Run: `tests=($(rg --files app | rg '^app/starter-guide-.*\\.test\\.ts$')); npx vitest run ${tests[@]}`

Expected: all tests PASS.

**Step 2: Build Debug**

Run: `xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build`

Expected: `BUILD SUCCEEDED` and the test button is compiled.

**Step 3: Build Release**

Run: `xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Release CODE_SIGNING_ALLOWED=NO build`

Expected: `BUILD SUCCEEDED`; the `#if DEBUG` test UI and trigger are excluded.

**Step 4: Review the final diff**

Confirm the only production-code change is the Debug-only trigger/UI plus marker-aware handling at the existing reward event entry. Confirm no Action settlement or persistence code changed.
