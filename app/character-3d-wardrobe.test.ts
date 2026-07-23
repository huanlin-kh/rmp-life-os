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
const styleCatalogPath = `${character3DDirectory}/Character3DStyleCatalog.swift`;
const styleCatalogSource = existsSync(styleCatalogPath)
  ? readFileSync(styleCatalogPath, "utf8")
  : "";

const expectedStyleMaps = {
  hairStyles: {
    swiftType: "Character3DHairStyle",
    assetIDs: ["0205", "6b8a", "8fca", "6176", "cc6c", "c2c1"],
  },
  topStyles: {
    swiftType: "Character3DTopStyle",
    assetIDs: ["01_gree", "02_bro", "03_b", "09_teal", "11_or"],
  },
  pantsStyles: {
    swiftType: "Character3DPantsStyle",
    assetIDs: ["04_bei", "05_", "06_pl", "10_t", "12_da"],
  },
  shoeStyles: {
    swiftType: "Character3DShoeStyle",
    assetIDs: ["08_br", "13_b", "15_b", "17_br", "18_m"],
  },
  accessoryStyles: {
    swiftType: "Character3DAccessoryStyle",
    assetIDs: ["24_c", "22_go", "16_y", "14_ro", "07_shell"],
  },
  backStyles: {
    swiftType: "Character3DBackStyle",
    assetIDs: ["25_a", "19_a", "20_b", "21_tel", "23_r"],
  },
} as const;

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

  it("maps every wardrobe asset to explicit strongly typed 3D style parameters", () => {
    expect(styleCatalogSource, `${styleCatalogPath} should exist`).not.toBe("");

    for (const requiredDeclaration of [
      "enum Character3DArmCoverage",
      "case full",
      "case forearmVisible",
      "enum Character3DLegCoverage",
      "case shorts",
      "case cropped",
      "enum Character3DFootCoverage",
      "case low",
      "case boot",
      "struct Character3DHairStyle",
      "struct Character3DTopStyle",
      "struct Character3DPantsStyle",
      "struct Character3DShoeStyle",
      "struct Character3DAccessoryStyle",
      "struct Character3DBackStyle",
      "struct Character3DStyleCatalog",
    ]) {
      expect.soft(styleCatalogSource).toContain(requiredDeclaration);
    }

    for (const [mapName, { swiftType, assetIDs }] of Object.entries(expectedStyleMaps)) {
      expect
        .soft(styleCatalogSource, `${mapName} should be a typed style dictionary`)
        .toContain(`static let ${mapName}: [String: ${swiftType}] = [`);

      for (const assetID of assetIDs) {
        expect
          .soft(styleCatalogSource, `${assetID} should have an explicit ${mapName} entry`)
          .toMatch(new RegExp(`"${assetID}"\\s*:\\s*\\.init\\(`));
      }
    }

    for (const forbiddenFallback of ["UIImage", "Image(", ".png", "SCNPlane"]) {
      expect.soft(styleCatalogSource).not.toContain(forbiddenFallback);
    }
  });
});
