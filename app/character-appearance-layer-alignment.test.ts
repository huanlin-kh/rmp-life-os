import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const rigPath = "mylifeos/mylifeos/Views/CharacterWardrobeRig.swift";
const modalPath = "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const characterPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";

const catalogSource = existsSync(catalogPath) ? readFileSync(catalogPath, "utf8") : "";
const rigSource = existsSync(rigPath) ? readFileSync(rigPath, "utf8") : "";
const modalSource = existsSync(modalPath) ? readFileSync(modalPath, "utf8") : "";
const characterSource = readFileSync(characterPath, "utf8");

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

describe("character appearance preview alignment", () => {
  it("defines one fixed body canvas and layer contract", () => {
    expect(rigSource).toContain('static let baseAssetName = "7bd6"');
    expect(rigSource).toContain(
      "static let sourceCanvas = CGSize(width: 1024, height: 1536)",
    );
    expect(rigSource).toContain(
      "static let previewCanvas = CGSize(width: 540, height: 810)",
    );
    expect(rigSource).toContain(
      "static let previewCenter = CGPoint(x: 270, y: 425)",
    );
    expect(rigSource).toContain(
      "static let layerOrder: [CharacterAppearanceCategory] = [",
    );
    for (const category of [".back", ".pants", ".top", ".shoes", ".accessory", ".hair"]) {
      expect(rigSource).toContain(category);
    }
  });

  it("renders every slot through the one fixed wardrobe rig", () => {
    const previewSource = swiftStructSource(catalogSource, "CharacterAppearancePreview");

    expect(previewSource).toContain("Image(CharacterWardrobeRig.baseAssetName)");
    expect(previewSource).toContain("CharacterWardrobeRig.previewViewport.width");
    expect(previewSource).toContain("CharacterWardrobeRig.previewCanvas.width");
    expect(previewSource).toContain("CharacterWardrobeRig.previewCenter");
    expect(previewSource).not.toContain("character_wardrobe_base_v3");
    expect(previewSource).not.toContain("wearableShoulderUnderlay");
    expect(previewSource).not.toContain("bodyVisibleHeight");

    for (const category of ["back", "pants", "top", "shoes", "accessory", "hair"]) {
      expect(previewSource).toContain(`wardrobeLayer(selection.${category}, category: .${category})`);
    }
  });

  it("uses the shared preview for both draft and saved selections", () => {
    const draftPreviewStart = modalSource.indexOf("    private var previewPanel");
    const draftPreviewEnd = modalSource.indexOf(
      "    private var wardrobePanel",
      draftPreviewStart,
    );
    const draftPreviewSource = modalSource.slice(draftPreviewStart, draftPreviewEnd);

    expect(draftPreviewSource).toContain(
      "CharacterAppearancePreview(selection: draftSelection)",
    );
    expect(draftPreviewSource).not.toContain('Image("8d3c")');
    expect(draftPreviewSource).not.toContain("selectedHairItem.previewX");

    expect(characterSource).toContain(
      "CharacterAppearancePreview(selection: savedAppearance)",
    );
    expect(modalSource.match(/CharacterAppearancePreview\(/g)).toHaveLength(1);
    expect(characterSource.match(/CharacterAppearancePreview\(/g)).toHaveLength(1);
  });

  it("keeps catalog thumbnails separate from full-canvas wearable assets", () => {
    expect(modalSource).toContain(
      "appearanceAsset(item.assetName, width: 202, height: 134)",
    );
    expect(modalSource).toMatch(
      /private func appearanceAsset[\s\S]*?Image\(name\)/,
    );
    expect(catalogSource).toContain('"wear_\\(assetPrefix)_\\(assetName)"');
  });
});
