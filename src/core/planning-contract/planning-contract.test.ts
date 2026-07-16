import { describe, expect, test } from "vitest";

import { PLANNING_STATUS_VALUES } from "../planning-knowledge-library";
import {
  PLANNING_PATCH_PERMISSIONS,
  PERSISTED_ENTITY_FIELDS,
  validatePlanningPatch,
  validatePublicViewState,
  type AIGeneration,
  type Goal,
  type GoalAnalysisCandidate,
  type Milestone,
  type PlanningCommand,
  type PlanningEvent,
  type PlanningViewState,
  type PositioningSession,
  type Quest,
  type Roadmap,
  type RoadmapVersion,
  type Stage,
  type Step,
  type TodayActionLink,
  type UserCorrection,
} from ".";

const now = "2026-07-13T12:00:00.000Z";
const base = {
  schemaVersion: "1.0.0",
  entityVersion: 1,
  createdAt: now,
  updatedAt: now,
};

const candidate: GoalAnalysisCandidate = {
  responsibility: "goal_analysis",
  originalText: "上架 RMP Life OS",
  normalizedText: "在 180 天内上架 RMP Life OS",
  successDefinition: "应用通过审核并可公开下载",
  domain: "product_delivery",
  pathType: "hybrid",
  confidence: 0.9,
  warnings: [],
  stages: [1, 2, 3].map((order) => ({
    id: `stage-${order}`,
    title: `阶段 ${order}`,
    summary: `阶段 ${order} 摘要`,
    stateBefore: `阶段 ${order} 前`,
    stateAfter: `阶段 ${order} 后`,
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
    summary: `用户摘要 ${order}`,
    sourceStageIds: [`stage-${order}`],
    order,
  })),
};

