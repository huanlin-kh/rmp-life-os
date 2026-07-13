import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { runActionEngine } from "./index";
import { runModuleTests } from "../test-engine/module-test-runner";

const moduleDir = dirname(fileURLToPath(import.meta.url));

describe("action-engine", () => {
  it("passes all test_cases.json", () => {
    const report = runModuleTests("action-engine", moduleDir, runActionEngine);
    expect(report.failed).toBe(0);
  });

  it("defaults to 15 minutes", () => {
    const out = runActionEngine({ firstFlag: "完成一次最小验证实验" });
    expect(out.status).toBe("ok");
    if (out.status === "ok") {
      expect(out.data.action.estimatedMinutes).toBe(15);
    }
  });

  it("compresses a key step into a 15-minute action bureau with feedback loop", () => {
    const out = runActionEngine({
      firstFlag: "联系3个潜在用户",
      causalReason: "需要获得第一位潜在用户回应",
      newEvidenceAfterDone: "获得1个回应或3条未回应记录",
    });

    expect(out.status).toBe("ok");
    if (out.status === "ok") {
      expect(out.data.action).toMatchObject({
        title: "给3个潜在用户发消息",
        target: "获得1个回应",
        estimatedMinutes: 15,
        feedbackPrompt: "完成后记录：回应数、拒绝数、下一次要调整的话术",
      });
      expect(out.data.action.completionStandard).toContain("3个潜在用户");
    }
  });
});
