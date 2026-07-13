import { describe, expect, test } from "vitest";

import {
  confirmGoalSwitch,
  createConversationState,
  createGoal,
  handleUserInputForGoalSwitch,
} from "../../src/core/conversation-state";

describe("Kernel Acceptance E: SwitchPending", () => {
  test("E1 same goal input does not trigger switchPending", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const goalId = state.activeGoalId!;

    const next = handleUserInputForGoalSwitch(state, "我想赚钱但是不知道做什么");

    expect(next.switchPending).toBeUndefined();
    expect(next.activeGoalId).toBe(goalId);
    expect(["same_goal", "goal_update", "same_goal_input"]).toContain(next.history.at(-1)?.reason);
  });

  test("E2 different goal creates switchPending while keeping old active goal", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const goalId = state.activeGoalId!;

    const next = handleUserInputForGoalSwitch(state, "我想变美");

    expect(next.switchPending).toMatchObject({
      oldGoalId: goalId,
      newGoalIdentity: "appearance",
    });
    expect(next.status).toBe("waiting_user");
    expect(next.activeGoalId).toBe(goalId);
  });

  test("E3 continue_old clears switchPending and keeps old goal active", () => {
    const pending = handleUserInputForGoalSwitch(createGoal(createConversationState(), "我想赚钱"), "我想变美");
    const oldGoalId = pending.activeGoalId!;

    const next = confirmGoalSwitch(pending, "continue_old");

    expect(next.switchPending).toBeUndefined();
    expect(next.activeGoalId).toBe(oldGoalId);
    expect(next.goals[oldGoalId].status).toBe("active");
  });

  test("E4 switch_to_new abandons old goal and activates new goal", () => {
    const pending = handleUserInputForGoalSwitch(createGoal(createConversationState(), "我想赚钱"), "我想变美");
    const oldGoalId = pending.activeGoalId!;

    const next = confirmGoalSwitch(pending, "switch_to_new");
    const newGoalId = next.activeGoalId!;

    expect(next.goals[oldGoalId].status).toBe("abandoned");
    expect(next.goals[newGoalId].status).toBe("active");
    expect(next.activeGoalId).toBe(newGoalId);
    expect(next.currentStep).toBe("intent");
    expect(next.switchPending).toBeUndefined();
  });

  test("E5 create_new pauses old goal and activates new goal", () => {
    const pending = handleUserInputForGoalSwitch(createGoal(createConversationState(), "我想赚钱"), "我想变美");
    const oldGoalId = pending.activeGoalId!;

    const next = confirmGoalSwitch(pending, "create_new");
    const newGoalId = next.activeGoalId!;

    expect(next.goals[oldGoalId].status).toBe("paused");
    expect(next.goals[newGoalId].status).toBe("active");
    expect(next.currentStep).toBe("intent");
    expect(next.switchPending).toBeUndefined();
  });

  test("E6 confirmSwitch without switchPending enters error state", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const next = confirmGoalSwitch(state, "switch_to_new");

    expect(next.status).toBe("error");
    expect(next.lastError?.code).toBe("NO_SWITCH_PENDING");
  });

  test("E7 existing switchPending is updated instead of stacked", () => {
    const pending = handleUserInputForGoalSwitch(createGoal(createConversationState(), "我想赚钱"), "我想变美");

    const next = handleUserInputForGoalSwitch(pending, "我想家庭和睦");

    expect(Object.keys(next.goals)).toHaveLength(1);
    expect(Object.values(next.goals).filter((goal) => goal.status === "active")).toHaveLength(1);
    expect(next.switchPending?.newRawInput).toBe("我想家庭和睦");
    expect(next.switchPending?.newGoalIdentity).toBe("family_harmony");
  });
});
