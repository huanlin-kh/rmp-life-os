import { describe, expect, test } from "vitest";

import type {
  GoalAnalysisCandidate,
  MilestoneCandidate,
  PlanningAggregate,
  PlanningCommand,
  PositioningCandidate,
  QuestCandidate,
  StepCandidate,
} from "../planning-contract";
import {
  transitionPlanningAggregate,
  type PlanningTransitionFailure,
  type PlanningTransitionSuccess,
} from ".";

const now = "2026-07-13T12:00:00.000Z";

describe("Planning State Machine", () => {
  test("rejects stale aggregate versions without mutation", () => {
    const aggregate = createDraftAggregate();
    const before = structuredClone(aggregate);
    const result = transitionPlanningAggregate(
      aggregate,
      command("start_goal_analysis", 0, {
        generationId: "generation-analysis",
        requestFingerprint: "fingerprint-analysis",
      }),
    );

    expect(result).toEqual(expect.objectContaining({
      ok: false,
      code: "STALE_AGGREGATE_VERSION",
    }));
    expect(result.aggregate).toEqual(before);
    expect(aggregate).toEqual(before);
  });

  test("rejects duplicate command ids without appending an event", () => {
    const aggregate = createDraftAggregate();
    aggregate.processedCommandIds = ["command-duplicate"];
    const result = transitionPlanningAggregate(
      aggregate,
      {
        ...command("start_goal_analysis", aggregate.aggregateVersion, {
          generationId: "generation-analysis",
          requestFingerprint: "fingerprint-analysis",
        }),
        commandId: "command-duplicate",
      },
    );

    expect(result).toEqual(expect.objectContaining({ ok: false, code: "DUPLICATE_COMMAND" }));
    expect(result.aggregate.events).toHaveLength(aggregate.events.length);
  });

  test("creates only a draft Goal from create_goal", () => {
    const result = mustTransition(
      null,
      command("create_goal", 0, {
        goalId: "goal-1",
        originalText: "上架 RMP Life OS",
        deadline: "2027-01-09",
        optionalContext: "本地优先",
      }),
    );

    expect(result.aggregate.goal.status).toBe("draft");
    expect(result.aggregate.roadmaps).toEqual([]);
    expect(result.aggregate.stages).toEqual([]);
    expect(result.events).toHaveLength(1);
    expect(result.aggregate.aggregateVersion).toBe(1);
  });

  test("accepts analysis only after it is requested and creates a Stage skeleton", () => {
    let aggregate = createDraftAggregate();
    aggregate = mustTransition(
      aggregate,
      command("start_goal_analysis", aggregate.aggregateVersion, {
        generationId: "generation-analysis",
        requestFingerprint: "fingerprint-analysis",
      }),
    ).aggregate;

    expect(aggregate.goal.status).toBe("analyzing");
    expect(aggregate.aiGenerations[0]).toEqual(expect.objectContaining({
      id: "generation-analysis",
      status: "queued",
      responsibility: "goal_analysis",
    }));

    aggregate = mustTransition(
      aggregate,
      command("accept_goal_analysis_candidate", aggregate.aggregateVersion, {
        generationId: "generation-analysis",
        requestFingerprint: "fingerprint-analysis",
        candidate: goalAnalysisCandidate(),
      }),
    ).aggregate;

    expect(aggregate.goal.status).toBe("ready_for_positioning");
    expect(aggregate.roadmaps).toHaveLength(1);
    expect(aggregate.roadmaps[0].status).toBe("ready");
    expect(aggregate.stages).toHaveLength(3);
    expect(aggregate.stages.every(({ status }) => status === "upcoming")).toBe(true);
    expect(aggregate.quests).toEqual([]);
    expect(aggregate.milestones).toEqual([]);
    expect(aggregate.steps).toEqual([]);
  });

  test("resolves positioning atomically and sets exactly one current Stage", () => {
    let aggregate = analyzedAggregate();
    aggregate = mustTransition(
      aggregate,
      command("start_positioning", aggregate.aggregateVersion, { sessionId: "positioning-1" }),
    ).aggregate;
    aggregate = mustTransition(
      aggregate,
      command("record_positioning_selection", aggregate.aggregateVersion, {
        sessionId: "positioning-1",
        stageId: "stage-2",
      }),
    ).aggregate;
    aggregate = mustTransition(
      aggregate,
      command("resolve_positioning", aggregate.aggregateVersion, {
        sessionId: "positioning-1",
        candidate: positioningCandidate(),
      }),
    ).aggregate;

    expect(aggregate.goal.status).toBe("active");
    expect(aggregate.roadmaps[0]).toEqual(expect.objectContaining({
      status: "active",
      activeStageId: "stage-2",
    }));
    expect(aggregate.stages.map(({ status }) => status)).toEqual([
      "completed",
      "current",
      "upcoming",
    ]);
    expect(aggregate.positioningSessions[0].status).toBe("resolved");
  });

  test("caps positioning follow-up answers at three", () => {
    let aggregate = analyzedAggregate();
    aggregate = mustTransition(
      aggregate,
      command("start_positioning", aggregate.aggregateVersion, { sessionId: "positioning-1" }),
    ).aggregate;

    for (let index = 1; index <= 3; index += 1) {
      aggregate = mustTransition(
        aggregate,
        command("record_positioning_answer", aggregate.aggregateVersion, {
          sessionId: "positioning-1",
          answer: {
            questionId: `question-${index}`,
            optionId: `option-${index}`,
            evidence: `证据 ${index}`,
            answeredAt: now,
          },
        }),
      ).aggregate;
    }

    const result = transitionPlanningAggregate(
      aggregate,
      command("record_positioning_answer", aggregate.aggregateVersion, {
        sessionId: "positioning-1",
        answer: {
          questionId: "question-4",
          optionId: "option-4",
          evidence: "证据 4",
          answeredAt: now,
        },
      }),
    );

    expect(result).toEqual(expect.objectContaining({ ok: false, code: "FOLLOW_UP_LIMIT_REACHED" }));
    expect(result.aggregate.positioningSessions[0].answers).toHaveLength(3);
  });

  test("generates exactly one current Quest after resolved positioning", () => {
    let aggregate = positionedAggregate();
    aggregate = mustTransition(
      aggregate,
      command("request_current_quest", aggregate.aggregateVersion, {
        generationId: "generation-quest",
        requestFingerprint: "fingerprint-quest",
      }),
    ).aggregate;

    expect(aggregate.quests).toHaveLength(1);
    expect(aggregate.quests[0].status).toBe("generating");

    aggregate = mustTransition(
      aggregate,
      command("accept_current_quest_candidate", aggregate.aggregateVersion, {
        generationId: "generation-quest",
        requestFingerprint: "fingerprint-quest",
        candidate: questCandidate(),
      }),
    ).aggregate;

    expect(aggregate.quests).toHaveLength(1);
    expect(aggregate.quests[0]).toEqual(expect.objectContaining({
      status: "ready",
      title: "完成核心流程验收",
    }));

    const secondRequest = transitionPlanningAggregate(
      aggregate,
      command("request_current_quest", aggregate.aggregateVersion, {
        generationId: "generation-quest-2",
        requestFingerprint: "fingerprint-quest-2",
      }),
    );
    expect(secondRequest).toEqual(expect.objectContaining({ ok: false, code: "CURRENT_QUEST_EXISTS" }));
  });

  test("rejects stale candidate fingerprints", () => {
    let aggregate = positionedAggregate();
    aggregate = mustTransition(
      aggregate,
      command("request_current_quest", aggregate.aggregateVersion, {
        generationId: "generation-quest",
        requestFingerprint: "fingerprint-current",
      }),
    ).aggregate;

    const result = transitionPlanningAggregate(
      aggregate,
      command("accept_current_quest_candidate", aggregate.aggregateVersion, {
        generationId: "generation-quest",
        requestFingerprint: "fingerprint-stale",
        candidate: questCandidate(),
      }),
    );

    expect(result).toEqual(expect.objectContaining({ ok: false, code: "STALE_GENERATION" }));
    expect(result.aggregate.quests[0].status).toBe("generating");
  });

  test("lazily creates Milestones and Steps only for the active parent", () => {
    let aggregate = activeQuestAggregate();
    aggregate = mustTransition(
      aggregate,
      command("request_milestones", aggregate.aggregateVersion, {
        generationId: "generation-milestones",
        requestFingerprint: "fingerprint-milestones",
        questId: "quest:generation-quest",
      }),
    ).aggregate;
    aggregate = mustTransition(
      aggregate,
      command("accept_milestone_candidate", aggregate.aggregateVersion, {
        generationId: "generation-milestones",
        requestFingerprint: "fingerprint-milestones",
        questId: "quest:generation-quest",
        candidate: milestoneCandidate(),
      }),
    ).aggregate;

    expect(aggregate.milestones.map(({ status }) => status)).toEqual(["ready", "locked", "locked"]);
    expect(aggregate.steps).toEqual([]);

    aggregate = mustTransition(
      aggregate,
      command("activate_milestone", aggregate.aggregateVersion, { milestoneId: "milestone-1" }),
    ).aggregate;
    aggregate = mustTransition(
      aggregate,
      command("request_steps", aggregate.aggregateVersion, {
        generationId: "generation-steps",
        requestFingerprint: "fingerprint-steps",
        milestoneId: "milestone-1",
      }),
    ).aggregate;
    aggregate = mustTransition(
      aggregate,
      command("accept_step_candidate", aggregate.aggregateVersion, {
        generationId: "generation-steps",
        requestFingerprint: "fingerprint-steps",
        milestoneId: "milestone-1",
        candidate: stepCandidate(),
      }),
    ).aggregate;

    expect(aggregate.steps).toHaveLength(2);
    expect(aggregate.steps.every(({ milestoneId }) => milestoneId === "milestone-1")).toBe(true);
    expect(aggregate.milestones.filter(({ id }) => id !== "milestone-1").every(({ id }) =>
      aggregate.steps.every(({ milestoneId }) => milestoneId !== id),
    )).toBe(true);
  });

  test("links a Step to Today without copying Step content", () => {
    let aggregate = stepsAggregate();
    aggregate = mustTransition(
      aggregate,
      command("link_today_action", aggregate.aggregateVersion, {
        linkId: "today-link-1",
        stepId: "step-1",
        taskItemId: "task-item-1",
      }),
    ).aggregate;

    expect(aggregate.steps.find(({ id }) => id === "step-1")?.status).toBe("today");
    expect(aggregate.todayActionLinks).toEqual([
      expect.objectContaining({ id: "today-link-1", stepId: "step-1", taskItemId: "task-item-1" }),
    ]);
    expect(aggregate.todayActionLinks[0]).not.toHaveProperty("title");
    expect(aggregate.todayActionLinks[0]).not.toHaveProperty("instruction");
  });

  test("completes domain entities only through verified Evidence", () => {
    let aggregate = stepsAggregate();
    const direct = transitionPlanningAggregate(
      aggregate,
      { ...command("pause_goal", aggregate.aggregateVersion, {}), type: "complete_step", payload: { stepId: "step-1" } } as unknown as PlanningCommand,
    );
    expect(direct).toEqual(expect.objectContaining({ ok: false, code: "INVALID_COMMAND" }));

    aggregate.steps[0].status = "in_progress";
    aggregate = mustTransition(
      aggregate,
      command("record_verified_completion", aggregate.aggregateVersion, {
        entityType: "step",
        entityId: "step-1",
        evidenceId: "evidence-1",
      }),
    ).aggregate;
    expect(aggregate.steps[0].status).toBe("completed");
    expect(aggregate.events.at(-1)?.payload).toEqual({ evidenceId: "evidence-1" });
  });

  test("supports only legal generation lifecycle transitions", () => {
    let aggregate = createDraftAggregate();
    aggregate = mustTransition(
      aggregate,
      command("start_goal_analysis", aggregate.aggregateVersion, {
        generationId: "generation-analysis",
        requestFingerprint: "fingerprint-analysis",
      }),
    ).aggregate;
    aggregate = mustTransition(
      aggregate,
      command("transition_generation", aggregate.aggregateVersion, {
        generationId: "generation-analysis",
        toStatus: "running",
      }),
    ).aggregate;
    aggregate = mustTransition(
      aggregate,
      command("transition_generation", aggregate.aggregateVersion, {
        generationId: "generation-analysis",
        toStatus: "invalid",
      }),
    ).aggregate;
    aggregate = mustTransition(
      aggregate,
      command("transition_generation", aggregate.aggregateVersion, {
        generationId: "generation-analysis",
        toStatus: "retrying",
      }),
    ).aggregate;
    expect(aggregate.aiGenerations[0].retryCount).toBe(1);

    const illegal = transitionPlanningAggregate(
      aggregate,
      command("transition_generation", aggregate.aggregateVersion, {
        generationId: "generation-analysis",
        toStatus: "succeeded",
      }),
    );
    expect(illegal).toEqual(expect.objectContaining({ ok: false, code: "INVALID_STATUS_TRANSITION" }));
  });

  test("pause and resume append one event and preserve serializability", () => {
    let aggregate = positionedAggregate();
    const paused = mustTransition(
      aggregate,
      command("pause_goal", aggregate.aggregateVersion, {}),
    );
    expect(paused.aggregate.goal.status).toBe("paused");
    expect(paused.events).toHaveLength(1);

    aggregate = mustTransition(
      paused.aggregate,
      command("resume_goal", paused.aggregate.aggregateVersion, {}),
    ).aggregate;
    expect(aggregate.goal.status).toBe("active");
    expect(JSON.parse(JSON.stringify(aggregate))).toEqual(aggregate);
  });
});

