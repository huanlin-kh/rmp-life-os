/* eslint-disable @typescript-eslint/no-explicit-any -- mutation tests intentionally exercise untyped JSON candidates */

import { readFileSync } from "node:fs";

import { describe, expect, test } from "vitest";

import {
  compilePlanningMockFlowSchemas,
  validatePlanningMockFlowCommand,
  validatePlanningMockFlowViewState,
  validatePlanningMockScenario,
} from ".";

const validCommandBase = {
  schemaVersion: "1.0.0",
  commandId: "command-1",
  goalId: "goal-1",
  expectedAggregateVersion: 3,
  occurredAt: "2026-07-15T00:00:00Z",
};

describe("Planning Mock Flow Contract", () => {
  test("compiles every Draft 2020-12 schema", () => {
    expect(() => compilePlanningMockFlowSchemas()).not.toThrow();
  });

  test("accepts all eleven closed command variants", () => {
    const commands = [
      {
        ...validCommandBase,
        goalId: null,
        expectedAggregateVersion: null,
        type: "submit_goal",
        payload: { goal: "上架 RMP Life OS", deadline: "2027-01-11", optionalContext: null },
      },
      { ...validCommandBase, type: "confirm_goal_understanding", payload: {} },
      { ...validCommandBase, type: "reinterpret_goal", payload: {} },
      { ...validCommandBase, type: "select_stage", payload: { stageId: "stage-2" } },
      {
        ...validCommandBase,
        type: "answer_position_follow_up",
        payload: { questionId: "question-1", optionId: "option-2" },
      },
      { ...validCommandBase, type: "retry_active_request", payload: {} },
      { ...validCommandBase, type: "enter_current_quest", payload: { questId: "quest-1" } },
      { ...validCommandBase, type: "open_milestone", payload: { milestoneId: "milestone-1" } },
      { ...validCommandBase, type: "add_step_to_today", payload: { stepId: "step-1" } },
      { ...validCommandBase, type: "navigate_back", payload: {} },
      { ...validCommandBase, type: "resume", payload: { goalId: "goal-1" } },
    ];

    for (const command of commands) {
      expect(validatePlanningMockFlowCommand(command), command.type).toEqual({ ok: true, issues: [] });
    }
  });

  test("rejects empty IDs, unknown fields, and non-idempotent Today commands", () => {
    const emptyId = {
      ...validCommandBase,
      commandId: "",
      type: "open_milestone",
      payload: { milestoneId: "" },
    };
    const unknown = {
      ...validCommandBase,
      type: "navigate_back",
      payload: {},
      repositoryPath: "/tmp/planning",
    };
    const nonIdempotentToday = {
      ...validCommandBase,
      commandId: "",
      type: "add_step_to_today",
      payload: { stepId: "step-1", copiedTitle: "do work" },
    };

    expect(codes(validatePlanningMockFlowCommand(emptyId))).toContain("EMPTY_ID");
    expect(codes(validatePlanningMockFlowCommand(unknown))).toContain("SCHEMA_VALIDATION");
    expect(codes(validatePlanningMockFlowCommand(nonIdempotentToday))).toEqual(
      expect.arrayContaining(["EMPTY_ID", "IDEMPOTENCY_REQUIRED", "SCHEMA_VALIDATION"]),
    );
  });

  test("accepts route-specific public presentations", () => {
    for (const viewState of validViewStates()) {
      expect(validatePlanningMockFlowViewState(viewState), viewState.route).toEqual({
        ok: true,
        issues: [],
      });
    }
  });

  test("rejects route mismatch, public diagnostics, and absolute paths", () => {
    const mismatch = structuredClone(validViewStates()[0]);
    mismatch.presentation = validViewStates()[1].presentation;

    const diagnostics = structuredClone(validViewStates()[1]) as Record<string, unknown>;
    (diagnostics.presentation as Record<string, unknown>).rawResponse = "provider output";

    const pathLeak = structuredClone(validViewStates()[8]) as Record<string, unknown>;
    (pathLeak.presentation as Record<string, unknown>).storagePath = "/Users/me/Planning/v1";

    expect(codes(validatePlanningMockFlowViewState(mismatch))).toContain(
      "ROUTE_PRESENTATION_MISMATCH",
    );
    expect(codes(validatePlanningMockFlowViewState(diagnostics))).toContain("PUBLIC_DIAGNOSTIC");
    expect(codes(validatePlanningMockFlowViewState(pathLeak))).toContain("ABSOLUTE_PATH");
  });

  test("rejects missing or stale response fingerprints", () => {
    const missing = readHappyScenario();
    missing.exchanges[0].response.requestFingerprint = "";
    const stale = readHappyScenario();
    stale.exchanges[0].response.requestFingerprint = "fingerprint-stale";

    expect(codes(validatePlanningMockScenario(missing))).toContain("MISSING_FINGERPRINT");
    expect(codes(validatePlanningMockScenario(stale))).toContain("STALE_RESPONSE");
  });

  test("rejects Stage and Milestone counts outside their closed ranges", () => {
    const tooFewStages = readHappyScenario();
    const goalAnalysis = candidateFor(tooFewStages, "goal_analysis");
    goalAnalysis.stages = goalAnalysis.stages.slice(0, 2);

    const tooManyMilestones = readHappyScenario();
    const milestoneCandidate = candidateFor(tooManyMilestones, "milestones");
    milestoneCandidate.milestones.push(
      ...Array.from({ length: 4 }, (_, index) => ({
        id: `extra-${index}`,
        title: `Extra ${index}`,
        objective: "Observable outcome",
        completionEvidence: ["Evidence"],
        dependencyIds: [],
        order: 4 + index,
      })),
    );

    expect(codes(validatePlanningMockScenario(tooFewStages))).toContain("STAGE_COUNT");
    expect(codes(validatePlanningMockScenario(tooManyMilestones))).toContain("MILESTONE_COUNT");
  });

  test("rejects two current Quest responses and skipped positioning", () => {
    const duplicateQuest = readHappyScenario();
    const questExchange = duplicateQuest.exchanges.find(
      ({ request }: any) => request.responsibility === "current_quest",
    );
    if (!questExchange) throw new Error("missing current Quest exchange");
    duplicateQuest.exchanges.push(structuredClone(questExchange));

    const skippedPositioning = readHappyScenario();
    skippedPositioning.exchanges = skippedPositioning.exchanges.filter(
      ({ request }: any) => request.responsibility !== "positioning",
    );

    expect(codes(validatePlanningMockScenario(duplicateQuest))).toContain("CURRENT_QUEST_COUNT");
    expect(codes(validatePlanningMockScenario(skippedPositioning))).toContain(
      "PROGRESSIVE_GENERATION",
    );
  });

  test("rejects Steps spanning more than the requested Milestone", () => {
    const scenario = readHappyScenario();
    const steps = candidateFor(scenario, "steps");
    steps.steps[1].milestoneId = "milestone-2";

    expect(codes(validatePlanningMockScenario(scenario))).toContain("STEP_SCOPE");
  });
});

