import { existsSync, readFileSync } from "node:fs";
import sharp from "sharp";
import { describe, expect, it } from "vitest";

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const rigPath = "mylifeos/mylifeos/Views/CharacterWardrobeRig.swift";
const modalPath = "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const assetsRoot = "mylifeos/mylifeos/Assets.xcassets";
const catalogSource = readFileSync(catalogPath, "utf8");
const rigSource = readFileSync(rigPath, "utf8");
const modalSource = readFileSync(modalPath, "utf8");

const pants = [
  ["1fc4", "棕色束带工装裤"],
  ["5e33", "深青工具工装裤"],
  ["96a6", "棕色格纹工装裤"],
  ["262b", "紫晶暗影工装裤"],
  ["833", "棕色工具工装裤"],
  ["f93ff", "米色束带工装裤"],
] as const;
const legacyPants = ["3cd4", "9c1f", "af2c", "ec5e", "f146"];

function pantsCatalogSource() {
  const match = catalogSource.match(/\.pants:\s*\[([\s\S]*?)\],\s*\.shoes:/);
  return match?.[1] ?? "";
}

describe("character pants live switching", () => {
  it("registers exactly the six approved pants in the approved order", () => {
    const source = pantsCatalogSource();
    const rows = [...source.matchAll(/item\("([^"]+)",\s*"([^"]+)"\)/g)].map(
      ([, id, title]) => [id, title],
    );

    expect(rows).toEqual(pants);
    for (const legacy of legacyPants) expect(source).not.toContain(`"${legacy}"`);
    expect(catalogSource).toContain('var pants = "1fc4"');
  });

  it("uses the shared category subscript so a pants tap cannot reset sibling slots", () => {
    expect(modalSource).toContain("draftSelection[selectedCategory] = item.assetName");
    expect(modalSource).toContain("draftSelection[selectedCategory] == item.assetName");
    expect(modalSource).not.toMatch(/draftSelection\.(top|shoes|hair|accessory|back)\s*=/);
    expect(catalogSource).toContain('case .pants: "pants"');
    expect(catalogSource).toContain('"wear_\\(assetPrefix)_\\(assetName)"');
  });

  it("keeps 49b fixed while top pants and shoes remain independent layers", () => {
    expect(rigSource).toContain(
      'static let sourceBodyAssetName = "4391"',
    );
    expect(rigSource).toContain(
      'static let baseAssetName = "character_wardrobe_base_4391"',
    );
    expect(rigSource).toMatch(
      /\.base,\s*\.pants,\s*\.top,\s*\.shoes,\s*\.accessory,\s*\.hair,\s*\.back,/,
    );
    expect(catalogSource).toContain("Image(CharacterWardrobeRig.baseAssetName)");
    expect(catalogSource).not.toContain("Image(selection.shoes)");
    for (const category of ["top", "pants", "shoes"]) {
      expect(catalogSource).toContain(`wearableImage(for: .${category})`);
    }
    expect(rigSource).toContain("static let legacyPantsScaleY: CGFloat = 1.0");
    expect(rigSource).toContain("static let legacyPantsOffsetY: CGFloat = 24");
  });

  it("nudges only the plaid and amethyst pants right to cover the leg edge", () => {
    expect(rigSource).toMatch(
      /static func pantsOffsetX\(for assetName: String\) -> CGFloat \{[\s\S]*?case "96a6", "262b": 6[\s\S]*?default: 0[\s\S]*?\}/,
    );
    expect(catalogSource).toContain(
      ".offset(\n                    x: CharacterWardrobeRig.pantsOffsetX(for: selection.pants),\n                    y: CharacterWardrobeRig.legacyPantsOffsetY\n                )",
    );
  });

  it("ships six transparent fixed-canvas pants-only layers", async () => {
    for (const [id] of pants) {
      const imageSetPath = `${assetsRoot}/wear_pants_${id}.imageset`;
      const contentsPath = `${imageSetPath}/Contents.json`;
      expect(existsSync(contentsPath), contentsPath).toBe(true);
      const contents = JSON.parse(readFileSync(contentsPath, "utf8"));
      const filename = contents.images.find((image: { filename?: string }) => image.filename)?.filename;
      const imagePath = `${imageSetPath}/${filename}`;
      expect(existsSync(imagePath), imagePath).toBe(true);

      const image = sharp(imagePath).ensureAlpha();
      const metadata = await image.metadata();
      expect.soft(metadata.format, id).toBe("png");
      expect.soft(metadata.width, id).toBe(1024);
      expect.soft(metadata.height, id).toBe(1536);
      expect.soft(metadata.hasAlpha, id).toBe(true);

      const { data, info } = await image.raw().toBuffer({ resolveWithObject: true });
      const alphaAt = (x: number, y: number) => data[(y * info.width + x) * info.channels + 3];
      for (const [x, y] of [[0, 0], [1023, 0], [0, 1535], [1023, 1535]]) {
        expect.soft(alphaAt(x, y), `${id} corner ${x},${y}`).toBe(0);
      }

      let minY = info.height;
      let maxY = -1;
      let visiblePixels = 0;
      for (let y = 0; y < info.height; y += 1) {
        for (let x = 0; x < info.width; x += 1) {
          if (alphaAt(x, y) === 0) continue;
          minY = Math.min(minY, y);
          maxY = Math.max(maxY, y);
          visiblePixels += 1;
        }
      }

      expect.soft(minY, `${id} has no head/top pixels`).toBeGreaterThanOrEqual(560);
      expect.soft(maxY, `${id} has no shoe pixels`).toBeLessThanOrEqual(1130);
      expect.soft(visiblePixels, `${id} contains visible pants`).toBeGreaterThan(40_000);
    }
  });
});
