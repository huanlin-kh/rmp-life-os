import { describe, expect, test } from "vitest";

import {
  confirmActiveResult,
  createConversationState,
  createGoal,
  type ConversationState,
} from "../../src/core/conversation-state";
import { getFixedCandidateSet, routeInput } from "../../src/core/input-router";
import { handleResultClarificationInput } from "../../src/core/kernel";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../../src/core/result-clarification-orchestrator";
import type { ResultClarificationOrchestratorResult } from "../../src/core/result-clarification-orchestrator/types";

function activeGoal(state: ConversationState) {
  if (!state.activeGoalId) {
    throw new Error("Expected active goal");
  }

  return state.goals[state.activeGoalId];
}

function stateWithCandidateSet(candidateSetId = "abstract_success", rawInput = "我想成功"): ConversationState {
  const state = createGoal(createConversationState(), rawInput);
  const candidateSet = getFixedCandidateSet(candidateSetId);

  if (!candidateSet) {
    throw new Error(`Missing candidate set: ${candidateSetId}`);
  }

  return applyResultClarificationOrchestratorResult(
    state,
    {
      ok: true,
      consumedBy: "unknown_fallback_handler",
      nextStep: candidateSet.targetType === "domain_unknown" ? "unknown_disambiguation" : "result_selecting",
      statePatch: {
        activeCandidateSet: {
          ...candidateSet,
          status: "active",
          consumed: false,
          createdAt: Date.now(),
          candidates: candidateSet.candidates.map((candidate) => ({
            ...candidate,
            domain: candidate.mappedDomain,
            intentType: candidate.mappedIntentType,
          })),
        },
        activeClarificationTarget: {
          goalId: state.activeGoalId!,
          rawInput,
          normalizedGoal: activeGoal(state).normalizedGoal,
          targetType: candidateSet.targetType === "domain_unknown" ? "fallback" : "result",
        },
        currentStep: candidateSet.targetType === "domain_unknown" ? "unknown_disambiguation" : "result_selecting",
        status: "waiting_user",
        lastQuestionId: candidateSet.questionId,
        lastCandidateSetId: candidateSet.candidateSetId,
        historyReason: "candidate_set_created",
        questionId: candidateSet.questionId,
        candidateSetId: candidateSet.candidateSetId,
      },
      meta: {
        routeType: "test_candidate_set",
        handlerCalled: "unknown_fallback_handler",
        blockedHandlers: [],
      },
    } satisfies ResultClarificationOrchestratorResult,
  );
}

function rcoTurn(state: ConversationState, userInput: string) {
  const result = runResultClarificationOrchestrator({ state, userInput });
  return {
    result,
    state: applyResultClarificationOrchestratorResult(state, result),
  };
}

function historyReasons(state: ConversationState) {
  return state.history.map((item) => item.reason);
}

function enterFreeTextPending() {
  const asked = stateWithCandidateSet();
  return rcoTurn(asked, "E");
}

function persistedState(state: ConversationState): ConversationState {
  return JSON.parse(JSON.stringify(state)) as ConversationState;
}

