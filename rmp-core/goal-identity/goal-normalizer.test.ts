import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { runGoalNormalizer } from "./index";
import { runModuleTests } from "../test-engine/module-test-runner";

const moduleDir = dirname(fileURLToPath(import.meta.url));

describe("goal-normalizer", () => {
  it("passes all test_cases.json", () => {
    const report = runModuleTests("goal-identity", moduleDir, runGoalNormalizer);
    expect(report.failed).toBe(0);
  });
});
