# Sediment Hero 03c Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the sediment archive hero's text-bearing `82eb` background with the clean `03c` asset so the existing SwiftUI copy renders only once.

**Architecture:** Keep `sedimentHeroBanner(scale:)` as the single rendering entry point and preserve its overlay, sizing, clipping, and interaction. Add a focused source-contract regression test that isolates this function and verifies the background asset plus retained overlay content.

**Tech Stack:** SwiftUI, Vitest, TypeScript source-contract tests

---

## File Structure

- Create `app/sediment-hero-banner.test.ts`: focused regression contract for the hero function.
- Modify `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`: replace only the hero background asset name.

### Task 1: Add the failing hero asset regression test

**Files:**
- Create: `app/sediment-hero-banner.test.ts`
- Read: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:2878`

- [ ] **Step 1: Write the failing test**

```ts
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const overviewSource = readFileSync(
  "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift",
  "utf8",
);
const sedimentHeroSource =
  overviewSource.match(
    /private func sedimentHeroBanner[\s\S]*?private func sedimentAssetOverview/,
  )?.[0] ?? "";

describe("sediment archive hero banner", () => {
  it("uses the clean 03c background while retaining the interactive text overlay", () => {
    expect(sedimentHeroSource).toContain('Image("03c")');
    expect(sedimentHeroSource).not.toContain('Image("82eb")');
    expect(sedimentHeroSource).toContain('Text("沉淀，是为了走得更远。")');
    expect(sedimentHeroSource).toContain('Text("回顾过去，理解当下，指引未来。")');
    expect(sedimentHeroSource).toContain('Text("我的成长回顾")');
    expect(sedimentHeroSource).toContain("Button(action: {})");
  });
});
```

- [ ] **Step 2: Run the focused test and verify RED**

Run:

```bash
npx vitest run app/sediment-hero-banner.test.ts
```

Expected: FAIL because `sedimentHeroSource` contains `Image("82eb")` instead of `Image("03c")`.

- [ ] **Step 3: Commit the regression test**

```bash
git add app/sediment-hero-banner.test.ts
git commit -m "test: cover sediment hero background asset"
```

### Task 2: Replace the hero background asset

**Files:**
- Modify: `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift:2880`
- Test: `app/sediment-hero-banner.test.ts`

- [ ] **Step 1: Apply the minimal implementation**

Change only the background image reference:

```swift
Image("03c")
    .renderingMode(.original)
    .resizable()
    .scaledToFill()
    .frame(width: 704 * s, height: 226 * s)
    .clipped()
```

Keep the existing `VStack` overlay, `Button`, frame, clipping, and corner radius unchanged.

- [ ] **Step 2: Run the focused test and verify GREEN**

Run:

```bash
npx vitest run app/sediment-hero-banner.test.ts
```

Expected: PASS with one passing test.

- [ ] **Step 3: Run the related page regression test**

Run:

```bash
npx vitest run app/my-world-life-track-route.test.ts
```

Expected: PASS. If it reports a pre-existing failure from the user's untracked page work, record the exact failure without changing unrelated assertions.

- [ ] **Step 4: Verify the patch is surgical**

Run:

```bash
git diff --check -- app/sediment-hero-banner.test.ts mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
git diff -- app/sediment-hero-banner.test.ts mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
```

Expected: no whitespace errors; the production diff changes only `Image("82eb")` to `Image("03c")`.

- [ ] **Step 5: Commit the implementation**

```bash
git add mylifeos/mylifeos/Views/MyWorldOverviewPage.swift
git commit -m "fix: use clean sediment hero background"
```
