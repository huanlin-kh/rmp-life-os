import { describe, expect, test } from "vitest";

import { createConversationState, createGoal } from "../conversation-state";
import type { ConversationState } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import type { ResultCandidate } from "../engine-contract";
import { runResultConfirmEngine } from ".";

const candidates: ResultCandidate[] = [
  {
    id: "candidate-a",
    domain: "wealth_income",
    category: "income",
    title: "月收入达到 30000 元",
    description: "确认收入结果 A",
    verificationTemplateId: "monthly_income",
  },
  {
    id: "candidate-b",
    domain: "wealth_income",
    category: "income",
    title: "副业月收入达到 10000 元",
    description: "确认收入结果 B",
    verificationTemplateId: "monthly_income",
  },
  {
    id: "candidate-c",
    domain: "wealth_income",
    category: "income",
    title: "连续 3 个月有稳定正向现金流",
    description: "确认收入结果 C",
    verificationTemplateId: "monthly_income",
  },
  {
    id: "candidate-d",
    domain: "wealth_income",
    category: "income",
    title: "拿到一份税后 25000 元的工作",
    description: "确认收入结果 D",
    verificationTemplateId: "monthly_income",
  },
];

function stateWithCandidates(extraGoalFields: Partial<ConversationState["goals"][string]> = {}): ConversationState {
  const state = createGoal(createConversationState(), "我想提高收入");
  const activeGoalId = state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return {
    ...state,
    goals: {
      ...state.goals,
      [activeGoalId]: {
        ...state.goals[activeGoalId],
        activeCandidateSet: {
          candidateSetId: "wealth_income_candidates",
          questionId: "fixed_wealth_income_candidates",
          targetType: "specific_goal",
          status: "active",
          consumed: false,
          createdAt: Date.now(),
          candidates: candidates.map((candidate, index) => ({
            candidateId: candidate.id,
            option: ["A", "B", "C", "D"][index] as "A" | "B" | "C" | "D",
            label: candidate.title,
            result: candidate.title,
            mappedDomain: candidate.domain,
          })),
        },
        resultCandidates: structuredClone(candidates),
        ...extraGoalFields,
      },
    },
  };
}

function stateWithLegacyResultCandidatesOnly(): ConversationState {
  const state = stateWithCandidates({
    activeCandidateSet: undefined,
    resultCandidates: structuredClone(candidates),
  });

  return {
    ...state,
    activeCandidateSet: undefined,
  };
}

describe("result confirm engine", () => {
  test.each([
    ["A", 0],
    ["a", 0],
    ["选A", 0],
    ["选择A", 0],
    ["第一个", 0],
    ["1", 0],
    ["B", 1],
    ["b", 1],
    ["选B", 1],
    ["选择B", 1],
    ["第二个", 1],
    ["2", 1],
    ["C", 2],
    ["c", 2],
    ["选C", 2],
    ["选择C", 2],
    ["第三个", 2],
    ["3", 2],
    ["D", 3],
    ["d", 3],
    ["选D", 3],
    ["选择D", 3],
    ["第四个", 3],
    ["4", 3],
  ])("%s selects candidate %s", (userChoice, expectedIndex) => {
    const state = stateWithCandidates();

    const result = runResultConfirmEngine({ state, userChoice });

    expect(result).toEqual({
      ok: true,
      engine: "result_confirm",
      patch: {
        result: candidates[expectedIndex].title,
      },
      meta: {
        confidence: 1,
        reason: "selected_from_result_candidates",
      },
    });
  });

  test("invalid input X returns INVALID_RESULT_CHOICE", () => {
    const state = stateWithCandidates();

    const result = runResultConfirmEngine({ state, userChoice: "X" });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("result_confirm");
    expect(result.error?.code).toBe("INVALID_RESULT_CHOICE");
  });

  test.each(["E", "e", "都不是", "以上都不是", "我自己说"])("%s enters free-text pending", (userChoice) => {
    const state = stateWithCandidates();

    const result = runResultConfirmEngine({ state, userChoice });

    expect(result).toEqual({
      ok: false,
      engine: "result_confirm",
      error: {
        code: "INVALID_RESULT_CHOICE",
        message: expect.any(String),
      },
      meta: {
        reason: "free_text_pending",
      },
    });
  });

  test("activeGoal missing returns NO_ACTIVE_GOAL", () => {
    const state = createConversationState();

    const result = runResultConfirmEngine({ state, userChoice: "A" });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("result_confirm");
    expect(result.error?.code).toBe("NO_ACTIVE_GOAL");
  });

  test("missing activeCandidateSet returns NO_ACTIVE_CANDIDATE_SET even when legacy resultCandidates exist", () => {
    const state = stateWithLegacyResultCandidatesOnly();

    const result = runResultConfirmEngine({ state, userChoice: "A" });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("result_confirm");
    expect(result.error?.code).toBe("NO_ACTIVE_CANDIDATE_SET");
  });

  test("consumed activeCandidateSet cannot be used again", () => {
    const state = stateWithCandidates({
      result: "旧 result",
      activeCandidateSet: {
        candidateSetId: "wealth_income_candidates",
        questionId: "fixed_wealth_income_candidates",
        targetType: "specific_goal",
        status: "consumed",
        consumed: true,
        createdAt: Date.now(),
        candidates: candidates.map((candidate, index) => ({
          candidateId: candidate.id,
          option: ["A", "B", "C", "D"][index] as "A" | "B" | "C" | "D",
          label: candidate.title,
          result: candidate.title,
          mappedDomain: candidate.domain,
        })),
      },
    });

    const result = runResultConfirmEngine({ state, userChoice: "A" });

    expect(result.ok).toBe(false);
    expect(result.error?.code).toBe("CANDIDATE_SET_ALREADY_CONSUMED");
  });

  test("successful patch only contains result and passes contract validation", () => {
    const state = stateWithCandidates();

    const result = runResultConfirmEngine({ state, userChoice: "A" });

    expect(Object.keys(result.patch ?? {})).toEqual(["result"]);
    expect(validatePatchFields("result_confirm", result.patch)).toBe(true);
    expect(validateEngineResult(result)).toBe(true);
  });

  test("engine does not mutate the provided conversation state", () => {
    const state = stateWithCandidates();
    const before = structuredClone(state);

    runResultConfirmEngine({ state, userChoice: "A" });

    expect(state).toEqual(before);
  });

  test("successful patch does not include verificationGoal or currentStep", () => {
    const state = stateWithCandidates();

    const result = runResultConfirmEngine({ state, userChoice: "A" });

    expect(result.patch).not.toHaveProperty("verificationGoal");
    expect(result.patch).not.toHaveProperty("currentStep");
  });

  test("selected result does not stitch with old result", () => {
    const state = stateWithCandidates({ result: "旧 result" });

    const result = runResultConfirmEngine({ state, userChoice: "B" });

    expect(result.patch).toEqual({
      result: candidates[1].title,
    });
  });
});
