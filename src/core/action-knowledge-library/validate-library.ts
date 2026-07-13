import { ACTION_KNOWLEDGE_LIBRARY, VALID_ACTION_TYPES } from "./library";
import type { ActionKnowledge, ActionKnowledgeLibraryValidation } from "./types";

type ValidationInput = {
  actionLibrary?: readonly ActionKnowledge[];
};

export function validateActionKnowledgeLibrary(input: ValidationInput = {}): ActionKnowledgeLibraryValidation {
  const actionLibrary = input.actionLibrary ?? ACTION_KNOWLEDGE_LIBRARY;
  const errors: string[] = [];

  collectDuplicateValues(
    "Action.id",
    actionLibrary.map((action) => action.id),
    errors,
  );

  for (const action of actionLibrary) {
    validateAction(action, errors);
  }

  for (const actionType of VALID_ACTION_TYPES) {
    const count = actionLibrary.filter((action) => action.actionType === actionType).length;

    if (count < 3) {
      errors.push(`ActionType ${actionType} must have at least 3 actions`);
    }
  }

  return {
    ok: errors.length === 0,
    errors,
  };
}

export const validateLibrary = validateActionKnowledgeLibrary;

function validateAction(action: ActionKnowledge, errors: string[]): void {
  if (action.id.trim().length === 0) {
    errors.push("Action must have id");
  }

  if (action.domain.trim().length === 0) {
    errors.push(`Action ${action.id} must have domain`);
  }

  if (!VALID_ACTION_TYPES.includes(action.actionType)) {
    errors.push(`Action ${action.id} has invalid actionType: ${action.actionType}`);
  }

  if (action.durationMinutes <= 0) {
    errors.push(`Action ${action.id} must have durationMinutes > 0`);
  }

  validateRequiredText(action, "title", errors);
  validateRequiredText(action, "description", errors);
  validateRequiredText(action, "startCondition", errors);
  validateRequiredText(action, "successCriteria", errors);
  validateRequiredText(action, "expectedEvidence", errors);
  validateRequiredText(action, "fallbackStrategy", errors);
  validateRequiredText(action, "nextActionHint", errors);
}

function validateRequiredText(action: ActionKnowledge, field: keyof ActionKnowledge, errors: string[]): void {
  const value = action[field];

  if (typeof value === "string" && value.trim().length === 0) {
    errors.push(`Action ${action.id} must have ${field}`);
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
