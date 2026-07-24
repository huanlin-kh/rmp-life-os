# Character Pants Live Switching Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the pants catalog with the six approved assets and make every pants-card tap immediately redraw only the pants layer while the selected top, shoes, and other appearance fields remain unchanged.

**Architecture:** Keep `CharacterAppearanceSelection`, the category subscript, `CharacterAppearancePreview`, and `CharacterAppearanceSelectionStore` as the only state/render/persistence path. Derive six fixed-canvas transparent `wear_pants_*` layers from the supplied full-character PNGs, register only their IDs in the pants catalog, and rely on the existing category-indexed tap handler to mutate `draftSelection.pants` without touching sibling fields.

**Tech Stack:** Swift 5 / SwiftUI / UIKit, Xcode asset catalogs, UserDefaults, TypeScript, Vitest, Sharp, Xcode command-line build tools, built-in image generation/editing.

---

## Scope and file map

- Create `app/action-character-pants-live-switching.test.ts`: focused catalog, draft-state isolation, wearable mapping, and PNG-boundary contract.
- Modify `app/action-character-appearance-switching.test.ts`: replace the five legacy pants IDs and update the total catalog count from 32 to 33.
- Modify `app/character-appearance-layer-alignment.test.ts`: replace the legacy pants list and update the fixed-canvas resource count to 33.
- Modify `scripts/test-character-appearance-selection-store.swift`: cover valid new pants persistence plus legacy/unknown fallback without changing other fields.
- Create six `mylifeos/mylifeos/Assets.xcassets/wear_pants_<id>.imageset/` directories containing a fixed `1024×1536` alpha PNG and `Contents.json`.
- Modify `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`: change only the pants default and the six pants catalog rows.
- Inspect, but do not modify, `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`: its existing category subscript tap is the live-preview entry point.
- Do not modify `CharacterInfoModalReplica.swift`, M1–M6 RMP code, the original six source imagesets, any top/shoe catalog, layer order, preview geometry, combat stats, or unlock behavior.

## Workspace safety

The official repository contains unrelated user changes. Before every commit, run `git status --short` and use `git commit --only -- <exact files>` so no unrelated work is staged or committed. The target catalog, modal, focused tests, and persistence test were clean when this plan was written. If any target gains an unexpected concurrent diff, stop and reconcile that file before editing it.

### Task 1: Lock the pants behavior with failing tests

**Files:**
- Create: `app/action-character-pants-live-switching.test.ts`
- Modify: `app/action-character-appearance-switching.test.ts:27-51`
- Modify: `app/character-appearance-layer-alignment.test.ts:15-22,134-162`
- Modify: `scripts/test-character-appearance-selection-store.swift:31-70`

- [ ] **Step 1: Create the focused TypeScript contract test**

Create `app/action-character-pants-live-switching.test.ts` with this complete content:

