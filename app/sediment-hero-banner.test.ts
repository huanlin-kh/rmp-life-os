import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const overviewSource = readFileSync(
  "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift",
  "utf8",
);
const sedimentHeroSource =
  overviewSource.match(
    /private func sedimentHeroBanner[\s\S]*?private func sedimentAssetOverview/,
  )?.[0] ?? "";

describe("sediment archive works panel", () => {
  it("uses the clean 03c artwork for the RMP Life OS work", () => {
    expect(sedimentHeroSource).toContain('Image("03c")');
    expect(sedimentHeroSource).not.toContain('Image("82eb")');
    expect(overviewSource).toContain('title: "RMP Life OS 2.0 版本上线"');
    expect(overviewSource).toContain('case .works: return "添加新作品"');
  });
});
