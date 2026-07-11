# Archive Board Navigation and Typography Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Remove the sediment board's bottom navigation, preserve its switch-view return path, and align archive overview typography with the status detail page.

**Architecture:** Keep `showSedimentBoardPage` as the single board/compact-page state and retain the existing `onBack` callback. Remove only the board-specific bottom navigation, then update font literals inside `MyWorldLifeArchivePage` by semantic role without changing component structure, data, or interactions.

**Tech Stack:** SwiftUI, Vitest source-contract tests, Xcode iOS Simulator build

---

## File Structure

- Modify `app/my-world-life-track-route.test.ts`: update board navigation expectations and add overview typography contracts.
- Modify `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`: remove board bottom navigation and update overview font sizes.

### Task 1: Add failing board-navigation and typography contracts

**Files:**
- Modify: `app/my-world-life-track-route.test.ts`

- [ ] **Step 1: Update the sediment board contract**

In the test named `keeps the compact sediment overview and switches into the full sediment board`, replace assertions that require `sedimentBoardBottomNav` with:

```ts
expect(archiveSedimentPageSource).toContain("Button(action: onBack)");
expect(archiveSedimentPageSource).not.toContain("sedimentBoardBottomNav(scale: s)");
expect(archiveSedimentPageSource).not.toContain("private func sedimentBoardBottomNav");
expect(archiveSedimentPageSource).not.toContain("private func sedimentBoardNavItem");
```

- [ ] **Step 2: Add an overview typography test**

Add:

```ts
it("aligns archive overview typography with the status detail reading scale", () => {
  expect(archivePageSource).toContain('Text("\u4eba\u751f\u6863\u6848")\n                .font(.system(size: 31 * s, weight: .black))');
  expect(archivePageSource).toContain('Text("\u5207\u6362\u89c6\u56fe")\n                            .font(.system(size: 21 * s, weight: .bold))');
  expect(archivePageSource).toContain('.font(.system(size: 20 * s, weight: .semibold))');
  expect(archivePageSource).toContain('Text("Teofilia")\n                            .font(.system(size: 27 * s, weight: .black))');
  expect(archivePageSource).toContain('.font(.system(size: 22 * s, weight: .semibold))');
  expect(archivePageSource).toContain('.font(.system(size: 27 * s, weight: .black))');
  expect(archivePageSource).toContain('.font(.system(size: 25 * s, weight: .black))');
});
```

- [ ] **Step 3: Run focused tests and verify RED**

```bash
npx vitest run app/my-world-life-track-route.test.ts -t "sediment board|archive overview typography"
```

Expected: FAIL because the board nav still exists and overview typography still uses old sizes.

### Task 2: Remove the sediment board bottom navigation

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:3100-3470`
- Test: `app/my-world-life-track-route.test.ts`

- [ ] **Step 1: Remove the board nav render call**

Delete:

```swift
sedimentBoardBottomNav(scale: s)
    .position(x: 426.5 * s, y: 1716 * s)
```

- [ ] **Step 2: Remove board-only helper functions**

Delete `sedimentBoardBottomNav(scale:)` and `sedimentBoardNavItem(...)` completely. Keep `sedimentBoardTopBar`, including:

```swift
Button(action: onBack)
```

- [ ] **Step 3: Run the board-focused test**

```bash
npx vitest run app/my-world-life-track-route.test.ts -t "full sediment board"
```

Expected: PASS.

### Task 3: Align archive overview typography

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:2418-2684`
- Test: `app/my-world-life-track-route.test.ts`

- [ ] **Step 1: Update top and segment typography**

Apply these exact changes inside `MyWorldLifeArchivePage`:

```text
archive title: 38 -> 31
switch-view label: 17 -> 21
segment subtitle: 19 -> 20
```

Keep segment main titles at 23.

- [ ] **Step 2: Update profile typography**

```text
Teofilia: 29 -> 27
age/stage: 20 -> 22
location: 20 -> 22
signature: 20 -> 22
```

Keep the exploration badge and decorative icons unchanged.

- [ ] **Step 3: Update row and data typography**

```text
archive row title: 23 -> 27
archive row subtitle: 19 -> 22
archive row value: 18 -> 22
data panel title: 24 -> 27
data label: 14 -> 22
data value: 24 -> 25
```

Keep bottom navigation labels unchanged.

- [ ] **Step 4: Run typography-focused and related tests**

```bash
npx vitest run app/my-world-life-track-route.test.ts
```

Expected: all tests in the file pass.

### Task 4: Full verification

**Files:**
- Test: `app/my-world-life-track-route.test.ts`
- Test: `app/archive-sediment-single-screen.test.ts`
- Verify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`

- [ ] **Step 1: Run related regression tests**

```bash
npx vitest run app/my-world-life-track-route.test.ts app/archive-sediment-single-screen.test.ts
```

Expected: all related tests pass.

- [ ] **Step 2: Build the iOS app**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: `BUILD SUCCEEDED`; existing unrelated warnings may remain.

- [ ] **Step 3: Check formatting and source contracts**

```bash
git diff --check -- app/my-world-life-track-route.test.ts mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
rg -n "Button\(action: onBack\)|size: (31|21|27|25) \* s" mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
```

Expected: no whitespace errors; the board return button and target typography literals are present.
