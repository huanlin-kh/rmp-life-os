import { dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { describe, expect, it } from "vitest";
import { runBlueprintEngine } from "./index";
import { runModuleTests } from "../test-engine/module-test-runner";

const moduleDir = dirname(fileURLToPath(import.meta.url));

describe("blueprint-engine", () => {
  it("passes all test_cases.json", () => {
    const report = runModuleTests("blueprint-engine", moduleDir, runBlueprintEngine);
    expect(report.failed).toBe(0);
  });

  it("outputs 13-field blueprint contract", () => {
    const out = runBlueprintEngine({
      result: "获得副业收入",
      verificationGoal: "90天内副业月收入达到3000元并可核对",
    });
    expect(out.status).toBe("ok");
    if (out.status === "ok") {
      const b = out.data.blueprint;
      expect(b.firstFlag.length).toBeGreaterThan(0);
      expect(b.evidenceStages.length).toBeGreaterThanOrEqual(3);
      expect(b.goalResult).toBe("获得副业收入");
    }
  });

  it("builds the V2 stage-gate-step structure from a verification goal", () => {
    const out = runBlueprintEngine({
      result: "获得副业收入",
      verificationGoal: "30天获得 >= 1000元副业收入并可核对",
    });

    expect(out.status).toBe("ok");
    if (out.status === "ok") {
      const b = out.data.blueprint;
      expect(b.verificationGoal).toContain("1000元");
      expect(b.stages).toHaveLength(4);
      expect(b.stages[0]).toMatchObject({
        title: "找到变现方向",
        gates: expect.arrayContaining([
          expect.objectContaining({
            title: "获得第一位潜在用户回应",
            keySteps: expect.arrayContaining(["联系3个潜在用户"]),
          }),
        ]),
      });
      expect(b.keySteps).toEqual(
        expect.arrayContaining(["联系3个潜在用户", "发送一个服务方案", "进行一次报价测试"]),
      );
      expect(b.currentEvidenceGate).not.toMatch(/记录|整理|学习/);
    }
  });
});
