import { describe, expect, test, vi } from "vitest";

import {
  applyEnginePatch,
  createConversationState,
  createGoal,
  getActiveGoal,
  markCandidateQuestionAsked,
  transitionStep,
} from "../../src/core/conversation-state";
import { runIntentEngine } from "../../src/core/intent-engine";
import { runResultConfirmEngine } from "../../src/core/result-confirm-engine";
import { runResultClarificationPipeline } from "../../src/core/kernel";
import type { ResultCandidate } from "../../src/core/engine-contract";

const groundingCandidates: ResultCandidate[] = [
  {
    id: "grounding-money",
    domain: "abstract_state",
    category: "grounding",
    title: "经济上的底气",
    description: "通过收入、存款或现金流获得底气。",
    verificationTemplateId: "vt_emotional_stability",
  },
  {
    id: "grounding-ability",
    domain: "abstract_state",
    category: "grounding",
    title: "能力上的底气",
    description: "通过能力提升获得底气。",
    verificationTemplateId: "vt_emotional_stability",
  },
  {
    id: "grounding-social",
    domain: "abstract_state",
    category: "grounding",
    title: "社交上的底气",
    description: "通过关系和表达获得底气。",
    verificationTemplateId: "vt_emotional_stability",
  },
  {
    id: "grounding-emotion",
    domain: "abstract_state",
    category: "grounding",
    title: "情感上的底气",
    description: "通过内在安全感获得底气。",
    verificationTemplateId: "vt_emotional_stability",
  },
];

function stateWithGroundingCandidates() {
  let state = createGoal(createConversationState(), "我想有底气");
  const activeGoalId = state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  state = {
    ...state,
    currentStep: "result_selecting",
    goals: {
      ...state.goals,
      [activeGoalId]: {
        ...state.goals[activeGoalId],
        domain: "abstract_state",
        intentType: "emotional_need",
        resultCandidates: structuredClone(groundingCandidates),
      },
    },
  };

  return markCandidateQuestionAsked(state, {
    questionId: "abstract_state_grounding_split",
    candidateSetId: "grounding-options-v1",
    candidateSet: {
      candidateSetId: "grounding-options-v1",
      questionId: "abstract_state_grounding_split",
      targetType: "result",
      status: "active",
      consumed: false,
      createdAt: Date.now(),
      candidates: groundingCandidates.map((candidate, index) => ({
        candidateId: candidate.id,
        option: ["A", "B", "C", "D"][index] as "A" | "B" | "C" | "D",
        label: candidate.title,
        result: candidate.title,
        domain: candidate.domain,
      })),
    },
  });
}

describe("result clarification P0 regression", () => {
  test("abstract wish does not directly become wealth intent", () => {
    const state = createGoal(createConversationState(), "我想有底气");

    const result = runIntentEngine({ state, userInput: "我想有底气" });

    expect(result.ok).toBe(true);
    expect(result.patch).toMatchObject({
      domain: "abstract_state",
      intentType: "emotional_need",
    });
    expect(result.patch).not.toMatchObject({ domain: "wealth_income" });
    expect(getActiveGoal(state)?.result).toBeUndefined();
  });

  test("user input a confirms option A and does not regenerate the same question", () => {
    const state = stateWithGroundingCandidates();

    const result = runResultConfirmEngine({ state, userChoice: "a" });

    expect(result.ok).toBe(true);
    expect(result.patch).toEqual({ result: "经济上的底气" });

    const selected = applyEnginePatch(state, "result_confirm", result.patch, "result_choice_selected");
    const next = transitionStep(selected, "result_confirming", "result_selected");

    expect(getActiveGoal(next)?.result).toBe("经济上的底气");
    expect(next.lastQuestionId).toBe("abstract_state_grounding_split");
    expect(next.currentStep).toBe("result_confirming");
    expect(next.history.at(-1)?.reason).not.toBe("candidate_question_repeated");
  });

  test("repeating the same question id is blocked without appending another question history item", () => {
    const state = stateWithGroundingCandidates();
    const beforeQuestionHistory = state.history.filter((item) => item.questionId === "abstract_state_grounding_split");

    const repeated = markCandidateQuestionAsked(state, {
      questionId: "abstract_state_grounding_split",
      candidateSetId: "grounding-options-v1",
    });

    const afterQuestionHistory = repeated.history.filter((item) => item.questionId === "abstract_state_grounding_split");

    expect(repeated.lastQuestionId).toBe("abstract_state_grounding_split");
    expect(afterQuestionHistory).toHaveLength(beforeQuestionHistory.length);
    expect(repeated.lastError?.code).toBe("REPEATED_QUESTION");
  });

  test("E enters free text pending and does not ask the same candidate set again", () => {
    const state = stateWithGroundingCandidates();

    const result = runResultConfirmEngine({ state, userChoice: "e" });

    expect(result.ok).toBe(false);
    expect(result.meta?.reason).toBe("free_text_pending");

    const next = transitionStep(state, "free_text_pending", "none_of_above_selected");

    expect(next.currentStep).toBe("free_text_pending");
    expect(next.lastCandidateSetId).toBe("grounding-options-v1");
    expect(next.lastError).toBeUndefined();
  });

  test("choosing A in the pipeline advances after result selecting and does not call retrieval again", () => {
    vi.setSystemTime(1000);

    const result = runResultClarificationPipeline({
      rawInput: "我想有底气",
      userChoice: "a",
    });

    expect(result.turns.filter((turn) => turn.engine === "result_retrieval")).toHaveLength(0);
    expect(getActiveGoal(result.state)?.result).toBeTruthy();
    expect(["result_confirming", "verification"]).toContain(result.state.currentStep);
    expect(result.state.currentStep).not.toBe("result_selecting");
    expect(result.state.history.some((item) => item.fromStep === "result_selecting" && item.toStep === "result_confirming")).toBe(
      true,
    );
    expect(result.state.history.map((item) => item.reason)).toContain("option_choice_consumed");
  });
});
