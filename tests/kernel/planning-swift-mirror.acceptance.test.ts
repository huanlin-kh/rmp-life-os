import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const modelsPath = "mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift";
const validatorPath = "mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift";

describe("Planning Contract Swift mirror", () => {
  test("mirrors every canonical status as Codable and Equatable string enums", () => {
    const source = readFileSync(modelsPath, "utf8");
    const statuses = [
      "draft", "analyzing", "ready_for_positioning", "active", "paused", "completed",
      "generating", "ready", "replanning", "failed", "archived",
      "upcoming", "current", "skipped", "blocked", "replaced", "locked",
      "pending", "today", "in_progress", "collecting", "needs_follow_up", "resolved",
      "cancelled", "queued", "running", "succeeded", "invalid", "retrying", "stale",
    ];

    expect(source.match(/enum Planning\w+Status: String, Codable, Equatable/g)).toHaveLength(8);
    for (const status of statuses) expect(source).toContain(`case ${swiftCase(status)} = "${status}"`);
  });

  test("keeps persistence metadata and the aggregate boundary Codable", () => {
    const source = readFileSync(modelsPath, "utf8");
    for (const field of ["schemaVersion", "entityVersion", "createdAt", "updatedAt", "aggregateVersion"]) {
      expect(source).toContain(`let ${field}:`);
    }
    expect(source).toMatch(/struct PlanningContractAggregate: Codable, Equatable/);
  });

  test("has no persistence, model-provider, frozen-engine, or UI dependency", () => {
    const source = `${readFileSync(modelsPath, "utf8")}\n${readFileSync(validatorPath, "utf8")}`;
    expect(source).not.toMatch(/import\s+SwiftData|UserDefaults|ExpeditionBlueprintStore/);
    expect(source).not.toMatch(/OpenAI|Anthropic|Gemini|URLSession|fetch\s*\(/i);
    expect(source).not.toMatch(/SwiftUI|\bView\b|ViewModel/);
  });

  test("agrees with all shared fixtures", () => {
    const output = execFileSync("./scripts/run-planning-contract-swift-tests.sh", {
      encoding: "utf8",
    }).trim();
    expect(JSON.parse(output)).toEqual({ validPassed: 5, invalidRejected: 10, failures: [] });
  });
});

function swiftCase(value: string): string {
  return value.replace(/_([a-z])/g, (_, letter: string) => letter.toUpperCase());
}
