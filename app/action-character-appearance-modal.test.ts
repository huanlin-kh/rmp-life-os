import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const characterPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";
const appearancePath = "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";

const characterSource = readFileSync(characterPath, "utf8");
const appearanceSource = existsSync(appearancePath)
  ? readFileSync(appearancePath, "utf8")
  : "";
const catalogSource = existsSync(catalogPath)
  ? readFileSync(catalogPath, "utf8")
  : "";
const appearanceFeatureSource = appearanceSource + "\n" + catalogSource;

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

describe("character appearance modal replica", () => {
  it("opens from the enabled change-appearance button", () => {
    expect(characterSource).toContain("@State private var isAppearancePresented = false");
    expect(characterSource).toContain("isAppearancePresented = true");
    expect(characterSource).toContain("CharacterAppearanceModalReplica(");
    expect(characterSource).not.toContain(".disabled(true)");
    expect(characterSource).toContain(
      '.accessibilityIdentifier("action.characterInfoModal.changeAppearance")'
    );
  });

  it("uses the fixed character-modal canvas and all approved assets", () => {
    expect(appearanceSource).toContain("CharacterInfoModalReplica.referenceSize");
    for (const asset of [
      "82a1", "afb0", "a85", "64d8", "ea78", "6be1", "0205", "6b8a",
      "8fca", "6176", "cc6c", "c2c1", "c45e", "bff61", "ee2e9", "b371",
    ]) {
      expect(appearanceFeatureSource).toContain(`"${asset}"`);
    }
  });

  it("recreates the hair selection and bottom actions", () => {
    for (const title of [
      "发型", "上衣", "裤子", "鞋子", "饰品", "背饰", "冒险短发", "海风中分",
      "勇者精神", "阳光少年", "风语凌乱", "潮流背头", "保存装扮", "查看来源",
    ]) {
      expect(appearanceFeatureSource).toContain(title);
    }
    expect(appearanceSource).toContain("draftSelection[selectedCategory] = item.assetName");
    expect(appearanceFeatureSource).toContain("locked: true");
    expect(appearanceSource).toContain(
      '.accessibilityIdentifier("action.characterAppearanceModal")'
    );
    expect(appearanceSource).toContain(
      '.accessibilityIdentifier("action.characterAppearanceModal.save")'
    );
    expect(appearanceSource).toContain(
      '"action.characterAppearanceModal.category.\\(category.accessibilityKey)"'
    );
    expect(appearanceSource).toContain(
      '"action.characterAppearanceModal.item.\\(selectedCategory.accessibilityKey).\\(item.assetName)"'
    );
    expect(appearanceSource).toContain(
      '.accessibilityValue(selected ? "已选择" : (item.locked ? "未解锁" : "可选择"))'
    );
    expect(appearanceSource).toContain(
      '.accessibilityHint("保存当前预览中的完整装扮")'
    );
  });

  it("uses the shared layered wardrobe preview without changing the preview viewport", () => {
    const previewSource = swiftStructSource(
      catalogSource,
      "CharacterAppearancePreview"
    );

    expect(appearanceSource).toContain(
      "CharacterAppearancePreview(selection: draftSelection"
    );
    expect(previewSource).toContain("CharacterWardrobeRig.baseAssetName");
    expect(previewSource).toContain("ForEach(CharacterWardrobeRig.layerOrder");
    expect(previewSource).toContain("wearableImage(for: .top)");
    expect(previewSource).toContain("CharacterWardrobeRig.previewViewport.width");
    expect(previewSource).not.toContain("character_wardrobe_base_v3");
    expect(previewSource).toContain("ZStack");
    expect(appearanceSource).toContain('.frame(width: 522, height: 952)');
  });

  it("keeps the wardrobe, equipment, actions, and bottom navigation vertically separate", () => {
    expect(appearanceSource).toContain('.frame(width: 274, height: 216)');
    expect(appearanceSource).toContain('.position(x: 310, y: 514)');
    expect(appearanceSource).toContain('.frame(width: 1076, height: 184)');
    expect(appearanceSource).toContain('.position(x: 583, y: 1055)');
    expect(appearanceSource).toContain('.frame(width: 860, height: 72)');
    expect(appearanceSource).toContain('.position(x: 583, y: 1190)');

    const wardrobeTop = 96;
    const hairGridBottom = wardrobeTop + 514 + (3 * 216 + 2 * 18) / 2;
    const equipmentTop = 1055 - 184 / 2;
    const equipmentBottom = 1055 + 184 / 2;
    const actionsTop = 1190 - 72 / 2;
    const actionsBottom = 1190 + 72 / 2;
    const bottomNavigationTop = 1288 - 108 / 2;

    expect(hairGridBottom).toBeLessThan(equipmentTop);
    expect(equipmentBottom).toBeLessThan(actionsTop);
    expect(actionsBottom).toBeLessThan(bottomNavigationTop);
  });
});
