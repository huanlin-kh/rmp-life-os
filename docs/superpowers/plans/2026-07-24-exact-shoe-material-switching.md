# Exact Shoe Material Switching Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the five shoe cards display and apply exact shoe pixels extracted from `1cb6`, `3079`, `a3a`, `cc04`, and `d6fb`, while every tap preserves the selected top and pants.

**Architecture:** Generate one deterministic 1024×1536 transparent overlay per supplied full-character source, with pixels copied unchanged below a configured shoe cutoff. Keep `49b` as the single character base, map each shoe selection directly to its same-ID overlay, and derive the base-foot cutout from the selected shoe instead of deforming every shoe through the legacy transform.

**Tech Stack:** SwiftUI, Swift, Node.js, Sharp, TypeScript, Vitest, Xcode/iOS Simulator.

---

## Preconditions and file map

Read before implementation:

- `docs/MilestoneDashboard.md`
- `docs/RMP-Module-Development-Standard.md`
- `docs/superpowers/specs/2026-07-24-exact-shoe-material-switching-design.md`

The staged `docs/superpowers/plans/2026-07-24-shoe-specific-character-base-switching.md` describes an older, conflicting approach that swaps the full character base. Do not execute or modify it for this feature.

Files created:

- `scripts/generate-exact-shoe-overlays.mjs`: deterministic source-to-overlay extraction.
- `app/action-character-exact-shoe-overlays.test.ts`: generated-pixel and per-shoe rig contract.
- `mylifeos/mylifeos/Assets.xcassets/wear_shoes_1cb6.imageset/{Contents.json,wear_shoes_1cb6.png}`.
- `mylifeos/mylifeos/Assets.xcassets/wear_shoes_3079.imageset/{Contents.json,wear_shoes_3079.png}`.
- `mylifeos/mylifeos/Assets.xcassets/wear_shoes_a3a.imageset/{Contents.json,wear_shoes_a3a.png}`.
- `mylifeos/mylifeos/Assets.xcassets/wear_shoes_cc04.imageset/{Contents.json,wear_shoes_cc04.png}`.
- `mylifeos/mylifeos/Assets.xcassets/wear_shoes_d6fb.imageset/{Contents.json,wear_shoes_d6fb.png}`.

Files modified:

- `app/action-character-shoes-live-switching.test.ts`: replace old proxy expectations with direct overlay and state-isolation expectations.
- `app/character-appearance-layer-alignment.test.ts`: replace legacy shoe-transform/fixed-cutout expectations.
- `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`: direct same-ID shoe mapping and selection-aware mask.
- `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`: per-shoe cutoff configuration.
- `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`: verify-only source for the existing generic card tap and shoe thumbnail crop; no implementation change planned.
- `scripts/test-character-appearance-selection-store.swift`: behavior-level proof that consecutive shoe changes preserve top and pants.

Workspace safety:

- These files already contain user changes. Capture `git status --short`, the staged file list, and a diff of every target before editing.
- Never reset or overwrite unrelated hunks. Commit only exact planned hunks through an alternate Git index.
- Do not touch RMP Core, PlanningCoordinator, Engine, persistence ownership, or M1–M6 Frozen modules.

### Task 1: Lock the exact overlay contract with failing tests

**Files:**
- Create: `app/action-character-exact-shoe-overlays.test.ts`
- Modify: `app/action-character-shoes-live-switching.test.ts`
- Modify: `app/character-appearance-layer-alignment.test.ts`
- Test: the same three files

- [ ] **Step 1: Record the current workspace state**

Run:

```bash
git status --short
git diff --cached --name-only > /tmp/exact-shoe-staged-before.txt
git diff -- \
  app/action-character-shoes-live-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift \
  mylifeos/mylifeos/Views/CharacterWardrobeRig.swift \
  mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift
```

Expected: the repository is dirty; the command is diagnostic and must not alter it.

- [ ] **Step 2: Replace proxy expectations with direct mapping and state isolation**

In `app/action-character-shoes-live-switching.test.ts`, replace `shoeOverlayAssets` with:

```ts
const shoeOverlayAssets = {
  "1cb6": "wear_shoes_1cb6",
  "3079": "wear_shoes_3079",
  a3a: "wear_shoes_a3a",
  cc04: "wear_shoes_cc04",
  d6fb: "wear_shoes_d6fb",
} as const;

const obsoleteProxyAssets = [
  "wear_shoes_17_br",
  "wear_shoes_15_b",
  "wear_shoes_13_b",
  "wear_shoes_08_br",
  "wear_shoes_18_m",
];
```

