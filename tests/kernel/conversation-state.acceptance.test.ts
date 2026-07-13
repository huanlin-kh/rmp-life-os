import { describe, expect, test } from "vitest";

import {
  applyEnginePatch,
  createConversationState,
  createGoal,
  type ConversationState,
} from "../../src/core/conversation-state";

function activeGoal(state: ConversationState) {
  return state.goals[state.activeGoalId!];
}

describe("Kernel Acceptance A: ConversationState basics", () => {
  test("A1 creates an empty session", () => {
    const state = createConversationState();

    expect(state.currentStep).toBe("idle");
    expect(state.status).toBe("idle");
    expect(state.activeGoalId).toBeNull();
    expect(state.goals).toEqual({});
    expect(state.history).toHaveLength(0);
    expect(state.version).toBe(1);
  });

  test("A2 creates a goal and writes create_goal history", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const goal = activeGoal(state);

    expect(state.activeGoalId).toBeTruthy();
    expect(state.currentStep).toBe("intent");
    expect(state.status).toBe("running");
    expect(goal.status).toBe("active");
    expect(goal.rawInput).toBe("我想赚钱");
    expect(goal.normalizedGoal).toBe("赚钱");
    expect(goal.goalIdentity).toBe("wealth_income");
    expect(state.version).toBe(2);
    expect(state.history.at(-1)).toMatchObject({
      type: "create_goal",
      engine: "conversation_state",
      reason: "create_goal",
    });
  });

  test("A3 pauses the old goal when a second goal is created", () => {
    const first = createGoal(createConversationState(), "我想赚钱");
    const oldGoalId = first.activeGoalId!;
    const second = createGoal(first, "我想变美");
    const newGoalId = second.activeGoalId!;

    expect(second.goals[oldGoalId].status).toBe("paused");
    expect(second.goals[newGoalId].status).toBe("active");
    expect(second.activeGoalId).toBe(newGoalId);
    expect(Object.values(second.goals).filter((goal) => goal.status === "active")).toHaveLength(1);
  });

  test("A4 increments version on each state change", () => {
    const initial = createConversationState();
    const withGoal = createGoal(initial, "我想赚钱");
    const withDomain = applyEnginePatch(withGoal, "intent", { domain: "wealth_income" });

    expect(withGoal.version).toBe(initial.version + 1);
    expect(withDomain.version).toBe(withGoal.version + 1);
  });

  test("A5 writes history with type, engine, timestamp, and reason on state changes", () => {
    const state = applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "intent", {
      domain: "wealth_income",
    });

    expect(state.history.length).toBeGreaterThanOrEqual(2);
    for (const item of state.history) {
      expect(item.type).toBeTruthy();
      expect(item.engine).toBeTruthy();
      expect(typeof item.timestamp).toBe("number");
      expect(item.reason).toBeTruthy();
    }
  });
});
