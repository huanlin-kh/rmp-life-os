import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const appearanceSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift",
  "utf8"
);
const characterSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift",
  "utf8"
);
const catalogSource = readFileSync(
  "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift",
  "utf8"
);

function sourceSection(
  source: string,
  startMarker: string,
  endMarkers: string[]
) {
  const startIndex = source.indexOf(startMarker);
  const endIndex = endMarkers
    .map((marker) =>
      source.indexOf(marker, Math.max(0, startIndex + startMarker.length))
    )
    .filter((index) => index >= 0)
    .sort((left, right) => left - right)[0] ?? -1;
  const hasValidBounds = startIndex >= 0 && endIndex > startIndex;

  return {
    startIndex,
    endIndex,
    source: hasValidBounds ? source.slice(startIndex, endIndex) : "",
  };
}

function expectValidSection(
  section: ReturnType<typeof sourceSection>,
  startMarker: string,
  endMarkers: string[]
) {
  expect
    .soft(section.startIndex, `missing start marker: ${startMarker}`)
    .toBeGreaterThanOrEqual(0);
  expect.soft(
    section.endIndex,
    `missing ordered end marker: ${endMarkers.join(" or ")}`
  ).toBeGreaterThan(section.startIndex);

  return section.source;
}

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

describe("character hairstyle live preview", () => {
  it("initializes one normalized appearance draft from the committed selection", () => {
    const appearanceModalSource = expectValidSection(
      sourceSection(
        characterSource,
        "                CharacterAppearanceModalReplica(",
        ["            } else {"]
      ),
      "                CharacterAppearanceModalReplica(",
      ["            } else {"]
    );

    expect(appearanceSource).toMatch(
      /init\(\s*initialSelection:\s*CharacterAppearanceSelection,/
    );
    expect(appearanceSource).toMatch(
      /var\s+normalizedSelection\s*=\s*initialSelection\s*normalizedSelection\.hair\s*=\s*CharacterHairSelectionStore\.normalizedHairAsset\(\s*initialSelection\.hair\s*\)\s*normalizedSelection\.back\s*=\s*""\s*_draftSelection\s*=\s*State\(initialValue:\s*normalizedSelection\)/
    );
    expect(appearanceSource).not.toContain("@State private var selectedHairAsset");
    expect(appearanceSource).not.toContain("_selectedHairAsset");
    expect(characterSource).toContain(
      "@State private var savedAppearance = CharacterAppearanceSelectionStore.selectedSelection()"
    );
    expect(characterSource).not.toContain("@State private var savedHairAsset");
    expect(appearanceModalSource).toMatch(
      /initialSelection:\s*savedAppearance,/
    );
    expect(appearanceModalSource).not.toContain("initialHairAsset:");
  });

  it("renders the selected hairstyle through the shared aligned preview", () => {
    const previewPanelSource = expectValidSection(
      sourceSection(appearanceSource, "    private var previewPanel", [
        "    private var wardrobePanel",
      ]),
      "    private var previewPanel",
      ["    private var wardrobePanel"]
    );
    const sharedPreviewSource = swiftStructSource(
      catalogSource,
      "CharacterAppearancePreview"
    );

    expect(previewPanelSource).toContain(
      "CharacterAppearancePreview(selection: draftSelection"
    );
    expect(sharedPreviewSource).toContain("case .hair:");
    expect(sharedPreviewSource).toContain("directHeadLayer(image)");
    expect(sharedPreviewSource).toContain("selection[category]");
    expect(sharedPreviewSource).toContain("CharacterWardrobeRig.baseAssetName");
    expect(sharedPreviewSource).toContain("wearableImage(for: .shoes)");
    expect(previewPanelSource).not.toContain('Image("8d3c")');
    expect(appearanceSource).not.toContain("selectedHairItem");
  });

  it("keeps all six child hairstyles selectable while clothing remains on separate layers", () => {
    for (const assetName of ["6bd", "27e", "50f", "62", "51", "df"]) {
      expect(catalogSource).toContain(`item("${assetName}"`);
    }
    for (const removed of ["3d8c", "8c8", "30b8", "922b", "b5a3", "b802"]) {
      expect(catalogSource).not.toContain(`item("${removed}"`);
    }
    expect(catalogSource).toContain('case .hair: "hair"');
    expect(catalogSource).toContain('default: "wear_\\(assetPrefix)_\\(assetName)"');
    expect(appearanceSource).toContain(
      "equipmentThumbnail(item, width: 202, height: 134)"
    );
    expect(appearanceSource).toMatch(
      /private func appearanceAsset[\s\S]*?Image\(name\)/
    );
  });

  it("shows hair-only artwork in hairstyle cards without a face or body", () => {
    const expectedHairOnlyThumbnails = {
      "6bd": "6bd",
      "27e": "27e",
      "50f": "50f",
      "62": "62 1",
      "51": "51",
      df: "df",
    };

    expect(appearanceSource).toContain("case .hair:");
    expect(appearanceSource).toContain("hairOnlyThumbnailAssetName(for: item.assetName)");
    expect(appearanceSource).toContain("hairOnlyThumbnail(");
    for (const [assetName, thumbnailName] of Object.entries(
      expectedHairOnlyThumbnails
    )) {
      expect(appearanceSource).toContain(
        `case "${assetName}": return "${thumbnailName}"`
      );
    }
  });

  it("uses the six child top states as torso-cropped card artwork", () => {
    for (const assetName of ["4b8d", "0877f", "4326", "a3075", "c198f", "cd96"]) {
      expect(appearanceSource).toContain(`case "${assetName}":`);
    }
    expect(appearanceSource).toContain("childTopThumbnailAssetName");
    expect(appearanceSource).not.toContain("topThumbnailAssetName");
  });

  it("keeps locked hairstyle cards inert", () => {
    const hairCardSource = expectValidSection(
      sourceSection(appearanceSource, "    private func hairCard", [
        "    private var equipmentSidecard",
      ]),
      "    private func hairCard",
      ["    private var equipmentSidecard"]
    );
    const guardIndex = hairCardSource.indexOf("guard !item.locked else { return }");
    const selectionIndex = hairCardSource.indexOf(
      "draftSelection[selectedCategory] = item.assetName"
    );

    expect(guardIndex).toBeGreaterThanOrEqual(0);
    expect(selectionIndex).toBeGreaterThan(guardIndex);
    expect(hairCardSource).not.toContain("selectedHairAsset");
  });

  it("forwards the full draft without persisting from the child modal", () => {
    const actionButtonsSource = expectValidSection(
      sourceSection(appearanceSource, "    private var actionButtons", [
        "    @ViewBuilder",
      ]),
      "    private var actionButtons",
      ["    @ViewBuilder"]
    );

    expect(actionButtonsSource).toMatch(
      /Button\s*\{\s*onSave\(draftSelection\)\s*\}\s*label:\s*\{[\s\S]*?Label\(\s*"保存装扮"/
    );
    expect(actionButtonsSource).not.toContain("CharacterAppearanceSelectionStore.save");
    expect(actionButtonsSource).not.toContain("CharacterHairSelectionStore.save");
  });

  it("commits the full selection through one parent coordinator before closing", () => {
    const appearanceModalSource = expectValidSection(
      sourceSection(
        characterSource,
        "                CharacterAppearanceModalReplica(",
        ["            } else {"]
      ),
      "                CharacterAppearanceModalReplica(",
      ["            } else {"]
    );
    const onSaveClosure =
      appearanceModalSource.match(
        /onSave:\s*\{\s*selection\s+in([\s\S]*?)\n\s*\}\s*\n\s*\)/
      )?.[1] ?? "";

    expect(onSaveClosure).toMatch(
      /guard\s+CharacterAppearanceSelectionStore\.save\(selection\)\s+else\s*\{\s*return\s*\}\s*savedAppearance\s*=\s*selection\s*isAppearancePresented\s*=\s*false/
    );
    expect(appearanceModalSource).not.toContain("CharacterHairSelectionStore.save");
  });

  it("validates selectable fields before persisting hair and non-back fields", () => {
    const selectionStoreSaveSource = expectValidSection(
      sourceSection(catalogSource, "    static func save(", [
        "struct CharacterAppearancePreview",
      ]),
      "    static func save(",
      ["struct CharacterAppearancePreview"]
    );
    const validationIndex = selectionStoreSaveSource.indexOf(
      "for category in CharacterAppearanceCategory.allCases where category != .back {"
    );
    const hairWriteIndex = selectionStoreSaveSource.indexOf(
      "guard CharacterHairSelectionStore.save(selection.hair, in: defaults) else { return false }"
    );
    const nonHairLoopIndex = selectionStoreSaveSource.indexOf(
      "for category in CharacterAppearanceCategory.allCases where category != .hair && category != .back"
    );
    const nonHairWriteIndex = selectionStoreSaveSource.indexOf("defaults.set(");

    expect(validationIndex).toBeGreaterThanOrEqual(0);
    expect(hairWriteIndex).toBeGreaterThan(validationIndex);
    expect(nonHairLoopIndex).toBeGreaterThan(hairWriteIndex);
    expect(nonHairWriteIndex).toBeGreaterThan(nonHairLoopIndex);
  });

  it("routes close as a discard without saving through the Store", () => {
    const appearanceModalSource = expectValidSection(
      sourceSection(
        characterSource,
        "                CharacterAppearanceModalReplica(",
        ["            } else {"]
      ),
      "                CharacterAppearanceModalReplica(",
      ["            } else {"]
    );
    const closeArgument = appearanceModalSource.match(
      /onClose:\s*(onClose|\{[\s\S]*?\})\s*,\s*onSave:/
    )?.[1] ?? "";

    expect(closeArgument).toMatch(/^onClose\s*$/);
    expect(closeArgument).not.toContain("CharacterHairSelectionStore.save");
    expect(closeArgument).not.toContain("CharacterAppearanceSelectionStore.save");
    expect(appearanceSource).toContain("Button(action: onClose)");
  });
});
