import { describe, expect, it } from "vitest";
import { createInitialState, runModule } from "./index";
import { runStandardPipeline } from "./pipeline";
import { runVerificationGoal } from "../verification-goal";
import { runBlueprintEngine } from "../blueprint-engine";
import { createConversationState } from "../../lib/rmp-conversation-state/conversation-state";

describe("orchestrator", () => {
  it("merges patch from result-clarification without cross-module calls", () => {
    const state = createInitialState();
    const turn = runModule(state, "result-clarification", { userInput: "获得副业收入" });

    expect(turn.output.status).toBe("ok");
    expect(turn.stateAfter.result).toBe("获得副业收入");
    expect(turn.stateAfter.resultId).toBe("wealth.side_income");
    expect(turn.stateBefore.result).toBeNull();
  });

  it("does not advance state on NEED_MORE_INPUT", () => {
    const state = createInitialState();
    const turn = runModule(state, "result-clarification", { userInput: "" });
    expect(turn.output.status).toBe("NEED_MORE_INPUT");
    expect(turn.stateAfter).toEqual(turn.stateBefore);
  });

  it("runs result-retrieval as a lookup-only module", () => {
    const state = createInitialState();
    const turn = runModule(state, "result-retrieval", {
      conversationState: createConversationState(),
      intentOutput: {
        domain: "wealth_income",
        confidence: 0.95,
        normalizedKeywords: ["收入"],
      },
    });

    expect(turn.output.status).toBe("ok");
    expect(turn.stateAfter.domain).toBe("wealth_income");
    expect(turn.stateAfter.resultCandidates?.map((candidate) => candidate.title)).toEqual([
      "获得副业收入",
      "增加月收入",
      "获得第一桶金",
      "获得稳定现金流",
    ]);
    expect(turn.stateAfter.result).toBeNull();
  });
});

describe("module isolation", () => {
  it("verification-goal is implemented", () => {
    const out = runVerificationGoal({ result: "获得副业收入", resultId: "wealth.side_income" });
    expect(out.status).toBe("ok");
  });

  it("blueprint-engine is implemented", () => {
    const out = runBlueprintEngine({
      result: "获得副业收入",
      verificationGoal: "90天内副业月收入达到3000元并可核对",
    });
    expect(out.status).toBe("ok");
  });
});

describe("standard pipeline", () => {
  it("runs full module chain via orchestrator only", () => {
    const { state, turns } = runStandardPipeline("获得副业收入", "wealth.side_income");

    expect(turns).toEqual([
      "result-clarification",
      "verification-goal",
      "position-engine",
      "blueprint-engine",
      "action-engine",
    ]);
    expect(state.result).toBe("获得副业收入");
    expect(state.verificationGoal).toContain("1000");
    expect(state.blueprint?.firstFlag.length).toBeGreaterThan(0);
    expect(state.action?.estimatedMinutes).toBe(15);
    expect(state.currentStage).toBe("action");
  });
});
