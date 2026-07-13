import { CLARIFICATION_STRATEGY_TABLE } from "./strategy-table";
import type { ClarificationDepth, ClarificationNextStep } from "./types";

const REQUIRED_STRATEGY_IDS = [
  "abstract_success",
  "abstract_confidence",
  "abstract_agency",
  "wealth_followup",
  "creator_followup",
  "learning_followup",
  "project_work_followup",
  "property_goal",
  "relationship_followup",
  "body_health",
  "life_direction_explicit",
];

const VALID_NEXT_STEPS: ClarificationNextStep[] = [
  "fallback_disambiguation",
  "result_depth_followup",
  "free_text_pending",
  "result_confirming",
  "verification",
];

const VALID_DEPTHS: ClarificationDepth[] = ["too_abstract", "direction_only", "actionable_result"];

export function validateClarificationStrategyTable(): { ok: boolean; errors: string[] } {
  const errors: string[] = [];
  const ids = new Set<string>();

  for (const item of CLARIFICATION_STRATEGY_TABLE) {
    if (!item.strategyId) errors.push("strategyId is required");
    if (ids.has(item.strategyId)) errors.push(`duplicate strategyId:${item.strategyId}`);
    ids.add(item.strategyId);
    if (!item.triggerType) errors.push(`triggerType is required:${item.strategyId}`);
    if (!Array.isArray(item.triggerKeywords) || item.triggerKeywords.length === 0) {
      errors.push(`triggerKeywords is required:${item.strategyId}`);
    }
    if (!item.candidateSetId) errors.push(`candidateSetId is required:${item.strategyId}`);
    if (!VALID_NEXT_STEPS.includes(item.nextStep)) errors.push(`invalid nextStep:${item.strategyId}`);
    if (!VALID_DEPTHS.includes(item.depth)) errors.push(`invalid depth:${item.strategyId}`);
  }

  for (const requiredId of REQUIRED_STRATEGY_IDS) {
    if (!ids.has(requiredId)) {
      errors.push(`missing required strategy:${requiredId}`);
    }
  }

  return { ok: errors.length === 0, errors };
}
