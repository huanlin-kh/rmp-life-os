import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { runResultSelection, RESULT_COUNT, STANDARD_RESULTS } from "./index";
import { runModuleTests } from "../test-engine/module-test-runner";

const moduleDir = dirname(fileURLToPath(import.meta.url));

describe("result-library", () => {
  it("has exactly 20 standard results", () => {
    expect(RESULT_COUNT).toBe(20);
    expect(STANDARD_RESULTS.length).toBe(20);
  });
});

describe("result-selection", () => {
  it("passes all test_cases.json", () => {
    const report = runModuleTests("result-clarification", moduleDir, runResultSelection);
    expect(report.failed).toBe(0);
    expect(report.passed).toBe(report.total);
  });

  it("confirms standard result directly", () => {
    const out = runResultSelection({ userInput: "减重5kg" });
    expect(out.status).toBe("ok");
    if (out.status === "ok") {
      expect(out.data.outputType).toBe("result_confirmed");
      expect(out.patch.resultId).toBe("health.lose_5kg");
    }
  });

  it("returns NEED_MORE_INPUT for empty input", () => {
    const out = runResultSelection({ userInput: "" });
    expect(out.status).toBe("NEED_MORE_INPUT");
  });
});
