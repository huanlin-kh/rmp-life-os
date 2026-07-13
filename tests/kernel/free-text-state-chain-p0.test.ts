import { describe, expect, test } from "vitest";

import { createConversationState, createGoal } from "../../src/core/conversation-state";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";

function activeGoal(state: ReturnType<typeof createConversationState>) {
  if (!state.activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[state.activeGoalId];
}

function responseTextForState(state: ReturnType<typeof createConversationState>): string {
  if (state.currentStep === "free_text_pending") {
    return "请直接用一句话描述";
  }

  return activeGoal(state).result ?? "";
}

describe("free_text_pending state chain P0", () => {
  test("E enters free_text_pending and next sentence is consumed by free_text_handler", () => {
    let state = createGoal(createConversationState(), "我想收获爱情");

    const first = runResultClarificationOrchestrator({ state, userInput: "我想收获爱情" });
    state = applyResultClarificationOrchestratorResult(state, first);

    expect(state.activeCandidateSet?.status).toBe("active");
    expect(state.currentStep).toBe("result_depth_followup");

    const chooseE = runResultClarificationOrchestrator({ state, userInput: "E" });
    state = applyResultClarificationOrchestratorResult(state, chooseE);

    expect(chooseE.consumedBy).toBe("option_choice_handler");
    expect(state.currentStep).toBe("free_text_pending");
    expect(state.activeCandidateSet?.consumed).toBe(true);
    expect(state.history.at(-1)?.reason).toBe("free_text_pending_entered");
    expect(responseTextForState(state)).toContain("请直接用一句话描述");

    const freeText = runResultClarificationOrchestrator({ state, userInput: "我想收获爱情" });

    expect(freeText.meta.routeType).toBe("free_text_answer");
    expect(freeText.consumedBy).toBe("free_text_handler");
    expect(freeText.meta.blockedHandlers).toEqual(
      expect.arrayContaining(["unknown_fallback_handler", "result_retrieval_handler", "result_confirm_handler"]),
    );

    state = applyResultClarificationOrchestratorResult(state, freeText);

    expect(activeGoal(state).result).toBeUndefined();
    expect(activeGoal(state).freeTextResult).toBeUndefined();
    expect(state.currentStep).toBe("result_depth_followup");
    expect(state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(state.lastQuestionId).toBe("result_depth_greatness_followup");
    expect(state.lastCandidateSetId).toBe("greatness_followup");
    expect(state.history.at(-1)?.reason).toBe("result_depth_followup_asked");
    expect(responseTextForState(state)).not.toContain("请直接用一句话描述");
  });
});
