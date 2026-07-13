import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { runPositionEngine } from "./index";
import { runModuleTests } from "../test-engine/module-test-runner";

const moduleDir = dirname(fileURLToPath(import.meta.url));

describe("position-engine", () => {
  it("passes all test_cases.json", () => {
    const report = runModuleTests("position-engine", moduleDir, runPositionEngine);
    expect(report.failed).toBe(0);
  });
});
