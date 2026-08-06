import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";
import sharp from "sharp";

const viewPath = "mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift";
const assetPath =
  "mylifeos/mylifeos/Assets.xcassets/b6be.imageset/b6be075489c28c3ba139ed4415d790d1.png";
const referencePath =
  "/Users/macmini/Library/Containers/com.tencent.qq/Data/Library/Application Support/QQ/nt_qq_dfc8d5c48355d8f5cba9b1e82745f6d4/nt_data/Pic/2026-08/Ori/7ffb9b3a987ea99f09408440f10c500f.png";

describe("problem solver action home", () => {
  it("provides the dedicated SwiftUI landing page", () => {
    expect(existsSync(viewPath)).toBe(true);
  });

  it("uses the supplied clean background and real controls", () => {
    const source = existsSync(viewPath) ? readFileSync(viewPath, "utf8") : "";

    expect(source).toContain('Image("b6be")');
    expect(source).toContain(".scaledToFill()");
    expect(source).toContain('Text("把这件事交给我")');
    expect(source).toContain('Text("说出你的困扰，我们一起找到解决办法~")');
    expect(source).toContain('Text("安全保密 · 仅你可见")');
    expect(source).toContain('accessibilityLabel("问题档案，暂未开放")');
    expect(source).toContain("ScrollView(.horizontal, showsIndicators: false)");
    expect(source).toContain("TextField(");
    expect(source).toContain("ActionHomeSurfaceSwitcher");
    expect(source).not.toMatch(/AIService|Repository|SwiftData|UserDefaults|@AppStorage/);
  });

  it("keeps the supplied raster dimensions", async () => {
    const asset = await sharp(assetPath).metadata();
    expect(asset.width).toBe(852);
    expect(asset.height).toBe(1847);

    if (existsSync(referencePath)) {
      const reference = await sharp(referencePath).metadata();
      expect(reference.width).toBe(853);
      expect(reference.height).toBe(1844);
    }
  });
});
