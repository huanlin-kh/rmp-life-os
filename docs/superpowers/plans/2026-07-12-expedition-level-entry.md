# Expedition Level Entry Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the expedition home level/XP header open the complete existing level system page.

**Architecture:** Reuse the existing `onOpenGrowth` callback exposed by `ActionExpeditionHomeReplica`. Wrap only the left header identity-and-level block in a SwiftUI `Button`, leaving rank and crystal controls outside its hit area; the existing parent callback continues to present `ActionLevelSystemPage` through `showLevelSystemPage`.

**Tech Stack:** Swift 5, SwiftUI, Xcode iOS Simulator, standalone Swift regression scripts.

---

### Task 1: Connect the header level entry

**Files:**
- Create: `scripts/test-expedition-level-entry.swift`
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift:576-616`
- Verify: `mylifeos/mylifeos/Views/ActionPageLayout.swift:3260-3285`

- [ ] **Step 1: Write the failing regression test**

Create a source inspection test that isolates `headerRow`, requires `Button(action: onOpenGrowth)`, `.buttonStyle(AEHRPressStyle())`, and accessibility text, and confirms `ActionPageLayout` still sets `showLevelSystemPage = true` in `onOpenGrowth`.

- [ ] **Step 2: Run the test and verify RED**

Run: `swift scripts/test-expedition-level-entry.swift`

Expected: `FAIL: expedition level header must call onOpenGrowth`.

- [ ] **Step 3: Implement the minimal entry button**

Wrap the existing left `HStack` in:

```swift
Button(action: onOpenGrowth) {
    HStack(spacing: AEHR.pt(10, width: screenWidth)) {
        // Existing avatar and level/XP content unchanged.
    }
    .contentShape(Rectangle())
}
.buttonStyle(AEHRPressStyle())
.accessibilityLabel("查看等级详情，当前 Lv.\(max(1, model.level))")
```

Keep `Spacer`, `rankBadgeChip`, and the action-crystal pill outside the button.

- [ ] **Step 4: Run focused tests and verify GREEN**

Run:

```bash
swift scripts/test-expedition-level-entry.swift
swift scripts/test-action-expedition-rank-label.swift
```

Expected: both scripts print `PASS`.

- [ ] **Step 5: Build the Xcode simulator target**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/mylifeos-expedition-level-entry-derived \
  build CODE_SIGNING_ALLOWED=NO
```

Expected: `** BUILD SUCCEEDED **`.
