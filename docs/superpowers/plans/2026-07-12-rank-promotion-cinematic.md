# Rank Promotion Cinematic Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 在真实和 Debug 段位晋升后播放约 3 秒原生金色聚光徽章动效，再进入现有晋升结果页。

**Architecture:** 新建无业务状态的 `RankPromotionCinematicOverlay`，只接收晋升快照和节点回调。`ActionPageLayout` 增加 `promotionCinematic` flow，统一 Debug/正式入口，在徽章显现节点提交 `rankIndex`，结束后进入现有 `promotionCelebrate`。

**Tech Stack:** SwiftUI, Core Animation-style SwiftUI animation, UIKit haptics, Vitest source contracts, xcodebuild.

---

### Task 1: Cinematic contract and visual component

**Files:**
- Create: `mylifeos/mylifeos/Views/RankPromotionCinematicOverlay.swift`
- Create: `app/rank-promotion-cinematic.test.ts`

- [ ] **Step 1: Write the failing source contract**

Assert the component exposes `fromRankAsset`, `toRankAsset`, `newRankTitle`, `onCommitRank`, and `onComplete`; contains reduced-motion handling; and renders beam, shockwave, particle, badge, and title layers.

- [ ] **Step 2: Verify RED**

Run: `npx vitest run app/rank-promotion-cinematic.test.ts --reporter=dot`

Expected: FAIL because `RankPromotionCinematicOverlay.swift` does not exist.

- [ ] **Step 3: Implement the minimal component**

Create a full-screen black/gold `ZStack` with deterministic beam and particle `ForEach` layers. Use cancellable `Task` timing: commit at roughly 1.05 seconds and complete at roughly 3.0 seconds. Use `@Environment(\.accessibilityReduceMotion)` to select a shortened fade-only path. Trigger `UINotificationFeedbackGenerator().notificationOccurred(.success)` at reveal.

- [ ] **Step 4: Verify GREEN**

Run the Task 1 Vitest command and expect PASS.

### Task 2: Single promotion state transaction

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- Modify: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: Extend the failing integration contract**

Assert `Flow` contains `.promotionCinematic`; both `confirmPromotionBreakthrough()` and `oneTapPromoteSubTierForPreview()` route through a shared `beginPromotionCinematic(fromIndex:toIndex:)`; and the cinematic callbacks commit the rank once then set `flow = .promotionCelebrate`.

- [ ] **Step 2: Verify RED**

Run: `npx vitest run app/action-expedition-route-animation.test.ts -t 'promotion cinematic' --reporter=dot`

Expected: FAIL because the new flow and shared orchestration entry do not exist.

- [ ] **Step 3: Implement the state closure**

Add `promotionCinematic`, a pending target rank, and a commit guard. Freeze all promotion display fields before starting. Render `RankPromotionCinematicOverlay` in the flow switch. On commit, update `gameState.rankIndex` exactly once; on complete, transition to `.promotionCelebrate`. Keep normal reward/certificate mutations in their existing success path.

- [ ] **Step 4: Verify GREEN**

Run the Task 2 filtered test and expect PASS.

### Task 3: Regression and build verification

**Files:**
- Test: `app/rank-promotion-cinematic.test.ts`
- Test: `app/action-expedition-route-animation.test.ts`
- Verify: `mylifeos/mylifeos/Views/RankPromotionCinematicOverlay.swift`
- Verify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`

- [ ] **Step 1: Run focused tests**

Run: `npx vitest run app/rank-promotion-cinematic.test.ts app/action-mainline-task-page.test.ts --reporter=dot`

Expected: all selected tests PASS.

- [ ] **Step 2: Run Debug simulator build**

Run: `xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'platform=iOS Simulator,id=80CE2642-F3CF-4C2A-A4DE-2D596D132A2C' -derivedDataPath /Volumes/SSD/Xcode_Build CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build`

Expected: `BUILD SUCCEEDED` with no new errors.

- [ ] **Step 3: Verify artifact and state wiring**

Confirm the built app contains the new Swift source in the target, the Debug promotion button reaches `promotionCinematic`, and returning from `promotionCelebrate` shows the committed badge/title from `gameState.rankIndex`.

