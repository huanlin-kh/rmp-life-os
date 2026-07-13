import { describe, expect, test } from "vitest";

import {
  PLANNING_SCHEMAS,
  compilePlanningSchemas,
  validatePlanningSchema,
} from ".";

const validGoalAnalysis = {
  responsibility: "goal_analysis",
  originalText: "上架 RMP Life OS",
  normalizedText: "在 180 天内上架 RMP Life OS",
  successDefinition: "应用通过审核并可下载",
  domain: "product_delivery",
  pathType: "hybrid",
  confidence: 0.9,
  warnings: [],
  stages: [1, 2, 3].map((order) => ({
    id: `stage-${order}`,
    title: `阶段 ${order}`,
    summary: `阶段摘要 ${order}`,
    stateBefore: `阶段前 ${order}`,
    stateAfter: `阶段后 ${order}`,
    goalContribution: `贡献 ${order}`,
    entryEvidence: [`进入证据 ${order}`],
    completionEvidence: [`完成证据 ${order}`],
    dependencyIds: order === 1 ? [] : [`stage-${order - 1}`],
    parallelStageIds: [],
    order,
  })),
  summaryPath: [1, 2, 3].map((order) => ({
    id: `summary-${order}`,
    title: `摘要 ${order}`,
    summary: `摘要内容 ${order}`,
    sourceStageIds: [`stage-${order}`],
    order,
  })),
};

describe("Planning JSON Schemas", () => {
  test("registers unique Draft 2020-12 schema ids", () => {
    const ids = PLANNING_SCHEMAS.map((schema) => schema.$id);

    expect(new Set(ids).size).toBe(ids.length);
    expect(PLANNING_SCHEMAS.every((schema) => schema.$schema === "https://json-schema.org/draft/2020-12/schema")).toBe(true);
  });

  test("compiles every schema and resolves every reference", () => {
    expect(() => compilePlanningSchemas()).not.toThrow();
  });

  test("accepts a valid goal-analysis candidate", () => {
    expect(validatePlanningSchema("goal-analysis-candidate", validGoalAnalysis)).toEqual({
      valid: true,
      errors: [],
    });
  });

  test("rejects a candidate with a missing id", () => {
    const invalid = structuredClone(validGoalAnalysis);
    delete (invalid.stages[0] as Partial<(typeof invalid.stages)[number]>).id;

    expect(validatePlanningSchema("goal-analysis-candidate", invalid).valid).toBe(false);
  });

  test("rejects an unknown path type", () => {
    const invalid = { ...validGoalAnalysis, pathType: "waterfall" };

    expect(validatePlanningSchema("goal-analysis-candidate", invalid).valid).toBe(false);
  });

  test("rejects extra persistence-owned fields in AI candidates", () => {
    expect(
      validatePlanningSchema("goal-analysis-candidate", {
        ...validGoalAnalysis,
        status: "ready",
      }).valid,
    ).toBe(false);
  });

  test("rejects an invalid order type", () => {
    const invalid = structuredClone(validGoalAnalysis);
    invalid.stages[0].order = "first" as unknown as number;

    expect(validatePlanningSchema("goal-analysis-candidate", invalid).valid).toBe(false);
  });

  test("rejects unknown aggregate entity statuses", () => {
    const aggregate = makeMinimalAggregate();
    aggregate.goal.status = "unknown";

    expect(validatePlanningSchema("planning-aggregate", aggregate).valid).toBe(false);
  });

  test("rejects aggregate entities with missing versions", () => {
    const aggregate = makeMinimalAggregate();
    delete aggregate.goal.entityVersion;

    expect(validatePlanningSchema("planning-aggregate", aggregate).valid).toBe(false);
  });

  test.each(["rawResponse", "model", "promptVersion"])(
    "rejects diagnostic field %s in public view state",
    (field) => {
      const viewState = {
        status: "content",
        screen: "goal_understanding",
        aggregateVersion: 1,
        data: { normalizedGoal: "上架应用", [field]: "private" },
        error: null,
      };

      expect(validatePlanningSchema("planning-view-state", viewState).valid).toBe(false);
    },
  );
});

function makeMinimalAggregate(): {
  [key: string]: unknown;
  goal: Record<string, unknown> & { status: string; entityVersion?: number };
} {
  return {
    id: "goal-1",
    schemaVersion: "1.0.0",
    aggregateVersion: 1,
    goal: {
      id: "goal-1",
      schemaVersion: "1.0.0",
      entityVersion: 1,
      createdAt: "2026-07-13T12:00:00.000Z",
      updatedAt: "2026-07-13T12:00:00.000Z",
      originalText: "上架应用",
      normalizedText: "上架应用",
      successDefinition: "可下载",
      deadline: "2027-01-09",
      optionalContext: null,
      status: "draft",
      activeRoadmapVersionId: null,
    },
    roadmapVersions: [],
    roadmaps: [],
    stages: [],
    quests: [],
    milestones: [],
    steps: [],
    positioningSessions: [],
    aiGenerations: [],
    userCorrections: [],
    events: [],
    todayActionLinks: [],
    processedCommandIds: [],
  };
}