```ts
import { existsSync, readFileSync } from "node:fs";
import sharp from "sharp";
import { describe, expect, it } from "vitest";

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const modalPath = "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const assetsRoot = "mylifeos/mylifeos/Assets.xcassets";
const catalogSource = readFileSync(catalogPath, "utf8");
const modalSource = readFileSync(modalPath, "utf8");

const pants = [
  ["1fc4", "棕色束带工装裤"],
  ["5e33", "深青工具工装裤"],
  ["96a6", "棕色格纹工装裤"],
  ["262b", "紫晶暗影工装裤"],
  ["833", "棕色工具工装裤"],
  ["f93ff", "米色束带工装裤"],
] as const;
const legacyPants = ["3cd4", "9c1f", "af2c", "ec5e", "f146"];

function pantsCatalogSource() {
  const match = catalogSource.match(/\.pants:\s*\[([\s\S]*?)\],\s*\.shoes:/);
  return match?.[1] ?? "";
}

describe("character pants live switching", () => {
  it("registers exactly the six approved pants in the approved order", () => {
    const source = pantsCatalogSource();
    const rows = [...source.matchAll(/item\("([^"]+)",\s*"([^"]+)"\)/g)].map(
      ([, id, title]) => [id, title],
    );
    expect(rows).toEqual(pants);
    for (const legacy of legacyPants) expect(source).not.toContain(`"${legacy}"`);
    expect(catalogSource).toContain('var pants = "1fc4"');
  });

  it("uses the shared category subscript so a pants tap cannot reset top or shoes", () => {
    expect(modalSource).toContain("draftSelection[selectedCategory] = item.assetName");
    expect(modalSource).toContain("draftSelection[selectedCategory] == item.assetName");
    expect(modalSource).not.toMatch(/draftSelection\.(top|shoes|hair|accessory|back)\s*=/);
    expect(catalogSource).toContain('case .pants: "pants"');
    expect(catalogSource).toContain('"wear_\\(assetPrefix)_\\(assetName)"');
  });

  it("ships six transparent fixed-canvas pants-only layers", async () => {
    for (const [id] of pants) {
      const imageSetPath = `${assetsRoot}/wear_pants_${id}.imageset`;
      const contentsPath = `${imageSetPath}/Contents.json`;
      expect(existsSync(contentsPath), contentsPath).toBe(true);
      const contents = JSON.parse(readFileSync(contentsPath, "utf8"));
      const filename = contents.images.find((image: { filename?: string }) => image.filename)?.filename;
      const imagePath = `${imageSetPath}/${filename}`;
      expect(existsSync(imagePath), imagePath).toBe(true);

      const image = sharp(imagePath).ensureAlpha();
      const metadata = await image.metadata();
      expect.soft(metadata.format, id).toBe("png");
      expect.soft(metadata.width, id).toBe(1024);
      expect.soft(metadata.height, id).toBe(1536);
      expect.soft(metadata.hasAlpha, id).toBe(true);

      const { data, info } = await image.raw().toBuffer({ resolveWithObject: true });
      const alphaAt = (x: number, y: number) => data[(y * info.width + x) * info.channels + 3];
      for (const [x, y] of [[0, 0], [1023, 0], [0, 1535], [1023, 1535]]) {
        expect.soft(alphaAt(x, y), `${id} corner ${x},${y}`).toBe(0);
      }

      let minY = info.height;
      let maxY = -1;
      let opaquePixels = 0;
      for (let y = 0; y < info.height; y += 1) {
        for (let x = 0; x < info.width; x += 1) {
          if (alphaAt(x, y) === 0) continue;
          minY = Math.min(minY, y);
          maxY = Math.max(maxY, y);
          opaquePixels += 1;
        }
      }
      expect.soft(minY, `${id} has no head/top pixels`).toBeGreaterThanOrEqual(560);
      expect.soft(maxY, `${id} has no shoe pixels`).toBeLessThanOrEqual(1130);
      expect.soft(opaquePixels, `${id} contains a visible pants layer`).toBeGreaterThan(40_000);
    }
  });
});
```

- [ ] **Step 2: Update the existing catalog and fixed-canvas expectations**

In `app/action-character-appearance-switching.test.ts`, replace the pants entry and count assertion with:

```ts
  "裤子": ["1fc4", "5e33", "96a6", "262b", "833", "f93ff"],
```

```ts
  it("registers all 33 items across the six switchable categories", () => {
    expect(catalogSource).toContain("enum CharacterAppearanceCategory");
    expect(catalogSource).toContain("struct CharacterAppearanceCatalog");
    expect(Object.values(categoryAssets).flat()).toHaveLength(33);
```

Keep the remainder of that test unchanged. In `app/character-appearance-layer-alignment.test.ts`, replace the pants list with:

```ts
  pants: ["1fc4", "5e33", "96a6", "262b", "833", "f93ff"],
```

Rename the resource test and update its count:

```ts
  it("keeps all 33 wearable PNGs on the fixed transparent source canvas", async () => {
```

```ts
    expect(entries).toHaveLength(33);
```

- [ ] **Step 3: Update the executable persistence test**

In `scripts/test-character-appearance-selection-store.swift`, change the valid selection to:

```swift
        selection.pants = "5e33"
```

Immediately before `print("PASS CharacterAppearanceSelectionStore")`, add:

