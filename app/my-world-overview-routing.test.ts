import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const overviewSource = readFileSync("mylifeos/mylifeos/Views/MyWorldOverviewPage.swift", "utf8");
const actionSource = readFileSync("mylifeos/mylifeos/Views/ActionPageLayout.swift", "utf8");
const homeSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");

describe("MyWorldOverviewPage routing", () => {
  it("lets HomeView present the world overview and secondary pages in one cover", () => {
    expect(actionSource).toContain("let onSelectTab: ((MainTab) -> Void)?");
    expect(actionSource).toContain("let onOpenWorldOverview: (() -> Void)?");
    expect(actionSource).not.toContain("MyWorldOverviewPage(");
    expect(actionSource).not.toContain("showWorldOverviewPage = false");
    expect(actionSource).not.toContain("onSelectTab?(tab)");
    expect(homeSource).toContain("private enum WorldPresentation: Identifiable, Equatable");
    expect(homeSource).toContain("@State private var worldPresentation: WorldPresentation?");
    expect(homeSource).toContain("private enum HomeModalPresentation: Identifiable, Equatable");
    expect(homeSource).toContain(".fullScreenCover(item: activeHomeModalPresentation)");
    expect(homeSource).not.toContain(".fullScreenCover(item: $worldPresentation)");
    expect(homeSource).not.toContain(".fullScreenCover(item: $presentedSecondaryPage)");
    expect(homeSource).toContain("case .world(let worldPresentation):");
    expect(homeSource).toContain("worldPresentationContent(for: worldPresentation)");
    expect(homeSource).toContain("worldPresentation = .secondary(tab)");
    expect(homeSource).toContain("onSelectTab: { page in");
    expect(homeSource).toContain("openSecondaryPage(page, source: \"action_page\")");
    expect(homeSource).toContain("onOpenWorldOverview: {");
    expect(homeSource).toContain("openWorldOverview(source: \"action_page\")");
  });

  it("keeps the local backpack start and shop controls on the world overview", () => {
    expect(overviewSource).toContain("onOpenBackpack");
    expect(overviewSource).toContain("onStartAction");
    expect(overviewSource).toContain("onOpenShop");
    expect(homeSource).toContain("onOpenBackpack: {");
    expect(homeSource).toContain("worldPresentation = .secondary(.base)");
    expect(homeSource).toContain("NotificationCenter.default.post(name: .baseRequestOpenBackpack");
    expect(homeSource).toContain("onOpenShop: {");
    expect(homeSource).toContain("NotificationCenter.default.post(name: .baseRequestOpenSeaBreezeShop");
  });

  it("returns from world secondary pages back to the world overview page", () => {
    expect(homeSource).toContain("secondaryPage(for: page)");
    expect(homeSource).toContain("worldSecondaryBackButton");
    expect(homeSource).toContain("returnToMyWorldOverview()");
    expect(homeSource).toContain("worldPresentation = .overview");
    expect(homeSource).not.toContain("NotificationCenter.default.post(name: .actionRequestOpenMyWorldOverview");
    expect(homeSource).toContain("case .blueprint, .insight, .honor, .base:");
    expect(homeSource).toContain('.accessibilityLabel("返回我的世界")');

    expect(homeSource).toContain(".onReceive(NotificationCenter.default.publisher(for: .actionRequestOpenMyWorldOverview))");
    expect(homeSource).toContain("openWorldOverview(source: \"notification\")");
    expect(actionSource).not.toContain(".onReceive(NotificationCenter.default.publisher(for: .actionRequestOpenMyWorldOverview))");
    expect(actionSource).not.toContain("showWorldOverviewPage = true");
  });
});
