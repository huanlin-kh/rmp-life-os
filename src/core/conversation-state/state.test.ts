import { describe, expect, test } from "vitest";
import { createConversationState, createGoal, getGoalIdentity, normalizeGoal, rollback } from "./state";

describe("conversation state core", () => {
  test("normalizeGoal supports required aliases", () => {
    expect(normalizeGoal("我想财富自由")).toBe("赚钱");
    expect(normalizeGoal("我想颜值提升")).toBe("变美");
    expect(normalizeGoal("我想考过教师资格证")).toBe("教师资格证");
  });

  test("getGoalIdentity supports required identity aliases", () => {
    expect(getGoalIdentity("CPA")).toBe("exam_certificate");
    expect(getGoalIdentity("改变命运")).toBe("life_direction");
    expect(getGoalIdentity("恋爱")).toBe("relationship");
  });

  test("rollback enters blocked state when snapshots are unavailable", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const next = rollback(state, "manual rollback");

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("ROLLBACK_NOT_AVAILABLE");
    expect(next.version).toBe(state.version + 1);
    expect(next.history.at(-1)).toMatchObject({
      type: "rollback",
      engine: "conversation_state",
      reason: "manual rollback",
      errorCode: "ROLLBACK_NOT_AVAILABLE",
    });
  });
});
