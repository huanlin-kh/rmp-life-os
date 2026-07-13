import { describe, expect, test } from "vitest";

import { createConversationState, createGoal, type ConversationState } from "../../src/core/conversation-state";
import { runResultClarificationPipeline } from "../../src/core/kernel";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";

function activeGoal(state: ConversationState) {
  if (!state.activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[state.activeGoalId];
}

function ask(rawInput: string): ConversationState {
  const state = createGoal(createConversationState(), rawInput);
  return applyResultClarificationOrchestratorResult(
    state,
    runResultClarificationOrchestrator({ state, userInput: rawInput }),
  );
}

function choose(state: ConversationState, userInput: string): ConversationState {
  return applyResultClarificationOrchestratorResult(
    state,
    runResultClarificationOrchestrator({ state, userInput }),
  );
}

describe("result depth gate regression", () => {
  test.each(["我想成为伟人", "我想实现梦想", "我想成功"])("%s must not directly confirm", (rawInput) => {
    const state = ask(rawInput);

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.currentStep).toBe("result_depth_followup");
    expect(state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(state.status).toBe("waiting_user");
    expect(JSON.stringify(state)).not.toContain("结果澄清完成");
  });

  test("greatness follow-up A opens project work follow-up without binding first-layer direction", () => {
    const state = choose(ask("我想成为伟人"), "A");
    const goal = activeGoal(state);

    expect(goal.result).toBeUndefined();
    expect(goal.resultCandidateId).toBeUndefined();
    expect(state.activeCandidateSet?.candidateSetId).toBe("project_work_followup");
    expect(state.currentStep).toBe("result_depth_followup");
  });

  test("project work follow-up A binds candidateId and actionable result", () => {
    const state = choose(choose(ask("我想成为伟人"), "A"), "A");
    const goal = activeGoal(state);

    expect(goal.result).toBe("完成一个可上线 App 或产品");
    expect(goal.resultCandidateId).toBe("project_work_followup_a");
    expect(state.activeCandidateSet?.consumed).toBe(true);
    expect(state.currentStep).toBe("result_confirming");
    expect(state.history.find((item) => item.reason === "candidate_selected")?.patch).toMatchObject({
      candidateId: "project_work_followup_a",
      result: "完成一个可上线 App 或产品",
    });
  });

  test("creator direction must ask creator follow-up", () => {
    const state = ask("我想做自媒体");

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.currentStep).toBe("result_depth_followup");
    expect(state.activeCandidateSet?.candidateSetId).toBe("creator_followup");
  });

  test("learning direction must ask learning follow-up", () => {
    const state = ask("我想学编程");

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.currentStep).toBe("result_depth_followup");
    expect(state.activeCandidateSet?.candidateSetId).toBe("learning_followup");
  });

  test.each(["减重10斤", "考研上岸", "获得第一笔副业收入"])("%s can confirm", (rawInput) => {
    const state = ask(rawInput);

    expect(activeGoal(state).result).toBe(rawInput);
    expect(state.currentStep).toBe("result_confirming");
  });

  test("pipeline does not enter verification unless depth is actionable", () => {
    const abstractResult = runResultClarificationPipeline({ rawInput: "我想成功", userChoice: "A" });
    const actionableResult = runResultClarificationPipeline({ rawInput: "减重10斤", userChoice: "" });

    expect(abstractResult.state.currentStep).not.toBe("verification");
    expect(activeGoal(abstractResult.state).verificationGoal).toBeUndefined();
    expect(actionableResult.state.currentStep).toBe("result_confirming");
    expect(activeGoal(actionableResult.state).result).toBe("减重10斤");
  });
});
