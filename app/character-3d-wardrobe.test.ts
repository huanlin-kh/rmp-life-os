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

function swiftStructSource(source: string, structName: string) {
  const declarationStart = source.indexOf(`struct ${structName}`);
  if (declarationStart === -1) return "";

  const bodyStart = source.indexOf("{", declarationStart);
  if (bodyStart === -1) return "";

  let braceDepth = 0;
  for (let index = bodyStart; index < source.length; index += 1) {
    if (source[index] === "{") braceDepth += 1;
    if (source[index] === "}") braceDepth -= 1;
    if (braceDepth === 0) return source.slice(declarationStart, index + 1);
  }

  return "";
}

describe("native 3D character wardrobe contract", () => {
  it("provides the six native 3D wardrobe components", () => {
    for (const fileName of requiredCharacter3DFiles) {
      const filePath = `${character3DDirectory}/${fileName}`;
      expect.soft(existsSync(filePath), `${filePath} should exist`).toBe(true);
    }
  });

  it("makes CharacterAppearancePreview a 3D-only rendering boundary", () => {
    const previewSource = swiftStructSource(catalogSource, "CharacterAppearancePreview");

    expect.soft(previewSource).toContain("Character3DPreview(selection: selection)");
    for (const legacy2DImplementation of [
      "Image(",
      "wearableLayer(",
      "wardrobeBody",
      "wear_underlay_top_",
      "character_wardrobe_base_v3",
    ]) {
      expect.soft(previewSource).not.toContain(legacy2DImplementation);
    }
  });
});
