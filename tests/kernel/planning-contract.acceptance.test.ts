import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

import {
  validatePlanningAggregate,
  validatePlanningAICandidate,
  validatePlanningCommand,
  validatePlanningPatch,
  validatePlanningSchema,
  validatePlanningViewState,
} from "../../src/core/planning-contract";

type FixtureEnvelope = {
  fixtureVersion: string;
  schema: string;
  expected: "valid" | "invalid";
  expectedErrorCodes: string[];
  value: unknown;
};

const fixtureRoot = "tests/fixtures/planning";
const expectedValidFiles = [
  "ai-candidates.json",
  "commands.json",
  "events.json",
  "full-aggregate.json",
  "view-states.json",
];
const expectedInvalidFiles = [
  "dangling-dependency.json",
  "dependency-cycle.json",
  "diagnostic-field-in-view-state.json",
  "duplicate-id.json",
  "missing-id.json",
  "multiple-current-quests.json",
  "multiple-current-stages.json",
  "non-contiguous-order.json",
  "ui-field-in-patch.json",
  "unknown-status.json",
];

describe("Planning Contract shared fixtures", () => {
  test("classifies every fixture file explicitly", () => {
    expect(listFixtureFiles("valid")).toEqual(expectedValidFiles);
    expect(listFixtureFiles("invalid")).toEqual(expectedInvalidFiles);
  });

  test.each(expectedValidFiles)("accepts valid fixture %s", (file) => {
    const fixture = readFixture("valid", file);
    const result = validateFixture(fixture);

    expect(fixture.fixtureVersion).toBe("1.0.0");
    expect(fixture.expected).toBe("valid");
    expect(result, `${file}: ${result.codes.join(", ")}`).toEqual({ ok: true, codes: [] });
  });

  test.each(expectedInvalidFiles)("rejects invalid fixture %s", (file) => {
    const fixture = readFixture("invalid", file);
    const result = validateFixture(fixture);

    expect(fixture.expected).toBe("invalid");
    expect(result.ok).toBe(false);
    for (const expectedCode of fixture.expectedErrorCodes) {
      expect(result.codes, `${file} must include ${expectedCode}`).toContain(expectedCode);
    }
  });
});

function listFixtureFiles(group: "valid" | "invalid"): string[] {
  return readdirSync(join(fixtureRoot, group))
    .filter((file) => file.endsWith(".json"))
    .sort();
}

function readFixture(group: "valid" | "invalid", file: string): FixtureEnvelope {
  return JSON.parse(readFileSync(join(fixtureRoot, group, file), "utf8")) as FixtureEnvelope;
}

function validateFixture(fixture: FixtureEnvelope): { ok: boolean; codes: string[] } {
  switch (fixture.schema) {
    case "planning-aggregate": {
      const result = validatePlanningAggregate(fixture.value);
      return { ok: result.ok, codes: result.issues.map(({ code }) => code) };
    }
    case "planning-command-list":
      return validateList(fixture.value, (value) => {
        const result = validatePlanningCommand(value);
        return { ok: result.ok, codes: result.issues.map(({ code }) => code) };
      });
    case "planning-event-list":
      return validateList(fixture.value, (value) => {
        const result = validatePlanningSchema("planning-event", value);
        return { ok: result.valid, codes: result.valid ? [] : ["SCHEMA_VALIDATION"] };
      });
    case "planning-view-state-list":
      return validateList(fixture.value, (value) => {
        const result = validatePlanningViewState(value);
        return { ok: result.ok, codes: result.issues.map(({ code }) => code) };
      });
    case "planning-ai-candidate-list":
      return validateList(fixture.value, (value) => {
        const result = validatePlanningAICandidate(value);
        return { ok: result.ok, codes: result.issues.map(({ code }) => code) };
      });
    case "planning-patch": {
      const value = fixture.value as { responsibility: "goal_analysis"; patch: unknown };
      const result = validatePlanningPatch(value.responsibility, value.patch);
      return { ok: result.ok, codes: result.ok ? [] : ["PATCH_INVALID"] };
    }
    case "planning-view-state": {
      const result = validatePlanningViewState(fixture.value);
      return { ok: result.ok, codes: result.issues.map(({ code }) => code) };
    }
    default:
      return { ok: false, codes: ["UNKNOWN_FIXTURE_SCHEMA"] };
  }
}

function validateList(
  value: unknown,
  validate: (item: unknown) => { ok: boolean; codes: string[] },
): { ok: boolean; codes: string[] } {
  if (!Array.isArray(value)) {
    return { ok: false, codes: ["FIXTURE_VALUE_NOT_ARRAY"] };
  }
  const results = value.map(validate);
  return {
    ok: results.every(({ ok }) => ok),
    codes: results.flatMap(({ codes }) => codes),
  };
}
