# Fixed 49b Pants Alignment Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Restore `49b` as the only character base, keep top/pants/shoes as independent layers, and raise all six approved pants so their waist meets the top hem.

**Architecture:** `CharacterWardrobeRig` owns one fixed layer order and shared transforms. `CharacterAppearancePreview` always renders `49b` for `.base`, resolves top/pants/shoes from their separate selection fields, and applies one shared pants offset (`170`) to every `wear_pants_*` asset. The existing category-subscript tap remains the only mutation path, so a pants tap cannot alter top or shoes.

**Tech Stack:** Swift 5, SwiftUI, Xcode asset catalogs, TypeScript, Vitest, Sharp, XCTest command-line build tools.

---

## Scope and file map

- Modify `app/action-character-pants-live-switching.test.ts`: lock the fixed `49b` base, independent top/pants/shoes mapping, and pants-only tap behavior.
- Modify `app/character-appearance-layer-alignment.test.ts`: restore the seven-layer rig contract and require the raised shared pants offset.
- Modify `app/action-character-appearance-switching.test.ts`: keep the already-approved pants list and restore the independent shoe catalog expectations.
- Modify `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`: restore `.shoes`, `baseAssetName = "49b"`, shoe overlay calibration, and the corrected layer order.
- Modify `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`: render the fixed base and independent shoe layer; retain the six approved pants.
- Modify `scripts/test-character-appearance-selection-store.swift`: use a valid independent shoe ID while proving pants saves preserve top and shoes.
- Reuse without editing `wear_pants_{1fc4,5e33,96a6,262b,833,f93ff}.imageset` and existing `wear_shoes_{2f3c,7dc9,1aa9,ea23,f900}.imageset` assets.
- Do not modify the original full-character source images, `CharacterAppearanceModalReplica.swift`, M1–M6 Frozen modules, or unrelated shared-worktree files.

## Shared-worktree safety

The current worktree contains overlapping shoe-base changes that the user explicitly rejected by requiring `49b` as the fixed base. Replace only the shoe/base hunks in the files listed above. Before every commit, inspect `git status --short` and use `git commit --only -- <exact paths>` so unrelated staged changes stay untouched.

### Task 1: Lock the corrected layer contract in failing tests

**Files:**
- Modify: `app/action-character-pants-live-switching.test.ts`
- Modify: `app/character-appearance-layer-alignment.test.ts`
- Modify: `app/action-character-appearance-switching.test.ts`
- Modify: `scripts/test-character-appearance-selection-store.swift`

- [ ] **Step 1: Add the fixed-base and sibling-layer assertions**

In `app/action-character-pants-live-switching.test.ts`, add `rigPath`/`rigSource` and append this test inside the existing `describe` block:

```ts
const rigPath = "mylifeos/mylifeos/Views/CharacterWardrobeRig.swift";
const rigSource = readFileSync(rigPath, "utf8");

it("keeps 49b fixed while top pants and shoes remain independent layers", () => {
  expect(rigSource).toContain('static let baseAssetName = "49b"');
  expect(rigSource).toMatch(
    /\.back,\s*\.base,\s*\.top,\s*\.pants,\s*\.shoes,\s*\.accessory,\s*\.hair,/,
  );
  expect(catalogSource).toContain("Image(CharacterWardrobeRig.baseAssetName)");
  expect(catalogSource).not.toContain("Image(selection.shoes)");
  for (const category of ["top", "pants", "shoes"]) {
    expect(catalogSource).toContain(`wearableImage(for: .${category})`);
  }
  expect(rigSource).toContain("static let legacyPantsOffsetY: CGFloat = 170");
});
```

- [ ] **Step 2: Restore the seven-layer alignment expectations**

In `app/character-appearance-layer-alignment.test.ts`, make the shoe assets part of the wearable map:

```ts
const wearableAssets = {
  hair: ["0205", "6b8a", "8fca", "6176", "cc6c", "c2c1"],
  top: ["7ac1", "ad4ca", "b149", "c24b", "d395", "f2a3"],
  pants: ["1fc4", "5e33", "96a6", "262b", "833", "f93ff"],
  shoes: ["2f3c", "7dc9", "1aa9", "ea23", "f900"],
  accessory: ["24_c", "22_go", "16_y", "14_ro", "07_shell"],
  back: ["25_a", "19_a", "20_b", "21_tel", "23_r"],
};
```

