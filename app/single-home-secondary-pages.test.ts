import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const homeSource = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const containerSource = readFileSync("mylifeos/mylifeos/Views/GamePageContainer.swift", "utf8");
const contentViewSource = readFileSync("mylifeos/mylifeos/ContentView.swift", "utf8");
const overviewSource = readFileSync("mylifeos/mylifeos/Views/MyWorldOverviewPage.swift", "utf8");
const backpackSource = readFileSync("mylifeos/mylifeos/Views/BackpackPageLayout.swift", "utf8");

describe("single home with secondary world pages", () => {
  it("uses Action as the only root page and presents former tabs as secondary pages", () => {
    expect(homeSource).not.toContain("@State private var selectedTab");
    expect(homeSource).not.toContain("private var currentTabContainer");
    expect(homeSource).not.toContain("switch selectedTab");
    expect(homeSource).toContain("@State private var presentedSecondaryPage: MainTab?");
    expect(homeSource).toContain("private var actionRootPage: some View");
    expect(homeSource).toContain("private var activeHomeModalPresentation: Binding<HomeModalPresentation?>");
    expect(homeSource).toContain(".fullScreenCover(item: activeHomeModalPresentation)");
    expect(homeSource).toContain("case .secondary(let page):");
    expect(homeSource).toContain("worldSecondaryPageShell(for: page)");
  });

  it("does not render any global bottom navigation bars", () => {
    expect(containerSource).not.toContain("BottomNavigationView(selected:");
    expect(backpackSource).not.toContain("BottomNavigationView(selected:");
  });

  it("hides the system status bar globally so no page shows fixed time battery or signal chrome", () => {
    expect(contentViewSource).toContain(".statusBarHidden(true)");
    expect(contentViewSource).toContain("StatusBarHiddenBridge(hidden: true)");
    expect(containerSource).toContain(".statusBarHidden(true)");
    expect(containerSource).toContain("StatusBarHiddenBridge(hidden: true)");
    expect(containerSource).not.toContain(".statusBarHidden(selectedTab == .alliance)");
  });

  it("keeps My World modules as secondary-page launchers with its local utility bar", () => {
    expect(overviewSource).not.toContain("let onSelectTab: (MainTab) -> Void");
    expect(overviewSource).toContain("let onOpenSecondaryPage: (MainTab) -> Void");
    expect(overviewSource).toContain("private func bottomNav");
    expect(overviewSource).toContain("bottomNav(scale: s,");
    expect(overviewSource).toContain("action: { onOpenSecondaryPage(.blueprint) }");
    expect(overviewSource).toContain("action: { onOpenSecondaryPage(.insight) }");
    expect(overviewSource).toContain("action: { onOpenSecondaryPage(.honor) }");
    expect(overviewSource).toContain("action: { onOpenSecondaryPage(.base) }");
  });
});