```swift
        for pantsID in ["1fc4", "5e33", "96a6", "262b", "833", "f93ff"] {
            var candidate = selection
            candidate.pants = pantsID
            require(
                CharacterAppearanceSelectionStore.save(candidate, in: customDefaults),
                "saves new pants ID \(pantsID)"
            )
            let reloaded = CharacterAppearanceSelectionStore.selectedSelection(in: customDefaults)
            require(reloaded.pants == pantsID, "reloads new pants ID \(pantsID)")
            require(reloaded.top == selection.top, "pants save preserves the top")
            require(reloaded.shoes == selection.shoes, "pants save preserves the shoes")
        }

        customDefaults.set("9c1f", forKey: "character_appearance_v1_裤子")
        let legacyFallback = CharacterAppearanceSelectionStore.selectedSelection(in: customDefaults)
        require(legacyFallback.pants == "1fc4", "legacy pants fall back to the new default")
        require(legacyFallback.top == selection.top, "legacy pants fallback preserves the top")
        require(legacyFallback.shoes == selection.shoes, "legacy pants fallback preserves the shoes")

        customDefaults.set("missing", forKey: "character_appearance_v1_裤子")
        let unknownFallback = CharacterAppearanceSelectionStore.selectedSelection(in: customDefaults)
        require(unknownFallback.pants == "1fc4", "unknown pants fall back to the new default")
        require(unknownFallback.top == selection.top, "unknown pants fallback preserves the top")
        require(unknownFallback.shoes == selection.shoes, "unknown pants fallback preserves the shoes")
```

- [ ] **Step 4: Run the tests and verify the red phase**

Run:

```bash
npm test -- app/action-character-pants-live-switching.test.ts app/action-character-appearance-switching.test.ts app/character-appearance-layer-alignment.test.ts
./scripts/run-character-appearance-selection-store-test.sh
```

Expected: Vitest fails because the six `wear_pants_*` imagesets do not exist and the catalog still contains the five legacy IDs; the Swift runner fails because `5e33` is not yet a valid pants item. No failure may come from a TypeScript syntax error or missing dependency.

- [ ] **Step 5: Commit only the test contract**

```bash
git status --short
git add -- app/action-character-pants-live-switching.test.ts
git commit --only -- \
  app/action-character-pants-live-switching.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  scripts/test-character-appearance-selection-store.swift \
  -m "test: define pants live switching contract"
```

### Task 2: Derive the six fixed-canvas transparent pants layers

**Files:**
- Read only: `mylifeos/mylifeos/Assets.xcassets/{1fc4,5e33,96a6,262b,833,f93ff}.imageset/*`
- Create: `mylifeos/mylifeos/Assets.xcassets/wear_pants_{1fc4,5e33,96a6,262b,833,f93ff}.imageset/Contents.json`
- Create: `mylifeos/mylifeos/Assets.xcassets/wear_pants_{1fc4,5e33,96a6,262b,833,f93ff}.imageset/wear_pants_<id>.png`

- [ ] **Step 1: Inspect every edit target at original resolution**

Use `view_image(detail: "original")` once for each of these six source PNGs before editing:

```text
mylifeos/mylifeos/Assets.xcassets/1fc4.imageset/已移除背景的1fc427ebdd5ce322711cf4fe9f4128e7.png
mylifeos/mylifeos/Assets.xcassets/5e33.imageset/已移除背景的5e333903512a494767e7efa79bf47e3c.png
mylifeos/mylifeos/Assets.xcassets/96a6.imageset/已移除背景的96a6fb8a114abe29488104b55eb431cb.png
mylifeos/mylifeos/Assets.xcassets/262b.imageset/已移除背景的262baae746247d45138865f25f182e3a.png
mylifeos/mylifeos/Assets.xcassets/833.imageset/已移除背景的833f9f394734c6d3a41fb9712e127553.png
mylifeos/mylifeos/Assets.xcassets/f93ff.imageset/已移除背景的f93ff3d779496f7321e05c66f9db4bd8.png
```

Record the visual waist and cuff boundaries for each source. Do not edit or rename the originals.

- [ ] **Step 2: Edit `1fc4`, `5e33`, and `96a6` separately with the built-in image tool**

Make one built-in `imagegen` edit call per source. Use the matching source as the sole edit target and use these exact prompts:

