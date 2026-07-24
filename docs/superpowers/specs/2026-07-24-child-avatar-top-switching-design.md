# Child Avatar Top Switching Design

## Goal

Replace the wardrobe character with the `49b` child avatar while preserving the existing six-category wardrobe flow. Add six new top choices (`7ac1`, `ad4ca`, `b149`, `c24b`, `d395`, `f2a3`). Selecting a top changes only the top slot; the selected pants and shoes remain unchanged and visible.

## Fixed product behavior

- `49b` is the single base character asset.
- The top catalog contains exactly these six choices:
  - `7ac1`: brown adventure vest
  - `ad4ca`: green explorer jacket
  - `b149`: orange explorer jacket
  - `c24b`: blue island shirt
  - `d395`: teal uniform jacket
  - `f2a3`: purple shadow jacket
- The default top is `ad4ca`, replacing the old green-jacket default.
- Tapping a top mutates only `draftSelection.top` through the existing category subscript. It must not reset or replace `pants`, `shoes`, `hair`, `accessory`, or `back`.
- Hair switching remains enabled. Existing hair choices render above the base and top layers.
- Saved selections that reference removed top IDs fall back to the new default; valid pants and shoes remain preserved.

## Asset and rendering architecture

The seven supplied PNGs share a `1086 × 1448` transparent canvas and the same body pose. They remain source assets; no AI-generated replacement artwork is introduced.

The runtime layer order remains:

```text
back → base → top → shoes → pants → accessory → hair
```

`49b` replaces the rig's base asset. The six top sources contain the same character plus one top, so the top renderer clips them to a fixed upper-body coverage region before compositing. This prevents a top selection from replacing the base face, legs, pants, shoes, or active hair layer.

Existing pants, shoes, accessories, backpacks, and hair assets use the older `1024 × 1536` canvas. The shared rig therefore owns category-specific presentation transforms for the new child body:

- hair: scale and vertical anchor adjustment so the selected hairstyle covers the embedded black hairstyle;
- pants: child-body vertical offset while preserving the selected pants image;
- shoes: child-body vertical offset while preserving the selected shoes image;
- accessory/back: retain fixed-canvas rendering unless visual verification shows a required child-body offset.

Transforms are presentation-only. They never modify selection state or generate a replacement asset.

## Catalog thumbnails

Top cards show the top area rather than the full person. Each card uses a fixed clipped torso viewport from its corresponding source. Pants and shoes keep their existing isolated previews.

## State flow

```text
tap top card
  → draftSelection[.top] = selectedTopID
  → shared CharacterAppearancePreview rerenders top layer
  → pants/shoes IDs remain unchanged
  → Save persists the full validated selection
```

The existing `CharacterAppearanceCatalog`, `CharacterAppearanceSelection`, and `CharacterAppearanceSelectionStore` remain the sole catalog, draft-state, and persistence entry points.

## Failure handling

- An unknown or removed top ID falls back to `ad4ca` when loading selection state.
- Missing images render as clear content through the existing asset helper; validation tests require all seven named assets to exist and have alpha.
- Locked hair choices remain non-selectable; this change does not alter lock behavior.

## Verification

Automated tests must prove:

1. `49b` is the unique base asset.
2. The top catalog contains exactly the six new IDs and defaults to `ad4ca`.
3. A top tap updates only the top slot and keeps pants/shoes state.
4. All seven supplied PNGs are `1086 × 1448` with alpha.
5. The top layer is upper-body clipped and pants/shoes/hair render afterward.
6. Existing category switching, save/load, and fixed-layer regressions pass.
7. The iOS Simulator Debug target builds successfully.

Visual verification must cover at least one front preview for each top and confirm no doubled face, no top pixels over the pants/shoes, and no visible double-hair outline after the child-body hair transform.
