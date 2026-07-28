// @vitest-environment node

import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

import { describe, expect, test } from "vitest";

const repoRoot = fileURLToPath(new URL("../", import.meta.url));
const starterGuidePath = join(repoRoot, "mylifeos/mylifeos/Views/StarterGuidePage.swift");
const catalogPath = join(
  repoRoot,
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockScenarioCatalog.swift",
);

describe("Starter Guide planning entry", () => {
  test("keeps its public signature and delegates the active body", () => {
    const source = readFileSync(starterGuidePath, "utf8");
    const activeStart = source.indexOf("struct StarterGuidePage: View");
    const legacyStart = source.indexOf("struct LegacyStarterGuidePage: View");
    const activeSource = source.slice(activeStart, legacyStart);

    expect(activeStart).toBeGreaterThanOrEqual(0);
    expect(legacyStart).toBeGreaterThan(activeStart);
    expect(activeSource).toContain("initialStep: Int = 0");
    expect(activeSource).toContain("PlanningMockFlowContainer(");
    expect(activeSource).not.toMatch(/GoalReadiness|GoalDecomposer|StartingPointAIService/);
  });
});

describe("Planning mock fixture lookup", () => {
  test("supports Xcode's flattened bundle resources", () => {
    const source = readFileSync(catalogPath, "utf8");

    expect(source).toContain('subdirectory: "PlanningMockFlow"');
    expect(source).toContain("nestedURL ?? Bundle.main.url(");
    expect(source.match(/withExtension: "json"/g)).toHaveLength(2);
  });
});
