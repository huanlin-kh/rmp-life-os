import { describe, expect, test } from "vitest";

import { createConversationState } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import {
  BLUEPRINT_RETRIEVAL_ERROR_CODES,
  VALID_BLUEPRINT_ACTION_TYPES,
  validateBlueprintPatch,
  type BlueprintPatch,
  type BlueprintRetrievalInput,
} from ".";

const FORBIDDEN_PATCH_FIELDS = [
  "stages",
  "currentStageId",
  "currentGateId",
  "currentPosition",
  "currentAction",
  "verificationGoal",
  "currentStep",
  "version",
  "history",
] as const;

function validPatch(overrides: Partial<BlueprintPatch["blueprint"]> = {}): BlueprintPatch {
  return {
    blueprint: {
      currentStageId: "wealth_001_stage_2",
      currentGateId: "wealth_001_stage_2_gate_1",
      currentPositionId: "wealth_001_stage_2_gate_1_validated",
      keySteps: [
        step("wealth_001_s2_step_1_service_offer", 1, "create"),
        step("wealth_001_s2_step_2_find_three_users", 2, "research"),
        step("wealth_001_s2_step_3_send_validation_messages", 3, "contact"),
      ],
      ...overrides,
    },
  };
}

function step(
  stepId: string,
  order: number,
  suggestedActionType: BlueprintPatch["blueprint"]["keySteps"][number]["suggestedActionType"],
): BlueprintPatch["blueprint"]["keySteps"][number] {
  return {
    stepId,
    title: `Step ${order}`,
    description: `Complete step ${order}.`,
    order,
    successCriteria: `Step ${order} has clear completion criteria.`,
    expectedEvidence: `Evidence for step ${order}.`,
    suggestedActionType,
  };
}

