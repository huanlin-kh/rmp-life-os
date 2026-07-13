import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { runStateMachine } from "./index";
import { runModuleTests } from "../test-engine/module-test-runner";

const moduleDir = dirname(fileURLToPath(import.meta.url));

describe("state-machine", () => {
  it("passes all test_cases.json", () => {
    const report = runModuleTests("state-machine", moduleDir, runStateMachine);
    expect(report.failed).toBe(0);
  });
});
