# Expedition Home Major Rank Promotion Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the expedition-home Debug 「晋升段位」 button promote directly from the current major tier to the next major tier and show that exact promotion result.

**Architecture:** Keep `GameState.rankIndex` as the only state source and reuse `oneTapPromoteMajorRankForPreview()` as the only orchestration entry. Change only the Debug intent callback and its tests; preserve the separate sub-tier helper for other debug tools and keep the rank chip keyed by the committed target index.

**Tech Stack:** SwiftUI, Swift, Vitest source-contract tests, Xcode Simulator Debug build.

---

### Task 1: Rewire the expedition-home promotion intent

**Files:**
- Modify: `app/action-expedition-route-animation.test.ts:60-115`
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift:130-145,670-700,1665-1685`
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift:2523-2572`
- Modify: `scripts/test-preview-rank-promotion-boundary.swift:1-35`

- [ ] **Step 1: Write the failing homepage wiring test**

Rename the callback contract to `onPromoteMajorRankForDebug`, assert the button calls that callback, and assert `expeditionHomeReplicaMount` contains:

```ts
expect(mountBody).toContain("onPromoteMajorRankForDebug:");
expect(mountBody).toContain("oneTapPromoteMajorRankForPreview()");
expect(mountBody).not.toContain("oneTapPromoteSubTierForPreview()");
```

Also assert the accessibility label is `测试：晋升下一大段位`.

- [ ] **Step 2: Run the focused test and verify RED**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "shows Debug-only level-up and major-rank promotion controls"
```

Expected: FAIL because the source still declares `onPromoteSubTierForDebug` and calls `oneTapPromoteSubTierForPreview()`.

- [ ] **Step 3: Implement the minimal callback change**

In `ActionExpeditionHomeReplica`, rename the callback everywhere:

```swift
let onPromoteMajorRankForDebug: () -> Void
```

Wire the button and accessibility label:

```swift
Button(action: onPromoteMajorRankForDebug) {
    Text("晋升段位")
}
.accessibilityLabel("测试：晋升下一大段位")
```

In `expeditionHomeReplicaMount`, use the existing major-tier orchestrator:

```swift
onPromoteMajorRankForDebug: {
    oneTapPromoteMajorRankForPreview()
},
```

Update the Preview closure label to `onPromoteMajorRankForDebug`.

- [ ] **Step 4: Strengthen the Swift boundary test**

Make `scripts/test-preview-rank-promotion-boundary.swift` extract `oneTapPromoteMajorRankForPreview()` and assert it computes the next major-tier start index and commits it before showing the celebration:

```swift
guard function.contains("let targetRankIndex = min(toMajor * subTierCount, totalRankLevels() - 1)") else {
    fail("preview promotion must target the next major tier")
}
guard function.contains("gameState.rankIndex = targetRankIndex") else {
    fail("preview promotion must commit the target major rank")
}
guard function.contains("flow = .promotionCelebrate") else {
    fail("preview promotion must show the promotion result")
}
```

- [ ] **Step 5: Verify GREEN and adjacent rank behavior**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "rank badge|major-rank promotion|promotion target|debug promotion"
swift scripts/test-preview-rank-promotion-boundary.swift
```

Expected: all selected Vitest cases pass and Swift prints `PASS preview major rank promotion boundary`.

- [ ] **Step 6: Run the iOS Debug build**

Run the repository's existing iOS Simulator Debug build command discovered from the project scripts or Xcode scheme. Expected: exit code 0 with no Swift compile errors in the modified files.

- [ ] **Step 7: Commit the implementation**

```bash
git add app/action-expedition-route-animation.test.ts \
  mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift \
  mylifeos/mylifeos/Views/ActionPageLayout.swift \
  scripts/test-preview-rank-promotion-boundary.swift \
  docs/superpowers/plans/2026-07-13-expedition-home-major-rank-promotion.md
git commit -m "fix: promote debug action to next major rank"
```
