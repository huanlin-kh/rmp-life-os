import { describe, expect, it } from "vitest";
import { STANDARD_RESULTS } from "../result-clarification/result-library";
import { runStandardPipeline } from "./pipeline";

describe("pipeline · 20 standard results", () => {
  for (const result of STANDARD_RESULTS) {
    it(`completes chain for ${result.id}`, () => {
      const { state, turns } = runStandardPipeline(result.text, result.id);

      expect(turns).toEqual([
        "result-clarification",
        "verification-goal",
        "position-engine",
        "blueprint-engine",
        "action-engine",
      ]);
      expect(state.result).toBe(result.text);
      expect(state.resultId).toBe(result.id);
      expect(state.domain).toBe(result.domain);
      expect(state.verificationGoal?.length).toBeGreaterThan(0);
      expect(state.blueprint?.goalResult).toBe(result.text);
      expect(state.blueprint?.firstFlag.length).toBeGreaterThan(0);
      expect(state.action?.title.length).toBeGreaterThan(0);
      expect(state.action?.completionStandard).toContain(state.blueprint?.firstFlag);
      expect(state.currentStage).toBe("action");
    });
  }
});
