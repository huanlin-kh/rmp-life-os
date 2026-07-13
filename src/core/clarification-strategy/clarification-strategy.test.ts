import { describe, expect, test } from "vitest";

import { createConversationState, createGoal } from "../conversation-state";
import { getFixedCandidateSet } from "../input-router";
import { runClarificationStrategy } from "./clarification-strategy";
import { validateClarificationStrategyTable } from "./validate-strategy";

function input(rawInput: string, overrides: Partial<Parameters<typeof runClarificationStrategy>[0]> = {}) {
  return {
    rawInput,
    routeType: "domain_unknown",
    currentStep: "intent",
    ...overrides,
  };
}

function activeGoal(rawInput: string) {
  const state = createGoal(createConversationState(), rawInput);

  return state.goals[state.activeGoalId!];
}

describe("clarification strategy", () => {
  test("strategy table is valid", () => {
    expect(validateClarificationStrategyTable().ok).toBe(true);
  });

  test("我想成功 uses abstract_success domain disambiguation", () => {
    const result = runClarificationStrategy(input("我想成功", { routeType: "abstract_wish" }));

    expect(result).toMatchObject({
      ok: true,
      strategyType: "domain_disambiguation",
      candidateSetId: "abstract_success",
      nextStep: "fallback_disambiguation",
    });
  });

  test("我想实现梦想 stays in clarification instead of confirmation", () => {
    const result = runClarificationStrategy(input("我想实现梦想", { routeType: "abstract_wish" }));

    expect(["abstract_success", "greatness_followup"]).toContain(result.candidateSetId);
    expect(result.strategyType).not.toBe("specific_result_confirm");
    expect(result.nextStep).not.toBe("verification");
  });

  test("我想成为伟人 must not enter verification", () => {
    const result = runClarificationStrategy(input("我想成为伟人", { routeType: "abstract_wish" }));

    expect(result.nextStep).not.toBe("verification");
    expect(result.strategyType).not.toBe("specific_result_confirm");
  });

  test.each([
    ["我想学编程", "learning_followup"],
    ["我想做自媒体", "creator_followup"],
    ["我想赚钱", "wealth_followup"],
    ["我想有很多钱", "wealth_followup"],
    ["我想有钱", "wealth_followup"],
    ["我想变有钱", "wealth_followup"],
    ["我想财务自由", "wealth_followup"],
  ] as const)("%s asks result type via %s", (rawInput, candidateSetId) => {
    const result = runClarificationStrategy(input(rawInput));

    expect(result).toMatchObject({
      ok: true,
      strategyType: "result_type_disambiguation",
      candidateSetId,
      nextStep: "fallback_disambiguation",
    });
  });

  test("完成一个具体作品或项目 opens project work depth follow-up", () => {
    const result = runClarificationStrategy(input("A", { routeType: "option_choice", selectedResult: "完成一个具体作品或项目" }));

    expect(result).toMatchObject({
      ok: true,
      strategyType: "depth_followup",
      candidateSetId: "project_work_followup",
      nextStep: "result_depth_followup",
    });
  });

  test.each(["完成一个可上线 App 或产品", "减重10斤"] as const)("%s can be confirmed", (selectedResult) => {
    const result = runClarificationStrategy(input(selectedResult, { routeType: "specific_goal", selectedResult }));

    expect(result).toMatchObject({
      ok: true,
      strategyType: "specific_result_confirm",
      nextStep: "result_confirming",
    });
  });

  test("E enters free_text_required", () => {
    const result = runClarificationStrategy(input("E", { routeType: "option_choice", selectedCandidateId: "E" }));

    expect(result).toMatchObject({
      ok: true,
      strategyType: "free_text_required",
      nextStep: "free_text_pending",
    });
  });

  test.each(["A", "B", "C", "D"] as const)("%s never enters free_text_pending", (selectedCandidateId) => {
    const candidateSet = getFixedCandidateSet("greatness_followup");
    const selectedResult = candidateSet?.candidates.find((candidate) => candidate.option === selectedCandidateId)?.result;
    const result = runClarificationStrategy(input(selectedCandidateId, { routeType: "option_choice", selectedCandidateId, selectedResult }));

    expect(result.strategyType).not.toBe("free_text_required");
    expect(result.nextStep).not.toBe("free_text_pending");
  });

  test("confirmed result is blocked", () => {
    const goal = { ...activeGoal("我想赚钱"), resultStatus: "confirmed" };
    const result = runClarificationStrategy(input("我想成功", { activeGoal: goal }));

    expect(result).toMatchObject({
      ok: true,
      strategyType: "blocked_already_confirmed",
      nextStep: "verification",
    });
  });
});
