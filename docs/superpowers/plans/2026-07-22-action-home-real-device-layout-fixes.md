# Action Home Real-Device Layout Fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make all four growth statistics display complete single-line text on narrow iPhones and remove the blank strip below the character modal title bar by extending the existing island artwork.

**Architecture:** Keep the existing equal-width growth row and fixed-coordinate character canvas. Compact only the growth-stat icon footprint while giving its text column explicit compression priority, and extend only the existing `67c16` background frame upward without moving its lower edge or neighboring layers.

**Tech Stack:** Swift 5, SwiftUI, Vitest source-regression tests, Xcode iOS Simulator build tools

---

## File map

- Create `app/action-home-real-device-layout.test.ts`: focused source contracts for the two reported real-device regressions.
- Modify `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`: compact the icon footprint and protect complete single-line growth text.
- Modify `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`: extend the existing island background to the title bar while retaining its lower boundary.

### Task 1: Define failing real-device layout contracts

**Files:**
- Create: `app/action-home-real-device-layout.test.ts`
- Test: `app/action-home-real-device-layout.test.ts`

- [ ] **Step 1: Add focused source-regression tests**

Create the file with:

```ts
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const homeSource = readFileSync(
  "mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift",
  "utf8",
);
const modalSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift",
  "utf8",
);

describe("action home real-device layout", () => {
  it("keeps growth labels and values complete on one line", () => {
    const start = homeSource.indexOf("private func growthStat(");
    const end = homeSource.indexOf("private var statDivider", start);
    const body = homeSource.slice(start, end);

    expect(body).toContain("let compactIconScale: CGFloat = 0.82");
    expect(body).toContain("w * compactIconScale");
    expect(body).toContain("h * compactIconScale");
    expect(body).toContain("HStack(spacing: AEHR.pt(3, width: screenWidth))");
    expect(body).toContain(".layoutPriority(1)");
    expect(body).toContain(".minimumScaleFactor(0.62)");
    expect(body).toContain(".minimumScaleFactor(0.65)");
    expect(body.match(/\.lineLimit\(1\)/g)).toHaveLength(2);
  });

  it("extends the character island background to the title bar", () => {
    const start = modalSource.indexOf("private var leftIdentityPanel");
    const end = modalSource.indexOf("private var leftProgressPanel", start);
    const body = modalSource.slice(start, end);

    expect(body).toContain('Image("67c16")');
    expect(body).toContain(".frame(width: 587, height: 892)");
    expect(body).toContain(".position(x: 307, y: 446)");
    expect(body).not.toContain(".frame(width: 587, height: 790)");
    expect(body).not.toContain(".position(x: 307, y: 497)");
  });
});
```

- [ ] **Step 2: Verify the growth-text contract is red**

Run:

```bash
npx vitest run app/action-home-real-device-layout.test.ts -t "keeps growth labels"
```

Expected: FAIL because `compactIconScale`, the compact spacing, and the new text compression rules do not exist.

- [ ] **Step 3: Verify the background-extension contract is red**

Run:

```bash
npx vitest run app/action-home-real-device-layout.test.ts -t "extends the character island background"
```

Expected: FAIL because the background still uses `587 × 790` at `(307, 497)`.

- [ ] **Step 4: Commit only the regression test**

```bash
git add -- app/action-home-real-device-layout.test.ts
git commit --only app/action-home-real-device-layout.test.ts -m "test: reproduce action home device layout gaps"
```

Expected: one commit containing only the new test; unrelated working-tree changes remain untouched.

### Task 2: Keep growth statistics complete and single-line

**Files:**
- Modify: `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift:2705-2723`
- Test: `app/action-home-real-device-layout.test.ts`

- [ ] **Step 1: Implement the minimum growth-stat layout change**

Replace `growthStat` with:

