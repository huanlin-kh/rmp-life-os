import { describe, expect, test } from "vitest";

import {
  applyEnginePatch,
  createConversationState,
  createGoal,
  transitionStep,
} from "../../src/core/conversation-state";

describe("Kernel Acceptance C: StateTransition flow", () => {
  test("C1 allows idle to intent when activeGoalId exists", () => {
    const state = createGoal(createConversationState(), "我想赚钱");
    const idleState = { ...state, currentStep: "idle" as const };

    const next = transitionStep(idleState, "intent", "create goal");

    expect(next.currentStep).toBe("intent");
  });

  test("C2 blocks intent to result_selecting when domain is missing", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const next = transitionStep(state, "result_selecting", "domain ready");

    expect(next.currentStep).toBe("intent");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("C3 allows intent to result_selecting when domain exists", () => {
    const state = applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "intent", {
      domain: "wealth_income",
    });

    const next = transitionStep(state, "result_selecting", "domain ready");

    expect(next.currentStep).toBe("result_selecting");
  });

  test("C4 blocks result_selecting to result_confirming when result is missing", () => {
    const state = transitionStep(
      applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "intent", { domain: "wealth_income" }),
      "result_selecting",
      "domain ready",
    );

    const next = transitionStep(state, "result_confirming", "result selected");

    expect(next.currentStep).toBe("result_selecting");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("C5 allows result_selecting to result_confirming when result exists", () => {
    const selecting = transitionStep(
      applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "intent", { domain: "wealth_income" }),
      "result_selecting",
      "domain ready",
    );
    const withResult = applyEnginePatch(selecting, "result_confirm", { result: "获得副业收入" });

    const next = transitionStep(withResult, "result_confirming", "result selected");

    expect(next.currentStep).toBe("result_confirming");
  });

  test("C6 blocks result_confirming to verification when status is not confirmed", () => {
    const state = {
      ...applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "result_confirm", { result: "获得副业收入" }),
      currentStep: "result_confirming" as const,
      status: "waiting_user" as const,
    };

    const next = transitionStep(state, "verification", "user confirmed");

    expect(next.currentStep).toBe("result_confirming");
    expect(next.lastError?.code).toBe("STEP_REQUIREMENT_NOT_MET");
  });

  test("C7 allows result_confirming to verification when status is confirmed", () => {
    const state = {
      ...applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "result_confirm", { result: "获得副业收入" }),
      currentStep: "result_confirming" as const,
      status: "confirmed" as const,
    };

    const next = transitionStep(state, "verification", "user confirmed");

    expect(next.currentStep).toBe("verification");
  });

  test("C8 blocks illegal intent to blueprint jump", () => {
    const state = createGoal(createConversationState(), "我想赚钱");

    const next = transitionStep(state, "blueprint", "skip");

    expect(next.currentStep).toBe("intent");
    expect(next.lastError?.code).toBe("INVALID_STEP_TRANSITION");
  });

  test("C9 blocks illegal result_selecting to action jump", () => {
    const state = { ...createGoal(createConversationState(), "我想赚钱"), currentStep: "result_selecting" as const };

    const next = transitionStep(state, "action", "skip");

    expect(next.lastError?.code).toBe("INVALID_STEP_TRANSITION");
  });

  test("C10 allows rollback from result_confirming to result_selecting", () => {
    const state = {
      ...applyEnginePatch(createGoal(createConversationState(), "我想赚钱"), "intent", { domain: "wealth_income" }),
      currentStep: "result_confirming" as const,
    };

    const next = transitionStep(state, "result_selecting", "revise result");

    expect(next.currentStep).toBe("result_selecting");
  });

  test("C11 allows rollback from position to stage_generation", () => {
    const state = { ...createGoal(createConversationState(), "我想赚钱"), currentStep: "position" as const };

    const next = transitionStep(state, "stage_generation", "revise stages");

    expect(next.currentStep).toBe("stage_generation");
  });

  test("C12 allows rollback from blueprint to position", () => {
    const state = { ...createGoal(createConversationState(), "我想赚钱"), currentStep: "blueprint" as const };

    const next = transitionStep(state, "position", "revise position");

    expect(next.currentStep).toBe("position");
  });
});
