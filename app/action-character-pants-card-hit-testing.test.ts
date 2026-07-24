import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift",
  "utf8",
);

function swiftFunctionBody(signature: string): string {
  const start = source.indexOf(signature);
  if (start === -1) {
    throw new Error(`Could not find Swift function ${signature}`);
  }

  const braceStart = source.indexOf("{", start);
  let depth = 0;
  for (let index = braceStart; index < source.length; index += 1) {
    const character = source[index];
    if (character === "{") depth += 1;
    if (character === "}") depth -= 1;
    if (depth === 0) return source.slice(braceStart + 1, index);
  }

  throw new Error(`Could not extract Swift function body for ${signature}`);
}

describe("Character appearance wardrobe card hit testing", () => {
  const hairCard = swiftFunctionBody("private func hairCard(_ item: CharacterAppearanceItem) -> some View");
  const croppedEquipmentAsset = swiftFunctionBody("private func croppedEquipmentAsset(");

  it("bounds each wardrobe card's tap target to its visible rounded card", () => {
    const cardBackground = hairCard.indexOf("RoundedRectangle(cornerRadius: 18, style: .continuous)");
    const contentShape = hairCard.indexOf(
      ".contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))",
    );

    expect(cardBackground).toBeGreaterThan(-1);
    expect(contentShape).toBeGreaterThan(cardBackground);
  });

  it("makes transformed cropped equipment thumbnails decorative for hit testing", () => {
    expect(croppedEquipmentAsset).toMatch(
      /\.clipped\(\)\s*\.allowsHitTesting\(false\)/,
    );
  });

  it("keeps the generic unlocked-item selection action enabled", () => {
    expect(hairCard).toMatch(
      /guard !item\.locked else \{ return \}\s*draftSelection\[selectedCategory\] = item\.assetName/,
    );
    expect(hairCard.match(/\bguard\b/g) ?? []).toHaveLength(1);
    expect(hairCard).not.toContain(".disabled(true)");
  });
});
