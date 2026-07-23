import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const modalPath = "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const characterPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";

const catalogSource = existsSync(catalogPath) ? readFileSync(catalogPath, "utf8") : "";
const modalSource = existsSync(modalPath) ? readFileSync(modalPath, "utf8") : "";
const characterSource = readFileSync(characterPath, "utf8");

describe("character appearance preview alignment", () => {
  it("routes the shared appearance preview through the native 3D renderer", () => {
    const previewStart = catalogSource.indexOf("struct CharacterAppearancePreview");
    expect(previewStart).toBeGreaterThanOrEqual(0);

    const previewSource = catalogSource.slice(previewStart);
    expect(previewSource).toContain("Character3DPreview(selection: selection)");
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
  });
});
