import type { GrowthPathAICutoverKnowledge } from "./types";

export const GROWTH_PATH_AI_CUTOVER_KNOWLEDGE: GrowthPathAICutoverKnowledge = {
  version: "growth-path-ai-cutover-knowledge.v1",
  responsibilities: [
    { responsibility: "goal_analysis", owner: "growth_path_ai" },
    { responsibility: "positioning", owner: "frozen_mock" },
    { responsibility: "quest", owner: "frozen_mock" },
    { responsibility: "milestones", owner: "frozen_mock" },
    { responsibility: "steps", owner: "frozen_mock" },
    { responsibility: "dynamic_replanning", owner: "frozen_mock" },
  ],
  runtime: {
    orchestrationEntry: "PlanningCoordinator",
    canonicalCommitBoundary: "PlanningMockDomainReducer",
    persistenceBoundary: "PlanningRepository",
    commitMode: "candidate_and_audit_atomic",
  },
  requiredAuditFields: [
    "generationId", "requestFingerprint", "knowledgeVersion", "promptVersion",
    "outputSchemaVersion", "modelIdentifier", "providerRequestId", "startedAt",
    "completedAt", "latencyMilliseconds", "rawResponse", "validation",
  ],
  noWriteOutcomes: [
    "provider_failure", "cancelled", "invalid_schema", "illegal_patch",
    "stale_generation_id", "stale_request_fingerprint", "audit_incomplete",
  ],
  frozenSourceScope: [
    "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift",
    "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockAdapter.swift",
    "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
    "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift",
    "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift",
  ],
};
