import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const overviewSource = readFileSync(
  "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift",
  "utf8",
);
const sedimentWorksPanelSource =
  overviewSource.match(
    /private func sedimentWorksPanel[\s\S]*?private func sedimentExperiencePanel/,
  )?.[0] ?? "";

describe("sediment archive works panel", () => {
  it("uses the clean 03c artwork for the RMP Life OS work", () => {
    expect(sedimentWorksPanelSource).toContain('Image("03c")');
    expect(sedimentWorksPanelSource).not.toContain('Image("82eb")');
    expect(sedimentWorksPanelSource).toContain('Text("RMP Life OS")');
    expect(sedimentWorksPanelSource).toContain('action: "添加新作品"');
  });
});
