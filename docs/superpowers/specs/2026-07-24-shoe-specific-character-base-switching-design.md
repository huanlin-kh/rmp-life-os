# Shoe-Specific Character Base Switching Design

## Goal

When the user opens the shoe category and taps a shoe, immediately switch the character preview to the corresponding full-character transparent image while preserving the currently selected top and pants as overlays.

## Approved assets

The shoe category contains these five selectable assets, in this order:

- `1cb6`
- `3079`
- `a3a`
- `cc04`
- `d6fb`

Each asset is a transparent `1024 × 1536` PNG containing the same character pose with a specific pair of shoes.

## Rendering model

- The selected shoe asset becomes the character base image.
- The fixed wardrobe rig continues to use one `1024 × 1536` source canvas and the existing preview geometry.
- Layer order remains conceptually: back, shoe-specific character base, top, pants, accessory, hair.
- The separate wearable-shoes layer is not rendered for the new shoe choices, because the shoes are already present in the selected base image.
- Changing shoes updates only `selection.shoes`. The current top, pants, hair, accessory, and back selections remain unchanged.
- Both the draft appearance modal and the saved character screen continue to render through `CharacterAppearancePreview`, ensuring the same selection produces the same result in both places.

## Catalog and thumbnails

- Replace the five legacy shoe catalog identifiers with the five approved identifiers.
- Use the approved full-character images as the shoe-card source, displayed with the existing pants/shoes thumbnail treatment so the shoe region is visible.
- Preserve the existing item-card selection checkmark, lock behavior, and tap handling.
- All five approved shoe items are selectable.

## Persistence

- Keep the existing `CharacterAppearanceSelection` and `CharacterAppearanceSelectionStore` entry points.
- Persist the approved shoe asset identifier in the existing shoes storage slot.
- If a previously persisted legacy shoe identifier is no longer in the catalog, normalize to the new default shoe asset instead of rendering a missing image.
- The new default shoe selection is the first approved asset, `1cb6`.

## Error handling

- Catalog validation remains the boundary for saved selections.
- Locked or unknown item identifiers are not saved.
- Missing or invalid persisted shoe identifiers fall back to `1cb6` through the existing selection-loading behavior.

## Testing

- Add or update source-contract tests to verify the five approved shoe identifiers and removal of the five legacy identifiers from the shoe catalog.
- Verify the selected shoe identifier supplies the base image.
- Verify no separate shoe wearable is rendered on top of the shoe-specific base.
- Verify tapping a shoe mutates only the shoe selection and leaves top and pants untouched.
- Verify all approved PNGs are `1024 × 1536`, alpha-enabled, and transparent at the canvas corners.
- Run the relevant Vitest suites and the iOS Simulator Debug build required by project rules.

## Scope boundaries

- No RMP Core or M1–M6 Frozen module changes.
- No changes to PlanningCoordinator, AI generation, persistence architecture, or unrelated appearance categories.
- No new image generation or destructive edits to the supplied assets.

## Acceptance criteria

- Each of the five shoe cards switches the character to its corresponding supplied image immediately.
- The visible top and pants do not reset or change when shoes are switched.
- The selected shoes are not duplicated by an additional shoe layer.
- Saving and reopening the appearance screen preserves the selected shoe, top, and pants combination.
- Focused tests and the iOS Debug build pass.