function validViewStates(): Array<Record<string, any>> {
  const base = {
    schemaVersion: "1.0.0",
    status: "content",
    aggregateVersion: 3,
    error: null,
  };
  return [
    {
      ...base,
      aggregateVersion: null,
      route: "goal_input",
      presentation: {
        route: "goal_input",
        initialGoal: "",
        initialDeadline: "",
        optionalContext: null,
        canSubmit: false,
      },
    },
    {
      ...base,
      route: "goal_understanding",
      presentation: {
        route: "goal_understanding",
        originalGoal: "上架 RMP Life OS",
        normalizedGoal: "在 180 天内上架 RMP Life OS",
        successDefinition: "App Store 可下载",
        summaryPath: [{ id: "summary-1", title: "核心闭环", summary: "完成产品闭环" }],
        warnings: [],
      },
    },
    {
      ...base,
      route: "stage_selection",
      presentation: {
        route: "stage_selection",
        stages: [{ id: "stage-1", title: "核心开发", evidenceDescription: "核心功能正在开发" }],
        noneOptionLabel: "都不符合",
      },
    },
    {
      ...base,
      route: "position_follow_up",
      presentation: {
        route: "position_follow_up",
        questionId: "question-1",
        prompt: "核心流程目前到哪一步？",
        options: [{ id: "option-1", label: "核心流程已经跑通" }],
        questionNumber: 1,
        maximumQuestions: 3,
      },
    },
    {
      ...base,
      status: "loading",
      route: "quest_generation",
      presentation: {
        route: "quest_generation",
        title: "正在生成当前关卡",
        requestId: "request-quest",
        minimumDurationMilliseconds: 3000,
      },
    },
    {
      ...base,
      route: "current_quest",
      presentation: {
        route: "current_quest",
        quest: {
          id: "quest-1",
          title: "验证核心闭环",
          objective: "验证规划主链",
          whyNow: "这是上架前的关键风险",
          estimatedEffort: "7天",
          completionCriteria: ["主链可重复运行"],
        },
      },
    },
    {
      ...base,
      route: "milestones",
      presentation: {
        route: "milestones",
        questId: "quest-1",
        milestones: [
          {
            id: "milestone-1",
            title: "失败案例覆盖",
            objective: "覆盖关键失败分支",
            completionEvidence: ["20 条失败案例"],
          },
        ],
      },
    },
    {
      ...base,
      route: "steps",
      presentation: {
        route: "steps",
        milestoneId: "milestone-1",
        steps: [
          {
            id: "step-1",
            title: "收集20条跨领域失败案例",
            instruction: "建立案例表并逐条录入",
            completionCriterion: "案例达到20条",
            estimatedMinutes: 45,
            order: 1,
            isRecommended: true,
          },
        ],
      },
    },
    {
      ...base,
      route: "today_action",
      presentation: {
        route: "today_action",
        step: { id: "step-1", title: "收集20条跨领域失败案例" },
        link: { taskItemId: "mock-task-step-1", linkedAt: "2026-07-15T00:00:00Z" },
        canAdd: false,
      },
    },
  ];
}

function readHappyScenario(): any {
  const envelope = JSON.parse(
    readFileSync("mylifeos/mylifeos/Resources/PlanningMockFlow/happy-path.json", "utf8"),
  );
  return structuredClone(envelope.value);
}

function candidateFor(scenario: any, responsibility: string): any {
  const exchange = scenario.exchanges.find(
    ({ request }: any) => request.responsibility === responsibility,
  );
  if (!exchange) throw new Error(`missing ${responsibility} exchange`);
  return exchange.response.candidate;
}

function codes(result: { issues: ReadonlyArray<{ code: string }> }): string[] {
  return result.issues.map(({ code }) => code);
}