describe("Blueprint Contract", () => {
  test("valid BlueprintPatch passes validation", () => {
    expect(validateBlueprintPatch(validPatch())).toBe(true);
  });

  test("valid BlueprintPatch passes validatePatchFields for blueprint_retrieval", () => {
    expect(validatePatchFields("blueprint_retrieval", validPatch())).toBe(true);
  });

  test("valid BlueprintPatch keeps legacy blueprint engine compatibility", () => {
    expect(validatePatchFields("blueprint", validPatch())).toBe(true);
  });

  test("valid EngineResult<BlueprintPatch> passes engine result validation", () => {
    expect(
      validateEngineResult({
        ok: true,
        engine: "blueprint_retrieval",
        patch: validPatch(),
      }),
    ).toBe(true);
  });

  test("patch must contain exactly blueprint", () => {
    expect(Object.keys(validPatch())).toEqual(["blueprint"]);
  });

  test.each(FORBIDDEN_PATCH_FIELDS)("patch containing %s fails validation", (field) => {
    expect(validateBlueprintPatch({ ...validPatch(), [field]: "forbidden" })).toBe(false);
  });

  test("blueprint must exist", () => {
    expect(validateBlueprintPatch({})).toBe(false);
  });

  test("blueprint must be an object", () => {
    expect(validateBlueprintPatch({ blueprint: "blueprint" })).toBe(false);
  });

  test("blueprint must contain exactly currentStageId currentGateId currentPositionId and keySteps", () => {
    expect(validateBlueprintPatch({ blueprint: { ...validPatch().blueprint, title: "forbidden" } })).toBe(false);
  });

  test("currentStageId must be non-empty", () => {
    expect(validateBlueprintPatch(validPatch({ currentStageId: " " }))).toBe(false);
  });

  test("currentGateId must be non-empty", () => {
    expect(validateBlueprintPatch(validPatch({ currentGateId: "" }))).toBe(false);
  });

  test("currentPositionId must be non-empty", () => {
    expect(validateBlueprintPatch(validPatch({ currentPositionId: "" }))).toBe(false);
  });

  test("keySteps must be an array", () => {
    expect(validateBlueprintPatch({ blueprint: { ...validPatch().blueprint, keySteps: "steps" } })).toBe(false);
  });

  test("keySteps must contain at least 3 steps", () => {
    expect(validateBlueprintPatch(validPatch({ keySteps: validPatch().blueprint.keySteps.slice(0, 2) }))).toBe(false);
  });

  test("keyStep order must start at 1", () => {
    const keySteps = [step("first", 0, "record"), step("second", 1, "review"), step("third", 2, "submit")];

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(false);
  });

  test("keyStep order must be continuous", () => {
    const keySteps = [step("first", 1, "record"), step("second", 3, "review"), step("third", 4, "submit")];

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(false);
  });

  test("stepId must be unique", () => {
    const keySteps = [
      step("duplicate", 1, "record"),
      step("duplicate", 2, "review"),
      step("third", 3, "submit"),
    ];

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(false);
  });

  test("stepId title and description must be non-empty", () => {
    const keySteps = [
      { ...step("first", 1, "record"), stepId: "" },
      { ...step("second", 2, "review"), title: " " },
      { ...step("third", 3, "submit"), description: "" },
    ];

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(false);
  });

  test("successCriteria must exist", () => {
    const keySteps = validPatch().blueprint.keySteps.map((item, index) =>
      index === 0 ? { ...item, successCriteria: " " } : item,
    );

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(false);
  });

  test("expectedEvidence must exist", () => {
    const keySteps = validPatch().blueprint.keySteps.map((item, index) =>
      index === 0 ? { ...item, expectedEvidence: "" } : item,
    );

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(false);
  });

  test.each(VALID_BLUEPRINT_ACTION_TYPES)("suggestedActionType %s passes", (suggestedActionType) => {
    const keySteps = validPatch().blueprint.keySteps.map((item, index) => ({
      ...item,
      suggestedActionType,
      stepId: `${suggestedActionType}_${index}`,
    }));

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(true);
  });

  test("invalid suggestedActionType fails", () => {
    const keySteps = validPatch().blueprint.keySteps.map((item, index) =>
      index === 0 ? { ...item, suggestedActionType: "wait" as (typeof item)["suggestedActionType"] } : item,
    );

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(false);
  });

  test("keyStep with extra field fails", () => {
    const keySteps = validPatch().blueprint.keySteps.map((item, index) =>
      index === 0 ? { ...item, currentAction: "forbidden" } : item,
    );

    expect(validateBlueprintPatch(validPatch({ keySteps }))).toBe(false);
  });

  test("supports all required error codes", () => {
    expect(BLUEPRINT_RETRIEVAL_ERROR_CODES).toEqual([
      "NO_ACTIVE_GOAL",
      "NO_POSITION",
      "CURRENT_STAGE_ID_MISSING",
      "CURRENT_GATE_ID_MISSING",
      "CURRENT_POSITION_ID_MISSING",
      "BLUEPRINT_NOT_FOUND",
      "INVALID_BLUEPRINT_PATCH",
    ]);
  });

  test("BlueprintRetrievalInput reads position coordinates from ConversationState currentPosition", () => {
    const input = {
      state: {
        ...createConversationState(),
        currentPosition: {
          currentStageId: "wealth_001_stage_2",
          currentGateId: "wealth_001_stage_2_gate_1",
          currentPositionId: "wealth_001_stage_2_gate_1_validated",
        },
      },
      currentStageId: "wealth_001_stage_2",
      currentGateId: "wealth_001_stage_2_gate_1",
      currentPositionId: "wealth_001_stage_2_gate_1_validated",
    } satisfies BlueprintRetrievalInput;

    expect(input.currentStageId).toBe(input.state.currentPosition.currentStageId);
    expect(input.currentGateId).toBe(input.state.currentPosition.currentGateId);
    expect(input.currentPositionId).toBe(input.state.currentPosition.currentPositionId);
  });
});
