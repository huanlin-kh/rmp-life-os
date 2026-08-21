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
      /var\s+normalizedSelection\s*=\s*initialSelection\s*normalizedSelection\.hair\s*=\s*CharacterHairSelectionStore\.normalizedHairAsset\(\s*initialSelection\.hair\s*\)\s*_draftSelection\s*=\s*State\(initialValue:\s*normalizedSelection\)/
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
    expect(sharedPreviewSource).toContain("wearableImage(for: .hair)");
    expect(sharedPreviewSource).toContain("selection[category]");
    expect(sharedPreviewSource).toContain("CharacterWardrobeRig.baseAssetName");
    expect(previewPanelSource).not.toContain('Image("8d3c")');
    expect(appearanceSource).not.toContain("selectedHairItem");
  });

  it("keeps all catalog hairstyles selectable while PNGs remain card-only", () => {
    for (const assetName of ["0205", "6b8a", "8fca", "6176", "cc6c", "c2c1"]) {
      expect(catalogSource).toContain(`item("${assetName}"`);
    }
    expect(appearanceSource).toContain(
      "equipmentThumbnail(item, width: 202, height: 134)"
    );
    expect(appearanceSource).toMatch(
      /private func appearanceAsset[\s\S]*?Image\(name\)/
    );
  });

  it("uses the six child top states as torso-cropped card artwork", () => {
    for (const assetName of ["7ac1", "ad4ca", "b149", "c24b", "d395", "f2a3"]) {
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
    expect(hairCardSource).toContain(".disabled(item.locked)");
    expect(hairCardSource).toContain(
      '.accessibilityValue(selected ? "已选择" : (item.locked ? "未解锁" : "可选择"))'
    );
    expect(hairCardSource).toContain(
      ".accessibilityAddTraits(selected ? .isSelected : [])"
    );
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
    expect(actionButtonsSource).toContain(
      '.accessibilityHint("保存当前预览中的完整装扮")'
    );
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

  it("validates the full selection before persisting hair and non-hair fields", () => {
    const selectionStoreSaveSource = expectValidSection(
      sourceSection(catalogSource, "    static func save(", [
        "struct CharacterAppearancePreview",
      ]),
      "    static func save(",
      ["struct CharacterAppearancePreview"]
    );
    const validationIndex = selectionStoreSaveSource.indexOf(
      "for category in CharacterAppearanceCategory.allCases {"
    );
    const hairWriteIndex = selectionStoreSaveSource.indexOf(
      "guard CharacterHairSelectionStore.save(selection.hair, in: defaults) else { return false }"
    );
    const nonHairLoopIndex = selectionStoreSaveSource.indexOf(
      "for category in CharacterAppearanceCategory.allCases where category != .hair"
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
