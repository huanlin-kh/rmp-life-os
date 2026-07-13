import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { runVerificationGoal } from "./index";
import { runModuleTests } from "../test-engine/module-test-runner";

const moduleDir = dirname(fileURLToPath(import.meta.url));

describe("verification-goal", () => {
  it("passes all test_cases.json", () => {
    const report = runModuleTests("verification-goal", moduleDir, runVerificationGoal);
    expect(report.failed).toBe(0);
  });

  it("maps resultId to standard tier", () => {
    const out = runVerificationGoal({
      result: "获得副业收入",
      resultId: "wealth.side_income",
    });
    expect(out.status).toBe("ok");
    if (out.status === "ok") {
      expect(out.data.standardGoal).toContain("1000");
      expect(out.data.standardGoal).toContain("30天");
      expect(out.patch.verificationGoal).toBe(out.data.standardGoal);
    }
  });
});