describe("Planning Contract", () => {
  test("exports lifecycle statuses from the Knowledge Library", () => {
    expect(PLANNING_STATUS_VALUES.goal).toEqual([
      "draft",
      "analyzing",
      "ready_for_positioning",
      "active",
      "paused",
      "completed",
    ]);
    expect(PLANNING_STATUS_VALUES.ai_generation).toContain("stale");
  });

  test("defines every persisted entity with shared identity and version fields", () => {
    expect(PERSISTED_ENTITY_FIELDS).toEqual([
      "id",
      "schemaVersion",
      "entityVersion",
      "createdAt",
      "updatedAt",
    ]);
  });

  test("supports the complete persisted entity surface", () => {
    const goal = {
      id: "goal-1",
      ...base,
      originalText: "上架 RMP Life OS",
      normalizedText: "在 180 天内上架 RMP Life OS",
      successDefinition: "应用可公开下载",
      deadline: "2027-01-09",
      optionalContext: "本地优先",
      status: "active",
      activeRoadmapVersionId: "roadmap-version-1",
    } satisfies Goal;
    const roadmapVersion = {
      id: "roadmap-version-1",
      ...base,
      goalId: goal.id,
      roadmapId: "roadmap-1",
      parentVersionId: null,
      changeReason: "initial",
      creationSource: "ai",
      confirmedAt: now,
      isActive: true,
      snapshot: {},
    } satisfies RoadmapVersion;
    const roadmap = {
      id: "roadmap-1",
      ...base,
      goalId: goal.id,
      versionId: roadmapVersion.id,
      pathType: "hybrid",
      status: "active",
      confidence: 0.9,
      warnings: [],
      tracks: [],
      loop: null,
      activeStageId: "stage-1",
    } satisfies Roadmap;
    const stage = {
      id: "stage-1",
      ...base,
      roadmapId: roadmap.id,
      title: "验证核心流程",
      summary: "完成核心流程验证",
      stateBefore: "流程未闭环",
      stateAfter: "流程闭环",
      goalContribution: "降低上架风险",
      entryEvidence: ["已有可运行版本"],
      completionEvidence: ["核心流程验收记录"],
      dependencyIds: [],
      parallelStageIds: [],
      status: "current",
      order: 1,
    } satisfies Stage;
    const quest = {
      id: "quest-1",
      ...base,
      goalId: goal.id,
      roadmapVersionId: roadmapVersion.id,
      stageId: stage.id,
      title: "完成核心流程验收",
      objective: "让核心流程达到可测试状态",
      whyNow: "这是上架前的当前瓶颈",
      estimatedEffort: "3-5 天",
      completionCriteria: ["验收用例通过"],
      status: "active",
      generationId: "generation-quest-1",
    } satisfies Quest;
    const milestone = {
      id: "milestone-1",
      ...base,
      questId: quest.id,
      title: "跨领域失败用例齐备",
      objective: "覆盖关键失败路径",
      completionEvidence: ["20 条失败案例"],
      dependencyIds: [],
      status: "active",
      order: 1,
      generationId: "generation-milestone-1",
    } satisfies Milestone;
    const step = {
      id: "step-1",
      ...base,
      milestoneId: milestone.id,
      title: "收集 20 条跨领域失败案例",
      instruction: "按领域记录输入与失败原因",
      completionCriterion: "案例数量达到 20 且领域不少于 4 个",
      estimatedMinutes: 45,
      order: 1,
      status: "today",
      isRecommended: true,
      generationId: "generation-step-1",
    } satisfies Step;
    const positioning = {
      id: "positioning-1",
      ...base,
      goalId: goal.id,
      roadmapVersionId: roadmapVersion.id,
      primarySelectionStageId: stage.id,
      answers: [],
      currentQuestionIndex: 0,
      completedStageIds: [],
      currentStageId: stage.id,
      upcomingStageIds: ["stage-2", "stage-3"],
      confidence: 0.9,
      followUpReason: null,
      status: "resolved",
    } satisfies PositioningSession;
    const generation = {
      id: "generation-quest-1",
      ...base,
      goalId: goal.id,
      targetId: stage.id,
      responsibility: "current_quest",
      requestFingerprint: "fingerprint-1",
      outputSchemaVersion: "1.0.0",
      model: "model-id",
      promptVersion: "quest.v1",
      providerRequestId: null,
      rawResponse: null,
      parsedCandidate: null,
      validationResult: null,
      retryCount: 0,
      startedAt: null,
      completedAt: null,
      latencyMs: null,
      status: "queued",
    } satisfies AIGeneration;
    const correction = {
      id: "correction-1",
      ...base,
      goalId: goal.id,
      targetType: "stage",
      targetId: stage.id,
      originalValue: "旧阶段",
      proposedValue: "新阶段",
      reason: "用户纠正",
      resultingVersionId: null,
      status: "proposed",
    } satisfies UserCorrection;
    const event = {
      id: "event-1",
      ...base,
      aggregateId: goal.id,
      aggregateVersion: 2,
      commandId: "command-1",
      actor: "user",
      eventType: "positioning_resolved",
      entityType: "positioning_session",
      entityId: positioning.id,
      fromStatus: "collecting",
      toStatus: "resolved",
      payload: {},
      occurredAt: now,
    } satisfies PlanningEvent;
    const todayLink = {
      id: "today-link-1",
      ...base,
      stepId: step.id,
      taskItemId: "task-item-1",
      linkedAt: now,
      unlinkedAt: null,
    } satisfies TodayActionLink;

    expect([
      goal,
      roadmapVersion,
      roadmap,
      stage,
      quest,
      milestone,
      step,
      positioning,
      generation,
      correction,
      event,
      todayLink,
    ].every((entity) => entity.entityVersion === 1)).toBe(true);
  });

  test("defines optimistic-concurrency command envelopes", () => {
    const command = {
      commandId: "command-1",
      aggregateId: "goal-1",
      expectedAggregateVersion: 4,
      actor: "user",
      occurredAt: now,
      type: "start_goal_analysis",
      payload: { generationId: "generation-1", requestFingerprint: "fingerprint-1" },
    } satisfies PlanningCommand;

    expect(command.expectedAggregateVersion).toBe(4);
  });

  test("accepts a narrow goal-analysis candidate patch", () => {
    expect(
      validatePlanningPatch("goal_analysis", {
        candidate,
        generationId: "generation-1",
        requestFingerprint: "fingerprint-1",
      }),
    ).toEqual({ ok: true, errors: [] });
  });

  test.each(["currentStep", "history", "repositories", "swiftDataContext", "uiState"])(
    "rejects persistence or UI-owned patch field %s",
    (field) => {
      const result = validatePlanningPatch("goal_analysis", {
        candidate,
        generationId: "generation-1",
        requestFingerprint: "fingerprint-1",
        [field]: "forbidden",
      });

      expect(result.ok).toBe(false);
      expect(result.errors).toContain(`goal_analysis patch contains forbidden field: ${field}`);
    },
  );

  test("publishes explicit patch permissions for every AI responsibility", () => {
    expect(PLANNING_PATCH_PERMISSIONS).toEqual({
      goal_analysis: ["candidate", "generationId", "requestFingerprint"],
      positioning: ["candidate", "generationId", "requestFingerprint"],
      current_quest: ["candidate", "generationId", "requestFingerprint"],
      milestones: ["candidate", "generationId", "requestFingerprint"],
      steps: ["candidate", "generationId", "requestFingerprint"],
    });
  });

  test("accepts a public content view state", () => {
    const viewState = {
      status: "content",
      screen: "goal_understanding",
      aggregateVersion: 4,
      data: {
        originalGoal: "上架 RMP Life OS",
        normalizedGoal: "在 180 天内上架 RMP Life OS",
        successDefinition: "应用可公开下载",
        summaryPath: ["验证", "打磨", "上架"],
        warnings: [],
      },
      error: null,
    } satisfies PlanningViewState;

    expect(validatePublicViewState(viewState)).toEqual({ ok: true, errors: [] });
  });

  test.each(["rawResponse", "model", "promptVersion", "providerRequestId"])(
    "rejects AI diagnostic field %s from public view state",
    (field) => {
      const result = validatePublicViewState({
        status: "content",
        screen: "goal_understanding",
        aggregateVersion: 4,
        data: { [field]: "private" },
        error: null,
      });

      expect(result.ok).toBe(false);
      expect(result.errors).toContain(`public view state contains AI diagnostic field: ${field}`);
    },
  );
});
