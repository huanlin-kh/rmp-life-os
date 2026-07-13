export type Domain = string;

export type EvidenceType = "boolean" | "count" | "text" | "number";

export type DecisionLogic = "AND" | "OR";

export type RuleOperator = ">=" | ">" | "<" | "==" | "value";

export interface PositionKnowledge {
  id: string;
  domain: Domain;
  resultCandidateId: string;
  verificationTemplateId: string;
  stageId: string;
  gateId: string;
  requiredEvidence: EvidenceRequirement[];
  decisionRule: DecisionRule;
  output: PositionOutput;
}

export interface EvidenceRequirement {
  id: string;
  type: EvidenceType;
  title: string;
  description: string;
  required: boolean;
}

export interface DecisionRule {
  logic: DecisionLogic;
  minimumConfidence: number;
  conditions: RuleCondition[];
}

export interface RuleCondition {
  evidenceId: string;
  operator: RuleOperator;
  expected: unknown;
}

export interface PositionOutput {
  currentStageId: string;
  currentGateId: string;
  confidence: number;
  reasonTemplate: string;
  missingEvidence: string[];
}

export interface PositionKnowledgeLibraryValidation {
  ok: boolean;
  errors: string[];
}
