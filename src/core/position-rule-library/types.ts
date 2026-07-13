export type PositionEvidenceValue = number | boolean | string;

export type PositionEvidenceSnapshot = Record<string, PositionEvidenceValue | undefined>;

export interface PositionEvidenceDefinition {
  evidenceId: string;
  title: string;
  description: string;
}

export interface PositionResult {
  currentStageId: string;
  currentGateId: string;
  confidence: number;
  reason: string;
  missingEvidence: string[];
}

export interface PositionRule {
  id: string;
  stageId: string;
  gateId: string;
  requiredEvidence: string[];
  rule: (evidence: PositionEvidenceSnapshot) => boolean;
  confidence: number;
  position: PositionResult;
}

export interface PositionRuleLibrary {
  evidence: readonly PositionEvidenceDefinition[];
  rules: readonly PositionRule[];
}

export interface PositionRuleLibraryValidation {
  ok: boolean;
  errors: string[];
}