```text
Use case: precise-object-edit
Asset type: fixed-canvas 2D game wardrobe pants layer
Primary request: From the supplied 1fc4 full-character image, keep only the brown belted cargo pants, their belt, pockets, straps, and pants-attached tools or ornaments. Remove the head, hair, face, neck, shirt, jacket, arms, hands, exposed skin, bare legs, socks, and shoes.
Composition/framing: Preserve the original 1024×1536 canvas, exact pixel coordinates, scale, waist position, and trouser-cuff position; do not crop, translate, recenter, redraw, or resize the pants.
Scene/backdrop: perfectly flat solid #00ff00 chroma-key background for later removal.
Constraints: opaque pants object only; crisp original silhouette; no cast shadow; no contact shadow; no text; no watermark; do not use #00ff00 in the pants.
Avoid: any head, upper-body, hand, skin, leg, sock, or footwear pixels; invented details; green spill.
```

```text
Use case: precise-object-edit
Asset type: fixed-canvas 2D game wardrobe pants layer
Primary request: From the supplied 5e33 full-character image, keep only the dark teal tool cargo pants, their belt, pockets, straps, and pants-attached tools or ornaments. Remove the head, hair, face, neck, shirt, jacket, arms, hands, exposed skin, bare legs, socks, and shoes.
Composition/framing: Preserve the original 1024×1536 canvas, exact pixel coordinates, scale, waist position, and trouser-cuff position; do not crop, translate, recenter, redraw, or resize the pants.
Scene/backdrop: perfectly flat solid #00ff00 chroma-key background for later removal.
Constraints: opaque pants object only; crisp original silhouette; no cast shadow; no contact shadow; no text; no watermark; do not use #00ff00 in the pants.
Avoid: any head, upper-body, hand, skin, leg, sock, or footwear pixels; invented details; green spill.
```

```text
Use case: precise-object-edit
Asset type: fixed-canvas 2D game wardrobe pants layer
Primary request: From the supplied 96a6 full-character image, keep only the brown plaid cargo pants, their belt, pockets, straps, and pants-attached tools or ornaments. Remove the head, hair, face, neck, shirt, jacket, arms, hands, exposed skin, bare legs, socks, and shoes.
Composition/framing: Preserve the original 1024×1536 canvas, exact pixel coordinates, scale, waist position, and trouser-cuff position; do not crop, translate, recenter, redraw, or resize the pants.
Scene/backdrop: perfectly flat solid #00ff00 chroma-key background for later removal.
Constraints: opaque pants object only; crisp original silhouette; no cast shadow; no contact shadow; no text; no watermark; do not use #00ff00 in the pants.
Avoid: any head, upper-body, hand, skin, leg, sock, or footwear pixels; invented details; green spill.
```

- [ ] **Step 3: Edit `262b`, `833`, and `f93ff` separately with the built-in image tool**

Again use one call and the matching sole source per prompt:

```text
Use case: precise-object-edit
Asset type: fixed-canvas 2D game wardrobe pants layer
Primary request: From the supplied 262b full-character image, keep only the purple crystal shadow cargo pants, their belt, pockets, straps, and pants-attached tools or ornaments. Remove the head, hair, face, neck, shirt, jacket, arms, hands, exposed skin, bare legs, socks, and shoes.
Composition/framing: Preserve the original 1024×1536 canvas, exact pixel coordinates, scale, waist position, and trouser-cuff position; do not crop, translate, recenter, redraw, or resize the pants.
Scene/backdrop: perfectly flat solid #00ff00 chroma-key background for later removal.
Constraints: opaque pants object only; crisp original silhouette; no cast shadow; no contact shadow; no text; no watermark; do not use #00ff00 in the pants.
Avoid: any head, upper-body, hand, skin, leg, sock, or footwear pixels; invented details; green spill.
```

```text
Use case: precise-object-edit
Asset type: fixed-canvas 2D game wardrobe pants layer
Primary request: From the supplied 833 full-character image, keep only the brown tool cargo pants, their belt, pockets, straps, and pants-attached tools or ornaments. Remove the head, hair, face, neck, shirt, jacket, arms, hands, exposed skin, bare legs, socks, and shoes.
Composition/framing: Preserve the original 1024×1536 canvas, exact pixel coordinates, scale, waist position, and trouser-cuff position; do not crop, translate, recenter, redraw, or resize the pants.
Scene/backdrop: perfectly flat solid #00ff00 chroma-key background for later removal.
Constraints: opaque pants object only; crisp original silhouette; no cast shadow; no contact shadow; no text; no watermark; do not use #00ff00 in the pants.
Avoid: any head, upper-body, hand, skin, leg, sock, or footwear pixels; invented details; green spill.
```

