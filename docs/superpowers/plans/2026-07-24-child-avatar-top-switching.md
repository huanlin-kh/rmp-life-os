# Child Avatar Top Switching Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the wardrobe base character with `49b`, expose six new top choices, and preserve the active pants, shoes, and hairstyle while a top changes.

**Architecture:** Keep `CharacterAppearanceCatalog` and `CharacterAppearanceSelection` as the only catalog/state entry points. Render `49b` as the base, clip the supplied full-character top states to a fixed upper-body mask, and apply presentation-only transforms to legacy hair/pants/shoes layers so they fit the child body without changing stored selections.

**Tech Stack:** SwiftUI, TypeScript, Vitest, Sharp, Xcode/iOS Simulator.

---

## File map

- `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`: base asset, source-canvas metadata, torso mask, and child-body legacy-layer transforms.
- `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`: six top catalog entries, default top, load fallback, and category-aware layer rendering.
- `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`: top-card torso thumbnails for the six supplied states.
- `app/action-character-appearance-switching.test.ts`: exact catalog/default and state-isolation contract.
- `app/character-appearance-layer-alignment.test.ts`: asset dimensions, base identity, mask, layer order, and transform contract.
- `scripts/test-character-appearance-selection-store.swift`: persistence fallback and pants/shoes preservation coverage through the existing runner.

### Task 1: Lock the new base and top catalog contract

**Files:**
- Modify: `app/action-character-appearance-switching.test.ts`
- Modify: `app/character-appearance-layer-alignment.test.ts`
- Modify: `scripts/test-character-appearance-selection-store.swift`

- [ ] **Step 1: Write failing catalog and asset tests**

Require the exact base/default/top IDs:

