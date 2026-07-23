import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const appearancePath =
  "mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift";
const appearanceSource = readFileSync(appearancePath, "utf8");
const previewPanel = appearanceSource.slice(
  appearanceSource.indexOf("    private var previewPanel"),
  appearanceSource.indexOf("    private var wardrobePanel")
);

describe("character appearance equipment sidecard", () => {
  it("places the four existing equipment bonuses beside the character preview", () => {
    expect(previewPanel).toContain("equipmentSidecard");
    expect(previewPanel).toContain(".position(x: 244, y: 835)");

    for (const row of [
      'equipmentRow(asset: "c45e", name: "探险外套", detail: "主线推进成长值", value: "+5%")',
      'equipmentRow(asset: "bff61", name: "海风长靴", detail: "专注局经验", value: "+3%")',
      'equipmentRow(asset: "ee2e9", name: "星辰徽章", detail: "完成任务成长值", value: "+4%")',
      'equipmentRow(asset: "b371", name: "旅行背包", detail: "行动完成额外", value: "+2 晶石")',
    ]) {
      expect(previewPanel).toContain(row);
    }
  });

  it("removes aggregate power copy and gives the rating card a filled background", () => {
    expect(appearanceSource).not.toContain('Text("装扮战力")');
    expect(appearanceSource).not.toContain('Text("286")');
    expect(appearanceSource).not.toContain("bonusPill(");
    expect(appearanceSource).toContain(
      "RoundedRectangle(cornerRadius: 16, style: .continuous)\n                .fill(cardFill)"
    );
  });
});
