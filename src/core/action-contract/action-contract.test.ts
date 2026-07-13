import { describe, expect, test } from "vitest";

import { createConversationState } from "../conversation-state";
import { validatePatchFields } from "../engine-contract";
import {
  ACTION_RETRIEVAL_ERROR_CODES,
  validateActionPatch,
  type ActionPatch,
  type ActionRetrievalInput,
} from ".";

function validPatch(overrides: Partial<ActionPatch["currentAction"]> = {}): ActionPatch {
  return {
    currentAction: {
      actionId: "create_minimum_service_offer",
      title: "写出一个最小服务方案",
      description: "用15分钟写出一个可以发给真实用户的服务方案。",
      durationMinutes: 15,
      successCriteria: "服务方案包含对象、问题、交付物和价格。",
      expectedEvidence: "一段可发送的服务方案文本。",
      fallbackStrategy: "如果方案写不完整，先写出对象、问题和交付物。",
      nextActionHint: "进入 contact。",
      ...overrides,
    },
  };
}

describe("Action Contract", () => {
  test("valid ActionPatch passes validation", () => {
    expect(validateActionPatch(validPatch())).toBe(true);
  });

  test.each([
    "blueprint",
    "currentStageId",
    "currentGateId",
    "currentPosition",
    "stages",
    "verificationGoal",
    "result",
    "currentStep",
  ])("patch containing %s fails validation", (field) => {
    expect(validateActionPatch({ ...validPatch(), [field]: "forbidden" })).toBe(false);
  });

  test("patch containing version history goals or activeGoalId fails validation", () => {
    for (const field of ["version", "history", "goals", "activeGoalId"]) {
      expect(validateActionPatch({ ...validPatch(), [field]: field })).toBe(false);
    }
  });

  test("currentAction missing fails validation", () => {
    expect(validateActionPatch({})).toBe(false);
  });

  test("actionId missing fails validation", () => {
    expect(validateActionPatch(validPatch({ actionId: "" }))).toBe(false);
  });

  test("title missing fails validation", () => {
    expect(validateActionPatch(validPatch({ title: " " }))).toBe(false);
  });

  test("description missing fails validation", () => {
    expect(validateActionPatch(validPatch({ description: "" }))).toBe(false);
  });

  test("durationMinutes less than or equal to 0 fails validation", () => {
    expect(validateActionPatch(validPatch({ durationMinutes: 0 }))).toBe(false);
    expect(validateActionPatch(validPatch({ durationMinutes: -1 }))).toBe(false);
  });

  test("successCriteria missing fails validation", () => {
    expect(validateActionPatch(validPatch({ successCriteria: "" }))).toBe(false);
  });

  test("expectedEvidence missing fails validation", () => {
    expect(validateActionPatch(validPatch({ expectedEvidence: " " }))).toBe(false);
  });

  test("fallbackStrategy missing fails validation", () => {
    expect(validateActionPatch(validPatch({ fallbackStrategy: "" }))).toBe(false);
  });

  test("nextActionHint missing fails validation", () => {
    expect(validateActionPatch(validPatch({ nextActionHint: "" }))).toBe(false);
  });

  test("valid patch passes validatePatchFields for action_retrieval", () => {
    expect(validatePatchFields("action_retrieval", validPatch())).toBe(true);
  });

  test("supports all required error codes", () => {
    expect(ACTION_RETRIEVAL_ERROR_CODES).toEqual([
      "NO_ACTIVE_GOAL",
      "NO_BLUEPRINT",
      "NO_STEP",
      "STEP_NOT_FOUND",
      "ACTION_NOT_FOUND",
      "INVALID_ACTION_PATCH",
    ]);
  });

  test("ActionRetrievalInput reads blueprint and currentStepId without userInput", () => {
    const blueprint = {
      currentStageId: "wealth_001_stage_2",
      currentGateId: "wealth_001_stage_2_gate_1",
      currentPositionId: "wealth_001_stage_2_gate_1_validated",
      keySteps: [
        {
          stepId: "wealth_001_s2_step_1_service_offer",
          title: "写服务方案",
          description: "写出一个最小服务方案。",
          order: 1,
          successCriteria: "方案可发送。",
          expectedEvidence: "服务方案文本。",
          suggestedActionType: "create" as const,
        },
      ],
    };

    const input = {
      state: createConversationState(),
      blueprint,
      currentStepId: blueprint.keySteps[0].stepId,
    } satisfies ActionRetrievalInput;

    expect(input.currentStepId).toBe(input.blueprint.keySteps[0].stepId);
    expect("userInput" in input).toBe(false);
  });
});
