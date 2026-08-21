import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const rigPath = "mylifeos/mylifeos/Views/CharacterWardrobeRig.swift";
const modalPath = "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const characterPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";

const catalogSource = existsSync(catalogPath) ? readFileSync(catalogPath, "utf8") : "";
const rigSource = existsSync(rigPath) ? readFileSync(rigPath, "utf8") : "";
const modalSource = readFileSync(modalPath, "utf8");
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

const categoryAssets = {
  "发型": ["0205", "6b8a", "8fca", "6176", "cc6c", "c2c1"],
  "背饰": ["25_a", "19_a", "20_b", "21_tel", "23_r"],
  "饰品": ["24_c", "22_go", "16_y", "14_ro", "07_shell"],
  "鞋子": ["2f3c", "7dc9", "1aa9", "ea23", "f900"],
  "裤子": ["1fc4", "5e33", "96a6", "262b", "833", "f93ff"],
  "上衣": ["7ac1", "ad4ca", "b149", "c24b", "d395", "f2a3"],
};

const shoes = [
  ["2f3c", "紫晶长靴"],
  ["7dc9", "蓝色甲板鞋"],
  ["1aa9", "棕色长靴"],
  ["ea23", "搭扣皮鞋"],
  ["f900", "金属头靴"],
] as const;

const categoryCases = {
  "发型": "hair",
  "上衣": "top",
  "裤子": "pants",
  "鞋子": "shoes",
  "饰品": "accessory",
  "背饰": "back",
};

describe("character appearance category switching", () => {
  it("registers all 33 items across the six switchable categories", () => {
    expect(catalogSource).toContain("enum CharacterAppearanceCategory");
    expect(catalogSource).toContain("struct CharacterAppearanceCatalog");
    expect(Object.values(categoryAssets).flat()).toHaveLength(33);

    for (const [category, assets] of Object.entries(categoryAssets)) {
      expect(catalogSource).toContain(
        `case ${categoryCases[category as keyof typeof categoryCases]} = "${category}"`
      );
      for (const asset of assets) {
        expect(catalogSource).toContain(`"${asset}"`);
      }
    }
  });

  it("registers exactly the five approved shoes in order", () => {
    const match = catalogSource.match(/\.shoes:\s*\[([\s\S]*?)\],\s*\.accessory:/);
    const rows = [...(match?.[1] ?? "").matchAll(/item\("([^"]+)",\s*"([^"]+)"\)/g)]
      .map(([, id, title]) => [id, title]);

    expect(rows).toEqual(shoes);
  });

  it("uses fixed 49b with independent shoes and the exact six child top states", () => {
    expect(rigSource).toContain('static let baseAssetName = "49b"');
    expect(catalogSource).toContain('var hair = "0205"');
    expect(catalogSource).toContain('var shoes = "1aa9"');
    expect(catalogSource).toContain('var top = "ad4ca"');

    for (const asset of categoryAssets["上衣"]) {
      expect(catalogSource).toContain(`item("${asset}"`);
    }
    for (const removed of ["5c2a", "9b67", "29d", "063e", "e9ff", "f60"]) {
      expect(catalogSource).not.toContain(`item("${removed}"`);
    }
  });

  it("shows the active category items and updates selection on tap", () => {
    expect(modalSource).toContain("private var currentItems: [CharacterAppearanceItem]");
    expect(modalSource).toContain("ForEach(currentItems)");
    expect(modalSource).toContain("draftSelection[selectedCategory] = item.assetName");
    expect(modalSource).toContain("draftSelection[selectedCategory] == item.assetName");
    expect(modalSource).toContain("selectedCategory = category");
    expect(catalogSource).toContain("var accessibilityKey: String { assetPrefix }");
    expect(modalSource).toContain(
      '"action.characterAppearanceModal.category.\\(category.accessibilityKey)"'
    );
    expect(modalSource).toContain(
      ".accessibilityAddTraits(selectedCategory == category ? .isSelected : [])"
    );
    expect(modalSource).not.toContain("draftSelection.pants =");
    expect(modalSource).not.toContain("draftSelection.top =");
    expect(modalSource).not.toContain("draftSelection.shoes =");
    expect(catalogSource).toContain("case .top: assetName");
    expect(catalogSource).toContain('default: "wear_\\(assetPrefix)_\\(assetName)"');
    expect(catalogSource).not.toContain("shoeOverlayAssetName");
  });

  it("keeps the category buttons above the item grid so every tab receives taps", () => {
    expect(modalSource).toMatch(
      /categoryTabs\s*\.position\(x: 310, y: 78\)\s*\.zIndex\(2\)\s*\.allowsHitTesting\(true\)/,
    );
    expect(modalSource).toMatch(
      /LazyVGrid\([\s\S]*?\.position\(x: 310, y: 514\)\s*\.zIndex\(1\)/,
    );
  });

  it("passes all six live draft categories into one layered wardrobe preview", () => {
    const selectionSource = swiftStructSource(
      catalogSource,
      "CharacterAppearanceSelection"
    );
    const previewSource = swiftStructSource(
      catalogSource,
      "CharacterAppearancePreview"
    );

    expect(catalogSource).toContain("struct CharacterAppearanceSelection: Equatable");
    expect(catalogSource).toContain("struct CharacterAppearancePreview: View");
    for (const category of ["hair", "top", "pants", "shoes", "accessory", "back"]) {
      expect(selectionSource).toContain(`var ${category} =`);
      expect(selectionSource).toContain(`case .${category}: ${category}`);
      expect(selectionSource).toContain(`case .${category}: ${category} = newValue`);
    }

    expect(modalSource).toContain(
      "CharacterAppearancePreview(selection: draftSelection, headScale: 1.12)"
    );
    for (const category of ["hair", "top", "pants", "shoes", "accessory", "back"]) {
      expect(previewSource).toContain(`case .${category}:`);
      expect(previewSource).toContain(`wearableImage(for: .${category})`);
    }
    expect(previewSource).toContain("selection[category]");
    expect(previewSource).toContain("CharacterWardrobeRig.baseAssetName");
  });

  it("saves the full selection once and renders the committed selection on the character page", () => {
    expect(modalSource).toContain("onSave(draftSelection)");
    expect(modalSource).not.toContain("CharacterAppearanceSelectionStore.save(draftSelection)");
    expect(characterSource).toContain("@State private var savedAppearance = CharacterAppearanceSelectionStore.selectedSelection()");
    expect(characterSource).toContain("CharacterAppearancePreview(selection: savedAppearance)");
    expect(characterSource).toContain("guard CharacterAppearanceSelectionStore.save(selection) else { return }");
    expect(characterSource).toContain("savedAppearance = selection");
    expect(characterSource).not.toContain("selectedSelection(hairAsset:");
  });
});
