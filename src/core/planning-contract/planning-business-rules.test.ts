import { describe, expect, test } from "vitest";

import {
  validatePlanningAggregate,
  validatePlanningAICandidate,
  type GoalAnalysisCandidate,
  type PlanningAggregate,
} from ".";

describe("Planning Contract business rules", () => {
  test("accepts a valid active aggregate", () => {
    expect(validatePlanningAggregate(makeAggregate())).toEqual({ ok: true, issues: [] });
  });

  test("rejects duplicate IDs", () => {
    const aggregate = makeAggregate();
    aggregate.stages[1].id = aggregate.stages[0].id;

    expect(codes(validatePlanningAggregate(aggregate))).toContain("DUPLICATE_ID");
  });

  test("rejects dangling dependencies", () => {
    const aggregate = makeAggregate();
    aggregate.stages[1].dependencyIds = ["missing-stage"];

    expect(codes(validatePlanningAggregate(aggregate))).toContain("DANGLING_REFERENCE");
  });

  test("rejects dependency cycles", () => {
    const aggregate = makeAggregate();
    aggregate.stages[0].dependencyIds = ["stage-2"];
    aggregate.stages[1].dependencyIds = ["stage-1"];

    expect(codes(validatePlanningAggregate(aggregate))).toContain("DEPENDENCY_CYCLE");
  });

  test("rejects non-contiguous order", () => {
    const aggregate = makeAggregate();
    aggregate.stages[1].order = 3;

    expect(codes(validatePlanningAggregate(aggregate))).toContain("NON_CONTIGUOUS_ORDER");
  });

  test("rejects an active roadmap without exactly one current Stage", () => {
    const aggregate = makeAggregate();
    aggregate.stages[2].status = "current";

    expect(codes(validatePlanningAggregate(aggregate))).toContain("CURRENT_STAGE_COUNT");
  });

  test("rejects more than one current Quest", () => {
    const aggregate = makeAggregate();
    aggregate.quests.push({ ...aggregate.quests[0], id: "quest-2", status: "blocked" });

    expect(codes(validatePlanningAggregate(aggregate))).toContain("CURRENT_QUEST_COUNT");
  });

  test("rejects invalid Stage and Milestone cardinalities", () => {
    const aggregate = makeAggregate();
    aggregate.stages = aggregate.stages.slice(0, 2);
    aggregate.milestones = aggregate.milestones.slice(0, 2);

    const resultCodes = codes(validatePlanningAggregate(aggregate));
    expect(resultCodes).toContain("INVALID_STAGE_COUNT");
    expect(resultCodes).toContain("INVALID_MILESTONE_COUNT");
  });

  test("rejects multiple recommended Steps in one generated set", () => {
    const aggregate = makeAggregate();
    aggregate.steps[1].isRecommended = true;

    expect(codes(validatePlanningAggregate(aggregate))).toContain("RECOMMENDED_STEP_COUNT");
  });

  test("rejects low-confidence goal analysis without warnings", () => {
    const candidate = makeGoalAnalysisCandidate();
    candidate.confidence = 0.4;
    candidate.warnings = [];

    expect(codes(validatePlanningAICandidate(candidate))).toContain(
      "LOW_CONFIDENCE_WITHOUT_WARNING",
    );
  });

  test("rejects summary references to missing Stages", () => {
    const candidate = makeGoalAnalysisCandidate();
    candidate.summaryPath[0].sourceStageIds = ["missing-stage"];

    expect(codes(validatePlanningAICandidate(candidate))).toContain("DANGLING_REFERENCE");
  });

  test("rejects persistence-owned fields in AI candidates", () => {
    const candidate = { ...makeGoalAnalysisCandidate(), status: "ready" };

    expect(codes(validatePlanningAICandidate(candidate))).toContain(
      "PERSISTENCE_FIELD_IN_CANDIDATE",
    );
  });
});

function codes(result: { issues: Array<{ code: string }> }): string[] {
  return result.issues.map((issue) => issue.code);
}

