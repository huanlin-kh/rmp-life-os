import { validateBlueprintPatch, type BlueprintPatch } from "../blueprint-contract";
import { BLUEPRINT_KNOWLEDGE_LIBRARY, type BlueprintKnowledge } from "../blueprint-knowledge-library";
import type { ConversationState } from "../conversation-state";
import { validateEngineResult, validatePatchFields, type EngineResult } from "../engine-contract";

export interface BlueprintRetrievalInput {
  state: ConversationState;
  currentStageId: string;
  currentGateId: string;
  currentPositionId: string;
}

export function runBlueprintRetrievalEngine(input: BlueprintRetrievalInput): EngineResult<BlueprintPatch> {
  const activeGoal = input.state.activeGoalId ? input.state.goals[input.state.activeGoalId] : undefined;

  if (!activeGoal) {
    return failure("NO_ACTIVE_GOAL", "No active goal exists for blueprint retrieval.", "no_active_goal");
  }

  if (!activeGoal.currentPosition) {
    return failure("NO_POSITION", "No current position exists on the active goal.", "no_position");
  }

  if (isMissing(input.currentStageId)) {
    return failure("CURRENT_STAGE_ID_MISSING", "currentStageId is required.", "current_stage_id_missing");
  }

  if (isMissing(input.currentGateId)) {
    return failure("CURRENT_GATE_ID_MISSING", "currentGateId is required.", "current_gate_id_missing");
  }

  if (isMissing(input.currentPositionId)) {
    return failure("CURRENT_POSITION_ID_MISSING", "currentPositionId is required.", "current_position_id_missing");
  }

  const blueprintKnowledge = BLUEPRINT_KNOWLEDGE_LIBRARY.find(
    (blueprint) =>
      blueprint.stageId === input.currentStageId &&
      blueprint.gateId === input.currentGateId &&
      blueprint.currentPositionId === input.currentPositionId,
  );

  if (!blueprintKnowledge) {
    return failure(
      "BLUEPRINT_NOT_FOUND",
      "No BlueprintKnowledge found in the Blueprint Knowledge Library.",
      "blueprint_not_found",
    );
  }

  const patch: BlueprintPatch = {
    blueprint: toBlueprintResult(blueprintKnowledge),
  };

  if (!validateBlueprintPatch(patch) || !validatePatchFields("blueprint_retrieval", patch)) {
    return failure("INVALID_BLUEPRINT_PATCH", "Blueprint patch failed contract validation.", "invalid_blueprint_patch");
  }

  return finalize({
    ok: true,
    engine: "blueprint_retrieval",
    patch,
    meta: {
      confidence: 1,
      reason: "retrieved_from_blueprint_knowledge_library",
    },
  });
}

function isMissing(value: string | undefined): boolean {
  return typeof value !== "string" || value.trim().length === 0;
}

function toBlueprintResult(blueprint: BlueprintKnowledge): BlueprintPatch["blueprint"] {
  return {
    currentStageId: blueprint.stageId,
    currentGateId: blueprint.gateId,
    currentPositionId: blueprint.currentPositionId,
    keySteps: blueprint.keySteps.map((step) => ({
      stepId: step.stepId,
      title: step.title,
      description: step.description,
      order: step.order,
      successCriteria: step.successCriteria,
      expectedEvidence: step.expectedEvidence,
      suggestedActionType: step.suggestedActionType,
    })),
  };
}

function failure(code: string, message: string, reason: string): EngineResult<BlueprintPatch> {
  return finalize({
    ok: false,
    engine: "blueprint_retrieval",
    error: {
      code,
      message,
    },
    meta: {
      reason,
    },
  });
}

function finalize(result: EngineResult<BlueprintPatch>): EngineResult<BlueprintPatch> {
  if (!validateEngineResult(result)) {
    throw new Error("Blueprint Retrieval Engine result failed contract validation.");
  }

  return result;
}