```text
Use case: precise-object-edit
Asset type: fixed-canvas 2D game wardrobe pants layer
Primary request: From the supplied f93ff full-character image, keep only the beige belted cargo pants, their belt, pockets, straps, and pants-attached tools or ornaments. Remove the head, hair, face, neck, shirt, jacket, arms, hands, exposed skin, bare legs, socks, and shoes.
Composition/framing: Preserve the original 1024×1536 canvas, exact pixel coordinates, scale, waist position, and trouser-cuff position; do not crop, translate, recenter, redraw, or resize the pants.
Scene/backdrop: perfectly flat solid #00ff00 chroma-key background for later removal.
Constraints: opaque pants object only; crisp original silhouette; no cast shadow; no contact shadow; no text; no watermark; do not use #00ff00 in the pants.
Avoid: any head, upper-body, hand, skin, leg, sock, or footwear pixels; invented details; green spill.
```

- [ ] **Step 4: Remove the chroma key and create the six imagesets**

For each selected built-in output, copy it from the returned `$CODEX_HOME/generated_images/...` path into `tmp/imagegen/pants-<id>-key.png`. Run the installed helper once per asset:

```bash
python "${CODEX_HOME:-$HOME/.codex}/skills/.system/imagegen/scripts/remove_chroma_key.py" --input tmp/imagegen/pants-1fc4-key.png --out tmp/imagegen/wear_pants_1fc4.png --auto-key border --soft-matte --transparent-threshold 12 --opaque-threshold 220 --despill
python "${CODEX_HOME:-$HOME/.codex}/skills/.system/imagegen/scripts/remove_chroma_key.py" --input tmp/imagegen/pants-5e33-key.png --out tmp/imagegen/wear_pants_5e33.png --auto-key border --soft-matte --transparent-threshold 12 --opaque-threshold 220 --despill
python "${CODEX_HOME:-$HOME/.codex}/skills/.system/imagegen/scripts/remove_chroma_key.py" --input tmp/imagegen/pants-96a6-key.png --out tmp/imagegen/wear_pants_96a6.png --auto-key border --soft-matte --transparent-threshold 12 --opaque-threshold 220 --despill
python "${CODEX_HOME:-$HOME/.codex}/skills/.system/imagegen/scripts/remove_chroma_key.py" --input tmp/imagegen/pants-262b-key.png --out tmp/imagegen/wear_pants_262b.png --auto-key border --soft-matte --transparent-threshold 12 --opaque-threshold 220 --despill
python "${CODEX_HOME:-$HOME/.codex}/skills/.system/imagegen/scripts/remove_chroma_key.py" --input tmp/imagegen/pants-833-key.png --out tmp/imagegen/wear_pants_833.png --auto-key border --soft-matte --transparent-threshold 12 --opaque-threshold 220 --despill
python "${CODEX_HOME:-$HOME/.codex}/skills/.system/imagegen/scripts/remove_chroma_key.py" --input tmp/imagegen/pants-f93ff-key.png --out tmp/imagegen/wear_pants_f93ff.png --auto-key border --soft-matte --transparent-threshold 12 --opaque-threshold 220 --despill
```

Create each imageset directory, move its final PNG into it, and use `apply_patch` with this exact patch to add all six manifests:

