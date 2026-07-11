# Archive Navigation and Compact Sediment Page Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Route the archive overview switch button to the status detail page and compact the sediment archive so all requested modules remain visible above the fixed bottom navigation on one target-height screen.

**Architecture:** Reuse the existing `showArchiveStatusDetailPage` state and `MyWorldLifeArchiveStatusPage` branch. Keep the sediment page's existing absolute-layout structure, but derive all module centers from one 18-point gap and compact component heights; validate the resulting bottom edge against the fixed navigation top edge with a focused source-contract test.

**Tech Stack:** SwiftUI, Vitest, TypeScript source-contract tests

---

## File Structure

- Modify `app/my-world-life-track-route.test.ts`: update the existing navigation contract for the overview switch button.
- Create `app/archive-sediment-single-screen.test.ts`: focused regression contract for uniform spacing, retained content, and vertical fit.
- Modify `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`: correct the button action and apply compact sediment layout metrics.

### Task 1: Add failing navigation and single-screen contracts

**Files:**
- Modify: `app/my-world-life-track-route.test.ts:196-203`
- Create: `app/archive-sediment-single-screen.test.ts`

- [ ] **Step 1: Update the overview switch-button expectation**

Replace the old assertion:

```ts
expect(archivePageSource).toContain("Button(action: { showArchiveSedimentDetailPage = true })");
```

with:

```ts
expect(archivePageSource).toContain("Button(action: { showArchiveStatusDetailPage = true })");
```

- [ ] **Step 2: Add the focused compact-layout test**

Create `app/archive-sediment-single-screen.test.ts`:

```ts
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const overviewSource = readFileSync(
  "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift",
  "utf8",
);
const sedimentPageSource =
  overviewSource.match(
    /private struct MyWorldLifeArchiveSedimentPage[\s\S]*?private struct MyWorldLifeArchiveStatusPage/,
  )?.[0] ?? "";

describe("sediment archive single-screen layout", () => {
  it("uses one module gap and keeps the final content above the bottom navigation", () => {
    expect(sedimentPageSource).toContain("let sedimentModuleGap = 18 * s");
    expect(sedimentPageSource).toContain("let contentBottomY = recentCenterY + 150 * s");
    expect(sedimentPageSource).toContain("let bottomNavTopY = h - navBottomPadding - 114 * s");
    expect(sedimentPageSource).toContain("let contentOffsetY = min(0, bottomNavTopY - sedimentModuleGap - contentBottomY)");
    expect(sedimentPageSource).toContain(".offset(x: ox, y: max(0, oy) + contentOffsetY)");
    expect(sedimentPageSource).toContain(".frame(width: 704 * s, height: 310 * s");
    expect(sedimentPageSource).toContain(".frame(width: 704 * s, height: 300 * s");
    expect(sedimentPageSource).toContain(".frame(width: 704 * s, height: 104 * s)");
  });

  it("retains every requested module and all content rows", () => {
    expect(sedimentPageSource).toContain("sedimentTitle(scale: s)");
    expect(sedimentPageSource).toContain("sedimentSegments(scale: s)");
    expect(sedimentPageSource).toContain("sedimentCategoryTabs(scale: s)");
    expect(sedimentPageSource).toContain("sedimentHeroBanner(scale: s)");
    expect(sedimentPageSource).toContain("sedimentAssetOverview(scale: s)");
    expect(sedimentPageSource).toContain("sedimentRecentItems(scale: s)");
    expect(sedimentPageSource).toContain("sedimentBottomNav(scale: s)");
    expect(sedimentPageSource.match(/sedimentAssetCard\(/g)?.length).toBeGreaterThanOrEqual(7);
    expect(sedimentPageSource.match(/sedimentRecentRow\(/g)?.length).toBeGreaterThanOrEqual(4);
  });
});
```

- [ ] **Step 3: Run the two focused tests and verify RED**

Run:

```bash
npx vitest run app/archive-sediment-single-screen.test.ts app/my-world-life-track-route.test.ts
```

