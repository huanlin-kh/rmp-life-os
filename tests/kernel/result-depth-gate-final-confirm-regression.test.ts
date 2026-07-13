import { describe, expect, test } from "vitest";

import {
  confirmActiveResult,
  createConversationState,
  createGoal,
  type CandidateSet,
  type ConversationState,
} from "../../src/core/conversation-state";
import { transitionStep } from "../../src/core/conversation-state/transitions";
import {
  handleResultClarificationInput,
  runResultClarificationPipeline,
} from "../../src/core/kernel";
import { runResultConfirmEngine } from "../../src/core/result-confirm-engine";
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

function stateWithResult(rawInput: string, result = rawInput): ConversationState {
  const state = createGoal(createConversationState(), rawInput);
  const goal = activeGoal(state);

  return {
    ...state,
    currentStep: "result_confirming",
    status: "running",
    goals: {
      ...state.goals,
      [goal.goalId]: {
        ...goal,
        result,
        freeTextResult: result,
      },
    },
  };
}

function renderResultClarificationText(state: ConversationState) {
  if (state.activeCandidateSet?.status === "active") {
    return [
      state.activeCandidateSet.prompt ?? "",
      ...state.activeCandidateSet.candidates.map((candidate) => `${candidate.option}. ${candidate.label}`),
    ].join("\n");
  }

  return activeGoal(state).result ? `结果澄清完成：${activeGoal(state).result}` : "";
}

function resultCandidateSet(result: string): CandidateSet & { consumed: boolean; createdAt: number } {
  return {
    candidateSetId: "test_result_candidates",
    questionId: "test_result_candidates_question",
    targetType: "result",
    prompt: "请选择结果",
    status: "active",
    consumed: false,
    createdAt: Date.now(),
    candidates: [
      {
        candidateId: "test_candidate_a",
        option: "A",
        label: result,
        result,
      },
    ],
  };
}

describe("result depth gate final confirm regression", () => {
  test.each(["我想实现梦想", "我想成为伟人", "我想成功", "我想改变命运"])(
    "%s must enter depth follow-up instead of direct confirmation",
    (rawInput) => {
      const state = ask(rawInput);

      expect(activeGoal(state).result).toBeUndefined();
      expect(state.status).toBe("waiting_user");
      expect(state.currentStep).toBe("result_depth_followup");
      expect(state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    },
  );

  test("我想实现梦想 must not enter verification or display completion text", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想实现梦想", userChoice: "" });

    expect(result.state.currentStep).toBe("result_depth_followup");
    expect(result.state.currentStep).not.toBe("verification");
    expect(activeGoal(result.state).verificationGoal).toBeUndefined();
    expect(renderResultClarificationText(result.state)).not.toContain("结果澄清完成");
    expect(renderResultClarificationText(result.state)).toContain("你说的“成为伟人/实现梦想”");
  });

  test("free_text_handler runs ResultDepthGate before saving result", () => {
    const pending = handleResultClarificationInput(ask("我想有选择权"), "E");
    const next = handleResultClarificationInput(pending, "我想实现梦想");

    expect(activeGoal(next).result).toBeUndefined();
    expect(activeGoal(next).freeTextResult).toBeUndefined();
    expect(next.currentStep).toBe("result_depth_followup");
    expect(next.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
  });

  test("direct_free_text mode runs ResultDepthGate before saving result", () => {
    const state = {
      ...stateWithResult("我想实现梦想", undefined as unknown as string),
      currentStep: "direct_free_text_pending" as const,
    };
    const next = handleResultClarificationInput(state, "我想实现梦想");

    expect(activeGoal(next).result).toBeUndefined();
    expect(next.currentStep).toBe("result_depth_followup");
    expect(next.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
  });

  test("confirmActiveResult runs ResultDepthGate before result_confirmed", () => {
    const state = stateWithResult("我想实现梦想");
    const confirmed = confirmActiveResult(state);
    const afterVerification = transitionStep(confirmed, "verification", "user_confirmed");

    expect(confirmed.status).toBe("waiting_user");
    expect(confirmed.currentStep).toBe("result_depth_followup");
    expect(activeGoal(confirmed).result).toBeUndefined();
    expect(confirmed.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(confirmed.history.map((item) => item.reason)).not.toContain("result_confirmed");
    expect(afterVerification.currentStep).not.toBe("verification");
  });

  test("result_confirm_handler runs ResultDepthGate before returning a confirm patch", () => {
    const state = stateWithResult("我想实现梦想", undefined as unknown as string);
    const goal = activeGoal(state);
    const candidateSet = resultCandidateSet("我想实现梦想");
    const withCandidateSet: ConversationState = {
      ...state,
      activeCandidateSet: candidateSet,
      goals: {
        ...state.goals,
        [goal.goalId]: {
          ...goal,
          result: undefined,
          activeCandidateSet: candidateSet,
        },
      },
    };

    const result = runResultConfirmEngine({ state: withCandidateSet, userChoice: "A" });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("RESULT_DEPTH_NOT_ACTIONABLE");
    expect(result.patch).toBeUndefined();
  });

  test("only actionable_result can be confirmed and enter verification", () => {
    const state = stateWithResult("减重10斤");
    const confirmed = confirmActiveResult(state);
    const afterVerification = transitionStep(confirmed, "verification", "user_confirmed");

    expect(confirmed.status).toBe("confirmed");
    expect(confirmed.history.at(-1)?.reason).toBe("result_confirmed");
    expect(afterVerification.currentStep).toBe("verification");
  });

  test("depth follow-up A enters project work follow-up before binding a result", () => {
    const selected = handleResultClarificationInput(ask("我想实现梦想"), "A");
    const confirmed = confirmActiveResult(selected);

    expect(activeGoal(selected).result).toBeUndefined();
    expect(activeGoal(selected).resultCandidateId).toBeUndefined();
    expect(selected.currentStep).toBe("result_depth_followup");
    expect(selected.activeCandidateSet?.candidateSetId).toBe("project_work_followup");
    expect(confirmed.status).not.toBe("confirmed");
    expect(confirmed.currentStep).toBe("result_depth_followup");
  });

  test("project work follow-up A binds actionable result but does not enter verification yet", () => {
    const selected = handleResultClarificationInput(handleResultClarificationInput(ask("我想实现梦想"), "A"), "A");

    expect(activeGoal(selected).result).toBe("完成一个可上线 App 或产品");
    expect(activeGoal(selected).resultCandidateId).toBe("project_work_followup_a");
    expect(selected.currentStep).toBe("result_confirming");
  });
});
