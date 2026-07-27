import {
  PLANNING_ENTITY_KINDS,
  PLANNING_HIERARCHY,
  PLANNING_KNOWLEDGE_LIBRARY,
  PLANNING_PATH_TYPES,
} from "./library";
import type {
  PlanningKnowledgeLibrary,
  PlanningKnowledgeLibraryValidation,
} from "./types";

export function validatePlanningKnowledgeLibrary(
  library: PlanningKnowledgeLibrary = PLANNING_KNOWLEDGE_LIBRARY,
): PlanningKnowledgeLibraryValidation {
  const errors: string[] = [];

  if (!sameValues(library.hierarchy, PLANNING_HIERARCHY)) {
    errors.push("hierarchy must be Goal -> Roadmap -> Stage -> Quest -> Milestone -> Step");
  }

  if (!sameValues(library.pathTypes, PLANNING_PATH_TYPES)) {
    errors.push("pathTypes must match the six approved path types");
  }

  for (const entity of PLANNING_ENTITY_KINDS) {
    const lifecycle = library.lifecycles[entity];
    if (!lifecycle) {
      errors.push(`${entity} lifecycle is missing`);
      continue;
    }

    collectDuplicates(entity, "status", lifecycle.statuses, errors);

    if (lifecycle.initialStatuses.length === 0) {
      errors.push(`${entity} must define at least one initial status`);
    }

    for (const initialStatus of lifecycle.initialStatuses) {
      if (!lifecycle.statuses.includes(initialStatus)) {
        errors.push(`${entity} initial status is unknown: ${initialStatus}`);
      }
    }

    for (const terminalStatus of lifecycle.terminalStatuses) {
      if (!lifecycle.statuses.includes(terminalStatus)) {
        errors.push(`${entity} terminal status is unknown: ${terminalStatus}`);
      }
    }

    const edges = lifecycle.transitions.map(({ from, to }) => `${from}->${to}`);
    collectDuplicates(entity, "transition", edges, errors);

    for (const transition of lifecycle.transitions) {
      if (!lifecycle.statuses.includes(transition.from) || !lifecycle.statuses.includes(transition.to)) {
        errors.push(
          `${entity} transition ${transition.from}->${transition.to} references unknown status`,
        );
      }
    }
  }

  if (!sameRange(library.generation.initialStageCount, 3, 8)) {
    errors.push("initialStageCount must be exactly 3...8");
  }
  if (!sameRange(library.generation.summaryNodeCount, 3, 6)) {
    errors.push("summaryNodeCount must be exactly 3...6");
  }
  if (!sameRange(library.generation.milestoneCount, 3, 6)) {
    errors.push("milestoneCount must be exactly 3...6");
  }
  if (!sameRange(library.generation.positioningFollowUpCount, 1, 3)) {
    errors.push("positioningFollowUpCount must be exactly 1...3");
  }
  if (library.generation.initialGeneratesFutureQuests) {
    errors.push("initial planning must not generate future Quests");
  }

  return { ok: errors.length === 0, errors };
}

function sameValues(actual: readonly string[], expected: readonly string[]): boolean {
  return actual.length === expected.length && actual.every((value, index) => value === expected[index]);
}

function sameRange(
  actual: { min: number; max: number },
  min: number,
  max: number,
): boolean {
  return actual.min === min && actual.max === max;
}

function collectDuplicates(
  entity: string,
  label: string,
  values: readonly string[],
  errors: string[],
): void {
  const seen = new Set<string>();
  for (const value of values) {
    if (seen.has(value)) {
      errors.push(`${entity} has duplicate ${label}: ${value}`);
    }
    seen.add(value);
  }
}