function command<T extends PlanningCommand["type"]>(
  type: T,
  expectedAggregateVersion: number,
  payload: Extract<PlanningCommand, { type: T }>["payload"],
): Extract<PlanningCommand, { type: T }> {
  return {
    commandId: `command-${type}-${expectedAggregateVersion}`,
    aggregateId: "goal-1",
    expectedAggregateVersion,
    actor: "user",
    occurredAt: now,
    type,
    payload,
  } as Extract<PlanningCommand, { type: T }>;
}

function mustTransition(
  aggregate: PlanningAggregate | null,
  planningCommand: PlanningCommand,
): PlanningTransitionSuccess {
  const result = transitionPlanningAggregate(aggregate, planningCommand);
  if (!result.ok) {
    throw new Error(`${(result as PlanningTransitionFailure).code}: ${(result as PlanningTransitionFailure).message}`);
  }
  return result;
}

function createDraftAggregate(): PlanningAggregate {
  return mustTransition(
    null,
    command("create_goal", 0, {
      goalId: "goal-1",
      originalText: "上架 RMP Life OS",
      deadline: "2027-01-09",
      optionalContext: "本地优先",
    }),
  ).aggregate;
}

function analyzedAggregate(): PlanningAggregate {
  let aggregate = createDraftAggregate();
  aggregate = mustTransition(
    aggregate,
    command("start_goal_analysis", aggregate.aggregateVersion, {
      generationId: "generation-analysis",
      requestFingerprint: "fingerprint-analysis",
    }),
  ).aggregate;
  return mustTransition(
    aggregate,
    command("accept_goal_analysis_candidate", aggregate.aggregateVersion, {
      generationId: "generation-analysis",
      requestFingerprint: "fingerprint-analysis",
      candidate: goalAnalysisCandidate(),
    }),
  ).aggregate;
}

