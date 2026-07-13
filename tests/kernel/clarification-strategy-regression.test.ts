import { describe, expect, test } from "vitest";

import { createConversationState, createGoal, type ConversationState } from "../../src/core/conversation-state";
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

describe("clarification strategy regression", () => {
  test("实现梦想 must not confirm directly", () => {
    const state = ask("实现梦想");

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.currentStep).not.toBe("result_confirming");
    expect(state.currentStep).not.toBe("verification");
  });

  test("实现梦想 -> A 完成一个具体作品或项目 continues to project_work_followup", () => {
    const state = choose(ask("实现梦想"), "A");

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.currentStep).toBe("result_depth_followup");
    expect(state.activeCandidateSet?.candidateSetId).toBe("project_work_followup");
  });

  test("实现梦想 -> A -> A 一个App/产品 can confirm", () => {
    const state = choose(choose(ask("实现梦想"), "A"), "A");

    expect(activeGoal(state).result).toBe("完成一个可上线 App 或产品");
    expect(state.currentStep).toBe("result_confirming");
  });

  test("我想成功 does not show default life direction", () => {
    const state = ask("我想成功");
    const text = JSON.stringify(state);

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.activeCandidateSet?.candidateSetId).not.toBe("life_direction_explicit");
    expect(text).not.toContain("life_direction_explicit");
    expect(text).not.toContain("人生方向");
  });

  test("我想买别墅 does not enter side income", () => {
    const state = ask("我想买别墅");
    const text = JSON.stringify(state);

    expect(state.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(text).not.toContain("副业收入");
    expect(text).not.toContain("wealth_followup");
  });

  test("我想学编程 asks learning result type instead of confirming", () => {
    const state = ask("我想学编程");

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.activeCandidateSet?.candidateSetId).toBe("learning_followup");
    expect(state.currentStep).toBe("result_depth_followup");
  });

  test("我想做自媒体 asks creator result type instead of confirming", () => {
    const state = ask("我想做自媒体");

    expect(activeGoal(state).result).toBeUndefined();
    expect(state.activeCandidateSet?.candidateSetId).toBe("creator_followup");
    expect(state.currentStep).toBe("result_depth_followup");
  });

  test("only E enters free_text_pending", () => {
    const eState = choose(ask("我想成功"), "E");
    const aState = choose(ask("我想成功"), "A");

    expect(eState.currentStep).toBe("free_text_pending");
    expect(aState.currentStep).not.toBe("free_text_pending");
  });

  test.each(["A", "B", "C", "D"] as const)("%s does not enter free_text_pending", (choice) => {
    const state = choose(ask("实现梦想"), choice);

    expect(state.currentStep).not.toBe("free_text_pending");
  });

  test("confirmed result blocks new candidates", () => {
    const state = ask("减重10斤");
    const activeGoalId = state.activeGoalId!;
    const confirmed: ConversationState = {
      ...state,
      currentStep: "verification",
      goals: {
        ...state.goals,
        [activeGoalId]: {
          ...state.goals[activeGoalId],
          result: "减重10斤",
        },
      },
    };
    const result = runResultClarificationOrchestrator({ state: confirmed, userInput: "我想成功" });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("RESULT_ALREADY_CONFIRMED");
    expect(result.statePatch?.activeCandidateSet).toBeUndefined();
  });
});
