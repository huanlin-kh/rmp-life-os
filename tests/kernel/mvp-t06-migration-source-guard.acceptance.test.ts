import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T06 migration source guard", () => {
  test("keeps UserDefaults migration source read-only", () => {
    const source = readFileSync("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyUserDefaultsSource.swift", "utf8");
    expect(source).toContain("data(forKey:");
    expect(source).not.toMatch(/\.set\(|removeObject|synchronize/);
  });

  test("does not give the legacy boundary Planning migration keys", () => {
    const source = readFileSync("mylifeos/mylifeos/Application/Legacy/LegacyRuntimeBoundary.swift", "utf8");
    expect(source).not.toContain("expedition_blueprint_v1");
  });
});