```swift
private func growthStat(asset: String, w: CGFloat, h: CGFloat, label: String, value: String) -> some View {
    let compactIconScale: CGFloat = 0.82

    return HStack(spacing: AEHR.pt(3, width: screenWidth)) {
        assetImage(
            asset,
            width: AEHR.pt(w * compactIconScale, width: screenWidth),
            height: AEHR.pt(h * compactIconScale, width: screenWidth)
        )
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.system(size: AEHR.pt(11, width: screenWidth), weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.62)
                .allowsTightening(true)
            Text(value)
                .font(.system(size: AEHR.pt(22, width: screenWidth), weight: .black))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .allowsTightening(true)
        }
        .layoutPriority(1)
    }
    .frame(maxWidth: .infinity)
}
```

- [ ] **Step 2: Verify the focused growth test turns green**

Run:

```bash
npx vitest run app/action-home-real-device-layout.test.ts -t "keeps growth labels"
```

Expected: PASS with one passing test and the background test filtered out.

- [ ] **Step 3: Check the scoped diff**

Run:

```bash
git diff --check -- mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
git diff -- mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
```

Expected: no whitespace errors; only `growthStat` changes.

- [ ] **Step 4: Commit only the growth-stat fix**

```bash
git add -- mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift
git commit --only mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift -m "fix: keep growth statistics fully visible"
```

Expected: one focused production commit.

### Task 3: Extend the modal background without moving content

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift:195-204`
- Test: `app/action-home-real-device-layout.test.ts`

- [ ] **Step 1: Extend the background frame upward and retain its lower edge**

In `leftIdentityPanel`, change only the `67c16` image frame and position to:

```swift
Image("67c16")
    .resizable()
    .interpolation(.high)
    .scaledToFill()
    .frame(width: 587, height: 892)
    .clipped()
    .position(x: 307, y: 446)
```

The old lower edge was `497 + 790 / 2 = 892`; the new lower edge remains `446 + 892 / 2 = 892`, while the new top edge becomes `0` inside the left panel.

- [ ] **Step 2: Verify the focused background test turns green**

Run:

```bash
npx vitest run app/action-home-real-device-layout.test.ts -t "extends the character island background"
```

Expected: PASS with one passing test and the growth test filtered out.

- [ ] **Step 3: Run both new regression tests**

Run:

```bash
npx vitest run app/action-home-real-device-layout.test.ts
```

Expected: 2 tests pass.

- [ ] **Step 4: Check the scoped diff**

Run:

```bash
git diff --check -- mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift
git diff -- mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift
```

Expected: no whitespace errors; only the background frame and position change.

- [ ] **Step 5: Commit only the background fix**

```bash
git add -- mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift
git commit --only mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift -m "fix: extend character modal island background"
```

Expected: one focused production commit.

### Task 4: Run adjacent regressions and iOS verification

**Files:**
- Test: `app/action-home-real-device-layout.test.ts`
- Test: `app/action-character-info-modal.test.ts`
- Test: `app/action-growth-detail-sheets.test.ts`
- Verify: `mylifeos/mylifeos.xcodeproj`

- [ ] **Step 1: Run focused and adjacent Vitest coverage**

Run:

```bash
npx vitest run \
  app/action-home-real-device-layout.test.ts \
  app/action-character-info-modal.test.ts \
  app/action-growth-detail-sheets.test.ts
```

Expected: all selected tests pass with zero failures.

- [ ] **Step 2: Run the TypeScript type checker**

Run:

```bash
npx tsc --noEmit
```

Expected: exit code 0. If pre-existing unrelated errors remain, record the exact failures and verify neither changed Swift file is involved.

- [ ] **Step 3: Run the iOS Simulator Debug build**

Run:

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  -derivedDataPath /tmp/codex-action-home-layout-derived \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: exit code 0 and `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Check final scope and whitespace**

Run:

```bash
git diff --check
git status --short
```

Expected: no whitespace errors introduced by this work; unrelated pre-existing changes remain present and untouched.