function positionedAggregate(): PlanningAggregate {
  let aggregate = analyzedAggregate();
  aggregate = mustTransition(
    aggregate,
    command("start_positioning", aggregate.aggregateVersion, { sessionId: "positioning-1" }),
  ).aggregate;
  return mustTransition(
    aggregate,
    command("resolve_positioning", aggregate.aggregateVersion, {
      sessionId: "positioning-1",
      candidate: positioningCandidate(),
    }),
  ).aggregate;
}

function activeQuestAggregate(): PlanningAggregate {
  let aggregate = positionedAggregate();
  aggregate = mustTransition(
    aggregate,
    command("request_current_quest", aggregate.aggregateVersion, {
      generationId: "generation-quest",
      requestFingerprint: "fingerprint-quest",
    }),
  ).aggregate;
  aggregate = mustTransition(
    aggregate,
    command("accept_current_quest_candidate", aggregate.aggregateVersion, {
      generationId: "generation-quest",
      requestFingerprint: "fingerprint-quest",
      candidate: questCandidate(),
    }),
  ).aggregate;
  return mustTransition(
    aggregate,
    command("activate_quest", aggregate.aggregateVersion, { questId: "quest:generation-quest" }),
  ).aggregate;
}

function stepsAggregate(): PlanningAggregate {
  let aggregate = activeQuestAggregate();
  aggregate = mustTransition(
    aggregate,
    command("request_milestones", aggregate.aggregateVersion, {
      generationId: "generation-milestones",
      requestFingerprint: "fingerprint-milestones",
      questId: "quest:generation-quest",
    }),
  ).aggregate;
  aggregate = mustTransition(
    aggregate,
    command("accept_milestone_candidate", aggregate.aggregateVersion, {
      generationId: "generation-milestones",
      requestFingerprint: "fingerprint-milestones",
      questId: "quest:generation-quest",
      candidate: milestoneCandidate(),
    }),
  ).aggregate;
  aggregate = mustTransition(
    aggregate,
    command("activate_milestone", aggregate.aggregateVersion, { milestoneId: "milestone-1" }),
  ).aggregate;
  aggregate = mustTransition(
    aggregate,
    command("request_steps", aggregate.aggregateVersion, {
      generationId: "generation-steps",
      requestFingerprint: "fingerprint-steps",
      milestoneId: "milestone-1",
    }),
  ).aggregate;
  return mustTransition(
    aggregate,
    command("accept_step_candidate", aggregate.aggregateVersion, {
      generationId: "generation-steps",
      requestFingerprint: "fingerprint-steps",
      milestoneId: "milestone-1",
      candidate: stepCandidate(),
    }),
  ).aggregate;
}

