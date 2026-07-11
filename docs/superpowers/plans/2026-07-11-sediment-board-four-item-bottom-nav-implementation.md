# Sediment Board Four-Item Bottom Navigation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add the compact sediment page's four-item bottom navigation style to the sediment board without moving existing content.

**Architecture:** Keep the board ScrollView unchanged and place a new board-specific bottom bar in an outer ZStack, positioned from the screen safe-area bottom. Reuse the same asset names, colors, sizing, callbacks, and selected state as the compact sediment navigation.

**Tech Stack:** SwiftUI, Vitest, Xcode iOS Simulator

---

### Task 1: Add a failing navigation contract

**Files:**
- Modify: `app/my-world-life-track-route.test.ts`

- [ ] Assert the board source contains `sedimentBoardBottomNav(scale: s)`, four items titled `人生轨迹`, `人生记录`, `AI洞察`, `人生档案`, callbacks `onOpenTrack`/`onOpenRecord`, and a fixed safe-area position.
- [ ] Keep the assertion for `Button(action: onBack)` and existing card coordinates.
- [ ] Run `npx vitest run app/my-world-life-track-route.test.ts -t "full sediment board"`; expect FAIL because the four-item bar is absent.

### Task 2: Add the fixed four-item bottom bar

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:3100-3470`

- [ ] Wrap the existing board ScrollView and new bottom bar in `ZStack(alignment: .topLeading)`.
- [ ] Calculate `navBottomPadding = max(18 * s, geo.safeAreaInsets.bottom + 8 * s)`.
- [ ] Render `sedimentBoardBottomNav(scale: s)` at `x: w / 2`, `y: h - navBottomPadding - 52 * s`, with high z-index and hit testing.
- [ ] Implement four items using assets `7a74`, `abd4e`, `0b0`, `0256`; select only `人生档案`; route track and record to existing callbacks.
- [ ] Match the compact page: width `704 * s`, height `104 * s`, rounded white translucent background, shadow, 34-point icons, 18-point labels, 84-point item height.
- [ ] Do not change existing board card positions.

### Task 3: Verify

- [ ] Run `npx vitest run app/my-world-life-track-route.test.ts app/archive-sediment-single-screen.test.ts`; expect all tests PASS.
- [ ] Run `xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build`; expect `BUILD SUCCEEDED`.
- [ ] Run `git diff --check -- app/my-world-life-track-route.test.ts mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`; expect no errors.
