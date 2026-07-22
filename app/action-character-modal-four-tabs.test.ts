import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const characterPath = "mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift";
const performancePath = "mylifeos/mylifeos/Views/PerformanceRecordModalReplica.swift";
const placeholderPath = "mylifeos/mylifeos/Views/CharacterFeaturePlaceholderModalReplica.swift";

const characterSource = readFileSync(characterPath, "utf8");
const performanceSource = readFileSync(performancePath, "utf8");
const placeholderSource = existsSync(placeholderPath) ? readFileSync(placeholderPath, "utf8") : "";

describe("character modal four-tab sizing", () => {
  it("keeps one presentation shell for all four pages", () => {
    expect(characterSource).toContain("private var selectedCanvas: some View");
    for (const tab of ["character", "performance", "adventure", "tower"]) {
      expect(characterSource).toContain(`case .${tab}:`);
    }
    expect(performanceSource).not.toContain("GeometryReader");
    expect(placeholderSource).not.toContain("GeometryReader");
  });

  it("supports all four tabs inside the existing modal state", () => {
    expect(characterSource).toContain("case adventure");
    expect(characterSource).toContain("case tower");
    expect(characterSource).toContain("selectedTab = tab");
    for (const id of ["characterTab", "performanceTab", "adventureTab", "towerTab"]) {
      expect(characterSource).toContain(`action.characterInfoModal.${id}`);
    }
  });

  it("shows sized placeholder canvases for unfinished pages", () => {
    expect(characterSource).toContain('title: "冒险"');
    expect(characterSource).toContain('title: "无尽之塔"');
    expect(placeholderSource).toContain('Text("功能开发中")');
    expect(placeholderSource).toContain("CharacterInfoModalReplica.referenceSize");
  });
});
