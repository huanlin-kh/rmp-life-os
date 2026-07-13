import { STAGE_LIBRARY } from "./stage-library";
import type { StageLibraryValidation, StageRoute } from "./types";

type ValidationInput = {
  stageLibrary?: readonly StageRoute[];
};

export function validateLibrary(input: ValidationInput = {}): StageLibraryValidation {
  const stageLibrary = input.stageLibrary ?? STAGE_LIBRARY;
  const errors: string[] = [];

  collectDuplicateValues("route id", stageLibrary.map((route) => route.id), errors);

  const gateIds: string[] = [];

  for (const route of stageLibrary) {
    validateRouteFields(route, errors);

    if (route.resultCandidateId.trim().length === 0) {
      errors.push(`Route ${route.id} must bind resultCandidateId`);
    }

    if (route.verificationTemplateId.trim().length === 0) {
      errors.push(`Route ${route.id} must bind verificationTemplateId`);
    }

    if (route.stages.length !== 4) {
      errors.push(`Route ${route.id} must have 4 stages`);
    }

    const stageOrders = route.stages.map((stage) => stage.order);
    if (stageOrders.join(",") !== "1,2,3,4") {
      errors.push(`Route ${route.id} stage.order must be 1,2,3,4`);
    }

    for (const stage of route.stages) {
      if (stage.purpose.trim().length === 0) {
        errors.push(`Stage ${stage.stageId} must have purpose`);
      }

      if (stage.evidenceGoal.trim().length === 0) {
        errors.push(`Stage ${stage.stageId} must have evidenceGoal`);
      }

      if (stage.gates.length === 0) {
        errors.push(`Stage ${stage.stageId} must have at least 1 gate`);
      }

      for (const gate of stage.gates) {
        gateIds.push(gate.gateId);
      }
    }
  }

  collectDuplicateValues("gate id", gateIds, errors);

  return {
    ok: errors.length === 0,
    errors,
  };
}

function validateRouteFields(route: StageRoute, errors: string[]): void {
  if (route.domain.trim().length === 0) {
    errors.push(`Route ${route.id} must have domain`);
  }

  if (route.title.trim().length === 0) {
    errors.push(`Route ${route.id} must have title`);
  }

  if (route.description.trim().length === 0) {
    errors.push(`Route ${route.id} must have description`);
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
