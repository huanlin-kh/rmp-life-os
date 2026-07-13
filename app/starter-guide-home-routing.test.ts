import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");

describe("starter guide home routing", () => {
  it("uses the starter guide as the first root screen for users who have not completed the current onboarding", () => {
    expect(source).toContain('private static let starterGuideSeenKey = "hasSeenStarterGuideV3"');
    expect(source).toContain("@AppStorage(Self.starterGuideSeenKey) private var hasSeenStarterGuide = false");
    expect(source).toContain("_showingStarterGuide = State(initialValue: !UserDefaults.standard.bool(forKey: Self.starterGuideSeenKey))");
    expect(source).toContain("@State private var beginnerExpeditionFocusActive = false");
    expect(source).toContain("if showingStarterGuide {\n            ZStack");
    expect(source).toContain("if beginnerExpeditionFocusActive {\n                    homeShell");
    expect(source).toContain(".opacity(beginnerExpeditionFocusPresented ? 0 : 1)");
    expect(source).toContain(".opacity(beginnerExpeditionFocusPresented ? 1 : 0)");
    expect(source).toContain(".allowsHitTesting(beginnerExpeditionFocusPresented)");
    expect(source).toContain("StarterGuidePage(");
    expect(source).toContain("hasSeenStarterGuide = true");
    expect(source).toContain("showingStarterGuide = false");
    expect(source).not.toContain(".fullScreenCover(isPresented: $showingStarterGuide)");
    expect(source).not.toContain("hasSeenStarterGuideV2");
  });
});
