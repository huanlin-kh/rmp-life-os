import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { runDomainClassifier } from "./index";
import { runModuleTests } from "../test-engine/module-test-runner";

const moduleDir = dirname(fileURLToPath(import.meta.url));

describe("domain-classifier", () => {
  it("passes all test_cases.json", () => {
    const report = runModuleTests("domain-classifier", moduleDir, runDomainClassifier);
    expect(report.failed).toBe(0);
  });
});