Expected: FAIL because the overview button still opens the sediment page, the module gap is 28, and the compact fit calculations and heights do not exist.

### Task 2: Correct the overview switch-view navigation

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:2427`
- Test: `app/my-world-life-track-route.test.ts`

- [ ] **Step 1: Apply the minimal navigation fix**

Change:

```swift
Button(action: { showArchiveSedimentDetailPage = true }) {
```

to:

```swift
Button(action: { showArchiveStatusDetailPage = true }) {
```

Do not change the sediment segment action or the existing status-page `onBack` closure.

- [ ] **Step 2: Run the navigation-focused test**

Run:

```bash
npx vitest run app/my-world-life-track-route.test.ts -t "adds a lower compact black life archive title"
```

Expected: PASS.

### Task 3: Compact the sediment archive into one screen

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:2689-3073`
- Test: `app/archive-sediment-single-screen.test.ts`

- [ ] **Step 1: Replace the sediment layout metrics**

Use one 18-point gap and calculate centers from compact component heights:

```swift
let sedimentModuleGap = 18 * s
let titleCenterY = 102 * s
let segmentCenterY = titleCenterY + 26 * s + sedimentModuleGap + 43 * s
let categoryCenterY = segmentCenterY + 43 * s + sedimentModuleGap + 43 * s
let heroCenterY = categoryCenterY + 43 * s + sedimentModuleGap + 90 * s
let assetCenterY = heroCenterY + 90 * s + sedimentModuleGap + 155 * s
let recentCenterY = assetCenterY + 155 * s + sedimentModuleGap + 150 * s
let contentBottomY = recentCenterY + 150 * s
let bottomNavTopY = h - navBottomPadding - 114 * s
let contentOffsetY = min(0, bottomNavTopY - sedimentModuleGap - contentBottomY)
```

Position the title with `titleCenterY` and change the scroll-content offset to:

```swift
.offset(x: ox, y: max(0, oy) + contentOffsetY)
```

This preserves the design positions on tall screens and shifts the complete content group upward only when the available height requires it.

- [ ] **Step 2: Apply compact component heights**

Use these outer heights while preserving all component calls and content:

```swift
sedimentTitle: 52 * s
sedimentSegments: 86 * s
sedimentCategoryTabs: 86 * s
sedimentHeroBanner: 180 * s
sedimentAssetOverview: 310 * s
sedimentRecentItems: 300 * s
sedimentBottomNav: 104 * s
```

Update their internal child frames proportionally:

- Segment buttons: `86 * s` high.
- Category cards: `76 * s` high, with icon 18, title 15, and value 21.
- Hero image and outer frame: `180 * s`; top padding 25 and compact text sizes 24/18/15.
- Asset cards: `82 * s` high; grid spacing 10; panel padding 16; title/content spacing 12.
- Recent rows: `76 * s` high; icon 46; vertical padding 8; panel padding 16; text sizes 12/18/14.
- Bottom navigation items: `84 * s` high; icons 34; labels 18.

- [ ] **Step 3: Run the compact-layout test and verify GREEN**

Run:

```bash
npx vitest run app/archive-sediment-single-screen.test.ts
```

Expected: PASS with two passing tests.

- [ ] **Step 4: Run related regression tests**

Run:

```bash
npx vitest run app/my-world-life-track-route.test.ts app/archive-sediment-single-screen.test.ts
```

Expected: PASS. If an unrelated pre-existing source-contract assertion fails, record its exact expected and current values without changing unrelated behavior.

- [ ] **Step 5: Check formatting and the surgical diff**

Run:

```bash
git diff --check -- app/my-world-life-track-route.test.ts app/archive-sediment-single-screen.test.ts mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
rg -n "showArchiveStatusDetailPage = true|sedimentModuleGap = 18|contentBottomY|bottomNavTopY|contentOffsetY" mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
```

Expected: no whitespace errors; the expected navigation and layout calculations are present.
