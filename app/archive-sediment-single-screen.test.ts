import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const overviewSource = readFileSync(
  "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift",
  "utf8",
);
const sedimentPageSource =
  overviewSource.match(
    /private struct MyWorldLifeArchiveSedimentPage[\s\S]*?private struct MyWorldLifeArchiveStatusPage/,
  )?.[0] ?? "";

describe("sediment archive single-screen layout", () => {
  it("uses one module gap and keeps the final content above the bottom navigation", () => {
    expect(sedimentPageSource).toContain("let sedimentModuleGap = 18 * s");
    expect(sedimentPageSource).toContain("let heroBottomY = heroCenterY + 90 * s");
    expect(sedimentPageSource).toContain("let bottomNavTopY = h - navBottomPadding - 114 * s");
    expect(sedimentPageSource).toContain("let availableModuleHeight = max(610 * s, bottomNavTopY - heroBottomY - 3 * sedimentModuleGap)");
    expect(sedimentPageSource).toContain("let assetModuleHeight = availableModuleHeight * 0.54");
    expect(sedimentPageSource).toContain("let recentModuleHeight = availableModuleHeight - assetModuleHeight");
    expect(sedimentPageSource).toContain("let contentOffsetY = min(0, bottomNavTopY - sedimentModuleGap - contentBottomY)");
    expect(sedimentPageSource).toContain(".offset(x: ox, y: max(0, oy) + contentOffsetY)");
    expect(sedimentPageSource).toContain("sedimentAssetOverview(height: assetModuleHeight, scale: s)");
    expect(sedimentPageSource).toContain("sedimentRecentItems(height: recentModuleHeight, scale: s)");
    expect(sedimentPageSource).toContain("let contentScale = min(max(height / (310 * s), 1), 1.45)");
    expect(sedimentPageSource).toContain("let contentScale = min(max(height / (300 * s), 1), 1.45)");
    expect(sedimentPageSource).toContain(".frame(width: 704 * s, height: 104 * s)");
  });

  it("retains every requested module and all content rows", () => {
    expect(sedimentPageSource).toContain("sedimentTitle(scale: s)");
    expect(sedimentPageSource).toContain("sedimentSegments(scale: s)");
    expect(sedimentPageSource).toContain("sedimentCategoryTabs(scale: s)");
    expect(sedimentPageSource).toContain("sedimentHeroBanner(scale: s)");
    expect(sedimentPageSource).toContain("sedimentAssetOverview(height: assetModuleHeight, scale: s)");
    expect(sedimentPageSource).toContain("sedimentRecentItems(height: recentModuleHeight, scale: s)");
    expect(sedimentPageSource).toContain("sedimentBottomNav(scale: s)");
    expect(sedimentPageSource.match(/sedimentAssetCard\(/g)?.length).toBeGreaterThanOrEqual(7);
    expect(sedimentPageSource.match(/sedimentRecentRow\(/g)?.length).toBeGreaterThanOrEqual(4);
  });

  it("exposes selected archive and category state without relying on color", () => {
    expect(sedimentPageSource).toContain('.accessibilityLabel("\\(title)，\\(subtitle)")');
    expect(sedimentPageSource).toContain(
      '.accessibilityValue(selected ? "当前档案" : "可切换")',
    );
    expect(sedimentPageSource).toContain('.accessibilityLabel("\\(title)，\\(value) 条")');
    expect(sedimentPageSource).toContain(
      '.accessibilityValue(selected ? "已选择" : "未选择")',
    );
    expect(sedimentPageSource.match(/accessibilityAddTraits\(selected \? \.isSelected : \[\]\)/g)).toHaveLength(2);
  });
});
