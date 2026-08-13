import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T06 production target guard", () => {
  test("keeps Next.js outside Swift product composition", () => {
    const root = readFileSync("mylifeos/mylifeos/mylifeosApp.swift", "utf8");
    expect(root).not.toMatch(/Next|MockRepository|Fixture|Preview/);
    expect(root).toContain("ApplicationAIComposition.live");
    expect(root).toContain("ApplicationCompositionRoot.live()");
    expect(root.match(/ApplicationCompositionRoot\.live\(\)/g)).toHaveLength(1);
  });

  test("keeps legacy View unreachable from production composition", () => {
    const source = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
    const active = source.slice(source.indexOf("struct StarterGuidePage"), source.indexOf("struct LegacyStarterGuidePage"));
    expect(active).toContain("PlanningMockFlowContainer");
    expect(source.match(/\bLegacyStarterGuidePage\b/g)).toHaveLength(1);
  });
});
