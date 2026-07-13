import { describe, expect, test, vi } from "vitest";

import { ACTION_KNOWLEDGE_LIBRARY, type ActionType } from "../action-knowledge-library";
import { validateActionPatch } from "../action-contract";
import { createConversationState, createGoal, type ConversationState } from "../conversation-state";
import { validateEngineResult, validatePatchFields } from "../engine-contract";
import { runActionRetrievalEngine } from ".";
import type { BlueprintResult } from "../blueprint-contract";

const ACTION_TYPES = ["research", "contact", "create", "practice", "record", "submit", "review"] as const;

const FORBIDDEN_PATCH_FIELDS = [
  "blueprint",
  "currentStageId",
  "currentGateId",
  "currentPosition",
  "stages",
  "verificationGoal",
  "result",
  "currentStep",
  "version",
  "history",
  "goals",
  "activeGoalId",
] as const;

function blueprintWithActionType(actionType: ActionType): BlueprintResult {
  return {
    currentStageId: "wealth_001_stage_1",
    currentGateId: "wealth_001_stage_1_gate_1",
    currentPositionId: "wealth_001_status_confirmed_stage_1",
    keySteps: [
      {
        stepId: `${actionType}_step`,
        title: `${actionType} step`,
        description: `Complete a ${actionType} step.`,
        order: 1,
        successCriteria: "Step success criteria.",
        expectedEvidence: "Step expected evidence.",
        suggestedActionType: actionType,
      },
      {
        stepId: `${actionType}_step_2`,
        title: "Second step",
        description: "Second step description.",
        order: 2,
        successCriteria: "Second success criteria.",
        expectedEvidence: "Second expected evidence.",
        suggestedActionType: "review",
      },
      {
        stepId: `${actionType}_step_3`,
        title: "Third step",
        description: "Third step description.",
        order: 3,
        successCriteria: "Third success criteria.",
        expectedEvidence: "Third expected evidence.",
        suggestedActionType: "record",
      },
    ],
  };
}

function stateWithBlueprint(blueprint: BlueprintResult): ConversationState {
  const state = createGoal(createConversationState(), "我想完成一个结果");
  const activeGoalId = state.activeGoalId;

  if (!activeGoalId) {
    throw new Error("Expected active goal");
  }

  return {
    ...state,
    goals: {
      ...state.goals,
      [activeGoalId]: {
        ...state.goals[activeGoalId],
        blueprint,
      },
    },
  };
}

function expectSuccessfulActionRetrieval(
  result: ReturnType<typeof runActionRetrievalEngine>,
  actionType: ActionType,
) {
  const expectedAction = ACTION_KNOWLEDGE_LIBRARY.find((action) => action.actionType === actionType);

  expect(expectedAction).toBeDefined();
  expect(result.ok).toBe(true);
  expect(result.engine).toBe("action_retrieval");
  expect(Object.keys(result.patch ?? {})).toEqual(["currentAction"]);
  expect(result.patch?.currentAction).toEqual({
    actionId: expectedAction?.id,
    title: expectedAction?.title,
    description: expectedAction?.description,
    durationMinutes: expectedAction?.durationMinutes,
    successCriteria: expectedAction?.successCriteria,
    expectedEvidence: expectedAction?.expectedEvidence,
    fallbackStrategy: expectedAction?.fallbackStrategy,
    nextActionHint: expectedAction?.nextActionHint,
  });
  expect(result.meta).toEqual({
    confidence: 1,
    reason: "retrieved_from_action_knowledge_library",
  });
  expect(validateActionPatch(result.patch)).toBe(true);
  expect(validatePatchFields("action_retrieval", result.patch)).toBe(true);
  expect(validateEngineResult(result)).toBe(true);
}