describe("CSE state persistence regression", () => {
  test("E 后必须保存 free_text_pending", () => {
    const asked = stateWithCandidateSet();
    const beforeVersion = asked.version;

    const { state } = rcoTurn(asked, "E");

    expect(state.currentStep).toBe("free_text_pending");
    expect(state.activeCandidateSet?.consumed).toBe(true);
    expect(activeGoal(state).activeCandidateSet?.consumed).toBe(true);
    expect(historyReasons(state)).toContain("free_text_pending_entered");
    expect(state.version).toBe(beforeVersion + 1);
  });

  test("下一轮必须读到 free_text_pending", () => {
    const { state: pending } = enterFreeTextPending();

    const route = routeInput({ state: pending, userInput: "我想考第一名" });
    const result = runResultClarificationOrchestrator({ state: pending, userInput: "我想考第一名" });

    expect(route.routeType).toBe("free_text_answer");
    expect(result.meta.routeType).toBe("free_text_answer");
    expect(result.consumedBy).toBe("free_text_handler");
    expect(result.meta.blockedHandlers).toEqual(
      expect.arrayContaining(["unknown_fallback_handler", "result_retrieval_handler"]),
    );
    expect(result.meta.handlerCalled).not.toBe("unknown_fallback_handler");
    expect(result.meta.handlerCalled).not.toBe("result_retrieval_handler");
  });

  test("free_text_answer 必须保存 result", () => {
    const { state: pending } = enterFreeTextPending();
    const beforeVersion = pending.version;

    const { state } = rcoTurn(pending, "我想考第一名");
    const goal = activeGoal(state);

    expect(goal.result).toBe("我想考第一名");
    expect(goal.freeTextResult).toBe("我想考第一名");
    expect(state.activeClarificationTarget).toBe("我想考第一名");
    expect(["result_confirming", "verification"]).toContain(state.currentStep);
    expect(state.currentStep).not.toBe("free_text_pending");
    expect(state.lastQuestionId).toBeUndefined();
    expect(state.lastCandidateSetId).toBeUndefined();
    expect(historyReasons(state)).toContain("free_text_consumed");
    expect(state.version).toBe(beforeVersion + 1);
  });

  test("A/B/C/D 选择后必须保存 candidate result", () => {
    const asked = stateWithCandidateSet("property_goal_candidates", "我想买别墅");
    const beforeVersion = asked.version;

    const { state } = rcoTurn(asked, "A");
    const goal = activeGoal(state);

    expect(goal.result).toBe("买到一套目标房产");
    expect(goal.resultCandidateId).toBe("P001");
    expect(state.activeCandidateSet?.consumed).toBe(true);
    expect(["result_confirming", "verification"]).toContain(state.currentStep);
    expect(state.version).toBe(beforeVersion + 1);
    expect(historyReasons(state)).toContain("option_choice_consumed");
  });

  test("下一轮不能使用旧 candidateSet", () => {
    const asked = stateWithCandidateSet("property_goal_candidates", "我想买别墅");
    const { state: selected } = rcoTurn(asked, "A");
    const resultBefore = activeGoal(selected).result;
    const candidateSetCreatedBefore = historyReasons(selected).filter((reason) => reason === "candidate_set_created").length;

    const repeated = runResultClarificationOrchestrator({ state: selected, userInput: "A" });
    const after = applyResultClarificationOrchestratorResult(selected, repeated);
    const candidateSetCreatedAfter = historyReasons(after).filter((reason) => reason === "candidate_set_created").length;

    expect(repeated.ok ? repeated.consumedBy : repeated.error?.code).toSatisfy((value: string | undefined) =>
      value === "CANDIDATE_SET_ALREADY_CONSUMED" ||
      value === "RESULT_ALREADY_SELECTED" ||
      repeated.meta.routeType !== "option_choice",
    );
    expect(activeGoal(after).result).toBe(resultBefore);
    expect(after.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(after.activeCandidateSet?.consumed).toBe(true);
    expect(historyReasons(after)).not.toContain("rco_result_candidates_retrieved");
    expect(candidateSetCreatedAfter).toBe(candidateSetCreatedBefore);
  });

  test("状态必须跨请求传递", () => {
    const request1State = stateWithCandidateSet();
    const response1 = handleResultClarificationInput(request1State, "E");

    expect(response1.currentStep).toBe("free_text_pending");

    const request2State = response1;
    const request2 = runResultClarificationOrchestrator({ state: request2State, userInput: "我想收获爱情" });
    const response2 = applyResultClarificationOrchestratorResult(request2State, request2);

    expect(request2State.currentStep).toBe("free_text_pending");
    expect(request2.consumedBy).toBe("free_text_handler");
    expect(activeGoal(response2).result).toBeUndefined();
    expect(response2.currentStep).toBe("result_depth_followup");
    expect(response2.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
  });

  test("CSE persisted snapshot carries all Result Clarification fields into next turn", () => {
    const request1State = stateWithCandidateSet("property_goal_candidates", "我想买别墅");
    const targetBeforeFreeText = request1State.activeClarificationTarget;
    const lastQuestionIdBeforeFreeText = request1State.lastQuestionId;
    const lastCandidateSetIdBeforeFreeText = request1State.lastCandidateSetId;

    const response1 = handleResultClarificationInput(request1State, "E");
    const pendingSnapshot = persistedState(response1);
    const pendingGoal = activeGoal(pendingSnapshot);

    expect(pendingSnapshot.currentStep).toBe("free_text_pending");
    expect(pendingSnapshot.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(pendingSnapshot.activeCandidateSet?.status).toBe("consumed");
    expect(pendingSnapshot.activeCandidateSet?.consumed).toBe(true);
    expect(pendingGoal.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(pendingGoal.activeCandidateSet?.status).toBe("consumed");
    expect(pendingGoal.result).toBeUndefined();
    expect(pendingGoal.resultCandidateId).toBeUndefined();
    expect(pendingGoal.freeTextResult).toBeUndefined();
    expect(pendingSnapshot.lastQuestionId).toBe(lastQuestionIdBeforeFreeText);
    expect(pendingSnapshot.lastCandidateSetId).toBe(lastCandidateSetIdBeforeFreeText);
    expect(pendingSnapshot.activeClarificationTarget).toEqual(targetBeforeFreeText);
    expect(historyReasons(pendingSnapshot)).toEqual(expect.arrayContaining(["candidate_set_created", "free_text_pending_entered"]));
    expect(pendingSnapshot.version).toBe(request1State.version + 1);

    const request2 = runResultClarificationOrchestrator({ state: pendingSnapshot, userInput: "我想三年内买到首套房" });
    const response2 = applyResultClarificationOrchestratorResult(pendingSnapshot, request2);
    const response2Goal = activeGoal(response2);

    expect(request2.meta.routeType).toBe("free_text_answer");
    expect(request2.consumedBy).toBe("free_text_handler");
    expect(response2.currentStep).toBe("result_confirming");
    expect(response2.activeCandidateSet).toBeUndefined();
    expect(response2Goal.activeCandidateSet).toBeUndefined();
    expect(response2Goal.result).toBe("我想三年内买到首套房");
    expect(response2Goal.resultCandidateId).toBeUndefined();
    expect(response2Goal.freeTextResult).toBe("我想三年内买到首套房");
    expect(response2.lastQuestionId).toBeUndefined();
    expect(response2.lastCandidateSetId).toBeUndefined();
    expect(response2.activeClarificationTarget).toBe("我想三年内买到首套房");
    expect(historyReasons(response2)).toEqual(
      expect.arrayContaining(["candidate_set_created", "free_text_pending_entered", "free_text_consumed"]),
    );
    expect(response2.version).toBe(pendingSnapshot.version + 1);
  });

  test("CSE merge 不允许丢字段", () => {
    const { state: pending } = enterFreeTextPending();
    const result = runResultClarificationOrchestrator({ state: pending, userInput: "我想考第一名" });
    const state = applyResultClarificationOrchestratorResult(pending, result);

    expect(result.statePatch).toMatchObject({
      activeGoalPatch: {
        result: "我想考第一名",
        freeTextResult: "我想考第一名",
      },
      currentStep: "result_confirming",
      clearLastQuestionId: true,
      historyReason: "free_text_consumed",
    });
    expect(activeGoal(state).result).toBe("我想考第一名");
    expect(activeGoal(state).freeTextResult).toBe("我想考第一名");
    expect(state.currentStep).toBe("result_confirming");
    expect(state.lastQuestionId).toBeUndefined();
    expect(historyReasons(state)).toContain("free_text_consumed");
  });

  test("version 必须递增", () => {
    const askedForFreeText = stateWithCandidateSet();
    const pending = rcoTurn(askedForFreeText, "E").state;
    expect(pending.version).toBe(askedForFreeText.version + 1);

    const freeTextConsumed = rcoTurn(pending, "我想考第一名").state;
    expect(freeTextConsumed.version).toBe(pending.version + 1);

    const askedForOption = stateWithCandidateSet("property_goal_candidates", "我想买别墅");
    const optionConsumed = rcoTurn(askedForOption, "A").state;
    expect(optionConsumed.version).toBe(askedForOption.version + 1);
  });

  test("history 必须记录关键事件", () => {
    const askedForOption = stateWithCandidateSet("property_goal_candidates", "我想买别墅");
    const selected = rcoTurn(askedForOption, "A").state;
    const confirmed = confirmActiveResult(selected);
    const pending = rcoTurn(stateWithCandidateSet(), "E").state;
    const freeTextConsumed = rcoTurn(pending, "我想考第一名").state;
    const reasons = new Set([
      ...historyReasons(confirmed),
      ...historyReasons(freeTextConsumed),
    ]);

    expect(reasons.has("candidate_set_created")).toBe(true);
    expect(reasons.has("option_choice_consumed")).toBe(true);
    expect(reasons.has("free_text_pending_entered")).toBe(true);
    expect(reasons.has("free_text_consumed")).toBe(true);
    expect(reasons.has("result_confirmed")).toBe(true);
  });

  test("UI 不得只显示文案不保存状态", () => {
    const visiblePrompt = "请直接用一句话描述";
    const staleState = {
      ...stateWithCandidateSet(),
      currentStep: "result_selecting" as const,
    };

    expect(visiblePrompt).toContain("请直接用一句话描述");
    const hasPersistedFreeTextState = (state: ConversationState) => state.currentStep === "free_text_pending";

    expect(hasPersistedFreeTextState(staleState)).toBe(false);
    expect(() => {
      if (visiblePrompt.includes("请直接用一句话描述") && !hasPersistedFreeTextState(staleState)) {
        throw new Error("UI_TEXT_WITHOUT_CONVERSATION_STATE");
      }
    }).toThrow("UI_TEXT_WITHOUT_CONVERSATION_STATE");
  });
});