Replace the proxy-rendering assertion with:

```ts
for (const [selection, overlay] of Object.entries(shoeOverlayAssets)) {
  expect(catalogSource).toContain(`case "${selection}": "${overlay}"`);
}
for (const proxy of obsoleteProxyAssets) {
  expect(catalogSource).not.toContain(`: "${proxy}"`);
}
expect(modalSource).toContain(
  "draftSelection[selectedCategory] = item.assetName",
);
expect(modalSource).not.toContain("draftSelection.top =");
expect(modalSource).not.toContain("draftSelection.pants =");
expect(catalogSource).toContain(
  'print("[CharacterAppearance] Missing shoe overlay: \\(assetName)")',
);
```

Delete the old test that validates only the five proxy overlays. Exact pixel coverage moves to the new focused test in Step 3.

- [ ] **Step 3: Add the generated-pixel contract test**

Create `app/action-character-exact-shoe-overlays.test.ts` with:

```ts
import { existsSync, readFileSync } from "node:fs";
import sharp from "sharp";
import { describe, expect, it } from "vitest";

const assetRoot = "mylifeos/mylifeos/Assets.xcassets";
const rigSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterWardrobeRig.swift",
  "utf8",
);

const shoes = {
  "1cb6": { cutoff: 1280, previewY: 695 },
  "3079": { cutoff: 1320, previewY: 716 },
  a3a: { cutoff: 1235, previewY: 671 },
  cc04: { cutoff: 1225, previewY: 666 },
  d6fb: { cutoff: 1345, previewY: 729 },
} as const;

function imagePath(asset: string) {
  const imageSet = `${assetRoot}/${asset}.imageset`;
  const contents = JSON.parse(readFileSync(`${imageSet}/Contents.json`, "utf8"));
  const filename = contents.images.find(
    (image: { filename?: string }) => image.filename,
  )?.filename;
  if (!filename) throw new Error(`${asset} has no image filename`);
  return `${imageSet}/${filename}`;
}

describe("exact shoe overlays", () => {
  it("copies every source pixel from its cutoff onto a transparent fixed canvas", async () => {
    for (const [sourceAsset, config] of Object.entries(shoes)) {
      const overlayAsset = `wear_shoes_${sourceAsset}`;
      const overlayPath = imagePath(overlayAsset);
      expect(existsSync(overlayPath), overlayPath).toBe(true);

      const metadata = await sharp(overlayPath).metadata();
      expect(metadata.format).toBe("png");
      expect(metadata.width).toBe(1024);
      expect(metadata.height).toBe(1536);
      expect(metadata.hasAlpha).toBe(true);

      const source = await sharp(imagePath(sourceAsset))
        .ensureAlpha()
        .raw()
        .toBuffer({ resolveWithObject: true });
      const overlay = await sharp(overlayPath)
        .ensureAlpha()
        .raw()
        .toBuffer({ resolveWithObject: true });

      expect(overlay.info.width).toBe(1024);
      expect(overlay.info.height).toBe(1536);
      expect(overlay.info.channels).toBe(4);

      const transparentBytes = config.cutoff * overlay.info.width * 4;
      for (let index = 3; index < transparentBytes; index += 4) {
        expect(overlay.data[index]).toBe(0);
      }
      expect(
        overlay.data.subarray(transparentBytes).equals(
          source.data.subarray(transparentBytes),
        ),
        sourceAsset,
      ).toBe(true);
    }
  });

  it("defines one source and preview cutoff for every approved shoe", () => {
    for (const [asset, config] of Object.entries(shoes)) {
      expect(rigSource).toContain(
        `case "${asset}": ShoeConfiguration(sourceCutoffY: ${config.cutoff}, previewCutoutY: ${config.previewY})`,
      );
    }
  });
});
```

- [ ] **Step 4: Replace legacy rig expectations**

In `app/character-appearance-layer-alignment.test.ts`, remove assertions for:

```ts
"static let legacyShoesScaleX: CGFloat = 1.28"
"static let legacyShoesScaleY: CGFloat = 0.70"
"static let legacyShoesOffsetY: CGFloat = -52"
"static let baseFootCutout = CGRect(x: 140, y: 710, width: 260, height: 100)"
```

Add:

```ts
expect(rigSource).not.toContain("legacyShoesScaleX");
expect(rigSource).not.toContain("legacyShoesScaleY");
expect(rigSource).not.toContain("legacyShoesOffsetY");
expect(rigSource).toContain("static func baseFootCutout(for shoeAsset: String) -> CGRect");
expect(previewSource).toContain(
  "CharacterWardrobeRig.baseFootCutout(for: selection.shoes)",
);
```

- [ ] **Step 5: Run the focused tests and verify RED**

Run:

```bash
pnpm exec vitest run \
  app/action-character-exact-shoe-overlays.test.ts \
  app/action-character-shoes-live-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts
```

Expected: FAIL because `wear_shoes_1cb6` and the other exact overlays do not exist, the catalog still maps to proxies, and the rig still exposes the legacy shoe transform.

- [ ] **Step 6: Commit the failing contract only**

Use an alternate index containing only the three test files, then commit:

```bash
git commit -m "test: require exact shoe material switching"
```

Expected: the commit contains only the planned tests; the pre-existing real index is unchanged.

### Task 2: Generate exact fixed-canvas shoe layers

**Files:**
- Create: `scripts/generate-exact-shoe-overlays.mjs`
- Create: five `wear_shoes_<ID>.imageset` directories listed in the file map
- Test: `app/action-character-exact-shoe-overlays.test.ts`

- [ ] **Step 1: Add the deterministic extraction script**

Create `scripts/generate-exact-shoe-overlays.mjs` with:

```js
import { mkdir, readFile, writeFile } from "node:fs/promises";
import path from "node:path";
import sharp from "sharp";

const assetRoot = "mylifeos/mylifeos/Assets.xcassets";
const canvas = { width: 1024, height: 1536 };
const cutoffs = {
  "1cb6": 1280,
  "3079": 1320,
  a3a: 1235,
  cc04: 1225,
  d6fb: 1345,
};

async function sourcePath(asset) {
  const imageSet = path.join(assetRoot, `${asset}.imageset`);
  const contents = JSON.parse(
    await readFile(path.join(imageSet, "Contents.json"), "utf8"),
  );
  const filename = contents.images.find((image) => image.filename)?.filename;
  if (!filename) throw new Error(`${asset} has no source filename`);
  return path.join(imageSet, filename);
}

for (const [asset, cutoff] of Object.entries(cutoffs)) {
  const input = await sourcePath(asset);
  const metadata = await sharp(input).metadata();
  if (metadata.width !== canvas.width || metadata.height !== canvas.height) {
    throw new Error(`${asset} must be 1024x1536`);
  }

  const source = await sharp(input)
    .ensureAlpha()
    .raw()
    .toBuffer({ resolveWithObject: true });
  const outputPixels = Buffer.alloc(canvas.width * canvas.height * 4);
  const firstCopiedByte = cutoff * canvas.width * 4;
  source.data.copy(
    outputPixels,
    firstCopiedByte,
    firstCopiedByte,
  );
  const outputAsset = `wear_shoes_${asset}`;
  const outputDir = path.join(assetRoot, `${outputAsset}.imageset`);
  const outputFile = `${outputAsset}.png`;
  await mkdir(outputDir, { recursive: true });
  await sharp(outputPixels, {
    raw: {
      ...canvas,
      channels: 4,
    },
  })
    .png()
    .toFile(path.join(outputDir, outputFile));
  await writeFile(
    path.join(outputDir, "Contents.json"),
    `${JSON.stringify({
      images: [
        { filename: outputFile, idiom: "universal", scale: "1x" },
        { idiom: "universal", scale: "2x" },
        { idiom: "universal", scale: "3x" },
      ],
      info: { author: "xcode", version: 1 },
    }, null, 2)}\n`,
  );
}

console.log("Generated 5 exact shoe overlays.");
```

- [ ] **Step 2: Generate the five imagesets**

Run:

```bash
node scripts/generate-exact-shoe-overlays.mjs
```

Expected: `Generated 5 exact shoe overlays.` and five new `wear_shoes_<ID>.imageset` directories.

- [ ] **Step 3: Run the pixel test**

Run:

```bash
pnpm exec vitest run app/action-character-exact-shoe-overlays.test.ts
```

Expected: the pixel-copy test passes; the rig-configuration test remains RED until Task 3.

- [ ] **Step 4: Verify deterministic output**

Run:

```bash
shasum -a 256 mylifeos/mylifeos/Assets.xcassets/wear_shoes_*.imageset/*.png > /tmp/exact-shoes-before.sha
node scripts/generate-exact-shoe-overlays.mjs
shasum -a 256 mylifeos/mylifeos/Assets.xcassets/wear_shoes_*.imageset/*.png > /tmp/exact-shoes-after.sha
diff -u /tmp/exact-shoes-before.sha /tmp/exact-shoes-after.sha
```

Expected: `diff` produces no output.

- [ ] **Step 5: Commit the generator and generated assets**

Use an alternate index containing only the script and the five new imagesets, then commit:

```bash
git commit -m "feat: add exact shoe overlay assets"
```

### Task 3: Render the selected exact shoe without changing top or pants

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`
- Modify: `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`
- Verify only: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`
- Modify: `scripts/test-character-appearance-selection-store.swift`
- Test: all three focused test files

- [ ] **Step 1: Add the per-shoe rig configuration**

In `CharacterWardrobeRig.swift`, delete `legacyShoesScaleX`, `legacyShoesScaleY`, `legacyShoesOffsetY`, and the fixed `baseFootCutout`. Add:

```swift
struct ShoeConfiguration: Equatable {
    let sourceCutoffY: Int
    let previewCutoutY: CGFloat
}

static func shoeConfiguration(for assetName: String) -> ShoeConfiguration {
    switch assetName {
    case "1cb6": ShoeConfiguration(sourceCutoffY: 1280, previewCutoutY: 695)
    case "3079": ShoeConfiguration(sourceCutoffY: 1320, previewCutoutY: 716)
    case "a3a": ShoeConfiguration(sourceCutoffY: 1235, previewCutoutY: 671)
    case "cc04": ShoeConfiguration(sourceCutoffY: 1225, previewCutoutY: 666)
    case "d6fb": ShoeConfiguration(sourceCutoffY: 1345, previewCutoutY: 729)
    default: ShoeConfiguration(sourceCutoffY: 1280, previewCutoutY: 695)
    }
}

static func baseFootCutout(for shoeAsset: String) -> CGRect {
    let top = shoeConfiguration(for: shoeAsset).previewCutoutY
    return CGRect(
        x: 140,
        y: top,
        width: 260,
        height: previewViewport.height - top
    )
}
```

The default preserves compatibility with an invalid or legacy saved ID without substituting another visible shoe asset.

- [ ] **Step 2: Map every new shoe directly to its generated layer**

In `CharacterAppearanceCategory.wearableAssetName(for:)`, replace the `.shoes` switch with:

```swift
case .shoes:
    switch assetName {
    case "1cb6": "wear_shoes_1cb6"
    case "3079": "wear_shoes_3079"
    case "a3a": "wear_shoes_a3a"
    case "cc04": "wear_shoes_cc04"
    case "d6fb": "wear_shoes_d6fb"
    default: "wear_shoes_\(assetName)"
    }
```

Do not change the existing `.top`, `.hair`, pants, accessory, or back mappings.

In `CharacterAppearancePreview.wearableImage(for:)`, resolve the name once and emit a diagnostic without replacing the missing shoe with a different shoe:

```swift
// Add beside the existing Foundation and SwiftUI imports.
import UIKit

private func wearableImage(for category: CharacterAppearanceCategory) -> Image {
    let assetName = category.wearableAssetName(for: selection[category])
    if category == .shoes, UIImage(named: assetName) == nil {
        print("[CharacterAppearance] Missing shoe overlay: \(assetName)")
    }
    return Image(assetName)
}
```

The base layer renders independently, so a missing overlay leaves the character usable. The default `wear_shoes_\(assetName)` mapping also preserves existing stored legacy shoe IDs whose same-ID overlays remain in the asset catalog.

- [ ] **Step 3: Remove the legacy shoe deformation and use the selected cutout**

In `CharacterAppearancePreview.fixedLayer`, replace:

```swift
case .shoes:
    base
        .scaleEffect(
            x: CharacterWardrobeRig.legacyShoesScaleX,
            y: CharacterWardrobeRig.legacyShoesScaleY,
            anchor: .bottom
        )
        .offset(y: CharacterWardrobeRig.legacyShoesOffsetY)
```

with:

```swift
case .shoes:
    base
```

In `baseWithoutFeetMask`, replace the fixed rectangle with:

```swift
path.addRect(
    CharacterWardrobeRig.baseFootCutout(for: selection.shoes)
)
```

Do not alter `layerOrder`; `.top`, `.pants`, and `.shoes` remain independent layers in their existing order.

- [ ] **Step 4: Keep the generic card tap and align shoe thumbnails**

