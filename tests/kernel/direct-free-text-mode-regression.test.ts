import { describe, expect, test } from "vitest";

import {
  createConversationState,
  createGoal,
  handleUserInputForGoalSwitch,
  type ConversationState,
} from "../../src/core/conversation-state";
import { getFixedCandidateSet, routeInput } from "../../src/core/input-router";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";

const FREE_TEXT_PROMPT = "请直接用一句话描述";

function activeGoal(state: ConversationState) {
  if (!state.activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[state.activeGoalId];
}

function directFreeTextPendingState(rawInput = "我想有大别墅"): ConversationState {
  const state = createGoal(createConversationState(), rawInput);
  const candidateSet = getFixedCandidateSet("property_goal_candidates");

  if (!candidateSet) {
    throw new Error("Missing property_goal_candidates");
  }

  return {
    ...state,
    status: "waiting_user",
    currentStep: "direct_free_text_pending" as ConversationState["currentStep"],
    activeCandidateSet: {
      ...candidateSet,
      status: "consumed",
      consumed: true,
      createdAt: Date.now(),
    },
    activeClarificationTarget: {
      goalId: state.activeGoalId!,
      rawInput,
      normalizedGoal: activeGoal(state).normalizedGoal,
      targetType: "free_text",
    },
    lastQuestionId: "direct_free_text_prompt",
    lastCandidateSetId: candidateSet.candidateSetId,
  };
}

function rcoSend(state: ConversationState, userInput: string) {
  const result = runResultClarificationOrchestrator({ state, userInput });

  return {
    result,
    state: applyResultClarificationOrchestratorResult(state, result),
  };
}

function renderResponse(state: ConversationState) {
  if (state.currentStep === "free_text_pending" || state.currentStep === "direct_free_text_pending") {
    return `${FREE_TEXT_PROMPT}：你真正想要达成的具体结果是什么？`;
  }

  return activeGoal(state).result ? `结果澄清完成：${activeGoal(state).result}` : "";
}

describe("Direct Free Text Mode regression", () => {
  test("direct page prompt state is an explicit free text pending step", () => {
    const state = directFreeTextPendingState();

    expect(["free_text_pending", "direct_free_text_pending"]).toContain(state.currentStep);
    expect(renderResponse(state)).toContain(FREE_TEXT_PROMPT);
  });

  test("direct free text input is consumed by RCO free_text_handler without repeating the prompt", () => {
    const pending = directFreeTextPendingState();
    const { result, state } = rcoSend(pending, "我想有大别墅");
    const goal = activeGoal(state);

    expect(result.consumedBy).toBe("free_text_handler");
    expect(result.meta.routeType).toBe("free_text_answer");
    expect(goal.result).toBe("我想有大别墅");
    expect(goal.freeTextResult).toBe("我想有大别墅");
    expect(state.activeClarificationTarget).toBe("我想有大别墅");
    expect(state.currentStep).not.toBe("free_text_pending");
    expect(state.currentStep).not.toBe("direct_free_text_pending");
    expect(renderResponse(state)).not.toContain(FREE_TEXT_PROMPT);
  });

  test("abstract direct answer asks depth follow-up instead of confirming", () => {
    const pending = directFreeTextPendingState("我想成功");
    const { result, state } = rcoSend(pending, "我想成功");

    expect(result.consumedBy).toBe("free_text_handler");
    expect(activeGoal(state).result).toBeUndefined();
    expect(state.currentStep).toBe("result_depth_followup");
    expect(state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(renderResponse(state)).not.toContain(FREE_TEXT_PROMPT);
  });

  test("real UI sendMessage carries latest state through RCO", () => {
    const requests: Array<{
      requestState: ConversationState;
      consumedBy: string | undefined;
      responseState: ConversationState;
    }> = [];
    let state = directFreeTextPendingState();

    function sendMessage(userInput: string) {
      const requestState = state;
      const turn = rcoSend(requestState, userInput);
      requests.push({
        requestState,
        consumedBy: turn.result.consumedBy,
        responseState: turn.state,
      });
      state = turn.state;
      return turn.state;
    }

    const response = sendMessage("我想有大别墅");

    expect(requests.at(-1)?.requestState.currentStep).toBe("direct_free_text_pending");
    expect(requests.at(-1)?.consumedBy).toBe("free_text_handler");
    expect(response).toBe(requests.at(-1)?.responseState);
    expect(activeGoal(response).result).toBe("我想有大别墅");
  });

  test("direct free text mode does not route to UnknownFallback or regenerate candidates", () => {
    const pending = directFreeTextPendingState();
    const candidateQuestionCountBefore = pending.history.filter((item) => item.reason === "candidate_question_asked").length;
    const route = routeInput({ state: pending, userInput: "我想有大别墅" });
    const { result, state } = rcoSend(pending, "我想有大别墅");
    const candidateQuestionCountAfter = state.history.filter((item) => item.reason === "candidate_question_asked").length;

    expect(route.routeType).toBe("free_text_answer");
    expect(result.consumedBy).not.toBe("unknown_fallback_handler");
    expect(result.meta.handlerCalled).not.toBe("unknown_fallback_handler");
    expect(state.activeCandidateSet).toBeUndefined();
    expect(candidateQuestionCountAfter).toBe(candidateQuestionCountBefore);
  });

  test("legacy local fallback also consumes direct free text pending state", () => {
    const pending = directFreeTextPendingState();
    const state = handleUserInputForGoalSwitch(pending, "我想有大别墅");

    expect(activeGoal(state).result).toBe("我想有大别墅");
    expect(state.history.at(-1)?.reason).toBe("free_text_consumed");
    expect(state.currentStep).toBe("result_confirming");
  });
});