```diff
*** Begin Patch
*** Add File: mylifeos/mylifeos/Assets.xcassets/wear_pants_1fc4.imageset/Contents.json
+{"images":[{"filename":"wear_pants_1fc4.png","idiom":"universal","scale":"1x"},{"idiom":"universal","scale":"2x"},{"idiom":"universal","scale":"3x"}],"info":{"author":"xcode","version":1}}
*** Add File: mylifeos/mylifeos/Assets.xcassets/wear_pants_5e33.imageset/Contents.json
+{"images":[{"filename":"wear_pants_5e33.png","idiom":"universal","scale":"1x"},{"idiom":"universal","scale":"2x"},{"idiom":"universal","scale":"3x"}],"info":{"author":"xcode","version":1}}
*** Add File: mylifeos/mylifeos/Assets.xcassets/wear_pants_96a6.imageset/Contents.json
+{"images":[{"filename":"wear_pants_96a6.png","idiom":"universal","scale":"1x"},{"idiom":"universal","scale":"2x"},{"idiom":"universal","scale":"3x"}],"info":{"author":"xcode","version":1}}
*** Add File: mylifeos/mylifeos/Assets.xcassets/wear_pants_262b.imageset/Contents.json
+{"images":[{"filename":"wear_pants_262b.png","idiom":"universal","scale":"1x"},{"idiom":"universal","scale":"2x"},{"idiom":"universal","scale":"3x"}],"info":{"author":"xcode","version":1}}
*** Add File: mylifeos/mylifeos/Assets.xcassets/wear_pants_833.imageset/Contents.json
+{"images":[{"filename":"wear_pants_833.png","idiom":"universal","scale":"1x"},{"idiom":"universal","scale":"2x"},{"idiom":"universal","scale":"3x"}],"info":{"author":"xcode","version":1}}
*** Add File: mylifeos/mylifeos/Assets.xcassets/wear_pants_f93ff.imageset/Contents.json
+{"images":[{"filename":"wear_pants_f93ff.png","idiom":"universal","scale":"1x"},{"idiom":"universal","scale":"2x"},{"idiom":"universal","scale":"3x"}],"info":{"author":"xcode","version":1}}
*** End Patch
```

Do not hand-edit the original source imagesets.

- [ ] **Step 5: Validate and visually inspect all six alpha outputs**

Run only the focused asset test:

```bash
npm test -- app/action-character-pants-live-switching.test.ts -t "ships six transparent fixed-canvas pants-only layers"
```

Expected: PASS. Then use `view_image(detail: "original")` on all six final PNGs. Confirm that each image contains only pants-related pixels, keeps the original waist/cuff placement, has no green fringe, and contains no head, top, hands, skin, legs, socks, or shoes. If one output fails, redo only that image with one targeted prompt adjustment. Do not use the CLI/native-transparency fallback without separate user confirmation.

- [ ] **Step 6: Commit only the six derived imagesets**

```bash
git status --short
git add -- \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_1fc4.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_5e33.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_96a6.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_262b.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_833.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_f93ff.imageset
git commit --only -- \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_1fc4.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_5e33.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_96a6.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_262b.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_833.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_f93ff.imageset \
  -m "feat: add fixed-canvas pants layers"
```

### Task 3: Replace the catalog and default through the existing state entry point

**Files:**
- Modify: `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift:40-46,90-96`
- Verify only: `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift:161-167` and its card tap closure

- [ ] **Step 1: Change the default pants selection**

In `CharacterAppearanceSelection`, replace only the pants line with:

```swift
    var pants = "1fc4"
```

- [ ] **Step 2: Replace the legacy pants catalog**

Replace the entire `.pants` array with:

```swift
        .pants: [
            item("1fc4", "棕色束带工装裤"),
            item("5e33", "深青工具工装裤"),
            item("96a6", "棕色格纹工装裤"),
            item("262b", "紫晶暗影工装裤"),
            item("833", "棕色工具工装裤"),
            item("f93ff", "米色束带工装裤"),
        ],
```

Do not add migration branches: `selectedSelection(in:)` already starts from `CharacterAppearanceSelection()` and only overwrites a field when the stored ID exists in the current catalog, so old and unknown pants IDs naturally fall back to `1fc4` while sibling fields remain intact.

- [ ] **Step 3: Verify the existing live-preview entry point remains singular**

Inspect the item-card button and confirm it still performs:

```swift
guard !item.locked else { return }
draftSelection[selectedCategory] = item.assetName
```

Do not add a pants-specific state property, callback, save call, view overlay, runtime crop, or reset of `top`/`shoes`. The category subscript and shared preview must remain the only route.

- [ ] **Step 4: Run focused tests and verify green**

