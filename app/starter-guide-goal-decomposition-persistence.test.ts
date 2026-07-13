import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const source = readFileSync(
  "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
  "utf8",
);

describe("Goal decomposition persistence contract", () => {
  it("stores the full authoritative path architecture", () => {
    expect(source).toContain("var goalPathArchitecture: GoalPathArchitecture?");
    expect(source).toContain("goalPathArchitecture: nil");
  });

  it("stores the full decomposition as an optional legacy-compatible field", () => {
    expect(source).toContain("var goalDecomposition: GoalDecomposition?");
    expect(source).toContain("goalDecomposition: nil");
  });

  it("updates an accepted profile, architecture and projections atomically", () => {
    const start = source.indexOf("func updateAcceptedGoalPathArchitecture(");
    expect(start).toBeGreaterThan(-1);
    const method = source.slice(start, source.indexOf("\n    }", start) + 6);
    expect(method).toContain("snap.goalPathArchitecture = architecture");
    expect(method).toContain("snap.goalReadinessProfile = profile");
    expect(method).toContain("snap.goalFingerprint = goalFingerprint");
    expect(method).toContain("snap.goalDecomposition = decomposition");
    expect(method).toContain("snap.summaryGrowthPath = LegacyGoalDecompositionAdapter.makeSummary(from: architecture)");
    expect(method).toContain("snap.ultimateGoal = profile.originalGoal");
    expect(method).toContain(
      "snap.pathMilestones = architecture.stages.map(\\.title)",
    );
    expect(method).toContain("persist()");
    expect(method.match(/persist\(\)/g)).toHaveLength(1);
  });
});
