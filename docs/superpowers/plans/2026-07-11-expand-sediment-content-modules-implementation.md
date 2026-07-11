# Expand Sediment Content Modules Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Enlarge the sediment asset overview and recent-items modules to consume the available space above the fixed bottom navigation while keeping every item visible on one target screen.

**Architecture:** Preserve the current top layout and fixed bottom navigation. Calculate the vertical space between the hero bottom and navigation top at runtime, divide it 54/46 between the two modules, and pass each allocated height into its view; inside each module, derive a capped content scale that enlarges typography, icons, padding, and row heights together.

**Tech Stack:** SwiftUI, Vitest, TypeScript source-contract tests, Xcode iOS Simulator build

---

## File Structure

- Modify `app/archive-sediment-single-screen.test.ts`: replace fixed compact-height assertions with dynamic fill-space and enlargement contracts.
- Modify `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`: calculate available height, allocate module heights, and scale both modules' contents.

### Task 1: Add failing dynamic-fill regression contracts

**Files:**
- Modify: `app/archive-sediment-single-screen.test.ts`

- [ ] **Step 1: Replace fixed-height assertions with dynamic layout assertions**

In the first test, assert these source contracts:

```ts
expect(sedimentPageSource).toContain("let heroBottomY = heroCenterY + 90 * s");
expect(sedimentPageSource).toContain("let availableModuleHeight = max(610 * s, bottomNavTopY - heroBottomY - 3 * sedimentModuleGap)");
expect(sedimentPageSource).toContain("let assetModuleHeight = availableModuleHeight * 0.54");
expect(sedimentPageSource).toContain("let recentModuleHeight = availableModuleHeight - assetModuleHeight");
expect(sedimentPageSource).toContain("sedimentAssetOverview(height: assetModuleHeight, scale: s)");
expect(sedimentPageSource).toContain("sedimentRecentItems(height: recentModuleHeight, scale: s)");
expect(sedimentPageSource).toContain("let contentScale = min(max(height / (310 * s), 1), 1.45)");
expect(sedimentPageSource).toContain("let contentScale = min(max(height / (300 * s), 1), 1.45)");
```

Keep the existing assertions that all six asset cards and all three recent rows remain present.

- [ ] **Step 2: Run the focused test and verify RED**

Run:

```bash
npx vitest run app/archive-sediment-single-screen.test.ts
```

Expected: FAIL because the current implementation uses fixed 310/300 module heights and has no content-scale calculation.

### Task 2: Dynamically allocate the available vertical space

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:2700-2750`
- Test: `app/archive-sediment-single-screen.test.ts`

- [ ] **Step 1: Replace fixed asset/recent center calculations**

Keep the current title, segment, category, and hero calculations, then use:

```swift
let heroBottomY = heroCenterY + 90 * s
let bottomNavTopY = h - navBottomPadding - 114 * s
let availableModuleHeight = max(610 * s, bottomNavTopY - heroBottomY - 3 * sedimentModuleGap)
let assetModuleHeight = availableModuleHeight * 0.54
let recentModuleHeight = availableModuleHeight - assetModuleHeight
let assetCenterY = heroBottomY + sedimentModuleGap + assetModuleHeight / 2
let recentCenterY = assetCenterY + assetModuleHeight / 2 + sedimentModuleGap + recentModuleHeight / 2
let contentBottomY = recentCenterY + recentModuleHeight / 2
let contentOffsetY = min(0, bottomNavTopY - sedimentModuleGap - contentBottomY)
```

Change the module calls to:

```swift
sedimentAssetOverview(height: assetModuleHeight, scale: s)
sedimentRecentItems(height: recentModuleHeight, scale: s)
```

- [ ] **Step 2: Verify the target-height geometry mathematically**

Run a Node calculation using a 1624-point target height and conservative 72-point bottom padding. Expected: `contentBottomY + gap <= bottomNavTopY`, with the asset module larger than 310 and the recent module larger than 300.

### Task 3: Enlarge the asset overview contents proportionally

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:2918-2983`
- Test: `app/archive-sediment-single-screen.test.ts`

- [ ] **Step 1: Accept allocated height and derive a capped scale**

Change the function signature and start its body with:

```swift
private func sedimentAssetOverview(height: CGFloat, scale s: CGFloat) -> some View {
    let contentScale = min(max(height / (310 * s), 1), 1.45)
```

- [ ] **Step 2: Apply `contentScale` to internal visual metrics**

Multiply the current module title sizes, info and disclosure icons, padding, vertical spacing, asset icon size, asset title/subtitle/value sizes, card height, and card padding by `contentScale`. Keep the two-column widths fixed so horizontal layout remains stable. Set the outer frame to:

```swift
.frame(width: 704 * s, height: height, alignment: .topLeading)
```

The card height must become `70 * s * contentScale`, icon frame `48 * s * contentScale`, and text sizes `18/13/19 * s * contentScale`.

### Task 4: Enlarge the recent-items contents proportionally

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:2984-3048`
- Test: `app/archive-sediment-single-screen.test.ts`

- [ ] **Step 1: Accept allocated height and derive a capped scale**

Change the function signature and start its body with:

```swift
private func sedimentRecentItems(height: CGFloat, scale s: CGFloat) -> some View {
    let contentScale = min(max(height / (300 * s), 1), 1.45)
```

Pass `contentScale` into each recent row.

- [ ] **Step 2: Scale each recent row consistently**

Add `contentScale: CGFloat` to `sedimentRecentRow`. Multiply its icon size, row spacing, badge size, title/subtitle/date sizes, vertical padding, and row height by that factor. Set the module outer frame to:

```swift
.frame(width: 704 * s, height: height, alignment: .topLeading)
```

The row height must become `76 * s * contentScale`, icon frame `46 * s * contentScale`, and text sizes `12/18/14 * s * contentScale`.

- [ ] **Step 3: Run focused tests and verify GREEN**

Run:

```bash
npx vitest run app/archive-sediment-single-screen.test.ts
```

Expected: PASS.

### Task 5: Run regression and build verification

**Files:**
- Test: `app/archive-sediment-single-screen.test.ts`
- Test: `app/my-world-life-track-route.test.ts`
- Verify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`

- [ ] **Step 1: Run related regression tests**

```bash
npx vitest run app/my-world-life-track-route.test.ts app/archive-sediment-single-screen.test.ts
```

Expected: 38 tests pass.

- [ ] **Step 2: Build the iOS app**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: `BUILD SUCCEEDED`; existing unrelated deprecation and asset-name warnings may remain.

- [ ] **Step 3: Check formatting and required source contracts**

```bash
git diff --check -- app/archive-sediment-single-screen.test.ts mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
rg -n "availableModuleHeight|assetModuleHeight|recentModuleHeight|contentScale" mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
```

Expected: no whitespace errors and all dynamic allocation/scaling symbols present.
