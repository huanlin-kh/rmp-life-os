import { POSITION_KNOWLEDGE_LIBRARY } from "../position-knowledge-library";
import { STAGE_LIBRARY } from "../stage-library";
import { BLUEPRINT_KNOWLEDGE_LIBRARY, VALID_BLUEPRINT_ACTION_TYPES } from "./library";
import type { BlueprintKnowledge, BlueprintKnowledgeLibraryValidation } from "./types";

type ValidationInput = {
  blueprintLibrary?: readonly BlueprintKnowledge[];
};

export function validateBlueprintKnowledgeLibrary(
  input: ValidationInput = {},
): BlueprintKnowledgeLibraryValidation {
  const blueprintLibrary = input.blueprintLibrary ?? BLUEPRINT_KNOWLEDGE_LIBRARY;
  const errors: string[] = [];
  const stageIds = new Set<string>();
  const gateIdsByStageId = new Map<string, Set<string>>();
  const positionIds = new Set(POSITION_KNOWLEDGE_LIBRARY.map((position) => position.id));

  for (const route of STAGE_LIBRARY) {
    for (const stage of route.stages) {
      stageIds.add(stage.stageId);
      gateIdsByStageId.set(stage.stageId, new Set(stage.gates.map((gate) => gate.gateId)));
    }
  }

  collectDuplicateValues("blueprint id", blueprintLibrary.map((blueprint) => blueprint.id), errors);
  collectDuplicateValues(
    "blueprint stepId",
    blueprintLibrary.flatMap((blueprint) => blueprint.keySteps.map((step) => step.stepId)),
    errors,
  );

  for (const blueprint of blueprintLibrary) {
    validateBlueprint(blueprint, stageIds, gateIdsByStageId, positionIds, errors);
  }

  return {
    ok: errors.length === 0,
    errors,
  };
}

export const validateLibrary = validateBlueprintKnowledgeLibrary;

function validateBlueprint(
  blueprint: BlueprintKnowledge,
  stageIds: ReadonlySet<string>,
  gateIdsByStageId: ReadonlyMap<string, ReadonlySet<string>>,
  positionIds: ReadonlySet<string>,
  errors: string[],
): void {
  validateRequiredText(blueprint, errors);
  validateLibraryBinding(blueprint, stageIds, gateIdsByStageId, positionIds, errors);
  validateKeySteps(blueprint, errors);
}

function validateRequiredText(blueprint: BlueprintKnowledge, errors: string[]): void {
  if (blueprint.domain.trim().length === 0) {
    errors.push(`Blueprint ${blueprint.id} must have domain`);
  }

  if (blueprint.resultCandidateId.trim().length === 0) {
    errors.push(`Blueprint ${blueprint.id} must have resultCandidateId`);
  }

  if (blueprint.verificationTemplateId.trim().length === 0) {
    errors.push(`Blueprint ${blueprint.id} must have verificationTemplateId`);
  }

  if (blueprint.stageId.trim().length === 0) {
    errors.push(`Blueprint ${blueprint.id} must have stageId`);
  }

  if (blueprint.gateId.trim().length === 0) {
    errors.push(`Blueprint ${blueprint.id} must have gateId`);
  }

  if (blueprint.currentPositionId.trim().length === 0) {
    errors.push(`Blueprint ${blueprint.id} must have currentPositionId`);
  }

  if (blueprint.title.trim().length === 0) {
    errors.push(`Blueprint ${blueprint.id} must have title`);
  }

  if (blueprint.description.trim().length === 0) {
    errors.push(`Blueprint ${blueprint.id} must have description`);
  }
}

function validateLibraryBinding(
  blueprint: BlueprintKnowledge,
  stageIds: ReadonlySet<string>,
  gateIdsByStageId: ReadonlyMap<string, ReadonlySet<string>>,
  positionIds: ReadonlySet<string>,
  errors: string[],
): void {
  if (!stageIds.has(blueprint.stageId)) {
    errors.push(`Blueprint ${blueprint.id} binds missing stageId: ${blueprint.stageId}`);
  }

  if (!gateIdsByStageId.get(blueprint.stageId)?.has(blueprint.gateId)) {
    errors.push(`Blueprint ${blueprint.id} binds missing gateId: ${blueprint.gateId}`);
  }

  if (blueprint.currentPositionId.trim().length > 0 && !positionIds.has(blueprint.currentPositionId)) {
    errors.push(`Blueprint ${blueprint.id} binds missing currentPositionId: ${blueprint.currentPositionId}`);
  }
}

function validateKeySteps(blueprint: BlueprintKnowledge, errors: string[]): void {
  if (blueprint.keySteps.length < 3) {
    errors.push(`Blueprint ${blueprint.id} must have at least 3 keySteps`);
  }

  const expectedOrders = blueprint.keySteps.map((_, index) => index + 1);
  const actualOrders = blueprint.keySteps.map((step) => step.order);

  if (actualOrders.join(",") !== expectedOrders.join(",")) {
    errors.push(`Blueprint ${blueprint.id} keyStep.order must be 1..${blueprint.keySteps.length}`);
  }

  for (const step of blueprint.keySteps) {
    if (step.successCriteria.trim().length === 0) {
      errors.push(`Blueprint ${blueprint.id} keyStep ${step.stepId} must have successCriteria`);
    }

    if (step.expectedEvidence.trim().length === 0) {
      errors.push(`Blueprint ${blueprint.id} keyStep ${step.stepId} must have expectedEvidence`);
    }

    if (!VALID_BLUEPRINT_ACTION_TYPES.includes(step.suggestedActionType)) {
      errors.push(
        `Blueprint ${blueprint.id} keyStep ${step.stepId} has invalid suggestedActionType: ${step.suggestedActionType}`,
      );
    }
  }
}

function collectDuplicateValues(label: string, values: readonly string[], errors: string[]): void {
  const seen = new Set<string>();

  for (const value of values) {
    if (seen.has(value)) {
      errors.push(`Duplicate ${label}: ${value}`);
      continue;
    }

    seen.add(value);
  }
}
