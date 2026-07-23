import { existsSync, readdirSync, readFileSync } from "node:fs";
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

const wardrobeCategoryContracts = [
  {
    appearanceGroup: ".hair:",
    styleMap: "hairStyles",
    swiftType: "Character3DHairStyle",
    expectedCount: 6,
  },
  {
    appearanceGroup: ".top:",
    styleMap: "topStyles",
    swiftType: "Character3DTopStyle",
    expectedCount: 5,
  },
  {
    appearanceGroup: ".pants:",
    styleMap: "pantsStyles",
    swiftType: "Character3DPantsStyle",
    expectedCount: 5,
  },
  {
    appearanceGroup: ".shoes:",
    styleMap: "shoeStyles",
    swiftType: "Character3DShoeStyle",
    expectedCount: 5,
  },
  {
    appearanceGroup: ".accessory:",
    styleMap: "accessoryStyles",
    swiftType: "Character3DAccessoryStyle",
    expectedCount: 5,
  },
  {
    appearanceGroup: ".back:",
    styleMap: "backStyles",
    swiftType: "Character3DBackStyle",
    expectedCount: 5,
  },
] as const;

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

function swiftAssignedCollectionSource(source: string, assignmentMarker: string) {
  const assignmentStart = source.indexOf(assignmentMarker);
  if (assignmentStart === -1) return "";

  const equalsIndex = source.indexOf("=", assignmentStart);
  if (equalsIndex === -1) return "";

  const collectionStart = source.indexOf("[", equalsIndex);
  if (collectionStart === -1) return "";

  let bracketDepth = 0;
  for (let index = collectionStart; index < source.length; index += 1) {
    if (source[index] === "[") bracketDepth += 1;
    if (source[index] === "]") bracketDepth -= 1;
    if (bracketDepth === 0) return source.slice(collectionStart, index + 1);
  }

  return "";
}

function swiftLabeledArraySource(source: string, label: string) {
  const labelStart = source.indexOf(label);
  if (labelStart === -1) return "";

  const arrayStart = source.indexOf("[", labelStart + label.length);
  if (arrayStart === -1) return "";

  let bracketDepth = 0;
  for (let index = arrayStart; index < source.length; index += 1) {
    if (source[index] === "[") bracketDepth += 1;
    if (source[index] === "]") bracketDepth -= 1;
    if (bracketDepth === 0) return source.slice(arrayStart, index + 1);
  }

  return "";
}

function regexCaptures(source: string, pattern: RegExp) {
  return [...source.matchAll(pattern)].map((match) => match[1]);
}

function swiftDictionaryEntrySource(dictionarySource: string, key: string) {
  const keyStart = dictionarySource.indexOf(`"${key}"`);
  if (keyStart === -1) return "";

  const initializerStart = dictionarySource.indexOf(".init(", keyStart);
  if (initializerStart === -1) return "";

  const argumentsStart = dictionarySource.indexOf("(", initializerStart);
  let parenthesisDepth = 0;
  for (let index = argumentsStart; index < dictionarySource.length; index += 1) {
    if (dictionarySource[index] === "(") parenthesisDepth += 1;
    if (dictionarySource[index] === ")") parenthesisDepth -= 1;
    if (parenthesisDepth === 0) return dictionarySource.slice(keyStart, index + 1);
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

    const appearanceCatalog = swiftAssignedCollectionSource(
      catalogSource,
      "private static let catalog:",
    );
    let totalStyleCount = 0;

    for (const {
      appearanceGroup,
      styleMap,
      swiftType,
      expectedCount,
    } of wardrobeCategoryContracts) {
      expect
        .soft(styleCatalogSource, `${styleMap} should be a typed style dictionary`)
        .toContain(`static let ${styleMap}: [String: ${swiftType}] = [`);

      const appearanceGroupSource = swiftLabeledArraySource(
        appearanceCatalog,
        appearanceGroup,
      );
      const appearanceAssetIDs = regexCaptures(
        appearanceGroupSource,
        /\bitem\(\s*"([^"]+)"/g,
      );
      const styleMapSource = swiftAssignedCollectionSource(
        styleCatalogSource,
        `static let ${styleMap}:`,
      );
      const styleAssetIDs = regexCaptures(
        styleMapSource,
        /"([^"]+)"\s*:\s*\.init\s*\(/g,
      );

      expect.soft(appearanceAssetIDs).toHaveLength(expectedCount);
      expect.soft(styleAssetIDs).toHaveLength(expectedCount);
      expect.soft(new Set(appearanceAssetIDs).size).toBe(appearanceAssetIDs.length);
      expect.soft(new Set(styleAssetIDs).size).toBe(styleAssetIDs.length);
      expect.soft([...styleAssetIDs].sort()).toEqual([...appearanceAssetIDs].sort());

      totalStyleCount += styleAssetIDs.length;
    }

    expect(totalStyleCount).toBe(31);
  });

  it("models the orange hooded vest as a short-sleeve layered top", () => {
    const topStyles = swiftAssignedCollectionSource(
      styleCatalogSource,
      "static let topStyles:",
    );
    const orangeVest = swiftDictionaryEntrySource(topStyles, "11_or");

    expect(orangeVest).toContain("construction: .hoodedVest");
    expect(orangeVest).toContain("armCoverage: .shortSleeve");
    expect(orangeVest).toContain("collar: .hood");
    expect(orangeVest).not.toContain("construction: .fieldCoat");
    expect(orangeVest).not.toContain("armCoverage: .full");
    expect(orangeVest).not.toContain("collar: .lapel");
  });

  it("keeps the entire Character3D production directory free of 2D fallbacks", () => {
    const productionSwiftFiles = existsSync(character3DDirectory)
      ? readdirSync(character3DDirectory, { recursive: true, encoding: "utf8" }).filter(
          (fileName) => fileName.endsWith(".swift"),
        )
      : [];

    for (const forbiddenFallback of ["UIImage", "Image(", ".png", "SCNPlane"]) {
      for (const fileName of productionSwiftFiles) {
        const fileSource = readFileSync(`${character3DDirectory}/${fileName}`, "utf8");
        expect.soft(fileSource, `${fileName} must not use ${forbiddenFallback}`).not.toContain(
          forbiddenFallback,
        );
      }
    }
  });
});
