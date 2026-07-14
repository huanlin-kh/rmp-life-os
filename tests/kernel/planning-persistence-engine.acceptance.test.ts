// @vitest-environment node

import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

const repoRoot = fileURLToPath(new URL("../../", import.meta.url));
const runner = join(repoRoot, "scripts/run-planning-persistence-engine-tests.sh");
const engine = join(
  repoRoot,
  "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceEngine.swift",
);

describe("Planning Persistence Engine unit boundary", () => {
  test("passes the exact fourteen-case Swift executable", () => {
    const output = execFileSync(runner, [], {
      cwd: repoRoot,
      encoding: "utf8",
      maxBuffer: 1024 * 1024,
      timeout: 20_000,
      killSignal: "SIGKILL",
    }).trim();

    expect(output).toBe('{"failures":[],"passed":14}');
    expect(JSON.parse(output)).toEqual({ failures: [], passed: 14 });
  }, 25_000);

  test("keeps the pure Engine free of persistence and platform side effects", () => {
    const source = readFileSync(engine, "utf8");

    for (const forbidden of ["FileManager", "UserDefaults", "SwiftData", "SwiftUI", "URLSession"]) {
      expect(source).not.toContain(forbidden);
    }
  });
});
