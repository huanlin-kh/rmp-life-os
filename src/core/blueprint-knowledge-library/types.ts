export type BlueprintSuggestedActionType =
  | "research"
  | "contact"
  | "create"
  | "practice"
  | "record"
  | "submit"
  | "review";

export interface BlueprintKnowledge {
  id: string;
  domain: string;
  resultCandidateId: string;
  verificationTemplateId: string;
  stageId: string;
  gateId: string;
  currentPositionId: string;
  title: string;
  description: string;
  keySteps: BlueprintStep[];
}

export interface BlueprintStep {
  stepId: string;
  title: string;
  description: string;
  order: number;
  successCriteria: string;
  expectedEvidence: string;
  suggestedActionType: BlueprintSuggestedActionType;
}

export type BlueprintKeyStep = BlueprintStep;

export interface BlueprintKnowledgeLibraryValidation {
  ok: boolean;
  errors: string[];
}
