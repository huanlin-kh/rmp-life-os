import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

import { describe, expect, it } from "vitest";

import fixtures from "../../../src/core/planning-application-contract/fixtures/v1.json";
import schema from "../../../src/core/planning-application-contract/schema.json";
import {
  PLANNING_APPLICATION_CONTRACT_COMPATIBLE_VERSIONS,
  PLANNING_APPLICATION_CONTRACT_VERSION,
  type PlanningIntent,
  type PlanningQuery,
  type PlanningQueryResult,
} from "../../../src/core/planning-application-contract/types";
import {
  validatePlanningIntent,
  validatePlanningQuery,
  validatePlanningQueryResult,
} from "../../../src/core/planning-application-contract/validate";

const repoRoot = process.cwd();

describe("EF0-A2 Planning Application Contract", () => {
  it("accepts the three authorized Intent shapes and rejects infrastructure leakage", () => {
    for (const intent of fixtures.intents) {
      expect(validatePlanningIntent(intent)).toEqual({ ok: true, value: intent });
    }

    const leaked = {
      ...fixtures.intents[0],
      repository: { save: true },
    };
    expect(validatePlanningIntent(leaked)).toEqual({
      ok: false,
      error: "intent contains forbidden or unknown fields",
    });
  });

  it("keeps Query read-only and does not mutate validated input", () => {
    for (const query of fixtures.queries) {
      const before = JSON.stringify(query);
      expect(validatePlanningQuery(query)).toEqual({ ok: true, value: query });
      expect(query.effect).toBe("read");
      expect(JSON.stringify(query)).toBe(before);
    }

    expect(validatePlanningQuery({ ...fixtures.queries[0], effect: "write" })).toEqual({
      ok: false,
      error: "query must be a read-only recognized variant",
    });
  });

  it("supports Success, Loading, Empty, and Failure result variants", () => {
    expect(fixtures.results.map((result) => result.kind)).toEqual([
      "success",
      "loading",
      "empty",
      "failure",
    ]);

    for (const result of fixtures.results) {
      expect(validatePlanningQueryResult(result)).toEqual({ ok: true, value: result });
    }
  });

  it("keeps ViewState presentation-safe and rejects infrastructure or Domain objects", () => {
    const success = fixtures.results[0];
    expect(success.kind).toBe("success");

    for (const forbidden of ["swiftData", "repository", "aiProvider", "domainEntity", "storage"] as const) {
      expect(
        validatePlanningQueryResult({
          ...success,
          value: { ...success.value, [forbidden]: {} },
        }),
      ).toEqual({ ok: false, error: "result contains forbidden or unknown fields" });
    }
  });

  it("pins schema version, compatibility, closed objects, and serialized variant names", () => {
    expect(PLANNING_APPLICATION_CONTRACT_VERSION).toBe("1.0.0");
    expect(PLANNING_APPLICATION_CONTRACT_COMPATIBLE_VERSIONS).toEqual(["1.0.0"]);
    expect(schema.$id).toBe("https://rmp.life/schemas/planning-application-contract/1.0.0");
    expect(schema.$defs.ContractVersion.const).toBe("1.0.0");
    expect(schema.$defs.PlanningIntent.oneOf).toHaveLength(3);
    expect(schema.$defs.PlanningQuery.oneOf).toHaveLength(2);
    expect(schema.$defs.PlanningQueryResult.oneOf).toHaveLength(4);
    expect(JSON.stringify(schema)).toContain('"additionalProperties":false');
  });

  it("keeps the shared fixture assignable to TypeScript authority types", () => {
    const intents: PlanningIntent[] = fixtures.intents.map((value) => requireValid(validatePlanningIntent(value)));
    const queries: PlanningQuery[] = fixtures.queries.map((value) => requireValid(validatePlanningQuery(value)));
    const results: PlanningQueryResult[] = fixtures.results.map((value) =>
      requireValid(validatePlanningQueryResult(value)),
    );

    expect(intents).toHaveLength(3);
    expect(queries).toHaveLength(2);
    expect(results).toHaveLength(4);
  });

  it("round-trips the same fixture through the Swift mirror", () => {
    const buildDirectory = mkdtempSync(join(tmpdir(), "ef0-a2-contract-"));
    const binary = join(buildDirectory, "swift-contract-parity");

    try {
      execFileSync(
        "/usr/bin/xcrun",
        [
          "swiftc",
          join(repoRoot, "mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift"),
          join(repoRoot, "tests/kernel/ef0-a2-application-contract/main.swift"),
          "-o",
          binary,
        ],
        { cwd: repoRoot, encoding: "utf8" },
      );

      const output = execFileSync(
        binary,
        [join(repoRoot, "src/core/planning-application-contract/fixtures/v1.json")],
        { cwd: repoRoot, encoding: "utf8" },
      );

      expect(JSON.parse(output)).toEqual(fixtures);
    } finally {
      rmSync(buildDirectory, { recursive: true, force: true });
    }
  });
});

function requireValid<T>(result: { ok: true; value: T } | { ok: false; error: string }): T {
  if (!result.ok) {
    throw new Error(result.error);
  }
  return result.value;
}