Replace the fixed-body assertions with:

```ts
expect(rigSource).toContain('static let baseAssetName = "49b"');
expect(rigSource).toMatch(
  /\.back,\s*\.base,\s*\.top,\s*\.pants,\s*\.shoes,\s*\.accessory,\s*\.hair,/,
);
```

Replace the preview mapping assertions with:

```ts
expect(previewSource).toContain("Image(CharacterWardrobeRig.baseAssetName)");
expect(previewSource).not.toContain("Image(selection.shoes)");
for (const category of ["back", "pants", "top", "shoes", "accessory", "hair"]) {
  expect(previewSource).toContain(`case .${category}:`);
  expect(previewSource).toContain(`wearableImage(for: .${category})`);
}
```

Require the raised pants and independent shoe transforms:

```ts
expect(rigSource).toContain("static let legacyPantsScaleY: CGFloat = 0.62");
expect(rigSource).toContain("static let legacyPantsOffsetY: CGFloat = 170");
expect(rigSource).toContain("static let legacyShoesScaleX: CGFloat = 1.08");
expect(rigSource).toContain("static let legacyShoesScaleY: CGFloat = 0.70");
expect(rigSource).toContain("static let legacyShoesOffsetY: CGFloat = -52");
expect(previewSource).toContain("baseWithoutFeetMask");
```

Delete the `shoeBaseAssets` test and count all non-top independent wearable layers instead:

```ts
expect(entries).toHaveLength(27);
```

Update the head-scale false branch to include shoes:

```ts
expect(policySource).toMatch(/case \.back, \.top, \.pants, \.shoes:\s*false/);
```

- [ ] **Step 3: Restore the independent shoe catalog expectation**

In `app/action-character-appearance-switching.test.ts`, require:

```ts
"鞋子": ["2f3c", "7dc9", "1aa9", "ea23", "f900"],
```

Keep the pants row exactly:

```ts
"裤子": ["1fc4", "5e33", "96a6", "262b", "833", "f93ff"],
```

- [ ] **Step 4: Make the executable store test use valid independent shoes**

In `scripts/test-character-appearance-selection-store.swift`, use `7dc9` for the non-default selection and `2f3c` for the child-selection preservation checks:

```swift
selection.shoes = "7dc9"
childSelection.shoes = "2f3c"
```

All corresponding `changedTopSelection.shoes` and `reloadedTopSelection.shoes` assertions must expect `2f3c`.

- [ ] **Step 5: Run the focused tests and verify RED**

Run:

```bash
npx vitest run \
  app/action-character-pants-live-switching.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  --exclude '.worktrees/**'
./scripts/run-character-appearance-selection-store-test.sh
```

Expected: Vitest fails because the current rig has no `baseAssetName`, no `.shoes` layer, maps `.base` from `selection.shoes`, and uses pants offset `205`. The Swift runner fails because the current catalog does not contain `7dc9`. No failure may come from test syntax or missing files.

- [ ] **Step 6: Commit only the failing contract**

```bash
git status --short
git commit --only -- \
  app/action-character-pants-live-switching.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  scripts/test-character-appearance-selection-store.swift \
  -m "test: require fixed avatar pants layering"
```

### Task 2: Restore the fixed base and independent clothing layers

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`

- [ ] **Step 1: Restore the rig constants and seven-layer order**

Make `CharacterWardrobeLayer` and `CharacterWardrobeRig` contain these exact members:

```swift
enum CharacterWardrobeLayer: String, Hashable {
    case back
    case base
    case pants
    case top
    case shoes
    case accessory
    case hair
}

