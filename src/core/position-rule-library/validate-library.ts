import { STAGE_LIBRARY } from "../stage-library";
import { POSITION_EVIDENCE_LIBRARY, POSITION_RULE_LIBRARY } from "./library";
import type {
  PositionEvidenceDefinition,
  PositionRule,
  PositionRuleLibraryValidation,
} from "./types";

type ValidationInput = {
  evidenceLibrary?: readonly PositionEvidenceDefinition[];
  rules?: readonly PositionRule[];
};

export function validatePositionRuleLibrary(input: ValidationInput = {}): PositionRuleLibraryValidation {
  const evidenceLibrary = input.evidenceLibrary ?? POSITION_EVIDENCE_LIBRARY;
  const rules = input.rules ?? POSITION_RULE_LIBRARY;
  const errors: string[] = [];

  collectDuplicateValues("position evidence id", evidenceLibrary.map((evidence) => evidence.evidenceId), errors);
  collectDuplicateValues("position rule id", rules.map((rule) => rule.id), errors);

  const evidenceIds = new Set(evidenceLibrary.map((evidence) => evidence.evidenceId));
  const requiredEvidenceIds = new Set<string>();
  const stageIds = new Set<string>();
  const gateIdsByStageId = new Map<string, Set<string>>();

  for (const route of STAGE_LIBRARY) {
    for (const stage of route.stages) {
      stageIds.add(stage.stageId);
      gateIdsByStageId.set(stage.stageId, new Set(stage.gates.map((gate) => gate.gateId)));
    }
  }

  for (const rule of rules) {
    validateRule(rule, evidenceIds, requiredEvidenceIds, stageIds, gateIdsByStageId, errors);
  }

  for (const evidence of evidenceLibrary) {
    validateEvidence(evidence, errors);

    if (!requiredEvidenceIds.has(evidence.evidenceId)) {
      errors.push(`Orphan position evidence not required by any rule: ${evidence.evidenceId}`);
    }
  }

  return {
    ok: errors.length === 0,
    errors,
  };
}

export const validateLibrary = validatePositionRuleLibrary;

function validateRule(
  rule: PositionRule,
  evidenceIds: ReadonlySet<string>,
  requiredEvidenceIds: Set<string>,
  stageIds: ReadonlySet<string>,
  gateIdsByStageId: ReadonlyMap<string, ReadonlySet<string>>,
  errors: string[],
): void {
  if (!stageIds.has(rule.stageId)) {
    errors.push(`Rule ${rule.id} binds missing stageId: ${rule.stageId}`);
  }

  if (!gateExists(rule.stageId, rule.gateId, gateIdsByStageId)) {
    errors.push(`Rule ${rule.id} binds missing gateId: ${rule.gateId}`);
  }

  if (rule.requiredEvidence.length === 0) {
    errors.push(`Rule ${rule.id} must require evidence`);
  }

  for (const evidenceId of rule.requiredEvidence) {
    requiredEvidenceIds.add(evidenceId);

    if (!evidenceIds.has(evidenceId)) {
      errors.push(`Rule ${rule.id} requires missing evidence: ${evidenceId}`);
    }
  }

  if (typeof rule.rule !== "function") {
    errors.push(`Rule ${rule.id} must define rule`);
  }

  if (!isConfidence(rule.confidence)) {
    errors.push(`Rule ${rule.id} confidence must be between 0 and 1`);
  }

  validatePosition(rule, evidenceIds, stageIds, gateIdsByStageId, errors);
}

function validatePosition(
  rule: PositionRule,
  evidenceIds: ReadonlySet<string>,
  stageIds: ReadonlySet<string>,
  gateIdsByStageId: ReadonlyMap<string, ReadonlySet<string>>,
  errors: string[],
): void {
  if (!rule.position.currentStageId || !stageIds.has(rule.position.currentStageId)) {
    errors.push(`Rule ${rule.id} position.currentStageId must exist`);
  }

  if (!rule.position.currentGateId || !gateExists(rule.position.currentStageId, rule.position.currentGateId, gateIdsByStageId)) {
    errors.push(`Rule ${rule.id} position.currentGateId must exist`);
  }

  if (!isConfidence(rule.position.confidence)) {
    errors.push(`Rule ${rule.id} position.confidence must be between 0 and 1`);
  }

  if (rule.position.reason.trim().length === 0) {
    errors.push(`Rule ${rule.id} position.reason must exist`);
  }

  for (const evidenceId of rule.position.missingEvidence) {
    if (!evidenceIds.has(evidenceId)) {
      errors.push(`Rule ${rule.id} position.missingEvidence references missing evidence: ${evidenceId}`);
    }
  }
}

function validateEvidence(evidence: PositionEvidenceDefinition, errors: string[]): void {
  if (evidence.title.trim().length === 0) {
    errors.push(`Position evidence ${evidence.evidenceId} must have title`);
  }

  if (evidence.description.trim().length === 0) {
    errors.push(`Position evidence ${evidence.evidenceId} must have description`);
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
