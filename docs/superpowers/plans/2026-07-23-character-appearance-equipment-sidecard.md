# Character Appearance Equipment Sidecard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Move the four complete equipped-item rows into a compact card beside the character, remove the aggregate combat-power content, and give the rating panel a clean opaque background.

**Architecture:** Keep all work inside the existing fixed 1166×1360 SwiftUI replica canvas. Add the equipped-item card to `previewPanel`, reduce `equipmentPanel` to a rating-only host, and preserve all existing state and interactions. Protect the approved composition with a focused source-level Vitest regression plus the existing appearance-modal tests and an iOS simulator build.

**Tech Stack:** SwiftUI, UIKit asset lookup, Vitest/TypeScript source regression tests, Xcode iOS Simulator build.

---

### Task 1: Define the equipment-sidecard contract

**Files:**
- Create: `app/character-appearance-equipment-sidecard.test.ts`
- Read: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`

- [ ] **Step 1: Write the focused failing regression test**

Create a test that reads `CharacterAppearanceModalReplica.swift`, isolates `previewPanel`, and asserts that it contains the new `equipmentSidecard`. Assert that the source retains all four `equipmentRow` calls with their existing assets, names, descriptions, and values. Also assert that the old aggregate strings and `bonusPill` helper are absent and that `ratingPanel` has an opaque `cardFill` background.

```ts
import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift",
  "utf8"
);

describe("character appearance equipment sidecard", () => {
  it("places the four complete equipment rows beside the character", () => {
    const previewStart = source.indexOf("private var previewPanel");
    const previewEnd = source.indexOf("private var wardrobePanel");
    const preview = source.slice(previewStart, previewEnd);

    expect(preview).toContain("equipmentSidecard");
    expect(preview).toContain(".position(x: 244, y: 835)");

    for (const row of [
      'equipmentRow(asset: "c45e", name: "探险外套", detail: "主线推进成长值", value: "+5%")',
      'equipmentRow(asset: "bff61", name: "海风长靴", detail: "专注局经验", value: "+3%")',
      'equipmentRow(asset: "ee2e9", name: "星辰徽章", detail: "完成任务成长值", value: "+4%")',
      'equipmentRow(asset: "b371", name: "旅行背包", detail: "行动完成额外", value: "+2 晶石")',
    ]) {
      expect(source).toContain(row);
    }
  });

  it("removes aggregate combat power and prevents color bleed behind rating", () => {
    expect(source).not.toContain('Text("装扮战力")');
    expect(source).not.toContain('Text("286")');
    expect(source).not.toContain("bonusPill(");
    expect(source).toContain("RoundedRectangle(cornerRadius: 16, style: .continuous)\n                .fill(cardFill)");
  });
});
```

- [ ] **Step 2: Run the focused test and verify RED**

Run:

```bash
npx vitest run --exclude '.worktrees/**' --exclude 'tmp/**' app/character-appearance-equipment-sidecard.test.ts
```

Expected: FAIL because `previewPanel` does not contain `equipmentSidecard`, the aggregate combat-power strings still exist, and the rating panel lacks the required fill.

- [ ] **Step 3: Commit only the regression test**

```bash
git add -- app/character-appearance-equipment-sidecard.test.ts
git commit --only -- app/character-appearance-equipment-sidecard.test.ts -m "test: define character equipment sidecard"
```

### Task 2: Move equipment details beside the character

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift:105-390`
- Test: `app/character-appearance-equipment-sidecard.test.ts`

- [ ] **Step 1: Attach the sidecard to the preview layer**

Add the new view after the unchanged character image inside `previewPanel`:

```swift
equipmentSidecard
    .position(x: 244, y: 835)
```

Keep the character image exactly at `.frame(width: 540, height: 850)` and `.position(x: 255, y: 455)`.

- [ ] **Step 2: Build the compact four-row sidecard**

Move the existing four `equipmentRow` calls into a dedicated view and use a translucent parchment card sized for the preview region:

