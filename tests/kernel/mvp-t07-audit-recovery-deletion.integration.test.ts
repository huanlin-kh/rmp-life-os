import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T07 Recovery and deletion audit", () => {
  test("records recovery outcome and content-free deletion proof", () => {
    const repository = readFileSync("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift", "utf8");
    const bootstrap = readFileSync("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift", "utf8");
    expect(repository).toContain(".dataDeletion");
    expect(repository).toContain(".recovery");
    expect(bootstrap).toContain(".recovery");
    expect(repository).not.toMatch(/eventType:\s*\.dataDeletion[\s\S]{0,350}(payload|content|raw)/i);
  });
});
