export interface StageRoute {
  id: string;
  domain: string;
  resultCandidateId: string;
  verificationTemplateId: string;
  title: string;
  description: string;
  stages: StageDefinition[];
}

export interface StageDefinition {
  stageId: string;
  name: string;
  order: number;
  purpose: string;
  evidenceGoal: string;
  gates: StageGate[];
}

export interface StageGate {
  gateId: string;
  name: string;
  evidence: string;
  required: boolean;
}

export interface StageLibraryValidation {
  ok: boolean;
  errors: string[];
}
