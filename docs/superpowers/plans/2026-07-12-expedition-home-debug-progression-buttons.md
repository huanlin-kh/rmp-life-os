# Expedition Home Debug Progression Buttons Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add Debug-only 「升级」and「晋升段位」buttons beneath the expedition home rank chip, reusing the existing one-level and one-sub-tier preview actions.

**Architecture:** `ActionExpeditionHomeReplica` remains a presentational view and emits two explicit intents. `ActionPageLayout` remains the single mutation owner and connects those intents to `oneTapLevelUpForPreview()` and `oneTapPromoteSubTierForPreview()`; only the button view is conditionally compiled with `#if DEBUG`.

**Tech Stack:** SwiftUI, Swift 5, Vitest source-contract tests, Xcode Debug/Release builds

---

## File Map

- Modify `app/action-expedition-route-animation.test.ts`: define the Debug-only button and callback wiring contract.
- Modify `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`: add two intent callbacks and render two compact Debug-only buttons beneath the rank chip.
- Modify `mylifeos/mylifeos/Views/ActionPageLayout.swift`: wire the intents to the existing preview mutations.

### Task 1: Specify the Debug progression controls

**Files:**
- Modify: `app/action-expedition-route-animation.test.ts`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: Add a failing contract test**

Add this test inside the existing expedition route `describe` block:

```ts
it("shows Debug-only level-up and sub-tier promotion controls beneath the rank chip", () => {
  expect(routeSource).toContain("let onLevelUpForDebug: () -> Void");
  expect(routeSource).toContain("let onPromoteSubTierForDebug: () -> Void");
  expect(routeSource).toContain("private var debugProgressionButtons: some View");
  expect(routeSource).toContain("#if DEBUG");
  expect(routeSource).toContain('Text("升级")');
  expect(routeSource).toContain('Text("晋升段位")');
  expect(routeSource).toContain("Button(action: onLevelUpForDebug)");
  expect(routeSource).toContain("Button(action: onPromoteSubTierForDebug)");
  expect(routeSource).toContain('accessibilityLabel("测试：升级 1 级")');
  expect(routeSource).toContain('accessibilityLabel("测试：晋升 1 个小段位")');

  const mountBody = swiftFunctionBody(
    layoutSource,
    "private func expeditionHomeReplicaMount("
  );
  expect(mountBody).toContain("onLevelUpForDebug:");
  expect(mountBody).toContain("oneTapLevelUpForPreview()");
  expect(mountBody).toContain("onPromoteSubTierForDebug:");
  expect(mountBody).toContain("oneTapPromoteSubTierForPreview()");
});
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "shows Debug-only level-up"
```

Expected: FAIL because both intent callbacks and `debugProgressionButtons` are absent.

### Task 2: Add the Debug-only button view

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: Add both intent callbacks**

Add these properties beside `onOpenRankDetail`:

```swift
let onLevelUpForDebug: () -> Void
let onPromoteSubTierForDebug: () -> Void
```

Add empty closures for both properties to `ActionExpeditionHomeReplica_Previews`.

- [ ] **Step 2: Place the Debug controls beneath the rank chip**

Replace the standalone chip in the header's right-side `HStack` with:

```swift
VStack(alignment: .trailing, spacing: AEHR.pt(4, width: screenWidth)) {
    rankBadgeChip
#if DEBUG
    debugProgressionButtons
#endif
}
```

- [ ] **Step 3: Implement the compact controls**

Add this view beside `rankBadgeChip`:

```swift
#if DEBUG
private var debugProgressionButtons: some View {
    HStack(spacing: AEHR.pt(4, width: screenWidth)) {
        Button(action: onLevelUpForDebug) {
            Text("升级")
                .font(.system(size: AEHR.fz(9, width: screenWidth), weight: .black))
                .foregroundStyle(.white)
                .padding(.horizontal, AEHR.pt(7, width: screenWidth))
                .padding(.vertical, AEHR.pt(5, width: screenWidth))
                .background(Color(red: 0.20, green: 0.72, blue: 0.36), in: Capsule())
        }
        .buttonStyle(AEHRPressStyle())
        .accessibilityLabel("测试：升级 1 级")

        Button(action: onPromoteSubTierForDebug) {
            Text("晋升段位")
                .font(.system(size: AEHR.fz(9, width: screenWidth), weight: .black))
                .foregroundStyle(.white)
                .padding(.horizontal, AEHR.pt(7, width: screenWidth))
                .padding(.vertical, AEHR.pt(5, width: screenWidth))
                .background(Color(red: 0.39, green: 0.40, blue: 0.93), in: Capsule())
        }
        .buttonStyle(AEHRPressStyle())
        .accessibilityLabel("测试：晋升 1 个小段位")
    }
}
#endif
```

- [ ] **Step 4: Run the focused test**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "shows Debug-only level-up"
```

Expected: FAIL only because `ActionPageLayout` does not yet wire the callbacks.

### Task 3: Wire existing progression actions

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- Test: `app/action-expedition-route-animation.test.ts`

- [ ] **Step 1: Connect both callbacks at the replica mount**

Insert these initializer arguments after `onOpenRankDetail`:

```swift
onLevelUpForDebug: {
    oneTapLevelUpForPreview()
},
onPromoteSubTierForDebug: {
    oneTapPromoteSubTierForPreview()
},
```

- [ ] **Step 2: Run the focused test and verify GREEN**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "shows Debug-only level-up"
```

Expected: PASS.

- [ ] **Step 3: Re-run the existing rank entry contract**

Run:

```bash
npx vitest run app/action-expedition-route-animation.test.ts -t "shows the current rank badge"
```

Expected: PASS, proving the rank-detail tap remains wired.

### Task 4: Verify Debug and Release safety

**Files:**
- Verify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- Verify: `mylifeos/mylifeos/Views/ActionPageLayout.swift`

- [ ] **Step 1: Run adjacent navigation regression tests**

Run:

```bash
npx vitest run app/action-open-world-route.test.ts app/my-world-overview-routing.test.ts
```

Expected: all tests PASS.

- [ ] **Step 2: Compile the Debug app**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 3: Compile the Release app**

Run:

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Release CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`, proving the `#if DEBUG` view is absent without breaking callback types.

- [ ] **Step 4: Check formatting and preserve existing untracked source ownership**

Run whitespace checks against the three target files and inspect `git status --short`. Expected: no whitespace errors; the existing untracked source files remain uncommitted.
