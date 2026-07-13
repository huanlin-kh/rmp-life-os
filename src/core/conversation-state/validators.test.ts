import { describe, expect, test } from "vitest";
import type { ConversationState, Goal, Stage } from "./types";
import {
  assertSingleActiveGoal,
  getActiveGoal,
  isPatchGoalIdForbidden,
  validateEnginePatch,
} from "./validators";

const now = 1_756_000_000_000;

function makeGoal(goalId: string, status: Goal["status"]): Goal {
  return {
    goalId,
    rawInput: "raw goal",
    normalizedGoal: "normalized goal",
    goalIdentity: `identity-${goalId}`,
    status,
    createdAt: now,
    updatedAt: now,
  };
}

function makeState(overrides: Partial<ConversationState> = {}): ConversationState {
  return {
    sessionId: "session-1",
    version: 1,
    createdAt: now,
    updatedAt: now,
    status: "idle",
    currentStep: "idle",
    activeGoalId: "goal-1",
    goals: {
      "goal-1": makeGoal("goal-1", "active"),
    },
    history: [],
    ...overrides,
  };
}

const stage: Stage = {
  stageId: "stage-1",
  name: "Stage 1",
  evidenceGoal: "Evidence",
  gates: [
    {
      gateId: "gate-1",
      name: "Gate 1",
      evidence: "Proof",
      status: "current",
    },
  ],
  status: "current",
};

describe("conversation state validators", () => {
  test("getActiveGoal returns the active goal", () => {
    const state = makeState();

    expect(getActiveGoal(state)).toEqual(state.goals["goal-1"]);
  });

  test("getActiveGoal returns null when activeGoalId is missing", () => {
    const state = makeState({ activeGoalId: null });

    expect(getActiveGoal(state)).toBeNull();
  });

  test("assertSingleActiveGoal returns false when multiple goals are active", () => {
    const state = makeState({
      goals: {
        "goal-1": makeGoal("goal-1", "active"),
        "goal-2": makeGoal("goal-2", "active"),
      },
    });

    expect(assertSingleActiveGoal(state)).toBe(false);
  });

  test("isPatchGoalIdForbidden returns true when patch contains goalId", () => {
    expect(isPatchGoalIdForbidden({ goalId: "goal-1" })).toBe(true);
  });

  test("intent patch only allows domain", () => {
    expect(validateEnginePatch("intent", { domain: "wealth_income" })).toBe(true);
    expect(validateEnginePatch("intent", { result: "earn 10m" })).toBe(false);
  });

  test("result_retrieval patch only allows resultCandidates", () => {
    expect(
      validateEnginePatch("result_retrieval", {
        resultCandidates: [
          {
            id: "income-1",
            title: "Earn side income",
            domain: "wealth_income",
            category: "income",
            description: "Earn income outside the main job.",
            verificationTemplateId: "vt-income-1",
          },
        ],
      }),
    ).toBe(true);
    expect(validateEnginePatch("result_retrieval", { domain: "wealth_income" })).toBe(false);
  });

  test("result_confirm patch only allows result", () => {
    expect(validateEnginePatch("result_confirm", { result: "earn 10m" })).toBe(true);
    expect(validateEnginePatch("result_confirm", { currentStep: "verification", result: "earn 10m" })).toBe(false);
  });

  test("verification patch only allows verificationGoal", () => {
    expect(validateEnginePatch("verification", { verificationGoal: "proof of income" })).toBe(true);
    expect(validateEnginePatch("verification", { result: "earn 10m" })).toBe(false);
  });

  test("action patch only allows currentAction", () => {
    expect(
      validateEnginePatch("action", {
        currentAction: {
          actionId: "action-1",
          title: "Make first call",
          description: "Call one candidate customer.",
          durationMinutes: 30,
          successCriteria: "Call completed",
          expectedEvidence: "Call notes are recorded.",
          fallbackStrategy: "Send one short message instead.",
          nextActionHint: "Review the call notes.",
        },
      }),
    ).toBe(true);
    expect(validateEnginePatch("action", { blueprint: { currentGateId: "gate-1", keySteps: [] } })).toBe(false);
  });

  test("validateEnginePatch returns false when patch contains extra fields", () => {
    expect(validateEnginePatch("stage", { stages: [stage], currentStep: "blueprint" })).toBe(false);
  });

  test("validateEnginePatch returns false for an unknown engine", () => {
    expect(validateEnginePatch("unknown" as never, { domain: "wealth_income" })).toBe(false);
  });
});