```ts
expect(rigSource).toContain('static let baseAssetName = "49b"');
expect(selectionSource).toContain('var top = "ad4ca"');

const newTopAssets = ["7ac1", "ad4ca", "b149", "c24b", "d395", "f2a3"];
for (const asset of newTopAssets) {
  expect(catalogSource).toContain(`item("${asset}"`);
}
for (const removed of ["5c2a", "9b67", "29d", "063e", "e9ff", "f60"]) {
  expect(catalogSource).not.toContain(`item("${removed}"`);
}
```

Add a Sharp metadata check for `49b` and the six top assets:

```ts
for (const asset of ["49b", ...newTopAssets]) {
  const imagePath = assetFilePath(asset);
  const metadata = await sharp(imagePath).metadata();
  expect(metadata.width).toBe(1086);
  expect(metadata.height).toBe(1448);
  expect(metadata.hasAlpha).toBe(true);
}
```

Add the persistence regression before changing the production catalog:

```swift
var selection = CharacterAppearanceSelection()
selection.top = "7ac1"
selection.pants = "3cd4"
selection.shoes = "2f3c"
precondition(CharacterAppearanceSelectionStore.save(selection, in: defaults))

var changed = CharacterAppearanceSelectionStore.selectedSelection(in: defaults)
changed.top = "f2a3"
precondition(changed.pants == "3cd4")
precondition(changed.shoes == "2f3c")
precondition(CharacterAppearanceSelectionStore.save(changed, in: defaults))
```

- [ ] **Step 2: Run tests and verify RED**

Run:

```bash
./node_modules/.bin/vitest run \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  --reporter=default
./scripts/run-character-appearance-selection-store-test.sh
```

Expected: FAIL because the current base is `7bd6`, the default top is `f60`, the catalog contains the old six top IDs, and the store rejects the new top IDs.

- [ ] **Step 3: Implement the catalog/base changes**

In `CharacterWardrobeRig`:

```swift
static let baseAssetName = "49b"
static let childSourceCanvas = CGSize(width: 1086, height: 1448)
```

In `CharacterAppearanceSelection`:

```swift
var top = "ad4ca"
```

Replace `.top` catalog entries with:

```swift
.top: [
    item("7ac1", "棕色冒险马甲"),
    item("ad4ca", "绿色探险夹克"),
    item("b149", "橙色探险外套"),
    item("c24b", "蓝色海岛衫"),
    item("d395", "青色制服夹克"),
    item("f2a3", "紫晶暗影外套"),
],
```

- [ ] **Step 4: Run the focused tests and verify the catalog assertions pass**

Run the Task 1 command again. The new catalog/base assertions must pass; later rendering assertions may remain RED.

- [ ] **Step 5: Commit the catalog contract**

```bash
git add -- \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  scripts/test-character-appearance-selection-store.swift \
  mylifeos/mylifeos/Views/CharacterWardrobeRig.swift \
  mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift
git commit -m "feat: register child avatar top states"
```

### Task 2: Verify pants and shoes remain selected when top state changes

**Files:**
- Modify: `scripts/test-character-appearance-selection-store.swift`
- Test: `scripts/run-character-appearance-selection-store-test.sh`

- [ ] **Step 1: Review the persistence regression added before production changes**

Add a valid selection with the new top and non-default pants/shoes, save it, then replace only `top`:

```swift
var selection = CharacterAppearanceSelection()
selection.top = "7ac1"
selection.pants = "3cd4"
selection.shoes = "2f3c"
precondition(CharacterAppearanceSelectionStore.save(selection, in: defaults))

var changed = CharacterAppearanceSelectionStore.selectedSelection(in: defaults)
changed.top = "f2a3"
precondition(changed.pants == "3cd4")
precondition(changed.shoes == "2f3c")
precondition(CharacterAppearanceSelectionStore.save(changed, in: defaults))

let reloaded = CharacterAppearanceSelectionStore.selectedSelection(in: defaults)
precondition(reloaded.top == "f2a3")
precondition(reloaded.pants == "3cd4")
precondition(reloaded.shoes == "2f3c")
```

- [ ] **Step 2: Run and verify GREEN against the new catalog**

Run:

```bash
./scripts/run-character-appearance-selection-store-test.sh
```

Expected: PASS after Task 1 without adding state-reset logic.

- [ ] **Step 3: Verify the existing single-slot mutation remains the implementation**

Keep this existing modal action unchanged:

```swift
draftSelection[selectedCategory] = item.assetName
```

Do not assign default values to `draftSelection.pants`, `draftSelection.shoes`, or the other slots.

- [ ] **Step 4: Commit the state regression**

```bash
git add -- scripts/test-character-appearance-selection-store.swift
git commit -m "test: preserve pants and shoes across top changes"
```

### Task 3: Clip top states and calibrate legacy wearable layers

**Files:**
- Modify: `app/character-appearance-layer-alignment.test.ts`
- Modify: `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`

- [ ] **Step 1: Write the failing rendering contract**

Require these rig constants and category-aware rendering calls:

```ts
expect(rigSource).toContain(
  "static let topCoverageMask = CGRect(x: 130, y: 155, width: 280, height: 330)",
);
expect(rigSource).toContain("static let legacyHairScale: CGFloat = 1.25");
expect(rigSource).toContain("static let legacyHairOffsetY: CGFloat = 50");
expect(rigSource).toContain("static let legacyPantsScaleY: CGFloat = 0.62");
expect(rigSource).toContain("static let legacyPantsOffsetY: CGFloat = 74");
expect(rigSource).toContain("static let legacyShoesScaleX: CGFloat = 0.90");
expect(rigSource).toContain("static let legacyShoesScaleY: CGFloat = 0.70");
expect(rigSource).toContain("static let legacyShoesOffsetY: CGFloat = -52");
expect(previewSource).toContain("fixedLayer(image(for: layer), layer: layer)");
expect(previewSource).toContain(".mask(topCoverageMask)");
expect(previewSource).toContain("case .hair:");
expect(previewSource).toContain("case .pants:");
expect(previewSource).toContain("case .shoes:");
```

- [ ] **Step 2: Run the alignment test and verify RED**

Run:

```bash
./node_modules/.bin/vitest run app/character-appearance-layer-alignment.test.ts --reporter=default
```

Expected: FAIL because the mask and child-body transforms do not exist.

- [ ] **Step 3: Add the rig constants**

In `CharacterWardrobeRig` add:

```swift
static let topCoverageMask = CGRect(x: 130, y: 155, width: 280, height: 330)
static let legacyHairScale: CGFloat = 1.25
static let legacyHairOffsetY: CGFloat = 50
static let legacyPantsScaleY: CGFloat = 0.62
static let legacyPantsOffsetY: CGFloat = 74
static let legacyShoesScaleX: CGFloat = 0.90
static let legacyShoesScaleY: CGFloat = 0.70
static let legacyShoesOffsetY: CGFloat = -52
```

- [ ] **Step 4: Make the shared preview layer-aware**

Change the layer stack call to:

```swift
ForEach(CharacterWardrobeRig.layerOrder, id: \.self) { layer in
    fixedLayer(image(for: layer), layer: layer)
}
```

Implement `fixedLayer` with category-specific presentation transforms:

```swift
@ViewBuilder
private func fixedLayer(_ image: Image, layer: CharacterWardrobeLayer) -> some View {
    let base = image
        .renderingMode(.original)
        .resizable()
        .interpolation(.high)
        .scaledToFit()
        .frame(
            width: CharacterWardrobeRig.previewCanvas.width,
            height: CharacterWardrobeRig.previewCanvas.height
        )
        .position(CharacterWardrobeRig.previewCenter)

    switch layer {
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
}
```

Add the mask view:

```swift
private var topCoverageMask: some View {
    let mask = CharacterWardrobeRig.topCoverageMask
    return Rectangle()
        .fill(.white)
        .frame(width: mask.width, height: mask.height)
        .position(x: mask.midX, y: mask.midY)
        .frame(
            width: CharacterWardrobeRig.previewViewport.width,
            height: CharacterWardrobeRig.previewViewport.height,
            alignment: .topLeading
        )
}
```

- [ ] **Step 5: Run the focused alignment and switching tests**

```bash
./node_modules/.bin/vitest run \
  app/character-appearance-layer-alignment.test.ts \
  app/action-character-appearance-switching.test.ts \
  --reporter=default
```

Expected: all tests PASS.

- [ ] **Step 6: Commit the rendering contract**

```bash
git add -- \
  app/character-appearance-layer-alignment.test.ts \
  mylifeos/mylifeos/Views/CharacterWardrobeRig.swift \
  mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift
git commit -m "feat: fit wardrobe layers to child avatar"
```

### Task 4: Show the six new tops in catalog cards

**Files:**
- Modify: `app/action-character-hair-live-preview.test.ts`
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`

- [ ] **Step 1: Write a failing thumbnail mapping test**

Require the six new IDs to use torso thumbnails and remove the old isolated-top mapping:

```ts
for (const asset of ["7ac1", "ad4ca", "b149", "c24b", "d395", "f2a3"]) {
  expect(appearanceSource).toContain(`case "${asset}":`);
}
expect(appearanceSource).toContain("childTopThumbnailAssetName");
expect(appearanceSource).not.toContain("topThumbnailAssetName");
```

- [ ] **Step 2: Run and verify RED**

```bash
./node_modules/.bin/vitest run app/action-character-hair-live-preview.test.ts --reporter=default
```

Expected: FAIL because the modal still maps the old top IDs.

- [ ] **Step 3: Replace the top thumbnail path**

Use the source asset directly and crop the upper body:

```swift
case .top:
    croppedEquipmentAsset(
        childTopThumbnailAssetName(for: item.assetName),
        width: width,
        height: height,
        scale: 2.35,
        offsetY: 78
    )
```

Implement the exact allowlist:

```swift
private func childTopThumbnailAssetName(for assetName: String) -> String {
    switch assetName {
    case "7ac1", "ad4ca", "b149", "c24b", "d395", "f2a3":
        return assetName
    default:
        return "ad4ca"
    }
}
```

- [ ] **Step 4: Run the thumbnail test and verify GREEN**

Run the Task 4 test command. Expected: PASS.

- [ ] **Step 5: Commit the thumbnail change**

```bash
git add -- \
  app/action-character-hair-live-preview.test.ts \
  mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift
git commit -m "feat: preview child avatar tops in wardrobe cards"
```

### Task 5: Full regression, visual calibration, and build

**Files:**
- Verify the files changed in Tasks 1–4.
- Temporary visual scripts must remain outside the repository or be removed.

- [ ] **Step 1: Run the full appearance regression**

```bash
./node_modules/.bin/vitest run \
  app/action-character-appearance-modal.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/action-character-hair-live-preview.test.ts \
  app/character-appearance-equipment-sidecard.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  --reporter=default
./scripts/run-character-appearance-selection-store-test.sh
./scripts/run-character-hair-selection-store-test.sh
./scripts/run-app-appearance-store-test.sh
git diff --check
```

Expected: zero Vitest failures, all three store scripts print `PASS`, and `git diff --check` prints nothing.

- [ ] **Step 2: Render the six top states for visual calibration**

Produce temporary front previews in `/tmp/codex-child-avatar-top-preview/` using the same layer order and transform constants. Inspect all six images for:

- one face only;
- selected hair covering the embedded black hairstyle without a double outline;
- top ending above the active pants;
- pants aligned to the child waist and knees;
- shoes enclosing the child feet without floating or clipping.

If calibration is required, change only the rig constants, rerun the alignment tests, and regenerate all six previews.

- [ ] **Step 3: Build the iOS Debug target**

```bash
build_dir=$(mktemp -d /tmp/codex-child-avatar-build.XXXXXX)
xcodebuild -quiet \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$build_dir" \
  CODE_SIGNING_ALLOWED=NO \
  COMPILATION_CACHE_ENABLE_CACHING=NO \
  build
```

Expected: exit code `0`.

- [ ] **Step 4: Run final fresh verification**

Repeat Step 1 after the build. Confirm target paths are clean and record the final commits.
