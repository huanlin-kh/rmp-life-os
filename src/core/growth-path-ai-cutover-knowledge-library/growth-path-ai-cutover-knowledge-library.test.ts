import { describe, expect, test } from "vitest";

import {
  GROWTH_PATH_AI_CUTOVER_KNOWLEDGE,
  validateGrowthPathAICutoverKnowledge,
} from "./index";

describe("Growth Path AI cutover knowledge library", () => {
  test("replaces only goal_analysis and delegates every later responsibility", () => {
    expect(GROWTH_PATH_AI_CUTOVER_KNOWLEDGE.responsibilities).toEqual([
      { responsibility: "goal_analysis", owner: "growth_path_ai" },
      { responsibility: "positioning", owner: "frozen_mock" },
      { responsibility: "quest", owner: "frozen_mock" },
      { responsibility: "milestones", owner: "frozen_mock" },
      { responsibility: "steps", owner: "frozen_mock" },
      { responsibility: "dynamic_replanning", owner: "frozen_mock" },
    ]);
  });

  test("keeps Coordinator as the unique entry and reducer as the atomic commit boundary", () => {
    expect(GROWTH_PATH_AI_CUTOVER_KNOWLEDGE.runtime).toMatchObject({
      orchestrationEntry: "PlanningCoordinator",
      canonicalCommitBoundary: "PlanningMockDomainReducer",
      persistenceBoundary: "PlanningRepository",
      commitMode: "candidate_and_audit_atomic",
    });
  });

  test("requires a complete internal generation audit", () => {
    expect(GROWTH_PATH_AI_CUTOVER_KNOWLEDGE.requiredAuditFields).toEqual([
      "generationId", "requestFingerprint", "knowledgeVersion", "promptVersion",
      "outputSchemaVersion", "modelIdentifier", "providerRequestId", "startedAt",
      "completedAt", "latencyMilliseconds", "rawResponse", "validation",
    ]);
  });

  test("maps every validation or concurrency failure to no canonical write", () => {
    expect(GROWTH_PATH_AI_CUTOVER_KNOWLEDGE.noWriteOutcomes).toEqual([
      "provider_failure", "cancelled", "invalid_schema", "illegal_patch",
      "stale_generation_id", "stale_request_fingerprint", "audit_incomplete",
    ]);
  });

  test("allows exactly the five reviewed frozen source files", () => {
    expect(GROWTH_PATH_AI_CUTOVER_KNOWLEDGE.frozenSourceScope).toEqual([
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift",
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockAdapter.swift",
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift",
      "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift",
    ]);
  });

  test("validates the canonical knowledge and rejects weakened variants", () => {
    expect(validateGrowthPathAICutoverKnowledge(GROWTH_PATH_AI_CUTOVER_KNOWLEDGE)).toEqual([]);
    const weakened = structuredClone(GROWTH_PATH_AI_CUTOVER_KNOWLEDGE);
    weakened.runtime.orchestrationEntry = "DirectViewCall";
    weakened.responsibilities[1].owner = "growth_path_ai";
    weakened.requiredAuditFields = weakened.requiredAuditFields.filter((field) => field !== "rawResponse");
    expect(validateGrowthPathAICutoverKnowledge(weakened)).toEqual([
      "runtime.orchestrationEntry must remain PlanningCoordinator",
      "only goal_analysis may be owned by growth_path_ai",
      "requiredAuditFields must contain the canonical audit envelope",
    ]);
  });
});