enum CharacterWardrobeRig {
    static let baseAssetName = "49b"
    static let sourceCanvas = CGSize(width: 1024, height: 1536)
    static let childSourceCanvas = CGSize(width: 1086, height: 1448)
    static let previewViewport = CGSize(width: 540, height: 850)
    static let previewCanvas = CGSize(width: 540, height: 810)
    static let previewCenter = CGPoint(x: 270, y: 425)
    static let headCutout = CGRect(x: 136, y: 20, width: 268, height: 188)
    static let enlargedHeadMask = CGRect(x: 120, y: 0, width: 300, height: 210)
    static let headScaleAnchor = UnitPoint(x: 0.5, y: 190.0 / 850.0)
    static let topCoverageMask = CGRect(x: 130, y: 155, width: 280, height: 330)
    static let legacyHairScale: CGFloat = 1.25
    static let legacyHairOffsetY: CGFloat = 50
    static let legacyPantsScaleY: CGFloat = 0.62
    static let legacyPantsOffsetY: CGFloat = 170
    static let legacyShoesScaleX: CGFloat = 1.08
    static let legacyShoesScaleY: CGFloat = 0.70
    static let legacyShoesOffsetY: CGFloat = -52
    static let baseFootCutout = CGRect(x: 140, y: 710, width: 260, height: 100)

    static let layerOrder: [CharacterWardrobeLayer] = [
        .back,
        .base,
        .top,
        .pants,
        .shoes,
        .accessory,
        .hair,
    ]
}
```

Do not keep `shoeBaseScaleY`; shoe selection is no longer the character base.

- [ ] **Step 2: Restore wearable naming and the independent shoe catalog**

In `CharacterAppearanceCategory.wearableAssetName`, only top remains a direct full-character state:

```swift
func wearableAssetName(for assetName: String) -> String {
    switch self {
    case .top: assetName
    default: "wear_\(assetPrefix)_\(assetName)"
    }
}
```

Restore the default and shoe rows while leaving all six pants unchanged:

```swift
var shoes = "1aa9"
```

```swift
.shoes: [
    item("2f3c", "紫晶长靴"),
    item("7dc9", "蓝色甲板鞋"),
    item("1aa9", "棕色长靴"),
    item("ea23", "搭扣皮鞋"),
    item("f900", "金属头靴"),
],
```

- [ ] **Step 3: Render `49b`, pants, and shoes as separate layers**

Update `shouldScaleHead`:

```swift
case .back, .top, .pants, .shoes:
    false
```

Update `image(for:)`:

```swift
private func image(for layer: CharacterWardrobeLayer) -> Image {
    switch layer {
    case .base:
        Image(CharacterWardrobeRig.baseAssetName)
    case .back:
        wearableImage(for: .back)
    case .pants:
        wearableImage(for: .pants)
    case .top:
        wearableImage(for: .top)
    case .shoes:
        wearableImage(for: .shoes)
    case .accessory:
        wearableImage(for: .accessory)
    case .hair:
        wearableImage(for: .hair)
    }
}
```

Update the `fixedLayer` switch:

```swift
switch layer {
case .base:
    base.mask(baseWithoutFeetMask)
case .top:
    base.mask(topCoverageMask)
case .hair:
    base
        .scaleEffect(CharacterWardrobeRig.legacyHairScale, anchor: .top)
        .offset(y: CharacterWardrobeRig.legacyHairOffsetY)
case .pants:
    base
        .scaleEffect(x: 1, y: CharacterWardrobeRig.legacyPantsScaleY, anchor: .top)
        .offset(y: CharacterWardrobeRig.legacyPantsOffsetY)
case .shoes:
    base
        .scaleEffect(
            x: CharacterWardrobeRig.legacyShoesScaleX,
            y: CharacterWardrobeRig.legacyShoesScaleY,
            anchor: .bottom
        )
        .offset(y: CharacterWardrobeRig.legacyShoesOffsetY)
default:
    base
}
```

Restore the base foot cutout after `topCoverageMask`:

```swift
private var baseWithoutFeetMask: some View {
    Path { path in
        path.addRect(CGRect(origin: .zero, size: CharacterWardrobeRig.previewViewport))
        path.addRect(CharacterWardrobeRig.baseFootCutout)
    }
    .fill(Color.white, style: FillStyle(eoFill: true))
    .frame(
        width: CharacterWardrobeRig.previewViewport.width,
        height: CharacterWardrobeRig.previewViewport.height
    )
}
```

- [ ] **Step 4: Run focused tests and verify GREEN**

Run:

```bash
npx vitest run \
  app/action-character-pants-live-switching.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  --exclude '.worktrees/**'
