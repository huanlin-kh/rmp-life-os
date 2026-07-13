import { describe, expect, test } from "vitest";

import { createConversationState, createGoal } from "../../src/core/conversation-state";
import { getFixedCandidateSet, routeInput } from "../../src/core/input-router";
import {
  handleResultClarificationInput,
  runResultClarificationPipeline,
} from "../../src/core/kernel";

function activeGoalFrom(result: ReturnType<typeof runResultClarificationPipeline>) {
  const activeGoalId = result.state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return result.state.goals[activeGoalId];
}

describe("input router regression", () => {
  test("我想成功 does not output life direction", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想成功", userChoice: "" });
    const goal = activeGoalFrom(result);

    expect(routeInput({ state: createConversationState(), userInput: "我想成功" }).routeType).toBe("abstract_wish");
    expect(goal.activeCandidateSet?.candidates.map((candidate) => candidate.result)).not.toContain("找到明确人生方向");
    expect(result.state.activeCandidateSet?.candidateSetId).not.toBe("life_direction_explicit");
  });

  test("我想有底气 asks the abstract confidence candidate set without repeating", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想有底气", userChoice: "" });

    expect(routeInput({ state: createConversationState(), userInput: "我想有底气" }).routeType).toBe("abstract_wish");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("abstract_confidence");
    expect(result.state.lastError?.code).not.toBe("REPEATED_QUESTION");
  });

  test("money without direction generates wealth follow-up", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想赚钱但不知道做什么", userChoice: "" });

    expect(result.state.activeCandidateSet?.candidateSetId).toBe("wealth_followup");
    expect(result.state.activeCandidateSet?.candidateSetId).not.toBe("life_direction_explicit");
  });

  test("agency input generates abstract_agency", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "" });

    expect(routeInput({ state: createConversationState(), userInput: "我想有选择权" }).routeType).toBe("abstract_wish");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("abstract_agency");
  });

  test("我想有选择权 does not become an execution target", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "A" });
    const goal = activeGoalFrom(result);

    expect(goal.intentType).not.toBe("execution");
    expect(goal.result).not.toBe("连续执行计划30天");
  });

  test("我想买别墅 uses property candidates and not side-income candidates", () => {
    const route = routeInput({ state: createConversationState(), userInput: "我想买别墅" });
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "" });

    expect(route.routeType).toBe("specific_goal");
    expect(route.candidateSetId).toBe("property_goal_candidates");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
    expect(result.state.activeCandidateSet?.candidateSetId).not.toBe("wealth_income_candidates");
  });

  test("我想考第一名 is a specific goal unless free_text_pending is active", () => {
    const route = routeInput({ state: createConversationState(), userInput: "我想考第一名" });

    expect(route.routeType).toBe("specific_goal");
    expect(route.candidateSetId).toBe("unknown_fallback_exam_candidates");
    expect(route.candidateSetId).not.toBe("life_direction_explicit");
  });

  test("我想考第一名 is consumed while free_text_pending", () => {
    const pending = runResultClarificationPipeline({ rawInput: "我想成功", userChoice: "E" }).state;

    expect(routeInput({ state: pending, userInput: "我想考第一名" }).routeType).toBe("free_text_answer");

    const next = handleResultClarificationInput(pending, "我想考第一名");
    const goal = activeGoalFrom({ state: next, turns: [] } as ReturnType<typeof runResultClarificationPipeline>);

    expect(goal.result).toBe("我想考第一名");
    expect(next.currentStep).toBe("result_confirming");
  });

  test("choosing A binds result to activeCandidateSet candidate A", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "A" });
    const goal = activeGoalFrom(result);

    expect(goal.result).toBe(result.state.activeCandidateSet?.candidates[0].result);
    expect(goal.resultCandidateId).toBe(result.state.activeCandidateSet?.candidates[0].candidateId);
  });

  test("choosing A does not produce old default execution result", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "A" });
    const goal = activeGoalFrom(result);

    expect(goal.result).not.toBe("连续执行计划30天");
  });

  test("choosing E enters free_text_pending", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "E" });

    expect(result.state.currentStep).toBe("free_text_pending");
    expect(result.state.activeCandidateSet?.consumed).toBe(true);
  });

  test("after choosing E the next sentence is routed as free_text_answer and consumed as result", () => {
    const pending = runResultClarificationPipeline({ rawInput: "我想有选择权", userChoice: "E" }).state;

    expect(routeInput({ state: pending, userInput: "我想拥有随时离职的现金储备" }).routeType).toBe("free_text_answer");

    const next = handleResultClarificationInput(pending, "我想拥有随时离职的现金储备");
    const goal = next.goals[next.activeGoalId!];

    expect(goal.result).toBe("我想拥有随时离职的现金储备");
    expect(next.activeClarificationTarget).toBe("我想拥有随时离职的现金储备");
    expect(next.currentStep).toBe("result_confirming");
  });

  test("same questionId is not generated twice in a row", () => {
    const first = runResultClarificationPipeline({ rawInput: "我想成功", userChoice: "" }).state;

    const second = handleResultClarificationInput(first, "我想成功");

    expect(second.lastError?.code).toBe("REPEATED_QUESTION");
  });

  test("input a after candidates does not regenerate candidates", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想成功", userChoice: "a" });

    expect(routeInput({ state: result.state, userInput: "a" }).routeType).toBe("option_choice");
    expect(result.turns.filter((turn) => turn.engine === "result_retrieval")).toHaveLength(0);
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("project_work_followup");
    expect(result.state.activeCandidateSet?.consumed).toBe(false);
  });

  test("currentStep advances after option selection", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想成功", userChoice: "a" });

    expect(result.state.currentStep).toBe("result_depth_followup");
  });

  test("candidate table exposes required explicit life direction set only by id", () => {
    expect(getFixedCandidateSet("life_direction_explicit")?.candidates[0].result).toBe("找到明确人生方向");
  });

  test("我想出国留学 does not enter life direction", () => {
    const route = routeInput({ state: createConversationState(), userInput: "我想出国留学" });
    const result = runResultClarificationPipeline({ rawInput: "我想出国留学", userChoice: "" });

    expect(route.routeType).toBe("specific_goal");
    expect(route.candidateSetId).toBe("study_abroad");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("study_abroad");
    expect(result.state.activeCandidateSet?.candidateSetId).not.toBe("life_direction_explicit");
  });

  test("我想收获爱情 routes once without loop or life direction default", () => {
    const route = routeInput({ state: createConversationState(), userInput: "我想收获爱情" });
    const result = runResultClarificationPipeline({ rawInput: "我想收获爱情", userChoice: "" });

    expect(route.routeType).toBe("abstract_wish");
    expect(route.candidateSetId).toBe("unknown_fallback_relationship_candidates");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("greatness_followup");
    expect(result.state.lastError?.code).not.toBe("REPEATED_QUESTION");
    expect(result.state.activeCandidateSet?.candidateSetId).not.toBe("life_direction_explicit");
  });

  test.each(["我也不知道", "随便吧", "不知道怎么说", "就是很乱", "我想要那个东西"])(
    "unknown input %s does not default to life_direction",
    (rawInput) => {
      const route = routeInput({ state: createConversationState(), userInput: rawInput });
      const result = runResultClarificationPipeline({ rawInput, userChoice: "" });

      expect(route.routeType).toBe("domain_unknown");
      expect(route.candidateSetId).not.toBe("life_direction_explicit");
      expect(result.state.activeCandidateSet?.candidateSetId).not.toBe("life_direction_explicit");
      expect(result.state.activeCandidateSet?.candidates.map((candidate) => candidate.result)).not.toContain("找到明确人生方向");
    },
  );
});
