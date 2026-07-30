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
  top: ["4b8d", "0877f", "4326", "a3075", "c198f", "cd96"],
  pants: ["1fc4", "5e33", "96a6", "262b", "833", "f93ff"],
  shoes: ["2f3c", "7dc9", "1aa9", "ea23", "f900"],
  accessory: ["3b", "9a", "a0", "a4", "f3"],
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
    expect(rigSource).toContain(
      'static let sourceBodyAssetName = "4391"',
    );
    expect(rigSource).toContain(
      'static let baseAssetName = "character_wardrobe_base_4391"',
    );
    expect(rigSource).toContain(
      "static let childSourceCanvas = CGSize(width: 1086, height: 1448)",
    );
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
      /\.base,\s*\.pants,\s*\.top,\s*\.shoes,\s*\.accessory,\s*\.hair,\s*\.back,/,
    );
  });

  it("renders every slot through the one fixed wardrobe rig", () => {
    const previewSource = swiftStructSource(catalogSource, "CharacterAppearancePreview");

    expect(previewSource).toContain("Image(CharacterWardrobeRig.baseAssetName)");
    expect(previewSource).not.toContain("Image(selection.shoes)");
    expect(previewSource).toContain("CharacterWardrobeRig.previewViewport.width");
    expect(previewSource).toContain("CharacterWardrobeRig.previewCanvas.width");
    expect(previewSource).toContain("CharacterWardrobeRig.previewCenter");
    expect(previewSource).toContain("ForEach(CharacterWardrobeRig.layerOrder");
    expect(previewSource).toContain("fixedLayer(image(for: layer), layer: layer)");
    expect(previewSource).not.toContain("character_wardrobe_base_v3");
    expect(previewSource).not.toContain("wearableShoulderUnderlay");
    expect(previewSource).not.toContain("bodyVisibleHeight");

    for (const category of ["back", "pants", "top", "shoes", "accessory", "hair"]) {
      expect(previewSource).toContain(`case .${category}:`);
      expect(previewSource).toContain(`wearableImage(for: .${category})`);
    }
    expect(previewSource).toContain("selection[category]");
  });

  it("clips full-character top states and fits legacy layers to the child body", () => {
    const previewSource = swiftStructSource(catalogSource, "CharacterAppearancePreview");

    expect(rigSource).toContain(
      "static let topCoverageMask = CGRect(x: 130, y: 155, width: 280, height: 330)",
    );
    expect(rigSource).toContain(
      "static let topHeadExclusion = CGRect(x: 175, y: 35, width: 190, height: 145)",
    );
    expect(rigSource).not.toContain("directHeadBlendStart");
    expect(rigSource).not.toContain("directHeadBlendEnd");
    expect(rigSource).toContain("static let legacyHairScale: CGFloat = 1.0");
    expect(rigSource).toContain("static let legacyHairOffsetY: CGFloat = 0");
    expect(rigSource).toContain("static let legacyPantsScaleY: CGFloat = 1.0");
    expect(rigSource).toContain("static let legacyPantsOffsetY: CGFloat = 24");
    expect(rigSource).not.toContain("legacyShoesScaleX");
    expect(rigSource).not.toContain("legacyShoesScaleY");
    expect(rigSource).not.toContain("legacyShoesOffsetY");
    expect(rigSource).toContain(
      "static func baseFootCutout(for shoeAsset: String) -> CGRect",
    );
    expect(previewSource).toContain(
      "CharacterWardrobeRig.baseFootCutout(for: selection.shoes)",
    );
    expect(previewSource).toContain(".mask(topCoverageMask)");
    expect(previewSource).not.toContain("path.addEllipse(in:");
    expect(previewSource).not.toContain("directHeadBlendMask");
    expect(previewSource).toContain(
      "base.mask(baseVisibilityMask(removingHead: headScale == 1.0))",
    );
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
    expect(modalSource).toContain("private func childTopThumbnailAssetName");
    for (const thumbnail of ["4b8d", "0877f", "4326", "a3075", "c198f", "cd96"]) {
      expect(modalSource).toContain(`case "${thumbnail}"`);
    }
    expect(modalSource).toMatch(
      /private func appearanceAsset[\s\S]*?Image\(name\)/,
    );
    expect(catalogSource).toContain('default: "wear_\\(assetPrefix)_\\(assetName)"');
    expect(catalogSource).toContain('case "4b8d": "wear_top_4b8d"');
    expect(catalogSource).not.toContain("case .top: assetName");
    expect(catalogSource).not.toContain("shoeOverlayAssetName");
  });

  it("keeps all six replacement top materials on the fixed source canvas", async () => {
    for (const asset of wearableAssets.top) {
      const imageSetPath = `mylifeos/mylifeos/Assets.xcassets/${asset}.imageset`;
      const contents = JSON.parse(readFileSync(`${imageSetPath}/Contents.json`, "utf8"));
      const filename = contents.images.find((image: { filename?: string }) => image.filename)?.filename;
      const imagePath = `${imageSetPath}/${filename}`;
      expect(existsSync(imagePath), imagePath).toBe(true);

      const metadata = await sharp(imagePath).metadata();
      expect.soft(metadata.format, asset).toBe("png");
      expect.soft(metadata.width, asset).toBe(1024);
      expect.soft(metadata.height, asset).toBe(1536);
      expect.soft(metadata.hasAlpha, asset).toBe(true);
    }
    expect((rigSource.match(/baseAssetName/g) ?? [])).toHaveLength(1);
  });

  it("keeps all 27 non-top wearable PNGs on the fixed transparent source canvas", async () => {
    const entries = Object.entries(wearableAssets).flatMap(([category, assets]) =>
      category === "top" ? [] :
      assets.map((asset) => {
        const imageSet = `wear_${category}_${asset}`;
        const imageSetPath = `mylifeos/mylifeos/Assets.xcassets/${imageSet}.imageset`;
        const contents = JSON.parse(readFileSync(`${imageSetPath}/Contents.json`, "utf8"));
        const filename = contents.images.find((image: { filename?: string }) => image.filename)?.filename;
        return { asset, path: `${imageSetPath}/${filename}` };
      }),
    );

    expect(entries).toHaveLength(27);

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
      "static let headCutout = CGRect(x: 136, y: 20, width: 268, height: 188)",
    );
    expect(rigSource).toContain(
      "static let enlargedHeadMask = CGRect(x: 120, y: 0, width: 300, height: 210)",
    );
    expect(rigSource).toContain(
      "static let headScaleAnchor = UnitPoint(x: 0.5, y: 190.0 / 850.0)",
    );
    expect(previewSource).toContain("let headScale: CGFloat");
    expect(previewSource).toContain("headScale: CGFloat = 1.0");
    expect(previewSource).toContain(
      "ForEach(CharacterWardrobeRig.layerOrder, id: \\.self) { layer in",
    );
    expect(previewSource).toContain(
      "if layer != .back || !selection.back.isEmpty",
    );
    expect(previewSource).toContain(
      "if headScale != 1.0, shouldScaleHead(for: layer)",
    );
    expect(previewSource).toContain(
      "headAdjustedLayer(image(for: layer), layer: layer)",
    );
    expect(previewSource).toContain(
      "fixedLayer(image(for: layer), layer: layer)",
    );
    expect(previewSource).toMatch(
      /private var fixedLayerStack[\s\S]*?\.frame\(\s*width: CharacterWardrobeRig\.previewViewport\.width,\s*height: CharacterWardrobeRig\.previewViewport\.height\s*\)/,
    );

    const policyStart = previewSource.indexOf("private func shouldScaleHead");
    const adjustmentStart = previewSource.indexOf("private func headAdjustedLayer");
    const policySource = previewSource.slice(policyStart, adjustmentStart);
    expect(policySource).toMatch(/case \.base, \.hair:\s*true/);
    expect(policySource).toMatch(
      /case \.accessory:\s*\["3b", "a4"\]\.contains\(selection\.accessory\)/,
    );
    expect(policySource).toMatch(/case \.back, \.top, \.pants, \.shoes:\s*false/);
    for (const unscaledAccessory of ["9a", "a0", "f3"]) {
      expect(policySource).not.toContain(unscaledAccessory);
    }

    expect(previewSource).toMatch(
      /fixedLayer\(image, layer: layer\)\s*\.mask\(bodyWithoutHeadMask\)/,
    );
    expect(previewSource).toMatch(
      /fixedLayer\(image, layer: layer\)\s*\.mask\(headSourceRegionMask\)\s*\.scaleEffect\(\s*headScale,\s*anchor: CharacterWardrobeRig\.headScaleAnchor\s*\)\s*\.mask\(enlargedHeadRegionMask\)/,
    );

    const bodyMaskStart = previewSource.indexOf("private var bodyWithoutHeadMask");
    const sourceMaskStart = previewSource.indexOf("private var headSourceRegionMask");
    const enlargedMaskStart = previewSource.indexOf("private var enlargedHeadRegionMask");
    const bodyMaskSource = previewSource.slice(bodyMaskStart, sourceMaskStart);
    const sourceMaskSource = previewSource.slice(sourceMaskStart, enlargedMaskStart);
    expect(bodyMaskSource).toContain(
      "path.addRect(CharacterWardrobeRig.enlargedHeadMask)",
    );
    expect(bodyMaskSource).toContain("FillStyle(eoFill: true)");
    expect(bodyMaskSource).not.toContain("CharacterWardrobeRig.headCutout");
    expect(sourceMaskSource).toContain("CharacterWardrobeRig.headCutout");
    expect(sourceMaskSource).not.toContain("CharacterWardrobeRig.enlargedHeadMask");

    const scale = 1.12;
    const anchor = { x: 270, y: 190 };
    const source = { minX: 136, minY: 20, maxX: 404, maxY: 208 };
    const target = { minX: 120, minY: 0, maxX: 420, maxY: 210 };
    const scaled = {
      minX: anchor.x + (source.minX - anchor.x) * scale,
      minY: anchor.y + (source.minY - anchor.y) * scale,
      maxX: anchor.x + (source.maxX - anchor.x) * scale,
      maxY: anchor.y + (source.maxY - anchor.y) * scale,
    };
    const coverageGaps = [
      Math.max(0, scaled.minX - target.minX),
      Math.max(0, scaled.minY - target.minY),
      Math.max(0, target.maxX - scaled.maxX),
      Math.max(0, target.maxY - scaled.maxY),
    ];
    for (const gap of coverageGaps) expect(gap).toBeLessThanOrEqual(0.2);

    expect(modalSource).toContain(
      "CharacterAppearancePreview(selection: draftSelection)",
    );
    expect(modalSource).not.toContain("headScale: 1.12");
    expect(characterSource).toContain(
      "CharacterAppearancePreview(selection: savedAppearance)",
    );
    expect(characterSource).not.toContain(
      "CharacterAppearancePreview(selection: savedAppearance, headScale:",
    );
  });
});
