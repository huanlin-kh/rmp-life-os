import { describe, expect, test } from "vitest";

import { createConversationState, createGoal } from "../../src/core/conversation-state";
import { getFixedCandidateSet } from "../../src/core/input-router";
import {
  handleResultClarificationInput,
  runResultClarificationPipeline,
} from "../../src/core/kernel";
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

describe("result clarification orchestrator regression", () => {
  test("one input calls only one handler for abstract wish", () => {
    const state = createGoal(createConversationState(), "我想成功");

    const result = runResultClarificationOrchestrator({ state, userInput: "我想成功" });

    expect(result.meta.routeType).toBe("abstract_wish");
    expect(result.meta.handlerCalled).toBe("unknown_fallback_handler");
    expect(result.meta.blockedHandlers).toEqual(
      expect.arrayContaining(["result_retrieval_handler", "result_confirm_handler"]),
    );
    expect(result.statePatch?.activeGoalPatch?.result).toBeUndefined();
  });

  test("A is consumed by current activeCandidateSet", () => {
    const state = stateWithCandidateSet();

    const result = runResultClarificationOrchestrator({ state, userInput: "a" });
    const next = applyResultClarificationOrchestratorResult(state, result);

    expect(result.consumedBy).toBe("option_choice_handler");
    expect(activeGoal(next).result).toBe("获得经济选择权");
    expect(result.meta.blockedHandlers).toEqual(
      expect.arrayContaining(["result_retrieval_handler", "unknown_fallback_handler"]),
    );
    expect(next.activeCandidateSet?.consumed).toBe(true);
  });

  test("E then next sentence is consumed by free text handler", () => {
    const state = stateWithCandidateSet();
    const selectedE = applyResultClarificationOrchestratorResult(
      state,
      runResultClarificationOrchestrator({ state, userInput: "E" }),
    );

    const result = runResultClarificationOrchestrator({
      state: selectedE,
      userInput: "我想有一个好身材",
    });
    const next = applyResultClarificationOrchestratorResult(selectedE, result);

    expect(result.consumedBy).toBe("free_text_handler");
    expect(activeGoal(next).result).toBe("我想有一个好身材");
    expect(result.meta.blockedHandlers).toContain("unknown_fallback_handler");
    expect(next.currentStep).not.toBe("free_text_pending");
  });

  test("property goal does not enter side income candidates", () => {
    const state = createGoal(createConversationState(), "我想买别墅");

    const result = runResultClarificationOrchestrator({ state, userInput: "我想买别墅" });

    expect(["unknown_fallback_handler", "result_retrieval_handler"]).toContain(result.meta.handlerCalled);
    expect(result.statePatch?.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(result.statePatch?.activeGoalPatch?.domain).toBe("asset_purchase");
    expect(result.statePatch?.activeCandidateSet?.prompt).not.toBe("你更想通过它获得哪种收入？");
    expect(result.statePatch?.activeCandidateSet?.candidates.map((candidate) => candidate.label)).not.toContain("副业收入");
  });

  test("success does not default to life direction", () => {
    const state = createGoal(createConversationState(), "我想成功");

    const result = runResultClarificationOrchestrator({ state, userInput: "我想成功" });

    expect(result.statePatch?.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(result.statePatch?.activeCandidateSet?.candidates.map((candidate) => candidate.result)).not.toContain("找到明确人生方向");
    expect(result.statePatch?.activeGoalPatch?.domain).not.toBe("life_direction");
  });

  test("confirmed result blocks repeated candidate generation", () => {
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

    const result = runResultClarificationOrchestrator({ state: confirmed, userInput: "随便什么" });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("RESULT_ALREADY_CONFIRMED");
    expect(result.meta.blockedHandlers).toContain("result_retrieval_handler");
    expect(result.statePatch?.activeCandidateSet).toBeUndefined();
  });

  test("same questionId is not appended twice in a row", () => {
    const state = createGoal(createConversationState(), "我想成功");
    const first = applyResultClarificationOrchestratorResult(
      state,
      runResultClarificationOrchestrator({ state, userInput: "我想成功" }),
    );

    const result = runResultClarificationOrchestrator({ state: first, userInput: "我想成功" });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("REPEATED_QUESTION");
    expect(first.history.at(-1)?.questionId).toBe("result_depth_greatness_followup");
  });

  test("pipeline unknown input is consumed by RCO instead of direct UnknownFallback", () => {
    const result = runResultClarificationPipeline({ rawInput: "完全没命中的输入", userChoice: "" });

    expect(result.state.history.at(-1)?.reason).toBe("candidate_question_asked");
    expect(result.state.history.at(-1)?.patch).toMatchObject({
      historyReason: "candidate_question_asked",
    });
    expect(result.turns.map((turn) => turn.engine)).not.toContain("intent");
    expect(result.turns.map((turn) => turn.engine)).not.toContain("result_retrieval");
  });

  test("handleResultClarificationInput routes candidate generation through RCO", () => {
    const state = createGoal(createConversationState(), "我想成功");

    const next = handleResultClarificationInput(state, "我想成功");

    expect(next.history.at(-1)?.reason).toBe("result_depth_followup_asked");
    expect(next.history.at(-1)?.patch).toMatchObject({
      historyReason: "result_depth_followup_asked",
      candidateSetId: "greatness_followup",
    });
  });

  test("free text input is consumed once and cannot fall through to fallback", () => {
    const state = stateWithCandidateSet();
    const pending = applyResultClarificationOrchestratorResult(
      state,
      runResultClarificationOrchestrator({ state, userInput: "E" }),
    );

    const next = handleResultClarificationInput(pending, "我想有一个好身材");

    expect(activeGoal(next).result).toBe("我想有一个好身材");
    expect(next.currentStep).toBe("result_confirming");
    expect(next.history.at(-1)?.reason).toBe("free_text_consumed");
    expect(next.history.map((item) => item.reason)).not.toContain("clarification_target_locked");
    expect(next.history.filter((item) => item.questionId === "unknown_fallback_general")).toHaveLength(0);
  });
});
