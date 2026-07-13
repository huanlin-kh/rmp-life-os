import { describe, expect, test } from "vitest";

import {
  applyEnginePatch,
  createConversationState,
  createGoal,
} from "../../src/core/conversation-state";

describe("Kernel Acceptance D: Goal isolation", () => {
  test("D1 only updates the active goal", () => {
    const first = createGoal(createConversationState(), "我想赚钱");
    const oldGoalId = first.activeGoalId!;
    const second = createGoal(first, "我想变美");
    const activeGoalId = second.activeGoalId!;

    const next = applyEnginePatch(second, "intent", { domain: "wealth_income" });

    expect(next.goals[activeGoalId].domain).toBe("wealth_income");
    expect(next.goals[oldGoalId].domain).toBeUndefined();
  });

  test("D2 old goal result does not pollute a new goal", () => {
    const old = applyEnginePatch(createGoal(createConversationState(), "我想考过电工证"), "result_confirm", {
      result: "通过考试",
    });
    const oldGoalId = old.activeGoalId!;

    const next = createGoal(old, "我想赚钱");
    const newGoalId = next.activeGoalId!;

    expect(next.goals[newGoalId].result).toBeUndefined();
    expect(next.goals[oldGoalId].result).toBe("通过考试");
  });

  test("D3 new result overwrites old result without stitching", () => {
    const state = applyEnginePatch(createGoal(createConversationState(), "我想考过电工证"), "result_confirm", {
      result: "通过考试",
    });

    const next = applyEnginePatch(state, "result_confirm", { result: "赚到1000万" });
    const goal = next.goals[next.activeGoalId!];

    expect(goal.result).toBe("赚到1000万");
    expect(goal.result).not.toContain("通过考试");
  });

  test("D4 never allows two active goals", () => {
    const state = createGoal(createGoal(createConversationState(), "我想赚钱"), "我想变美");

    expect(Object.values(state.goals).filter((goal) => goal.status === "active").length).toBeLessThanOrEqual(1);
  });
});
