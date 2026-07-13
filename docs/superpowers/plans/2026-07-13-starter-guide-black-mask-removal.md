# Starter Guide Black Mask Removal Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove the full-screen black dimming mask from the starter-guide completion dialog without changing component styling.

**Architecture:** Keep the existing SwiftUI dialog hierarchy and delete only the full-screen black color layer. Protect the boundary with a source regression test that scopes its assertion to the dialog method.

**Tech Stack:** SwiftUI, Vitest source regression tests, Xcode iOS Simulator build

---

### Task 1: Remove the full-screen mask

**Files:**
- Modify: `app/starter-guide-expedition-direction.test.ts`
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`

- [ ] **Step 1: Write the failing test**

Extract `beginnerExpeditionCompletionDialog` from the Swift source and assert that it does not contain `Color.black.opacity(0.56)` while still containing the dialog card.

- [ ] **Step 2: Verify the test fails**

Run: `npx vitest run app/starter-guide-expedition-direction.test.ts`

Expected: FAIL because the full-screen black layer still exists.

- [ ] **Step 3: Implement the minimal change**

Delete the full-screen `Color.black.opacity(0.56).ignoresSafeArea()` view from the dialog `ZStack`; do not modify black shadows or component fills.

- [ ] **Step 4: Verify focused and starter-guide regressions**

Run: `npx vitest run app/starter-guide*.test.ts`

Expected: all starter-guide tests PASS.

- [ ] **Step 5: Compile the iOS target**

Run: `xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/my-life-os-derived CODE_SIGNING_ALLOWED=NO build`

Expected: `BUILD SUCCEEDED`.
