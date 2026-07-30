import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const overviewSource = readFileSync(
  "mylifeos/mylifeos/Views/MyWorldOverviewPage.swift",
  "utf8",
);
const sedimentHeroBannerSource =
  overviewSource.match(
    /private func sedimentHeroBanner[\s\S]*?private func sedimentAssetOverview/,
  )?.[0] ?? "";
const sedimentBoardSource =
  overviewSource.match(
    /private struct MyWorldLifeArchiveSedimentBoardPage[\s\S]*?private struct MyWorldLifeArchiveStatusPage/,
  )?.[0] ?? "";

describe("sediment archive works panel", () => {
  it("uses the clean 03c artwork for the RMP Life OS work", () => {
    expect(sedimentHeroBannerSource).toContain('Image("03c")');
    expect(sedimentHeroBannerSource).not.toContain('Image("82eb")');
    expect(sedimentBoardSource).toContain('case .works: return "我的作品"');
    expect(sedimentBoardSource).toContain('case .works: return "添加新作品"');
  });
});
