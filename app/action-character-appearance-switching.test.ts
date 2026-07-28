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
  "发型": ["6bd", "27e", "50f", "62", "51", "df"],
  "背饰": ["6bbf", "8eb7", "059c2", "417c", "fe60"],
  "饰品": ["3b", "9a", "a0", "a4", "f3"],
  "鞋子": ["1cb6", "3079", "a3a", "cc04", "d6fb"],
  "裤子": ["1fc4", "5e33", "96a6", "262b", "833", "f93ff"],
  "上衣": ["4b8d", "0877f", "4326", "a3075", "c198f", "cd96"],
};

const shoes = [
  ["1cb6", "棕色系带鞋"],
  ["3079", "棕色搭扣鞋"],
  ["a3a", "蓝色甲板鞋"],
  ["cc04", "深棕长靴"],
  ["d6fb", "金属头靴"],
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
    expect(rigSource).toContain(
      'static let sourceBodyAssetName = "4391"',
    );
    expect(rigSource).toContain(
      'static let baseAssetName = "character_wardrobe_base_4391"',
    );
    expect(catalogSource).toContain('var hair = "6bd"');
    expect(catalogSource).toContain('var shoes = "1cb6"');
    expect(catalogSource).toContain('var top = "4b8d"');

    for (const asset of categoryAssets["上衣"]) {
      expect(catalogSource).toContain(`item("${asset}"`);
    }
    for (const removed of ["7ac1", "ad4ca", "b149", "c24b", "d395", "f2a3"]) {
      expect(catalogSource).not.toContain(`item("${removed}"`);
    }
  });

  it("shows the active category items and updates selection on tap", () => {
    expect(modalSource).toContain("private var currentItems: [CharacterAppearanceItem]");
    expect(modalSource).toContain("ForEach(currentItems)");
    expect(modalSource).toContain("draftSelection[selectedCategory] = item.assetName");
    expect(modalSource).toContain("draftSelection[selectedCategory] == item.assetName");
    expect(modalSource).toContain("selectedCategory = category");
    expect(modalSource).not.toContain("draftSelection.pants =");
    expect(modalSource).not.toContain("draftSelection.top =");
    expect(modalSource).not.toContain("draftSelection.shoes =");
    for (const asset of categoryAssets["上衣"]) {
      expect(catalogSource).toContain(
        'case "' + asset + '": "wear_top_' + asset + '"',
      );
    }
    expect(catalogSource).not.toContain("case .top: assetName");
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
      "CharacterAppearancePreview(selection: draftSelection)"
    );
    expect(modalSource).not.toContain("headScale: 1.12");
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
