import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync("mylifeos/mylifeos/Views/MyWorldOverviewPage.swift", "utf8");
const overviewPageSource =
  source.match(/struct MyWorldOverviewPage[\s\S]*?private struct MyWorldLifeTrackPage/)?.[0] ?? "";
const worldContentSource =
  source.match(/private func worldContent\([\s\S]*?private func bottomNav\(/)?.[0] ?? "";
const modulePillSource =
  source.match(/private func modulePill[\s\S]*?private func todayProgressCard/)?.[0] ?? "";

describe("MyWorldOverviewPage safe-area background", () => {
  it("extends the island background behind the bottom home indicator area", () => {
    expect(source).toContain("static let refW: CGFloat = 430");
    expect(source).toContain("static let refH: CGFloat = 932");
    expect(source).toContain("let safeTop = max(geo.safeAreaInsets.top, AppSafeAreaInset.keyWindowTop())");
    expect(source).toContain("let safeBottom = max(geo.safeAreaInsets.bottom, AppSafeAreaInset.keyWindowBottom())");
    expect(source).toContain("let screenH = max(h, UIScreen.main.bounds.height)");
    expect(source).toContain("let backgroundBottomBleed = safeBottom + 26 * s");
    expect(source).toContain("let backgroundH = screenH + safeTop + backgroundBottomBleed");
    expect(source).toContain(".frame(width: w, height: backgroundH)");
    expect(source).toContain(".offset(y: backgroundYOffset)");
    expect(source).toContain(".frame(width: w, height: screenH)");
  });

  it("moves the island art down without adding a white bottom gradient", () => {
    expect(source).toContain("let backgroundYOffset = min(0, 46 * s - safeTop)");
    expect(source).toContain(".offset(y: backgroundYOffset)");
    expect(source).not.toContain("LinearGradient(\n                    colors: [");
    expect(source).not.toContain("Color(red: 0.94, green: 0.985, blue: 1.0).opacity(0.90)");
  });

  it("locks island modules in place and pins the local utility bar in the bottom water area", () => {
    expect(source).toContain("let contentTopOffset = max(72 * s, safeTop + 18 * s)");
    expect(source).toContain("let bottomNavVisualBottomInset = 10 * s");
    expect(source).toMatch(
      /worldContent\(\s*scale: s,\s*contentTopOffset: contentTopOffset,/
    );
    expect(source).toMatch(
      /private func worldContent\(\s*scale s: CGFloat,\s*contentTopOffset: CGFloat,/
    );
    expect(worldContentSource).not.toContain("ScrollView(.vertical, showsIndicators: false)");
    expect(source).toContain(".offset(y: contentTopOffset)");
    expect(source).toContain(".overlay(alignment: .bottom)");
    expect(source).toContain("bottomNav(scale: s,");
    expect(source).toContain(".padding(.bottom, bottomNavVisualBottomInset)");
    expect(source).toContain("private func bottomNav");
    expect(source).toContain("private func bottomNavCircle");
    expect(overviewPageSource).not.toContain("RoundedRectangle(cornerRadius: 26 * s, style: .continuous)");
    expect(overviewPageSource).not.toContain("let bottomNavY =");
    expect(overviewPageSource).not.toContain(".position(x: w / 2, y: bottomNavY)");
    expect(overviewPageSource).not.toContain("worldContent(scale: s, contentTopOffset: contentTopOffset, safeBottom: safeBottom)");
  });

  it("places the three progress cards in the upper info area above the bottom nav", () => {
    expect(source).toContain("static let progressCardCenters: [CGFloat] = [652, 738, 822]");
    expect(source).toContain("MyWorldUI.progressCardCenters[0] * s");
    expect(source).toContain("MyWorldUI.progressCardCenters[1] * s");
    expect(source).toContain("MyWorldUI.progressCardCenters[2] * s");
    expect(source).toContain(".frame(width: 394 * s, height: 72 * s)");
    expect(source).toContain(".frame(width: 394 * s, height: 80 * s, alignment: .topLeading)");
    expect(source).toContain(".frame(width: 394 * s, height: 78 * s)");
    expect(source).toContain("static let bottomNavHeight: CGFloat = 96");
    expect(source).toContain("(emphasized ? 68 : 56)");
  });

  it("keeps the map action in its original overlay position", () => {
    expect(source).toContain("Text(\"查看我的人生 ›\")");
    expect(source).not.toContain("Text(\"查看人生地图 ›\")");
    expect(source).toContain(".frame(width: 100 * s, height: 54 * s)");
    expect(source).toContain(".position(x: 268 * s, y: 29 * s)");
    expect(source).toContain(".position(x: 291 * s, y: 50 * s)");
  });

  it("keeps the streak count legible in dark mode", () => {
    expect(source).toContain("Text(\"12\")");
    expect(source).toContain(".foregroundStyle(MyWorldUI.ink)");
  });

  it("shows full secondary labels on island modules", () => {
    expect(source).toContain("width: CGFloat = 118");
    expect(modulePillSource).not.toContain(".lineLimit(1)");
    expect(modulePillSource).toContain("fixedSize(horizontal: true, vertical: false)");
  });

  it("wires overview pills to secondary pages", () => {
    expect(source).toContain("let onOpenSecondaryPage: (MainTab) -> Void");
    expect(source).toContain("let onOpenBackpack: () -> Void");
    expect(source).toContain("let onStartAction: () -> Void");
    expect(source).toContain("let onOpenShop: () -> Void");
    expect(source).not.toContain("let onSelectTab: (MainTab) -> Void");
    expect(source).toContain("modulePill(icon: \"🗺️\", title: \"蓝图\", subtitle: \"规划你的未来\", scale: s, action: { onOpenSecondaryPage(.blueprint) })");
    expect(source).toContain("modulePill(icon: \"❤️\", title: \"认知\", subtitle: \"升级你的思维\", scale: s, action: { onOpenSecondaryPage(.insight) })");
    expect(source).toContain("modulePill(icon: \"🏆\", title: \"荣耀\", subtitle: \"见证你的成长\", scale: s, action: { onOpenSecondaryPage(.honor) })");
    expect(source).toContain("modulePill(icon: \"🏠\", title: \"小屋基地\", subtitle: \"打造你的家园\", scale: s, width: 118, action: { onOpenSecondaryPage(.base) })");
  });
});
