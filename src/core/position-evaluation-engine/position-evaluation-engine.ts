import { validateEngineResult, validatePatchFields } from "../engine-contract";
import { POSITION_KNOWLEDGE_LIBRARY } from "../position-knowledge-library";
import type { DecisionRule, PositionKnowledge, RuleCondition } from "../position-knowledge-library/types";
import { STAGE_LIBRARY } from "../stage-library";
import { validatePositionPatch } from "../position-contract/validate-position-patch";
import {
  type EvidenceRecord,
  type PositionEvaluationInput,
  type PositionEvaluationResult,
  type PositionPatch,
  type PositionEvaluationErrorCode,
} from "../position-contract/types";

export function runPositionEvaluationEngine(
  input: PositionEvaluationInput,
): PositionEvaluationResult {
  const activeGoal = input.state.activeGoalId ? input.state.goals[input.state.activeGoalId] : undefined;

  if (!activeGoal) {
    return failure("NO_ACTIVE_GOAL", "No active goal exists for position evaluation.", "no_active_goal");
  }

  if (!Array.isArray(input.stages) || input.stages.length === 0) {
    return failure("NO_STAGE", "Stages are required for position evaluation.", "no_stage");
  }

  if (!Array.isArray(input.evidence) || input.evidence.length === 0) {
    return failure("NO_EVIDENCE", "Evidence is required for position evaluation.", "no_evidence");
  }

  const routeFromStages = resolveRouteFromStages(input.stages);
  const resultCandidateId = resolveResultCandidateId(activeGoal) ?? routeFromStages?.resultCandidateId;
  const verificationTemplateId =
    resolveVerificationTemplateId(activeGoal, resultCandidateId) ?? routeFromStages?.verificationTemplateId;
  const stageGateIds = buildStageGateIds(input.stages);
  const matchingKnowledge = POSITION_KNOWLEDGE_LIBRARY.filter(
    (knowledge) =>
      knowledge.resultCandidateId === resultCandidateId &&
      knowledge.verificationTemplateId === verificationTemplateId &&
      stageGateIds.get(knowledge.output.currentStageId)?.has(knowledge.output.currentGateId),
  );
  const evidenceById = new Map(input.evidence.map((record) => [record.evidenceId, record.value]));
  const matched = matchingKnowledge
    .filter((knowledge) => evaluateDecisionRule(knowledge.decisionRule, evidenceById))
    .sort(compareKnowledgeMatch)[0];

  if (!matched) {
    return failure(
      "POSITION_RULE_NOT_FOUND",
      "No matching position rule was found in the Position Knowledge Library.",
      "position_rule_not_found",
    );
  }

  const patch: PositionPatch = {
    currentStageId: matched.output.currentStageId,
    currentGateId: matched.output.currentGateId,
    currentPosition: {
      currentStageId: matched.output.currentStageId,
      currentGateId: matched.output.currentGateId,
      confidence: matched.output.confidence,
      reason: matched.output.reasonTemplate,
      missingEvidence: [...matched.output.missingEvidence],
    },
  };

  if (!validatePositionPatch(patch, input.stages) || !validatePatchFields("position_evaluation", patch)) {
    return failure("INVALID_POSITION_PATCH", "Position patch failed contract validation.", "invalid_position_patch");
  }

  return finalize({
    ok: true,
    engine: "position_evaluation",
    patch,
    meta: {
      confidence: patch.currentPosition.confidence,
      reason: "matched_position_knowledge_rule",
    },
  });
}

function evaluateDecisionRule(rule: DecisionRule, evidenceById: ReadonlyMap<string, boolean | number | string>): boolean {
  const results = rule.conditions.map((condition) => evaluateCondition(condition, evidenceById));

  if (rule.logic === "AND") {
    return isConfidence(rule.minimumConfidence) && results.every(Boolean);
  }

  if (rule.logic === "OR") {
    return isConfidence(rule.minimumConfidence) && results.some(Boolean);
  }

  return false;
}

function buildStageGateIds(stages: PositionEvaluationInput["stages"]): Map<string, Set<string>> {
  return new Map(stages.map((stage) => [stage.stageId, new Set(stage.gates.map((gate) => gate.gateId))]));
}

function resolveResultCandidateId(activeGoal: {
  resultCandidateId?: string;
  result?: string;
  resultCandidates?: Array<{ id: string; title: string }>;
}): string | undefined {
  if (typeof activeGoal.resultCandidateId === "string" && activeGoal.resultCandidateId.trim().length > 0) {
    return activeGoal.resultCandidateId;
  }

  if (activeGoal.result) {
    return activeGoal.resultCandidates?.find((candidate) => candidate.title === activeGoal.result)?.id;
  }

  if (activeGoal.resultCandidates?.length === 1) {
    return activeGoal.resultCandidates[0].id;
  }

  return undefined;
}

function resolveVerificationTemplateId(
  activeGoal: {
    verificationTemplateId?: string;
    resultCandidates?: Array<{ id: string; verificationTemplateId: string }>;
  },
  resultCandidateId: string | undefined,
): string | undefined {
  if (typeof activeGoal.verificationTemplateId === "string" && activeGoal.verificationTemplateId.trim().length > 0) {
    return activeGoal.verificationTemplateId;
  }

  return activeGoal.resultCandidates?.find((candidate) => candidate.id === resultCandidateId)?.verificationTemplateId;
}

function resolveRouteFromStages(stages: PositionEvaluationInput["stages"]):
  | {
      resultCandidateId: string;
      verificationTemplateId: string;
    }
  | undefined {
  const stageIds = new Set(stages.map((stage) => stage.stageId));

  return STAGE_LIBRARY.find((route) => route.stages.some((stage) => stageIds.has(stage.stageId)));
}

function evaluateCondition(
  condition: RuleCondition,
  evidenceById: ReadonlyMap<string, boolean | number | string>,
): boolean {
  if (!evidenceById.has(condition.evidenceId)) {
    return false;
  }

  const actual = evidenceById.get(condition.evidenceId);

  switch (condition.operator) {
    case ">=":
      return typeof actual === "number" && typeof condition.expected === "number" && actual >= condition.expected;
    case ">":
      return typeof actual === "number" && typeof condition.expected === "number" && actual > condition.expected;
    case "<":
      return typeof actual === "number" && typeof condition.expected === "number" && actual < condition.expected;
    case "==":
      return actual === condition.expected;
    case "value":
      return hasExpectedValue(actual, condition.expected);
  }
}

function hasExpectedValue(actual: boolean | number | string | undefined, expected: unknown): boolean {
  if (expected === "present") {
    if (typeof actual === "string") {
      return actual.trim().length > 0;
    }

    return actual !== undefined && actual !== null && actual !== false;
  }

  return actual === expected;
}

function compareKnowledgeMatch(left: PositionKnowledge, right: PositionKnowledge): number {
  if (right.output.confidence !== left.output.confidence) {
    return right.output.confidence - left.output.confidence;
  }

  return right.decisionRule.conditions.length - left.decisionRule.conditions.length;
}

function isConfidence(value: unknown): value is number {
  return typeof value === "number" && Number.isFinite(value) && value >= 0 && value <= 1;
}

function failure(
  code: PositionEvaluationErrorCode,
  message: string,
  reason: string,
): PositionEvaluationResult {
  return finalize({
    ok: false,
    engine: "position_evaluation",
    error: {
      code,
      message,
    },
    meta: {
      reason,
    },
  });
}

function finalize(result: PositionEvaluationResult): PositionEvaluationResult {
  if (!validateEngineResult(result)) {
    throw new Error("Position Evaluation Engine result failed contract validation.");
  }

  return result;
}