```swift
private var equipmentSidecard: some View {
    VStack(alignment: .leading, spacing: 3) {
        equipmentRow(asset: "c45e", name: "探险外套", detail: "主线推进成长值", value: "+5%")
        equipmentRow(asset: "bff61", name: "海风长靴", detail: "专注局经验", value: "+3%")
        equipmentRow(asset: "ee2e9", name: "星辰徽章", detail: "完成任务成长值", value: "+4%")
        equipmentRow(asset: "b371", name: "旅行背包", detail: "行动完成额外", value: "+2 晶石")
    }
    .padding(.horizontal, 14)
    .padding(.vertical, 10)
    .frame(width: 460, height: 142, alignment: .leading)
    .background(
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(cardFill.opacity(0.88))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.white.opacity(0.72), lineWidth: 2)
            )
    )
}
```

Adjust `equipmentRow` to fit the 460-point card without truncating any approved content:

```swift
private func equipmentRow(asset: String, name: String, detail: String, value: String) -> some View {
    HStack(spacing: 8) {
        appearanceAsset(asset, width: 32, height: 25)
        Text(name + "：")
            .font(.system(size: 17, weight: .black))
            .foregroundStyle(ink)
            .frame(width: 106, alignment: .leading)
        Text(detail)
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(mutedInk)
        Spacer(minLength: 2)
        Text(value)
            .font(.system(size: 17, weight: .black))
            .foregroundStyle(value.contains("晶石") ? blue : Color(red: 0.28, green: 0.55, blue: 0.12))
            .lineLimit(1)
    }
    .frame(width: 432, height: 27)
}
```

- [ ] **Step 3: Reduce the old equipment panel to the rating panel**

Remove the full-width panel background, the “装扮战力”/`286` block, the three aggregate `bonusPill` calls, the old equipment stack, and the unused `bonusPill` helper. Preserve the rating coordinates by keeping a transparent fixed host:

```swift
private var equipmentPanel: some View {
    ZStack(alignment: .topLeading) {
        ratingPanel
            .position(x: 914, y: 92)
    }
    .frame(width: 1076, height: 184)
    .position(x: 583, y: 1055)
}
```

- [ ] **Step 4: Give the rating panel an opaque parchment background**

Replace its stroke-only background with a filled, stroked shape:

```swift
.background(
    RoundedRectangle(cornerRadius: 16, style: .continuous)
        .fill(cardFill)
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color(red: 0.73, green: 0.50, blue: 0.21), lineWidth: 3)
        )
)
```

- [ ] **Step 5: Run focused and adjacent tests and verify GREEN**

Run:

```bash
npx vitest run --exclude '.worktrees/**' --exclude 'tmp/**' \
  app/character-appearance-equipment-sidecard.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/action-character-info-modal.test.ts
```

Expected: all selected tests PASS with zero failures.

### Task 3: Visual and build verification

**Files:**
- Verify: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`
- Verify: `app/character-appearance-equipment-sidecard.test.ts`

- [ ] **Step 1: Run whitespace and scope checks**

```bash
git diff --check -- \
  mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift \
  app/character-appearance-equipment-sidecard.test.ts
git diff -- \
  mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift \
  app/character-appearance-equipment-sidecard.test.ts
```

Expected: no whitespace errors; every production change maps to the approved sidecard or rating cleanup.

- [ ] **Step 2: Build the iOS simulator target**

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  -derivedDataPath /tmp/codex-character-equipment-sidecard-derived \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 3: Inspect the real composition in the simulator**

Open the character modal, enter “装扮”, and capture a screenshot. Confirm all six conditions: the character is unchanged; the four equipment rows are readable; the card is beside the lower-left portion of the character; no row is clipped; aggregate combat-power content is absent; the rating card has no blue element behind it.

- [ ] **Step 4: Re-run the regression suite after any visual coordinate adjustment**

```bash
npx vitest run --exclude '.worktrees/**' --exclude 'tmp/**' \
  app/character-appearance-equipment-sidecard.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/action-character-info-modal.test.ts
```

Expected: all selected tests PASS with zero failures.

- [ ] **Step 5: Preserve overlapping user work**

Do not commit `CharacterAppearanceModalReplica.swift` if it still contains pre-existing uncommitted user changes. Report the verified production diff and leave it in the worktree; commit only independently created documentation or test files.