./scripts/run-character-appearance-selection-store-test.sh
```

Expected: all focused Vitest cases pass and the Swift runner prints `PASS CharacterAppearanceSelectionStore`.

- [ ] **Step 5: Commit only the fixed-rig implementation**

```bash
git status --short
git commit --only -- \
  mylifeos/mylifeos/Views/CharacterWardrobeRig.swift \
  mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift \
  -m "fix: restore fixed avatar pants layering"
```

### Task 3: Verify visual waist alignment and live state isolation

**Files:**
- Verify: `mylifeos/mylifeos/Assets.xcassets/49b.imageset/*`
- Verify: `mylifeos/mylifeos/Assets.xcassets/wear_pants_{1fc4,5e33,96a6,262b,833,f93ff}.imageset/*`
- Verify: `mylifeos/mylifeos/Assets.xcassets/wear_shoes_{2f3c,7dc9,1aa9,ea23,f900}.imageset/*`
- Modify only if evidence requires: `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`

- [ ] **Step 1: Run the full appearance regression set**

```bash
npx vitest run \
  app/action-character-pants-live-switching.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  app/action-character-hair-live-preview.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/character-appearance-equipment-sidecard.test.ts \
  app/action-character-info-modal.test.ts \
  app/character-modal-avatar-position.test.ts \
  --exclude '.worktrees/**'
```

Expected: every selected Vitest suite passes.

- [ ] **Step 2: Run the current-source iOS Debug build**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -destination 'platform=iOS Simulator,id=80CE2642-F3CF-4C2A-A4DE-2D596D132A2C' \
  -derivedDataPath /Volumes/SSD/Xcode_Build-character-pants-20260724 \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: exit code `0` and `** BUILD SUCCEEDED **`.

- [ ] **Step 3: Install and inspect the corrected modal**

```bash
xcrun simctl install 80CE2642-F3CF-4C2A-A4DE-2D596D132A2C \
  /Volumes/SSD/Xcode_Build-character-pants-20260724/Build/Products/Debug-iphonesimulator/mylifeos.app
xcrun simctl launch 80CE2642-F3CF-4C2A-A4DE-2D596D132A2C com.hl.mylifeos.dev
```

Open the character appearance modal, select a non-default top and shoes, and tap the pants in this order: `1fc4`, `5e33`, `96a6`, `262b`, `833`, `f93ff`. For every tap verify:

- the visible body remains `49b`;
- only the pants identity changes;
- top and shoes retain their identity, position, and scale;
- the pants waist overlaps the top hem and no beige inner shorts show;
- pants cuffs do not cover the independently selected shoes;
- no full-character duplicate, low-waist gap, green fringe, or transparent seam appears.

- [ ] **Step 4: Calibrate only the shared pants offset if visual evidence requires it**

If `170` is still low or over-raised, change only `legacyPantsOffsetY` in increments of `5`, rebuild, and repeat all six pants. Do not add per-pants offsets. After choosing the final value, update the exact expectation in both focused test files and rerun Task 3 Steps 1–3.

- [ ] **Step 5: Run final hygiene checks**

```bash
git diff --check
npx tsc --noEmit
git status --short
```

Expected: `git diff --check` is clean. TypeScript exits `0`; if unrelated pre-existing errors remain, record their exact files and confirm none are in this feature scope. Do not modify unrelated modules.

## Completion criteria

- `.base` always renders `49b`; `selection.shoes` is never used as the base image.
- Layer order is back → base → top → pants → shoes → accessory → hair.
- The six approved pants remain `1fc4`, `5e33`, `96a6`, `262b`, `833`, `f93ff`.
- A pants-card tap changes only `draftSelection.pants`; current top and shoes remain unchanged.
- All pants share one raised vertical calibration and meet the top hem without exposing the inner shorts.
- Focused tests, appearance regressions, persistence runner, and iOS Debug build pass; any unrelated global TypeScript failures are documented.