function makeAggregate(): PlanningAggregate {
  const now = "2026-07-13T12:00:00.000Z";
  const base = { schemaVersion: "1.0.0", entityVersion: 1, createdAt: now, updatedAt: now };
  const stages: PlanningAggregate["stages"] = [
    {
      id: "stage-1", ...base, roadmapId: "roadmap-1", title: "阶段 1", summary: "摘要 1",
      stateBefore: "前 1", stateAfter: "后 1", goalContribution: "贡献 1",
      entryEvidence: ["进入 1"], completionEvidence: ["完成 1"], dependencyIds: [],
      parallelStageIds: [], status: "completed", order: 1,
    },
    {
      id: "stage-2", ...base, roadmapId: "roadmap-1", title: "阶段 2", summary: "摘要 2",
      stateBefore: "前 2", stateAfter: "后 2", goalContribution: "贡献 2",
      entryEvidence: ["进入 2"], completionEvidence: ["完成 2"], dependencyIds: ["stage-1"],
      parallelStageIds: [], status: "current", order: 2,
    },
    {
      id: "stage-3", ...base, roadmapId: "roadmap-1", title: "阶段 3", summary: "摘要 3",
      stateBefore: "前 3", stateAfter: "后 3", goalContribution: "贡献 3",
      entryEvidence: ["进入 3"], completionEvidence: ["完成 3"], dependencyIds: ["stage-2"],
      parallelStageIds: [], status: "upcoming", order: 3,
    },
  ];

  return {
    id: "goal-1",
    schemaVersion: "1.0.0",
    aggregateVersion: 8,
    goal: {
      id: "goal-1", ...base, originalText: "上架应用", normalizedText: "在 180 天内上架应用",
      successDefinition: "应用可下载", deadline: "2027-01-09", optionalContext: null,
      status: "active", activeRoadmapVersionId: "roadmap-version-1",
    },
    roadmapVersions: [{
      id: "roadmap-version-1", ...base, goalId: "goal-1", roadmapId: "roadmap-1",
      parentVersionId: null, changeReason: "initial", creationSource: "ai", confirmedAt: now,
      isActive: true, snapshot: {},
    }],
    roadmaps: [{
      id: "roadmap-1", ...base, goalId: "goal-1", versionId: "roadmap-version-1",
      pathType: "linear", status: "active", confidence: 0.9, warnings: [], tracks: [],
      loop: null, activeStageId: "stage-2",
    }],
    stages,
    quests: [{
      id: "quest-1", ...base, goalId: "goal-1", roadmapVersionId: "roadmap-version-1",
      stageId: "stage-2", title: "当前关卡", objective: "完成当前阶段", whyNow: "当前瓶颈",
      estimatedEffort: "3 天", completionCriteria: ["验收通过"], status: "active",
      generationId: "generation-quest",
    }],
    milestones: [1, 2, 3].map((order) => ({
      id: `milestone-${order}`, ...base, questId: "quest-1", title: `里程碑 ${order}`,
      objective: `结果 ${order}`, completionEvidence: [`证据 ${order}`],
      dependencyIds: order === 1 ? [] : [`milestone-${order - 1}`],
      status: order === 1 ? "active" as const : "locked" as const, order,
      generationId: "generation-milestones",
    })),
    steps: [1, 2].map((order) => ({
      id: `step-${order}`, ...base, milestoneId: "milestone-1", title: `步骤 ${order}`,
      instruction: `执行 ${order}`, completionCriterion: `完成 ${order}`, estimatedMinutes: 15,
      order, status: "pending" as const, isRecommended: order === 1,
      generationId: "generation-steps",
    })),
    positioningSessions: [{
      id: "positioning-1", ...base, goalId: "goal-1", roadmapVersionId: "roadmap-version-1",
      primarySelectionStageId: "stage-2", answers: [], currentQuestionIndex: 0,
      completedStageIds: ["stage-1"], currentStageId: "stage-2", upcomingStageIds: ["stage-3"],
      confidence: 0.9, followUpReason: null, status: "resolved",
    }],
    aiGenerations: [],
    userCorrections: [],
    events: [],
    todayActionLinks: [],
    processedCommandIds: [],
  };
}

function makeGoalAnalysisCandidate(): GoalAnalysisCandidate {
  return {
    responsibility: "goal_analysis",
    originalText: "上架应用",
    normalizedText: "在 180 天内上架应用",
    successDefinition: "应用可下载",
    domain: "product_delivery",
    pathType: "linear",
    confidence: 0.9,
    warnings: [],
    stages: [1, 2, 3].map((order) => ({
      id: `stage-${order}`, title: `阶段 ${order}`, summary: `摘要 ${order}`,
      stateBefore: `前 ${order}`, stateAfter: `后 ${order}`, goalContribution: `贡献 ${order}`,
      entryEvidence: [`进入 ${order}`], completionEvidence: [`完成 ${order}`],
      dependencyIds: order === 1 ? [] : [`stage-${order - 1}`], parallelStageIds: [], order,
    })),
    summaryPath: [1, 2, 3].map((order) => ({
      id: `summary-${order}`, title: `摘要 ${order}`, summary: `内容 ${order}`,
      sourceStageIds: [`stage-${order}`], order,
    })),
  };
}
