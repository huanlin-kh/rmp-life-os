export type Domain = string;

export type ActionType = "research" | "contact" | "create" | "practice" | "record" | "submit" | "review";

export interface ActionKnowledge {
  id: string;
  domain: Domain;
  actionType: ActionType;
  title: string;
  description: string;
  durationMinutes: number;
  startCondition: string;
  successCriteria: string;
  expectedEvidence: string;
  fallbackStrategy: string;
  nextActionHint: string;
}

export interface ActionKnowledgeLibraryValidation {
  ok: boolean;
  errors: string[];
}
