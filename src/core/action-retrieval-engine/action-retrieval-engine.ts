import { ACTION_KNOWLEDGE_LIBRARY, type ActionKnowledge } from "../action-knowledge-library";
import { validateActionPatch, type ActionPatch } from "../action-contract";
import type { BlueprintResult } from "../blueprint-contract";
import type { ConversationState } from "../conversation-state";
import { validateEngineResult, validatePatchFields, type EngineResult } from "../engine-contract";

export interface ActionRetrievalInput {
  state: ConversationState;
  blueprint: BlueprintResult;
  currentStepId: string;
}

export function runActionRetrievalEngine(input: ActionRetrievalInput): EngineResult<ActionPatch> {
  const activeGoal = input.state.activeGoalId ? input.state.goals[input.state.activeGoalId] : undefined;

  if (!activeGoal) {
    return failure("NO_ACTIVE_GOAL", "No active goal exists for action retrieval.");
  }

  if (!activeGoal.blueprint) {
    return failure("NO_BLUEPRINT", "No blueprint exists on the active goal.");
  }

  if (!input.blueprint) {
    return failure("NO_BLUEPRINT", "Blueprint input is required.");
  }

  if (isMissing(input.currentStepId)) {
    return failure("NO_STEP", "currentStepId is required.");
  }

  const keyStep = input.blueprint.keySteps.find((step) => step.stepId === input.currentStepId);

  if (!keyStep) {
    return failure("STEP_NOT_FOUND", "No keyStep found for currentStepId.");
  }

  const actionKnowledge = ACTION_KNOWLEDGE_LIBRARY.find((action) => action.actionType === keyStep.suggestedActionType);

  if (!actionKnowledge) {
    return failure("ACTION_NOT_FOUND", "No ActionKnowledge found in the Action Knowledge Library.");
  }

  const patch: ActionPatch = {
    currentAction: toActionResult(actionKnowledge),
  };

  if (!validateActionPatch(patch) || !validatePatchFields("action_retrieval", patch)) {
    return failure("INVALID_ACTION_PATCH", "Action patch failed contract validation.");
  }

  return finalize({
    ok: true,
    engine: "action_retrieval",
    patch,
    meta: {
      confidence: 1,
      reason: "retrieved_from_action_knowledge_library",
    },
  });
}

function isMissing(value: string | undefined): boolean {
  return typeof value !== "string" || value.trim().length === 0;
}

function toActionResult(action: ActionKnowledge): ActionPatch["currentAction"] {
  return {
    actionId: action.id,
    title: action.title,
    description: action.description,
    durationMinutes: action.durationMinutes,
    successCriteria: action.successCriteria,
    expectedEvidence: action.expectedEvidence,
    fallbackStrategy: action.fallbackStrategy,
    nextActionHint: action.nextActionHint,
  };
}

function failure(code: string, message: string): EngineResult<ActionPatch> {
  return finalize({
    ok: false,
    engine: "action_retrieval",
    error: {
      code,
      message,
    },
  });
}

function finalize(result: EngineResult<ActionPatch>): EngineResult<ActionPatch> {
  if (!validateEngineResult(result)) {
    throw new Error("Action Retrieval Engine result failed contract validation.");
  }

  return result;
}
