import { describe, expect, test } from "vitest";

import { runResultClarificationPipeline } from "../../src/core/kernel";

function activeGoalFrom(result: ReturnType<typeof runResultClarificationPipeline>) {
  const activeGoalId = result.state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return result.state.goals[activeGoalId];
}

describe("property goal candidate binding regression", () => {
  test("property input enters asset_purchase property_goal", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "" });
    const goal = activeGoalFrom(result);

    expect(goal.domain).toBe("asset_purchase");
    expect(goal.intentType).toBe("property_goal");
    expect(result.state.activeCandidateSet?.candidateSetId).toBe("property_goal_candidates");
  });

  test("property input does not directly show side-income result", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "" });
    const labelsAndResults = result.state.activeCandidateSet?.candidates.flatMap((candidate) => [
      candidate.label,
      candidate.result ?? "",
    ]);

    expect(labelsAndResults).not.toContain("获得副业收入");
    expect(labelsAndResults).not.toContain("副业收入");
  });

  test("property candidates include target property purchase", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "" });

    expect(result.state.activeCandidateSet?.candidates.map((candidate) => candidate.label)).toContain("买到一套目标房产");
  });

  test("choosing A binds property result", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "A" });
    const goal = activeGoalFrom(result);

    expect(goal.result).toBe("买到一套目标房产");
  });

  test("choosing A does not ask income split again", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "A" });

    expect(result.state.history.map((item) => item.reason)).not.toContain("income_candidate_question_asked");
    expect(result.state.activeCandidateSet?.prompt).not.toBe("你更想通过它获得哪种收入？");
  });

  test("activeCandidateSet is consumed after selection", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "A" });

    expect(result.state.activeCandidateSet?.consumed).toBe(true);
  });

  test("currentStep advances after selection", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "A" });

    expect(["result_confirming", "verification"]).toContain(result.state.currentStep);
  });

  test("candidateSetId stays consistent after selection", () => {
    const asked = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "" });
    const selected = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "A" });

    expect(selected.state.activeCandidateSet?.candidateSetId).toBe(asked.state.activeCandidateSet?.candidateSetId);
    expect(selected.state.lastCandidateSetId).toBe(asked.state.activeCandidateSet?.candidateSetId);
  });

  test("choosing A does not rerun Result Retrieval", () => {
    const result = runResultClarificationPipeline({ rawInput: "我想买别墅", userChoice: "A" });

    expect(result.turns.filter((turn) => turn.engine === "result_retrieval")).toHaveLength(0);
  });

  test("income candidates only appear after explicit income goal input", () => {
    const property = runResultClarificationPipeline({ rawInput: "我想买房", userChoice: "" });
    const wealth = runResultClarificationPipeline({ rawInput: "我想赚钱但不知道做什么", userChoice: "" });
    const unclearSelected = runResultClarificationPipeline({ rawInput: "我想赚钱但不知道做什么", userChoice: "A" });
    const income = runResultClarificationPipeline({ rawInput: "我想靠副业增加收入", userChoice: "" });
    const unclearGoal = activeGoalFrom(unclearSelected);

    expect(property.state.activeCandidateSet?.candidates.map((candidate) => candidate.label)).not.toContain("副业收入");
    expect(wealth.state.activeCandidateSet?.candidates.map((candidate) => candidate.label)).toEqual([
      "获得第一笔副业收入",
      "每月增加3000元收入",
      "存下1万元",
      "找到一个可执行赚钱方向",
      "都不是，我自己说",
    ]);
    expect(unclearGoal.result).toBe("获得第一笔副业收入");
    expect(unclearSelected.state.activeCandidateSet?.candidateSetId).toBe("wealth_followup");
    expect(unclearSelected.state.activeCandidateSet?.prompt).not.toBe("你更想通过它获得哪种收入？");
    expect(income.state.activeCandidateSet?.candidateSetId).toBe("wealth_income_candidates");
    expect(income.state.activeCandidateSet?.candidates.map((candidate) => candidate.label)).toContain("副业收入");
  });
});
