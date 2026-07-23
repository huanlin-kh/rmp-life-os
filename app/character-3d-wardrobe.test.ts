import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const character3DDirectory = "mylifeos/mylifeos/Views/Character3D";
const requiredCharacter3DFiles = [
  "Character3DPreview.swift",
  "Character3DStyleCatalog.swift",
  "Character3DGeometry.swift",
  "Character3DBodyFactory.swift",
  "Character3DOutfitFactory.swift",
  "Character3DSceneController.swift",
];

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const catalogSource = existsSync(catalogPath) ? readFileSync(catalogPath, "utf8") : "";

function characterAppearancePreviewSource() {
  const previewStart = catalogSource.indexOf("struct CharacterAppearancePreview");
  expect(previewStart).toBeGreaterThanOrEqual(0);

  const nextStructStart = catalogSource.indexOf("\nstruct ", previewStart + 1);
  return catalogSource.slice(
    previewStart,
    nextStructStart === -1 ? catalogSource.length : nextStructStart,
  );
}

describe("native 3D character wardrobe contract", () => {
  it("provides the six native 3D wardrobe components", () => {
    for (const fileName of requiredCharacter3DFiles) {
      const filePath = `${character3DDirectory}/${fileName}`;
      expect.soft(existsSync(filePath), `${filePath} should exist`).toBe(true);
    }
  });

  it("makes CharacterAppearancePreview a 3D-only rendering boundary", () => {
    const previewSource = characterAppearancePreviewSource();

    expect(previewSource).toContain("Character3DPreview(selection: selection)");
    for (const legacy2DImplementation of [
      "wearableLayer(",
      "wardrobeBody",
      "wear_underlay_top_",
      "character_wardrobe_base_v3",
    ]) {
      expect.soft(previewSource).not.toContain(legacy2DImplementation);
    }
  });
});
