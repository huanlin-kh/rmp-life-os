import { GROWTH_PATH_AI_CUTOVER_KNOWLEDGE as canonical } from "./library";
import type { GrowthPathAICutoverKnowledge } from "./types";

function sameValues(actual: string[], expected: string[]): boolean {
  return actual.length === expected.length && actual.every((value, index) => value === expected[index]);
}

export function validateGrowthPathAICutoverKnowledge(knowledge: GrowthPathAICutoverKnowledge): string[] {
  const errors: string[] = [];
  if (knowledge.runtime.orchestrationEntry !== "PlanningCoordinator") {
    errors.push("runtime.orchestrationEntry must remain PlanningCoordinator");
  }
  const illegalOwner = knowledge.responsibilities.some(({ responsibility, owner }) =>
    responsibility !== "goal_analysis" && owner === "growth_path_ai");
  const goalOwner = knowledge.responsibilities.find(({ responsibility }) => responsibility === "goal_analysis")?.owner;
  if (illegalOwner || goalOwner !== "growth_path_ai") {
    errors.push("only goal_analysis may be owned by growth_path_ai");
  }
  if (!sameValues(knowledge.requiredAuditFields, canonical.requiredAuditFields)) {
    errors.push("requiredAuditFields must contain the canonical audit envelope");
  }
  if (knowledge.runtime.canonicalCommitBoundary !== canonical.runtime.canonicalCommitBoundary
    || knowledge.runtime.persistenceBoundary !== canonical.runtime.persistenceBoundary
    || knowledge.runtime.commitMode !== canonical.runtime.commitMode) {
    errors.push("runtime must preserve the reviewed atomic commit boundaries");
  }
  if (!sameValues(knowledge.noWriteOutcomes, canonical.noWriteOutcomes)) {
    errors.push("noWriteOutcomes must contain the canonical fail-closed outcomes");
  }
  if (!sameValues(knowledge.frozenSourceScope, canonical.frozenSourceScope)) {
    errors.push("frozenSourceScope must match the five reviewed files exactly");
  }
  return errors;
}
