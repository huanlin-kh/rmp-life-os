import { existsSync, readFileSync } from "node:fs";
import sharp from "sharp";
import { describe, expect, it } from "vitest";

const catalogPath = "mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift";
const rigPath = "mylifeos/mylifeos/Views/CharacterWardrobeRig.swift";
const modalPath = "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const characterPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";

const catalogSource = existsSync(catalogPath) ? readFileSync(catalogPath, "utf8") : "";
const rigSource = existsSync(rigPath) ? readFileSync(rigPath, "utf8") : "";
const modalSource = existsSync(modalPath) ? readFileSync(modalPath, "utf8") : "";
const characterSource = readFileSync(characterPath, "utf8");

const wearableAssets = {
  hair: ["0205", "6b8a", "8fca", "6176", "cc6c", "c2c1"],
  top: ["5c2a", "9b67", "29d", "063e", "e9ff", "f60"],
  pants: ["3cd4", "9c1f", "af2c", "ec5e", "f146"],
  shoes: ["2f3c", "7dc9", "1aa9", "ea23", "f900"],
  accessory: ["24_c", "22_go", "16_y", "14_ro", "07_shell"],
  back: ["25_a", "19_a", "20_b", "21_tel", "23_r"],
};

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
    expect(rigSource).toContain("static let layerOrder: [CharacterWardrobeLayer] = [");
    expect(rigSource).toMatch(
      /\.back,\s*\.base,\s*\.top,\s*\.shoes,\s*\.pants,\s*\.accessory,\s*\.hair,/,
    );
  });

  it("renders every slot through the one fixed wardrobe rig", () => {
    const previewSource = swiftStructSource(catalogSource, "CharacterAppearancePreview");

    expect(previewSource).toContain("Image(CharacterWardrobeRig.baseAssetName)");
    expect(previewSource).toContain("CharacterWardrobeRig.previewViewport.width");
    expect(previewSource).toContain("CharacterWardrobeRig.previewCanvas.width");
    expect(previewSource).toContain("CharacterWardrobeRig.previewCenter");
    expect(previewSource).toContain("ForEach(CharacterWardrobeRig.layerOrder");
    expect(previewSource).toContain("fixedLayer(image(for: layer))");
    expect(previewSource).not.toContain("character_wardrobe_base_v3");
    expect(previewSource).not.toContain("wearableShoulderUnderlay");
    expect(previewSource).not.toContain("bodyVisibleHeight");

    for (const category of ["back", "pants", "top", "shoes", "accessory", "hair"]) {
      expect(previewSource).toContain(`case .${category}:`);
      expect(previewSource).toContain(`wearableImage(for: .${category})`);
    }
    expect(previewSource).toContain("selection[category]");
  });

  it("uses the shared preview for both draft and saved selections", () => {
    const draftPreviewStart = modalSource.indexOf("    private var previewPanel");
    const draftPreviewEnd = modalSource.indexOf(
      "    private var wardrobePanel",
      draftPreviewStart,
    );
    const draftPreviewSource = modalSource.slice(draftPreviewStart, draftPreviewEnd);

    expect(draftPreviewSource).toContain(
      "CharacterAppearancePreview(selection: draftSelection",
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
      "equipmentThumbnail(item, width: 202, height: 134)",
    );
    expect(modalSource).not.toContain(
      "appearanceAsset(item.assetName, width: 202, height: 134)",
    );
    expect(modalSource).toContain("case .pants, .shoes:");
    expect(modalSource).toContain(
      "selectedCategory.wearableAssetName(for: item.assetName)",
    );
    expect(modalSource).toContain("private func topThumbnailAssetName");
    for (const thumbnail of ["02_bro", "03_b", "09_teal", "11_or", "01_gree"]) {
      expect(modalSource).toContain(`return "${thumbnail}"`);
    }
    expect(modalSource).toMatch(
      /private func appearanceAsset[\s\S]*?Image\(name\)/,
    );
    expect(catalogSource).toContain('"wear_\\(assetPrefix)_\\(assetName)"');
  });

  it("keeps 7bd6 as the unique transparent fixed-canvas body asset", async () => {
    const basePath =
      "mylifeos/mylifeos/Assets.xcassets/7bd6.imageset/已移除背景的7bd6cb74f4ae4e4e4761e8a76d4d0c28.png";
    expect(existsSync(basePath)).toBe(true);

    const metadata = await sharp(basePath).metadata();
    expect(metadata.format).toBe("png");
    expect(metadata.width).toBe(1024);
    expect(metadata.height).toBe(1536);
    expect(metadata.hasAlpha).toBe(true);
    expect((rigSource.match(/baseAssetName/g) ?? [])).toHaveLength(1);
  });

  it("keeps all 32 wearable PNGs on the fixed transparent source canvas", async () => {
    const entries = Object.entries(wearableAssets).flatMap(([category, assets]) =>
      assets.map((asset) => {
        const imageSet = category === "top" ? asset : `wear_${category}_${asset}`;
        const imageSetPath = `mylifeos/mylifeos/Assets.xcassets/${imageSet}.imageset`;
        const contents = JSON.parse(readFileSync(`${imageSetPath}/Contents.json`, "utf8"));
        const filename = contents.images.find((image: { filename?: string }) => image.filename)?.filename;
        return { asset, path: `${imageSetPath}/${filename}` };
      }),
    );

    expect(entries).toHaveLength(32);

    for (const entry of entries) {
      expect(existsSync(entry.path), entry.path).toBe(true);
      const image = sharp(entry.path);
      const metadata = await image.metadata();
      expect.soft(metadata.format, entry.asset).toBe("png");
      expect.soft(metadata.width, entry.asset).toBe(1024);
      expect.soft(metadata.height, entry.asset).toBe(1536);
      expect.soft(metadata.hasAlpha, entry.asset).toBe(true);

      const { data, info } = await image.ensureAlpha().raw().toBuffer({ resolveWithObject: true });
      const alphaAt = (x: number, y: number) => data[(y * info.width + x) * info.channels + 3];
      for (const [x, y] of [[0, 0], [info.width - 1, 0], [0, info.height - 1], [info.width - 1, info.height - 1]]) {
        expect.soft(alphaAt(x, y), `${entry.asset} corner ${x},${y}`).toBe(0);
      }
    }
  });

  it("enlarges only the appearance-modal head region around the fixed neck anchor", () => {
    const previewSource = swiftStructSource(catalogSource, "CharacterAppearancePreview");

    expect(rigSource).toContain(
      "static let headCutout = CGRect(x: 140, y: 20, width: 260, height: 185)",
    );
    expect(rigSource).toContain(
      "static let enlargedHeadMask = CGRect(x: 120, y: 0, width: 300, height: 210)",
    );
    expect(rigSource).toContain(
      "static let headScaleAnchor = UnitPoint(x: 0.5, y: 190.0 / 850.0)",
    );
    expect(previewSource).toContain("let headScale: CGFloat");
    expect(previewSource).toContain("headScale: CGFloat = 1.0");
    expect(previewSource).toMatch(
      /fixedLayerStack\s*\.mask\(bodyWithoutHeadMask\)/,
    );
    expect(previewSource).toMatch(
      /fixedLayerStack\s*\.scaleEffect\(\s*headScale,\s*anchor:\s*CharacterWardrobeRig\.headScaleAnchor\s*\)\s*\.mask\(enlargedHeadRegionMask\)/,
    );
    expect(modalSource).toContain(
      "CharacterAppearancePreview(selection: draftSelection, headScale: 1.12)",
    );
    expect(characterSource).toContain(
      "CharacterAppearancePreview(selection: savedAppearance)",
    );
    expect(characterSource).not.toContain(
      "CharacterAppearancePreview(selection: savedAppearance, headScale:",
    );
  });
});
