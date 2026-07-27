export type PlanningEntityKind =
  | "goal"
  | "roadmap"
  | "stage"
  | "quest"
  | "milestone"
  | "step"
  | "positioning_session"
  | "ai_generation";

export type PlanningPathType =
  | "linear"
  | "parallel"
  | "iterative"
  | "exploratory"
  | "maintenance"
  | "hybrid";

export interface PlanningStatusTransition {
  from: string;
  to: string;
}

export interface PlanningEntityLifecycle {
  statuses: string[];
  initialStatuses: string[];
  terminalStatuses: string[];
  transitions: PlanningStatusTransition[];
}

export interface PlanningGenerationRules {
  initialStageCount: { min: number; max: number };
  summaryNodeCount: { min: number; max: number };
  milestoneCount: { min: number; max: number };
  positioningFollowUpCount: { min: number; max: number };
  initialGeneratesFutureQuests: boolean;
  questGenerationRequiresResolvedPosition: boolean;
  milestoneGenerationRequiresActiveQuest: boolean;
  stepGenerationRequiresOpenedMilestone: boolean;
}

export interface PlanningEvidenceRules {
  stageCompletionRequiresEvidence: boolean;
  milestoneCompletionRequiresEvidence: boolean;
  stepCompletionRequiresEvidence: boolean;
  uiCheckmarkCanCompleteDomainEntity: boolean;
}

export interface PlanningKnowledgeLibrary {
  hierarchy: string[];
  pathTypes: string[];
  lifecycles: Record<PlanningEntityKind, PlanningEntityLifecycle>;
  generation: PlanningGenerationRules;
  evidence: PlanningEvidenceRules;
}

export interface PlanningKnowledgeLibraryValidation {
  ok: boolean;
  errors: string[];
}
