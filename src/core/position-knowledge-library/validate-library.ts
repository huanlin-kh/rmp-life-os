import { STAGE_LIBRARY } from "../stage-library";
import { POSITION_KNOWLEDGE_LIBRARY } from "./library";
import type {
  DecisionLogic,
  EvidenceType,
  PositionKnowledge,
  PositionKnowledgeLibraryValidation,
  RuleOperator,
} from "./types";

type ValidationInput = {
  knowledgeLibrary?: readonly PositionKnowledge[];
};

const VALID_EVIDENCE_TYPES: readonly EvidenceType[] = ["boolean", "count", "text", "number"];
const VALID_LOGIC: readonly DecisionLogic[] = ["AND", "OR"];
const VALID_OPERATORS: readonly RuleOperator[] = [">=", ">", "<", "==", "value"];
const NUMERIC_OPERATORS = new Set<RuleOperator>([">=", ">", "<"]);

export function validatePositionKnowledgeLibrary(
  input: ValidationInput = {},
): PositionKnowledgeLibraryValidation {
  const knowledgeLibrary = input.knowledgeLibrary ?? POSITION_KNOWLEDGE_LIBRARY;
  const errors: string[] = [];
  const stageIds = new Set<string>();
  const gateIdsByStageId = new Map<string, Set<string>>();

  for (const route of STAGE_LIBRARY) {
    for (const stage of route.stages) {
      stageIds.add(stage.stageId);
      gateIdsByStageId.set(stage.stageId, new Set(stage.gates.map((gate) => gate.gateId)));
    }
  }

  collectDuplicateValues("position knowledge id", knowledgeLibrary.map((knowledge) => knowledge.id), errors);

  for (const knowledge of knowledgeLibrary) {
    validateKnowledge(knowledge, stageIds, gateIdsByStageId, errors);
  }

  return {
    ok: errors.length === 0,
    errors,
  };
}

export const validateLibrary = validatePositionKnowledgeLibrary;

function validateKnowledge(
  knowledge: PositionKnowledge,
  stageIds: ReadonlySet<string>,
  gateIdsByStageId: ReadonlyMap<string, ReadonlySet<string>>,
  errors: string[],
): void {
  if (!stageIds.has(knowledge.stageId)) {
    errors.push(`Knowledge ${knowledge.id} binds missing stageId: ${knowledge.stageId}`);
  }

  if (!gateExists(knowledge.stageId, knowledge.gateId, gateIdsByStageId)) {
    errors.push(`Knowledge ${knowledge.id} binds missing gateId: ${knowledge.gateId}`);
  }

  const evidenceIds = validateEvidence(knowledge, errors);
  validateDecisionRule(knowledge, evidenceIds, errors);
  validateOutput(knowledge, evidenceIds, stageIds, gateIdsByStageId, errors);
  validateNoOrphanEvidence(knowledge, errors);
}

function validateEvidence(knowledge: PositionKnowledge, errors: string[]): Set<string> {
  const evidenceIds = new Set<string>();
  let hasRequiredEvidence = false;

  for (const evidence of knowledge.requiredEvidence) {
    if (evidenceIds.has(evidence.id)) {
      errors.push(`Knowledge ${knowledge.id} has duplicate evidence id: ${evidence.id}`);
    }

    evidenceIds.add(evidence.id);

    if (!VALID_EVIDENCE_TYPES.includes(evidence.type)) {
      errors.push(`Knowledge ${knowledge.id} evidence ${evidence.id} has invalid type: ${evidence.type}`);
    }

    if (evidence.title.trim().length === 0) {
      errors.push(`Knowledge ${knowledge.id} evidence ${evidence.id} must have title`);
    }

    if (evidence.description.trim().length === 0) {
      errors.push(`Knowledge ${knowledge.id} evidence ${evidence.id} must have description`);
    }

    if (evidence.required) {
      hasRequiredEvidence = true;
    }
  }

  if (!hasRequiredEvidence) {
    errors.push(`Knowledge ${knowledge.id} must include at least one required evidence`);
  }

  return evidenceIds;
}

function validateDecisionRule(
  knowledge: PositionKnowledge,
  evidenceIds: ReadonlySet<string>,
  errors: string[],
): void {
  const rule = knowledge.decisionRule;

  if (!VALID_LOGIC.includes(rule.logic)) {
    errors.push(`Knowledge ${knowledge.id} decisionRule.logic must be AND or OR`);
  }

  if (!isConfidence(rule.minimumConfidence)) {
    errors.push(`Knowledge ${knowledge.id} decisionRule.minimumConfidence must be between 0 and 1`);
  }

  if (rule.conditions.length === 0) {
    errors.push(`Knowledge ${knowledge.id} decisionRule.conditions must not be empty`);
  }

  for (const condition of rule.conditions) {
    if (!evidenceIds.has(condition.evidenceId)) {
      errors.push(`Knowledge ${knowledge.id} decisionRule references missing evidence: ${condition.evidenceId}`);
    }

    if (!VALID_OPERATORS.includes(condition.operator)) {
      errors.push(`Knowledge ${knowledge.id} decisionRule has invalid operator: ${condition.operator}`);
      continue;
    }

    if (NUMERIC_OPERATORS.has(condition.operator) && typeof condition.expected !== "number") {
      errors.push(
        `Knowledge ${knowledge.id} decisionRule condition ${condition.evidenceId} expected must be a number for operator ${condition.operator}`,
      );
    }
  }
}

function validateOutput(
  knowledge: PositionKnowledge,
  evidenceIds: ReadonlySet<string>,
  stageIds: ReadonlySet<string>,
  gateIdsByStageId: ReadonlyMap<string, ReadonlySet<string>>,
  errors: string[],
): void {
  const output = knowledge.output;

  if (!stageIds.has(output.currentStageId)) {
    errors.push(`Knowledge ${knowledge.id} output.currentStageId must exist`);
  }

  if (!gateExists(output.currentStageId, output.currentGateId, gateIdsByStageId)) {
    errors.push(`Knowledge ${knowledge.id} output.currentGateId must exist`);
  }

  if (!isConfidence(output.confidence)) {
    errors.push(`Knowledge ${knowledge.id} output.confidence must be between 0 and 1`);
  }

  if (output.reasonTemplate.trim().length === 0) {
    errors.push(`Knowledge ${knowledge.id} output.reasonTemplate must exist`);
  }

  for (const evidenceId of output.missingEvidence) {
    if (!evidenceIds.has(evidenceId)) {
      errors.push(`Knowledge ${knowledge.id} output.missingEvidence references missing evidence: ${evidenceId}`);
    }
  }
}

function validateNoOrphanEvidence(knowledge: PositionKnowledge, errors: string[]): void {
  const usedEvidenceIds = new Set<string>([
    ...knowledge.decisionRule.conditions.map((condition) => condition.evidenceId),
    ...knowledge.output.missingEvidence,
  ]);

  for (const evidence of knowledge.requiredEvidence) {
    if (!usedEvidenceIds.has(evidence.id)) {
      errors.push(`Knowledge ${knowledge.id} evidence is orphaned: ${evidence.id}`);
    }
  }
}

function gateExists(
  stageId: string,
  gateId: string,
  gateIdsByStageId: ReadonlyMap<string, ReadonlySet<string>>,
): boolean {
  return Boolean(gateIdsByStageId.get(stageId)?.has(gateId));
}

function isConfidence(value: number): boolean {
  return Number.isFinite(value) && value >= 0 && value <= 1;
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
