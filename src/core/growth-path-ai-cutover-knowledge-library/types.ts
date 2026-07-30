export type GrowthPathAICutoverResponsibility =
  | "goal_analysis"
  | "positioning"
  | "quest"
  | "milestones"
  | "steps"
  | "dynamic_replanning";

export type GrowthPathAICutoverOwner = "growth_path_ai" | "frozen_mock";

export type GrowthPathAICutoverKnowledge = {
  version: "growth-path-ai-cutover-knowledge.v1";
  responsibilities: Array<{
    responsibility: GrowthPathAICutoverResponsibility;
    owner: GrowthPathAICutoverOwner;
  }>;
  runtime: {
    orchestrationEntry: string;
    canonicalCommitBoundary: string;
    persistenceBoundary: string;
    commitMode: string;
  };
  requiredAuditFields: string[];
  noWriteOutcomes: string[];
  frozenSourceScope: string[];
};
