import { describe, expect, test } from "vitest";
import type {
  ActionResult,
  BlueprintResult,
  ConversationState,
  Goal,
  PositionResult,
  Stage,
} from "./types";
import { isAllowedTransition, transitionStep } from "./transitions";

const now = 1_756_000_000_000;

function makeGoal(overrides: Partial<Goal> = {}): Goal {
  return {
    goalId: "goal-1",
    rawInput: "raw goal",
    normalizedGoal: "normalized goal",
    goalIdentity: "identity-goal-1",
    status: "active",
    createdAt: now,
    updatedAt: now,
    ...overrides,
  };
}

function makeState(overrides: Partial<ConversationState> = {}, goalOverrides: Partial<Goal> = {}): ConversationState {
  const goal = makeGoal(goalOverrides);

  return {
    sessionId: "session-1",
    version: 1,
    createdAt: now,
    updatedAt: now,
    status: "running",
    currentStep: "idle",
    activeGoalId: goal.goalId,
    goals: {
      [goal.goalId]: goal,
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

const position: PositionResult = {
  currentStageId: "stage-1",
  currentGateId: "gate-1",
  confidence: 0.8,
  reason: "Matched current stage",
  missingEvidence: [],
};

const blueprint: BlueprintResult = {
  currentStageId: "stage-1",
  currentGateId: "gate-1",
  currentPositionId: "position-1",
  keySteps: [
    {
      stepId: "step-1",
      title: "Do next thing",
      description: "Complete the next thing.",
      order: 1,
      successCriteria: "Evidence exists",
      expectedEvidence: "Screenshot",
      suggestedActionType: "record",
    },
  ],
};

const action: ActionResult = {
  actionId: "action-1",
  title: "Take action",
  description: "Complete the next thing.",
  durationMinutes: 30,
  successCriteria: "Action completed",
  expectedEvidence: "Screenshot",
  fallbackStrategy: "Reduce the action scope and try again.",
  nextActionHint: "Review the evidence after completion.",
};

describe("conversation state transitions", () => {
  test("idle to intent is allowed when an active goal exists", () => {
    const next = transitionStep(makeState(), "intent", "goal created");

    expect(next.currentStep).toBe("intent");
    expect(next.status).toBe("running");
  });

  test("intent to result_selecting is blocked when domain is missing", () => {
    const next = transitionStep(makeState({ currentStep: "intent" }), "result_selecting", "domain ready");

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("intent to result_selecting succeeds when domain exists", () => {
    const next = transitionStep(
      makeState({ currentStep: "intent" }, { domain: "wealth_income" }),
      "result_selecting",
      "domain ready",
    );

    expect(next.currentStep).toBe("result_selecting");
    expect(next.status).toBe("running");
  });

  test("result_selecting to result_confirming is blocked when result is missing", () => {
    const next = transitionStep(
      makeState({ currentStep: "result_selecting" }, { domain: "wealth_income" }),
      "result_confirming",
      "result selected",
    );

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("result_selecting to result_confirming succeeds when result exists", () => {
    const next = transitionStep(
      makeState({ currentStep: "result_selecting" }, { result: "earn 10m" }),
      "result_confirming",
      "result selected",
    );

    expect(next.currentStep).toBe("result_confirming");
  });

  test("result_confirming to verification is blocked when status is not confirmed", () => {
    const next = transitionStep(
      makeState({ currentStep: "result_confirming", status: "waiting_user" }),
      "verification",
      "user confirmed",
    );

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("result_confirming to verification succeeds when status is confirmed", () => {
    const next = transitionStep(
      makeState({ currentStep: "result_confirming", status: "confirmed" }),
      "verification",
      "user confirmed",
    );

    expect(next.currentStep).toBe("verification");
    expect(next.status).toBe("running");
  });

  test("intent to blueprint is blocked as an invalid transition", () => {
    const next = transitionStep(
      makeState({ currentStep: "intent" }, { domain: "wealth_income", blueprint }),
      "blueprint",
      "skip ahead",
    );

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("INVALID_STEP_TRANSITION");
  });

  test("result_selecting to action is blocked as an invalid transition", () => {
    const next = transitionStep(
      makeState({ currentStep: "result_selecting" }, { result: "earn 10m", currentAction: action }),
      "action",
      "skip ahead",
    );

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("INVALID_STEP_TRANSITION");
  });

  test("position to stage_generation is allowed", () => {
    expect(isAllowedTransition("position", "stage_generation")).toBe(true);
  });

  test("blueprint to position is allowed", () => {
    expect(isAllowedTransition("blueprint", "position")).toBe(true);
  });

  test("feedback to action is allowed when currentAction exists", () => {
    const next = transitionStep(
      makeState({ currentStep: "feedback" }, { currentAction: action }),
      "action",
      "continue action",
    );

    expect(next.currentStep).toBe("action");
  });

  test("feedback to action is blocked when currentAction is missing", () => {
    const next = transitionStep(makeState({ currentStep: "feedback" }), "action", "continue action");

    expect(next.currentStep).toBe("feedback");
    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("feedback to complete is allowed", () => {
    const next = transitionStep(makeState({ currentStep: "feedback" }), "complete", "goal_completed");

    expect(next.currentStep).toBe("complete");
    expect(next.status).toBe("completed");
    expect(next.goals[next.activeGoalId!].status).toBe("completed");
  });

  test("blocked transition keeps currentStep unchanged", () => {
    const next = transitionStep(makeState({ currentStep: "intent" }), "blueprint", "skip ahead");

    expect(next.currentStep).toBe("intent");
  });

  test("successful transition increments version", () => {
    const state = makeState();
    const next = transitionStep(state, "intent", "goal created");

    expect(next.version).toBe(state.version + 1);
  });

  test("failed transition increments version", () => {
    const state = makeState({ currentStep: "intent" });
    const next = transitionStep(state, "blueprint", "skip ahead");

    expect(next.version).toBe(state.version + 1);
  });

  test("every transition writes history", () => {
    const next = transitionStep(makeState(), "intent", "goal created");

    expect(next.history).toHaveLength(1);
    expect(next.history[0]).toMatchObject({
      type: "transition_step",
      engine: "conversation_state",
      fromStep: "idle",
      toStep: "intent",
      reason: "goal created",
    });
  });

  test("errors write lastError and error history", () => {
    const next = transitionStep(makeState({ currentStep: "intent" }), "blueprint", "skip ahead");

    expect(next.lastError).toMatchObject({
      code: "INVALID_STEP_TRANSITION",
      message: "The requested step transition is invalid.",
      engine: "conversation_state",
    });
    expect(next.history[0]).toMatchObject({
      type: "error",
      engine: "conversation_state",
      fromStep: "intent",
      toStep: "blueprint",
      reason: "skip ahead",
      errorCode: "INVALID_STEP_TRANSITION",
    });
  });

  test("position to blueprint requires currentPosition and currentStageId", () => {
    const next = transitionStep(
      makeState({ currentStep: "position" }, { currentPosition: position }),
      "blueprint",
      "position confirmed",
    );

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("blueprint to action requires blueprint", () => {
    const next = transitionStep(makeState({ currentStep: "blueprint" }), "action", "blueprint ready");

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("verification to stage_generation requires verificationGoal", () => {
    const next = transitionStep(makeState({ currentStep: "verification" }), "stage_generation", "verified");

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("stage_generation to position requires stages", () => {
    const next = transitionStep(makeState({ currentStep: "stage_generation" }), "position", "stages ready");

    expect(next.status).toBe("blocked");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("stage_generation to position succeeds when stages exist", () => {
    const next = transitionStep(
      makeState({ currentStep: "stage_generation" }, { stages: [stage] }),
      "position",
      "stages ready",
    );

    expect(next.currentStep).toBe("position");
  });
});
