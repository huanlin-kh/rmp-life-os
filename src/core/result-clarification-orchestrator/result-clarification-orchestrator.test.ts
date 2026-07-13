import { describe, expect, test } from "vitest";

import { createConversationState, createGoal } from "../conversation-state";
import { getFixedCandidateSet } from "../input-router";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "./result-clarification-orchestrator";
import type { ResultClarificationOrchestratorResult } from "./types";

function stateWithCandidateSet(candidateSetId = "abstract_agency") {
  const state = createGoal(createConversationState(), "我想有选择权");
  const candidateSet = getFixedCandidateSet(candidateSetId);

  if (!candidateSet) {
    throw new Error(`Missing candidate set ${candidateSetId}`);
  }

  return {
    ...state,
    currentStep: "result_selecting" as const,
    activeCandidateSet: {
      ...candidateSet,
      status: "active" as const,
      consumed: false,
      createdAt: Date.now(),
    },
  };
}

function apply(state: ReturnType<typeof createConversationState>, result: ResultClarificationOrchestratorResult) {
  return applyResultClarificationOrchestratorResult(state, result);
}

describe("result clarification orchestrator", () => {
  test("option_choice only calls option handler", () => {
    const state = stateWithCandidateSet();

    const result = runResultClarificationOrchestrator({ state, userInput: "a" });

    expect(result.consumedBy).toBe("option_choice_handler");
    expect(result.meta.handlerCalled).toBe("option_choice_handler");
    expect(result.meta.blockedHandlers).toEqual(expect.arrayContaining(["result_retrieval_handler", "unknown_fallback_handler"]));
  });

  test("free_text_pending has priority over option choice", () => {
    const state = { ...stateWithCandidateSet(), currentStep: "free_text_pending" as const };

    const result = runResultClarificationOrchestrator({ state, userInput: "a" });

    expect(result.consumedBy).toBe("free_text_handler");
    expect(result.meta.routeType).toBe("free_text_answer");
  });

  test("abstract_wish does not call Result Retrieval", () => {
    const state = createGoal(createConversationState(), "我想成功");

    const result = runResultClarificationOrchestrator({ state, userInput: "我想成功" });

    expect(result.meta.routeType).toBe("abstract_wish");
    expect(result.consumedBy).toBe("unknown_fallback_handler");
    expect(result.meta.blockedHandlers).toContain("result_retrieval_handler");
  });

  test("domain_unknown does not default to life direction", () => {
    const state = createGoal(createConversationState(), "随便聊两句天气");

    const result = runResultClarificationOrchestrator({ state, userInput: "随便聊两句天气" });

    expect(result.consumedBy).toBe("unknown_fallback_handler");
    expect(result.statePatch?.activeCandidateSet?.candidateSetId).not.toBe("life_direction_explicit");
    expect(result.statePatch?.activeGoalPatch?.domain).not.toBe("life_direction");
  });

  test("specific_goal is the only route that allows Result Retrieval", () => {
    const state = createGoal(createConversationState(), "考研上岸");

    const result = runResultClarificationOrchestrator({ state, userInput: "考研上岸" });

    expect(result.meta.routeType).toBe("specific_goal");
    expect(result.consumedBy).toBe("result_confirm_handler");
    expect(result.meta.handlerCalled).toBe("result_confirm_handler");
    expect(result.statePatch?.activeGoalPatch?.result).toBe("考研上岸");
  });

  test("unconsumed activeCandidateSet makes a act as selection", () => {
    const state = stateWithCandidateSet();

    const result = runResultClarificationOrchestrator({ state, userInput: "a" });
    const next = apply(state, result);

    expect(result.consumedBy).toBe("option_choice_handler");
    expect(next.goals[next.activeGoalId!].result).toBe("获得经济选择权");
  });

  test("E enters free_text_pending", () => {
    const state = stateWithCandidateSet();

    const result = runResultClarificationOrchestrator({ state, userInput: "E" });

    expect(result.consumedBy).toBe("option_choice_handler");
    expect(result.nextStep).toBe("free_text_pending");
  });

  test("free text answer that is still a dream asks the dream layer instead of confirming", () => {
    const state = {
      ...stateWithCandidateSet("abstract_success"),
      currentStep: "free_text_pending" as const,
      lastQuestionId: "fixed_abstract_success",
      lastCandidateSetId: "abstract_success",
    };

    const result = runResultClarificationOrchestrator({ state, userInput: "我想实现梦想" });

    expect(result.consumedBy).toBe("free_text_handler");
    expect(result.nextStep).toBe("result_depth_followup");
    expect(result.statePatch?.historyReason).toBe("result_depth_followup_asked");
    expect(result.statePatch?.activeGoalPatch?.result).toBeUndefined();
    expect(result.statePatch?.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(result.statePatch?.activeCandidateSet?.prompt).toContain("这个目标还太大");
  });

  test("confirmed result blocks candidate generation", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const activeGoalId = state.activeGoalId!;
    const confirmed = {
      ...state,
      currentStep: "verification" as const,
      goals: {
        ...state.goals,
        [activeGoalId]: {
          ...state.goals[activeGoalId],
          result: "获得副业收入",
        },
      },
    };

    const result = runResultClarificationOrchestrator({ state: confirmed, userInput: "我想成功" });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("RESULT_ALREADY_CONFIRMED");
    expect(result.statePatch?.activeCandidateSet).toBeUndefined();
  });

  test("blockedHandlers records every handler except the selected one", () => {
    const state = createGoal(createConversationState(), "我想成功");

    const result = runResultClarificationOrchestrator({ state, userInput: "我想成功" });

    expect(result.meta.blockedHandlers).not.toContain(result.meta.handlerCalled);
    expect(result.meta.blockedHandlers).toEqual(
      expect.arrayContaining(["result_retrieval_handler", "result_confirm_handler", "free_text_handler"]),
    );
  });

  test("handler returns patch and does not mutate state directly", () => {
    const state = stateWithCandidateSet();
    const before = structuredClone(state);

    const result = runResultClarificationOrchestrator({ state, userInput: "a" });

    expect(state).toEqual(before);
    expect(result.statePatch).toBeTruthy();
  });
});