describe("Action Retrieval Engine", () => {
  test.each(ACTION_TYPES)("%s type keyStep returns a valid currentAction", (actionType) => {
    const blueprint = blueprintWithActionType(actionType);
    const result = runActionRetrievalEngine({
      state: stateWithBlueprint(blueprint),
      blueprint,
      currentStepId: `${actionType}_step`,
    });

    expectSuccessfulActionRetrieval(result, actionType);
  });

  test("activeGoal missing returns NO_ACTIVE_GOAL", () => {
    const blueprint = blueprintWithActionType("research");
    const result = runActionRetrievalEngine({
      state: createConversationState(),
      blueprint,
      currentStepId: "research_step",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("action_retrieval");
    expect(result.error?.code).toBe("NO_ACTIVE_GOAL");
    expect(validateEngineResult(result)).toBe(true);
  });

  test("blueprint missing returns NO_BLUEPRINT", () => {
    const blueprint = blueprintWithActionType("research");
    const result = runActionRetrievalEngine({
      state: createGoal(createConversationState(), "我想完成一个结果"),
      blueprint,
      currentStepId: "research_step",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("action_retrieval");
    expect(result.error?.code).toBe("NO_BLUEPRINT");
    expect(validateEngineResult(result)).toBe(true);
  });

  test.each(["", "   ", undefined])("currentStepId %s returns NO_STEP", (currentStepId) => {
    const blueprint = blueprintWithActionType("research");
    const result = runActionRetrievalEngine({
      state: stateWithBlueprint(blueprint),
      blueprint,
      currentStepId: currentStepId as string,
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("action_retrieval");
    expect(result.error?.code).toBe("NO_STEP");
    expect(validateEngineResult(result)).toBe(true);
  });

  test("unknown currentStepId returns STEP_NOT_FOUND", () => {
    const blueprint = blueprintWithActionType("research");
    const result = runActionRetrievalEngine({
      state: stateWithBlueprint(blueprint),
      blueprint,
      currentStepId: "missing_step",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("action_retrieval");
    expect(result.error?.code).toBe("STEP_NOT_FOUND");
    expect(validateEngineResult(result)).toBe(true);
  });

  test("unknown action template returns ACTION_NOT_FOUND", () => {
    const blueprint = {
      ...blueprintWithActionType("research"),
      keySteps: [
        {
          ...blueprintWithActionType("research").keySteps[0],
          suggestedActionType: "unknown_action_type" as ActionType,
        },
        ...blueprintWithActionType("research").keySteps.slice(1),
      ],
    };
    const result = runActionRetrievalEngine({
      state: stateWithBlueprint(blueprint),
      blueprint,
      currentStepId: "research_step",
    });

    expect(result.ok).toBe(false);
    expect(result.engine).toBe("action_retrieval");
    expect(result.error?.code).toBe("ACTION_NOT_FOUND");
    expect(validateEngineResult(result)).toBe(true);
  });

  test("successful patch only contains currentAction and no forbidden fields", () => {
    const blueprint = blueprintWithActionType("create");
    const result = runActionRetrievalEngine({
      state: stateWithBlueprint(blueprint),
      blueprint,
      currentStepId: "create_step",
    });

    expectSuccessfulActionRetrieval(result, "create");

    for (const field of FORBIDDEN_PATCH_FIELDS) {
      expect(result.patch).not.toHaveProperty(field);
    }
  });

  test("successful result does not return currentStep or blueprint", () => {
    const blueprint = blueprintWithActionType("contact");
    const result = runActionRetrievalEngine({
      state: stateWithBlueprint(blueprint),
      blueprint,
      currentStepId: "contact_step",
    });

    expectSuccessfulActionRetrieval(result, "contact");
    expect(result.patch).not.toHaveProperty("currentStep");
    expect(result.patch).not.toHaveProperty("blueprint");
  });

  test("create type keyStep patch only contains currentAction", () => {
    const blueprint = blueprintWithActionType("create");
    const result = runActionRetrievalEngine({
      state: stateWithBlueprint(blueprint),
      blueprint,
      currentStepId: "create_step",
    });

    expectSuccessfulActionRetrieval(result, "create");
    expect(Object.keys(result.patch ?? {})).toEqual(["currentAction"]);
  });

  test("does not mutate the provided conversation state", () => {
    const blueprint = blueprintWithActionType("submit");
    const state = stateWithBlueprint(blueprint);
    const before = structuredClone(state);

    runActionRetrievalEngine({
      state,
      blueprint,
      currentStepId: "submit_step",
    });

    expect(state).toEqual(before);
  });

  test("does not call fetch or an LLM", () => {
    const blueprint = blueprintWithActionType("record");
    const originalFetch = globalThis.fetch;
    const fetchSpy = vi.fn();
    globalThis.fetch = fetchSpy;

    try {
      runActionRetrievalEngine({
        state: stateWithBlueprint(blueprint),
        blueprint,
        currentStepId: "record_step",
      });
    } finally {
      globalThis.fetch = originalFetch;
    }

    expect(fetchSpy).not.toHaveBeenCalled();
  });
});
