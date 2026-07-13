import { describe, expect, test } from "vitest";

import { runResultClarificationPipeline } from "../../src/core/kernel";

function activeGoalFrom(result: ReturnType<typeof runResultClarificationPipeline>) {
  const activeGoalId = result.state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return result.state.goals[activeGoalId];
}

describe("Result Clarification Integration", () => {
  test("RCO passes the money/A result clarification loop through single-input handlers", () => {
    const result = runResultClarificationPipeline({
      rawInput: "我想赚钱",
      userChoice: "A",
    });
    const goal = activeGoalFrom(result);

    expect(goal.domain).toBe("wealth_income");
    expect(goal.resultCandidates).toBeUndefined();
    expect(goal.result).toBe("获得第一笔副业收入");
    expect(result.state.currentStep).toBe("verification");
    expect(result.state.history.map((item) => item.reason)).toEqual([
      "create_goal",
      "result_depth_followup_asked",
      "option_choice_consumed",
      "candidate_selected",
      "result_confirmed",
      "user_confirmed",
      "verification_patch",
    ]);
    expect(result.state.history[1].patch).toMatchObject({
      historyReason: "result_depth_followup_asked",
    });
    expect(result.state.history[2].patch).toMatchObject({
      historyReason: "option_choice_consumed",
    });
    expect(result.state.version).toBe(result.state.history.length);
    expect(goal.verificationGoal).toContain("副业收入");
    expect(goal.stages).toBeUndefined();
    expect(goal.blueprint).toBeUndefined();
    expect(goal.currentAction).toBeUndefined();
    expect(Object.keys(result.state.goals)).toHaveLength(1);
    expect(result.state.activeGoalId).toBe(goal.goalId);
    expect(goal.rawInput).toBe("我想赚钱");
  });
});
