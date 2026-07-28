import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";

import { describe, expect, test } from "vitest";

import { validatePlanningMockScenario } from "../../src/core/planning-mock-flow-contract";

type FixtureEnvelope = {
  fixtureVersion: string;
  schema: "planning-mock-scenario";
  expected: "valid" | "invalid";
  expectedErrorCodes: string[];
  value: unknown;
};

const validRoot = "mylifeos/mylifeos/Resources/PlanningMockFlow";
const invalidRoot = "tests/fixtures/planning-mock-flow/invalid";
const validFiles = ["follow-up-path.json", "happy-path.json", "resume-path.json"];
const invalidFiles = [
  "eager-details.json",
  "public-diagnostics.json",
  "route-presentation-mismatch.json",
  "skipped-positioning.json",
  "stale-success.json",
];

describe("Planning Mock Flow shared Contract fixtures", () => {
  test("classifies exactly three runtime scenarios and five invalid scenarios", () => {
    expect(listJSON(validRoot)).toEqual(validFiles);
    expect(listJSON(invalidRoot)).toEqual(invalidFiles);
  });

  test.each(validFiles)("accepts valid scenario %s", (file) => {
    const fixture = readFixture(validRoot, file);
    const result = validatePlanningMockScenario(fixture.value);

    expect(fixture).toMatchObject({
      fixtureVersion: "1.0.0",
      schema: "planning-mock-scenario",
      expected: "valid",
      expectedErrorCodes: [],
    });
    expect(result, result.issues.map(({ code, message }) => `${code}: ${message}`).join("\n")).toEqual({
      ok: true,
      issues: [],
    });
  });

  test.each(invalidFiles)("rejects invalid scenario %s", (file) => {
    const fixture = readFixture(invalidRoot, file);
    const result = validatePlanningMockScenario(fixture.value);
    const codes = result.issues.map(({ code }) => code);

    expect(fixture.expected).toBe("invalid");
    expect(result.ok).toBe(false);
    for (const expectedCode of fixture.expectedErrorCodes) {
      expect(codes, `${file} must include ${expectedCode}`).toContain(expectedCode);
    }
  });
});

function listJSON(root: string): string[] {
  return readdirSync(root).filter((file) => file.endsWith(".json")).sort();
}

function readFixture(root: string, file: string): FixtureEnvelope {
  return JSON.parse(readFileSync(join(root, file), "utf8")) as FixtureEnvelope;
}