function goalAnalysisCandidate(): GoalAnalysisCandidate {
  return {
    responsibility: "goal_analysis",
    originalText: "上架 RMP Life OS",
    normalizedText: "在 180 天内上架 RMP Life OS",
    successDefinition: "应用通过审核并可下载",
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

function positioningCandidate(): PositioningCandidate {
  return {
    responsibility: "positioning",
    completedStageIds: ["stage-1"],
    currentStageId: "stage-2",
    upcomingStageIds: ["stage-3"],
    confidence: 0.9,
    followUpReason: null,
    questions: [],
  };
}

function questCandidate(): QuestCandidate {
  return {
    responsibility: "current_quest",
    quest: {
      title: "完成核心流程验收",
      objective: "让核心流程达到可验收状态",
      whyNow: "这是当前瓶颈",
      estimatedEffort: "3 天",
      completionCriteria: ["验收用例通过"],
    },
  };
}

function milestoneCandidate(): MilestoneCandidate {
  return {
    responsibility: "milestones",
    milestones: [1, 2, 3].map((order) => ({
      id: `milestone-${order}`,
      title: `里程碑 ${order}`,
      objective: `结果 ${order}`,
      completionEvidence: [`证据 ${order}`],
      dependencyIds: order === 1 ? [] : [`milestone-${order - 1}`],
      order,
    })),
  };
}

function stepCandidate(): StepCandidate {
  return {
    responsibility: "steps",
    steps: [1, 2].map((order) => ({
      id: `step-${order}`,
      title: `步骤 ${order}`,
      instruction: `执行 ${order}`,
      completionCriterion: `完成 ${order}`,
      estimatedMinutes: 15,
      order,
      isRecommended: order === 1,
    })),
  };
}
