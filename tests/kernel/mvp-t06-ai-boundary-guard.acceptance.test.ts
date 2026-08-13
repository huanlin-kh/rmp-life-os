import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T06 AI boundary guard", () => {
  test("keeps active Starter Guide on Coordinator and makes legacy AI body unavailable", () => {
    const source = readFileSync("mylifeos/mylifeos/Views/StarterGuidePage.swift", "utf8");
    const active = source.slice(source.indexOf("struct StarterGuidePage"), source.indexOf("struct LegacyStarterGuidePage"));
    expect(active).toContain("PlanningMockFlowContainer");
    expect(active).not.toMatch(/AIService\s*\(|AIProvider\s*\(/);
    expect(source.match(/\bLegacyStarterGuidePage\b/g)).toHaveLength(1);
    expect(source).toContain("struct LegacyStarterGuidePage");
  });
});
