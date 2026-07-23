import { rename } from "node:fs/promises";
import path from "node:path";
import sharp from "sharp";

const assetRoot = "mylifeos/mylifeos/Assets.xcassets";
const canvas = { width: 1024, height: 1536 };
const oldBodyCenterX = 445.5;
const fixedBodyCenterX = 503;

const wearableAssets = {
  hair: ["0205", "6b8a", "8fca", "6176", "cc6c", "c2c1"],
  top: ["01_gree", "02_bro", "03_b", "09_teal", "11_or"],
  pants: ["04_bei", "05_", "06_pl", "10_t", "12_da"],
  shoes: ["08_br", "13_b", "15_b", "17_br", "18_m"],
  accessory: ["24_c", "22_go", "16_y", "14_ro", "07_shell"],
  back: ["25_a", "19_a", "20_b", "21_tel", "23_r"],
};

// The source overlays share the old 891 x 1765 rig. Each slot is mapped once
// onto the fixed 7bd6 body anchors, then stored as a full-size transparent PNG.
const transforms = {
  hair: { scaleX: 1.1, scaleY: 1.2, top: 20 },
  top: { scaleX: 1, scaleY: 0.915, top: 3 },
  pants: { scaleX: 0.9, scaleY: 0.915, top: 3 },
  shoes: { scaleX: 1.5, scaleY: 0.915, top: 88 },
  accessory: { scaleX: 0.9, scaleY: 0.915, top: 3 },
  back: { scaleX: 0.9, scaleY: 0.915, top: 3 },
};

let normalizedCount = 0;

for (const [category, assets] of Object.entries(wearableAssets)) {
  const transform = transforms[category];
  for (const asset of assets) {
    const name = `wear_${category}_${asset}`;
    const file = path.join(assetRoot, `${name}.imageset`, `${name}.png`);
    const temporaryFile = `${file}.normalized.png`;
    const metadata = await sharp(file).metadata();

    if (metadata.width === canvas.width && metadata.height === canvas.height) {
      continue;
    }
    if (metadata.width !== 891 || metadata.height !== 1765) {
      throw new Error(`${file} has unsupported canvas ${metadata.width}x${metadata.height}`);
    }

    const scaledWidth = Math.round(metadata.width * transform.scaleX);
    const scaledHeight = Math.round(metadata.height * transform.scaleY);
    const left = Math.round(fixedBodyCenterX - oldBodyCenterX * transform.scaleX);
    const top = transform.top;
    const overlayHeight = Math.min(scaledHeight, canvas.height - top);
    const overlay = await sharp(file)
      .resize(scaledWidth, scaledHeight, { fit: "fill", kernel: sharp.kernel.lanczos3 })
      .extract({ left: 0, top: 0, width: scaledWidth, height: overlayHeight })
      .png()
      .toBuffer();

    await sharp({
      create: {
        width: canvas.width,
        height: canvas.height,
        channels: 4,
        background: { r: 0, g: 0, b: 0, alpha: 0 },
      },
    })
      .composite([{ input: overlay, left, top }])
      .png()
      .toFile(temporaryFile);
    await rename(temporaryFile, file);
    normalizedCount += 1;
  }
}

console.log(
  `Normalized ${normalizedCount} wardrobe overlays; all 31 use the fixed 1024x1536 rig.`,
);
