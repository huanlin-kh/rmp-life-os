import { describe, expect, test } from "vitest";

import { runResultClarificationPipeline } from "../../src/core/kernel";

function activeGoalFrom(result: ReturnType<typeof runResultClarificationPipeline>) {
  const activeGoalId = result.state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return result.state.goals[activeGoalId];
}

describe("candidate result binding regression", () => {
  test("agency input creates life_agency candidate set", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想有选择权",
      userChoice: "",
    });
    const goal = activeGoalFrom(result);

    expect(goal.domain).toBe("life_agency");
    expect(goal.intentType).toBe("agency_need");
    expect(goal.activeCandidateSet?.candidates.map((candidate) => candidate.label)).toEqual([
      "经济选择权",
      "职业选择权",
      "生活地点选择权",
      "时间自主权",
      "都不是，我自己说",
    ]);
  });

  test("candidate A label is economic agency", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想有选择权",
      userChoice: "",
    });
    const goal = activeGoalFrom(result);

    expect(goal.activeCandidateSet?.candidates[0]).toMatchObject({
      option: "A",
      label: "经济选择权",
      result: "获得经济选择权",
      domain: "wealth_income",
    });
  });

  test("choosing A confirms the result bound to candidate A", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想有选择权",
      userChoice: "A",
    });
    const goal = activeGoalFrom(result);

    expect(goal.result).toBe("获得经济选择权");
    expect(goal.result).not.toBe("连续执行计划30天");
  });

  test("choosing A does not call UnknownFallbackLayer or rerun result retrieval", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想有选择权",
      userChoice: "A",
    });

    expect(result.state.history.map((item) => item.reason)).not.toContain("unknown_fallback_choice_mapped");
    expect(result.state.currentStep).not.toBe("unknown_disambiguation");
    expect(result.turns.filter((turn) => turn.engine === "result_retrieval")).toHaveLength(0);
    expect(result.state.history.map((item) => item.reason)).toContain("option_choice_consumed");
  });

  test("activeCandidateSet is marked consumed after selection", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想有选择权",
      userChoice: "A",
    });
    const goal = activeGoalFrom(result);

    expect(goal.activeCandidateSet?.status).toBe("consumed");
  });

  test("step advances after candidate selection", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想有选择权",
      userChoice: "A",
    });

    expect(["result_confirming", "verification"]).toContain(result.state.currentStep);
  });

  test("verification goal is based on economic agency result", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想有选择权",
      userChoice: "A",
    });
    const goal = activeGoalFrom(result);

    expect(goal.verificationGoal).toContain("获得经济选择权");
    expect(goal.verificationGoal).not.toContain("连续执行计划30天");
  });

  test("abstract state does not default to execution result", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想有底气",
      userChoice: "A",
    });
    const goal = activeGoalFrom(result);

    expect(goal.domain).toBe("abstract_state");
    expect(goal.result).not.toBe("连续执行计划30天");
  });
});