```bash
npm test -- app/action-character-pants-live-switching.test.ts app/action-character-appearance-switching.test.ts app/character-appearance-layer-alignment.test.ts
./scripts/run-character-appearance-selection-store-test.sh
```

Expected: all Vitest cases pass and the Swift executable prints `PASS CharacterAppearanceSelectionStore`.

- [ ] **Step 5: Commit only the catalog production change**

```bash
git status --short
git commit --only -- \
  mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift \
  -m "feat: switch character pants live"
```

### Task 4: Run regression, build, and in-app visual acceptance

**Files:**
- Verify: all files from Tasks 1–3
- Do not modify unless a verified failure points directly to a scoped file

- [ ] **Step 1: Run all appearance regression tests**

```bash
npm test -- \
  app/action-character-pants-live-switching.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  app/action-character-hair-live-preview.test.ts \
  app/action-character-appearance-modal.test.ts \
  app/character-appearance-equipment-sidecard.test.ts \
  app/action-character-info-modal.test.ts \
  app/character-modal-avatar-position.test.ts
./scripts/run-character-appearance-selection-store-test.sh
```

Expected: every selected Vitest suite passes and the Swift runner prints `PASS CharacterAppearanceSelectionStore`.

- [ ] **Step 2: Run the applicable TypeScript check**

```bash
npx tsc --noEmit
```

Expected: exit code 0. If unrelated pre-existing TypeScript failures occur, record their exact files and confirm none are in the pants scope before proceeding; do not alter unrelated modules.

- [ ] **Step 3: Build the iOS Debug application**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  -derivedDataPath /tmp/codex-character-pants-derived \
  CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES \
  build
```

Expected: `** BUILD SUCCEEDED **`.

- [ ] **Step 4: Install the Debug build and perform the visual matrix**

```bash
open -a Simulator
xcrun simctl bootstatus booted -b
xcrun simctl install booted /tmp/codex-character-pants-derived/Build/Products/Debug-iphonesimulator/mylifeos.app
xcrun simctl launch booted com.hl.mylifeos.dev
```

Open the character appearance modal, choose a non-default top and non-default shoes, then visit the pants tab. For each ID in this exact order—`1fc4`, `5e33`, `96a6`, `262b`, `833`, `f93ff`—tap once and confirm immediately:

- the pants visibly change in the same open modal;
- the selected top and selected shoes do not change identity, position, or scale;
- hair, accessory, and back selection remain unchanged;
- waist and cuffs align with the fixed character rig;
- no head, face, shirt, arm, hand, skin, bare-leg, sock, footwear, green fringe, white halo, or duplicate pixels appear.

Close without saving and reopen: the previously saved pants must return. Then select `f93ff`, save, close, and reopen: `f93ff` must persist with the same top and shoes. Capture one screenshot showing the six-card pants grid and one screenshot after a non-default pants tap.

- [ ] **Step 5: Audit the final diff and commits**

```bash
git diff --check
git status --short
git log -4 --oneline
git diff HEAD~3..HEAD -- \
  app/action-character-pants-live-switching.test.ts \
  app/action-character-appearance-switching.test.ts \
  app/character-appearance-layer-alignment.test.ts \
  scripts/test-character-appearance-selection-store.swift \
  mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_1fc4.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_5e33.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_96a6.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_262b.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_833.imageset \
  mylifeos/mylifeos/Assets.xcassets/wear_pants_f93ff.imageset
```

Expected: `git diff --check` is clean; the three scoped implementation commits contain only the listed pants tests, catalog change, and six new derived imagesets. Unrelated pre-existing worktree changes remain untouched.

## Completion criteria

- The pants catalog contains exactly six items in the approved order and total wardrobe count is 33.
- Default/legacy/unknown pants resolve to `1fc4`; every new ID saves and reloads through the existing full-selection store.
- A card tap changes only `draftSelection.pants`; top, shoes, hair, accessory, and back remain unchanged.
- All six derived resources are `1024×1536` alpha PNGs with transparent corners and pants-only vertical bounds.
- Focused and regression tests pass, TypeScript checks pass or unrelated failures are explicitly documented, and the iOS Debug build succeeds.
- Visual acceptance confirms immediate switching, fixed-rig alignment, close-discard, save-persist, and no upper-body or shoe contamination.
