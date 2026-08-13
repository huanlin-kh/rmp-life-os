import { execFileSync } from "node:child_process";
import { describe, expect, test } from "vitest";

const parent = "ad9546c1910be99ed53d32e16c07d5445ba7b716";

describe("MVP-T06 Frozen regression", () => {
  test("uses only the exact Gate 1 exception and preserves Gate 2 product bytes", () => {
    const gate1 = execFileSync("git", ["diff", "--name-only", parent, "--", "mylifeos/mylifeos/Application/AI", "mylifeos/mylifeos/Views/HomeView.swift"], { encoding: "utf8" }).trim().split("\n").filter(Boolean);
    expect(gate1).toEqual([
      "mylifeos/mylifeos/Application/AI/ApplicationAICapability.swift",
      "mylifeos/mylifeos/Application/AI/ApplicationAIComposition.swift",
      "mylifeos/mylifeos/Views/HomeView.swift",
    ]);
    const gate2 = execFileSync("git", ["diff", "--name-only", parent, "--", "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift", "mylifeos/mylifeos/Models/PlanningSwiftData", "mylifeos/mylifeos/Models/PlanningPersistence"], { encoding: "utf8" }).trim();
    expect(gate2.split("\n").filter(Boolean)).toEqual([
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift",
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift",
    ]);
  });
});
