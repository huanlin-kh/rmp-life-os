import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

import { validateEngineResult } from "../../src/core/engine-contract";
import { runKernelPipeline } from "../../src/core/kernel";

const activeEntrypoints = [
  "app/page.tsx",
  "rmp-core/index.ts",
  "rmp-core/app/api.ts",
  "rmp-core/engine/pipeline.ts",
];

describe("Kernel Architecture Review", () => {
  test("all active entrypoints route through src/core/kernel instead of legacy state sources", () => {
    const forbiddenPatterns = [
      /lib\/rmp-conversation-state/,
      /rmp-core\/core/,
      /rmp-core\/modules/,
      /rmp-core\/orchestrator\/pipeline/,
      /rmp-core\/orchestrator\/mvp-pipeline/,
      /runStandardPipeline/,
      /runRMPMVP/,
      /RMPOrchestrator/,
    ];

    for (const file of activeEntrypoints) {
      const source = readFileSync(file, "utf8");

      for (const pattern of forbiddenPatterns) {
        expect(source, `${file} must not match ${pattern}`).not.toMatch(pattern);
      }
    }
  });

  test("kernel pipeline keeps ConversationState as the single state source", () => {
    const result = runKernelPipeline({
      rawInput: "我想赚钱",
      selectedResult: "获得副业收入",
      confirmResult: true,
    });

    expect(result.state.currentStep).toBe("action");
    expect(result.state.version).toBe(result.state.history.length + 1);
    expect(result.state.history.every((item) => item.engine)).toBe(true);
    expect(result.turns.map((turn) => turn.engine)).toEqual([
      "intent",
      "result_retrieval",
      "result_confirm",
      "verification",
      "stage",
      "position",
      "blueprint",
      "action",
    ]);

    for (const turn of result.turns) {
      expect(validateEngineResult(turn.result), `${turn.engine} must return a valid patch result`).toBe(true);
      expect(turn.result.ok).toBe(true);
      expect(turn.result.patch).toBeDefined();
      expect(JSON.stringify(turn.result.patch)).not.toMatch(/currentStep|version|history|activeGoalId|goals|switchPending/);
      expect(turn.stateAfter.version).toBeGreaterThan(turn.stateBefore.version);
      expect(turn.stateAfter.history.length).toBeGreaterThan(turn.stateBefore.history.length);
    }
  });
});