Verify `CharacterAppearanceModalReplica.hairCard` still contains exactly:

```swift
draftSelection[selectedCategory] = item.assetName
```

It must not assign `draftSelection.top` or `draftSelection.pants`.

Keep the existing `.pants, .shoes` thumbnail branch pointing through `selectedCategory.wearableAssetName(for:)`, including the established shoe crop:

```swift
let scale: CGFloat = selectedCategory == .pants ? 1.6 : 1.8
let offsetY: CGFloat = selectedCategory == .pants ? -45 : -220
```

Because the mapping now returns `wear_shoes_<ID>`, the card and preview consume the same generated layer. Do not change the card button, its hit-testing modifiers, crop, or other categories.

- [ ] **Step 5: Add behavior-level shoe independence coverage**

Before the final `print` in `scripts/test-character-appearance-selection-store.swift`, add:

```swift
var shoeSelection = CharacterAppearanceSelectionStore.selectedSelection(
    in: customDefaults
)
shoeSelection.top = "f2a3"
shoeSelection.pants = "96a6"
for shoeID in ["1cb6", "3079", "a3a", "cc04", "d6fb"] {
    shoeSelection.shoes = shoeID
    require(shoeSelection.top == "f2a3", "shoe change preserves top for \(shoeID)")
    require(shoeSelection.pants == "96a6", "shoe change preserves pants for \(shoeID)")
    require(
        CharacterAppearanceSelectionStore.save(shoeSelection, in: customDefaults),
        "saves shoe ID \(shoeID)"
    )
    let reloaded = CharacterAppearanceSelectionStore.selectedSelection(in: customDefaults)
    require(reloaded.shoes == shoeID, "reloads shoe ID \(shoeID)")
    require(reloaded.top == "f2a3", "reloaded shoe preserves top for \(shoeID)")
    require(reloaded.pants == "96a6", "reloaded shoe preserves pants for \(shoeID)")
}
```

- [ ] **Step 6: Run focused tests and verify GREEN**

Run:

```bash
pnpm exec vitest run \
  app/action-character-exact-shoe-overlays.test.ts \
  app/action-character-shoes-live-switching.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  app/action-character-appearance-modal.test.ts
```

Expected: all focused tests pass. Also run `./scripts/run-character-appearance-selection-store-test.sh`; expected output includes `PASS CharacterAppearanceSelectionStore`.

- [ ] **Step 7: Commit only the rendering hunks**

Use an alternate index and include only the planned rig, catalog, and optional thumbnail hunks. Commit:

```bash
git commit -m "fix: switch exact shoe layers independently"
```

### Task 4: Verify interactions, pixels, layout, and iOS build

**Files:**
- Verify only: all files from Tasks 1–3

- [ ] **Step 1: Run all appearance regressions**

Run:

```bash
pnpm exec vitest run \
  app/action-character-appearance-modal.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/action-character-shoes-live-switching.test.ts \
  app/action-character-exact-shoe-overlays.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  app/character-appearance-clothing-only-thumbnails.test.ts \
  app/character-integrated-head-and-shoe-fit.test.ts
```

Expected: all listed tests pass.

- [ ] **Step 2: Run the Swift selection-store regression**

Run the repository wrapper:

```bash
./scripts/run-character-appearance-selection-store-test.sh
```

Expected: every assertion passes, including top and pants preservation after shoe selection and persistence reload.

- [ ] **Step 3: Build iOS Debug**

Run:

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Perform in-app visual verification**

Open the current local app, enter the character appearance modal, select the shoe category, and capture one screenshot after each card tap. For every screenshot verify:

- the selected card border moves to the tapped ID;
- the preview shoe matches the card and source material;
- no base toes or transparent gap are visible;
- high boot pixels are not clipped;
- top and pants remain pixel-identical across all five screenshots;
- shoe cards, Save, and Close remain clickable.

If one shoe needs adjustment, change only its `previewCutoutY`; never scale or stretch the overlay.

- [ ] **Step 5: Check scope, whitespace, and real-index preservation**

Run:

```bash
git diff --check
git diff --cached --name-only > /tmp/exact-shoe-staged-after.txt
diff -u /tmp/exact-shoe-staged-before.txt /tmp/exact-shoe-staged-after.txt
git status --short
git log -4 --oneline
```

Expected: no whitespace error; the real staged file list is unchanged; commits contain only planned files/hunks. Report any unrelated concurrent changes without modifying them.
