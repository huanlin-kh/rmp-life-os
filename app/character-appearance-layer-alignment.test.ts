import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const modalPath = "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const characterPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";

const catalogSource = existsSync(catalogPath) ? readFileSync(catalogPath, "utf8") : "";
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
  it("routes the shared appearance preview exclusively through the fixed native 3D renderer", () => {
    const previewSource = swiftStructSource(catalogSource, "CharacterAppearancePreview");

    expect(previewSource).toContain("Character3DPreview(selection: selection)");
    expect(previewSource).toContain(".frame(width: 540, height: 850)");
    expect(previewSource.match(/Character3DPreview\(/g)).toHaveLength(1);

    for (const legacy2DToken of [
      "Image(",
      "ZStack",
      "wearableLayer",
      "wardrobeBody",
      "wear_underlay_top_",
      "character_wardrobe_base_v3",
      "wear_hair_",
      "wear_top_",
      "wear_pants_",
      "wear_shoes_",
      "wear_accessory_",
      "wear_back_",
    ]) {
      expect.soft(previewSource).not.toContain(legacy2DToken);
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

  it("keeps PNG rendering confined to catalog item cards", () => {
    expect(modalSource).toContain(
      "appearanceAsset(item.assetName, width: 202, height: 134)",
    );
    expect(modalSource).toMatch(
      /private func appearanceAsset[\s\S]*?Image\(name\)/,
    );
  });
});
