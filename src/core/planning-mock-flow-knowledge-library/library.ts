import {
  PLANNING_MOCK_FLOW_ROUTES,
  type PlanningMockFlowFacts,
  type PlanningMockFlowKnowledgeLibrary,
  type PlanningMockFlowRoute,
  type PlanningMockFlowRouteRule,
  type PlanningMockGenerationKind,
  type PlanningMockGenerationRule,
  type PlanningMockFlowStatus,
} from "./types";

function deepFreeze<T>(value: T): T {
  if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
    for (const nestedValue of Object.values(value as Record<string, unknown>)) {
      deepFreeze(nestedValue);
    }
    Object.freeze(value);
  }
  return value;
}

export { PLANNING_MOCK_FLOW_ROUTES } from "./types";

export const PLANNING_MOCK_FLOW_STATUSES = deepFreeze([
  "idle",
  "loading",
  "content",
  "empty",
  "failed",
  "retrying",
  "stale",
] as const satisfies readonly PlanningMockFlowStatus[]);

export const PLANNING_MOCK_FLOW_KNOWLEDGE = deepFreeze({
  routes: [
    {
      route: "goal_input",
      coreQuestion: "你现在最想完成什么目标？",
      requires: [],
      forward: ["goal_understanding"],
      back: null,
      backVersionPolicy: "preserve",
    },
    {
      route: "goal_understanding",
      coreQuestion: "我这样理解你的目标，对吗？",
      requires: ["goal_exists", "goal_understanding_available"],
      forward: ["stage_selection"],
      back: "goal_input",
      backVersionPolicy: "preserve",
    },
    {
      route: "stage_selection",
      coreQuestion: "你现在最接近哪个成长阶段？",
      requires: ["goal_understanding_confirmed", "stage_skeleton_confirmed"],
      forward: ["position_follow_up", "quest_generation"],
      back: "goal_understanding",
      backVersionPolicy: "preserve",
    },
    {
      route: "position_follow_up",
      coreQuestion: "再确认一个问题，帮助我定位你的起点。",
      requires: ["stage_selected", "positioning_requires_more_evidence"],
      forward: ["position_follow_up", "quest_generation"],
      back: "stage_selection",
      backVersionPolicy: "preserve",
    },
    {
      route: "quest_generation",
      coreQuestion: "正在为你生成当前唯一关卡。",
      requires: ["position_confirmed", "current_quest_requested"],
      forward: ["current_quest"],
      back: "stage_selection",
      backVersionPolicy: "preserve",
    },
    {
      route: "current_quest",
      coreQuestion: "这是你现在要完成的唯一关卡。",
      requires: ["position_confirmed", "exactly_one_current_quest"],
      forward: ["milestones"],
      back: "stage_selection",
      backVersionPolicy: "preserve",
    },
    {
      route: "milestones",
      coreQuestion: "完成这一关，需要达成哪些通关目标？",
      requires: ["exactly_one_current_quest", "current_quest_entered"],
      forward: ["steps"],
      back: "current_quest",
      backVersionPolicy: "preserve",
    },
    {
      route: "steps",
      coreQuestion: "这个通关目标下一步怎么做？",
      requires: ["current_quest_milestones_confirmed", "one_milestone_opened"],
      forward: ["today_action"],
      back: "milestones",
      backVersionPolicy: "preserve",
    },
    {
      route: "today_action",
      coreQuestion: "把哪个关键步骤加入今日行动？",
      requires: ["opened_milestone_steps_confirmed", "one_step_selected"],
      forward: [],
      back: "steps",
      backVersionPolicy: "preserve",
    },
  ],
  statuses: PLANNING_MOCK_FLOW_STATUSES,
  generation: [
    {
      kind: "initial",
      allowedEntities: ["goal", "roadmap", "stage"],
      scope: "goal_only",
    },
    {
      kind: "positioning",
      allowedEntities: ["positioning_session"],
      scope: "selected_stage_only",
    },
    {
      kind: "current_quest",
      allowedEntities: ["quest"],
      scope: "exactly_one_current_quest",
    },
    {
      kind: "milestones",
      allowedEntities: ["milestone"],
      scope: "current_quest_only",
    },
    {
      kind: "steps",
      allowedEntities: ["step"],
      scope: "opened_milestone_only",
    },
    {
      kind: "today_link",
      allowedEntities: ["today_action_link"],
      scope: "selected_step_only",
    },
  ],
  limits: {
    minimumStageCount: 3,
    maximumStageCount: 8,
    maximumPositionFollowUps: 3,
    questTransitionMinimumMilliseconds: 3000,
  },
  prohibitions: [
    "future_quest_generation",
    "eager_milestone_generation",
    "eager_step_generation",
    "aggregate_version_decrement_on_back",
    "engine",
    "ui_layout",
    "fixture_business_copy",
    "model_invocation",
    "clock",
    "persistence",
    "network",
  ],
} as const satisfies PlanningMockFlowKnowledgeLibrary);

export function flowRule(route: PlanningMockFlowRoute): PlanningMockFlowRouteRule {
  const rule = PLANNING_MOCK_FLOW_KNOWLEDGE.routes.find((candidate) => candidate.route === route);
  if (!rule) {
    throw new Error(`Unknown Planning Mock Flow route: ${route}`);
  }
  return rule;
}

export function canNavigate(from: PlanningMockFlowRoute, to: PlanningMockFlowRoute): boolean {
  return flowRule(from).forward.some((route) => route === to);
}

export function generationRule(kind: PlanningMockGenerationKind): PlanningMockGenerationRule {
  const rule = PLANNING_MOCK_FLOW_KNOWLEDGE.generation.find(
    (candidate) => candidate.kind === kind,
  );
  if (!rule) {
    throw new Error(`Unknown Planning Mock Flow generation kind: ${kind}`);
  }
  return rule;
}

export function deriveResumeRoute(facts: PlanningMockFlowFacts): PlanningMockFlowRoute {
  if (!facts.hasGoal || !facts.hasGoalUnderstanding) {
    return "goal_input";
  }

  if (!facts.goalUnderstandingConfirmed || !facts.hasStageSkeleton) {
    return "goal_understanding";
  }

  if (!facts.selectedStageId) {
    return "stage_selection";
  }

  if (facts.positioningStatus === "awaiting_follow_up") {
    return "position_follow_up";
  }

  if (facts.positioningStatus !== "confirmed") {
    return "stage_selection";
  }

  if (
    facts.questGenerationStatus !== "confirmed" ||
    !facts.hasCurrentQuest
  ) {
    return "quest_generation";
  }

  if (!facts.hasMilestones) {
    return "current_quest";
  }

  if (!facts.openedMilestoneId || !facts.hasOpenedMilestoneSteps) {
    return "milestones";
  }

  if (!facts.hasTodayActionLink) {
    return "steps";
  }

  return "today_action";
}
