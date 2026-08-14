import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync("mylifeos/mylifeos/Views/HomeView.swift", "utf8");
const rootSource = readFileSync(
  "mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift",
  "utf8",
);
const routerSource = readFileSync(
  "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift",
  "utf8",
);

describe("starter guide home routing", () => {
  it("uses the starter guide as the first root screen for users who have not completed the current onboarding", () => {
    expect(source).toContain("_showingStarterGuide = State(initialValue: ApplicationCompositionRoot.shouldPresentStarterGuideOnLaunch())");
    expect(source).not.toContain("@AppStorage");
    expect(source).not.toContain("UserDefaults.standard");
    expect(rootSource).toContain("static func shouldPresentStarterGuideOnLaunch(preferences: UserDefaults = .standard) -> Bool");
    expect(rootSource).toContain('!preferences.bool(forKey: "hasSeenStarterGuideV3")');
    expect(routerSource).toContain('static let starterGuideSeen = "hasSeenStarterGuideV3"');
    expect(routerSource).toContain("hasSeenStarterGuide: defaults.bool(forKey: LifecycleKey.starterGuideSeen)");
    expect(source).toContain("@State private var beginnerExpeditionFocusActive = false");
    expect(source).toContain("if showingStarterGuide {\n            ZStack");
    expect(source).toContain("if beginnerExpeditionFocusActive {\n                    homeShell");
    expect(source).toContain(".opacity(beginnerExpeditionFocusPresented ? 0 : 1)");
    expect(source).toContain(".opacity(beginnerExpeditionFocusPresented ? 1 : 0)");
    expect(source).toContain(".allowsHitTesting(beginnerExpeditionFocusPresented)");
    expect(source).toContain("StarterGuidePage(");
    expect(source).toContain("applicationIntent.updateLifecycleFlag(.starterGuideSeen, value: true)");
    expect(source).toContain("showingStarterGuide = false");
    expect(source).not.toContain(".fullScreenCover(isPresented: $showingStarterGuide)");
    expect(source).not.toContain("hasSeenStarterGuideV2");
  });
});
