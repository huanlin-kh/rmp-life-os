export const PLANNING_MOCK_FLOW_ROUTES = Object.freeze([
  "goal_input",
  "goal_understanding",
  "stage_selection",
  "position_follow_up",
  "quest_generation",
  "current_quest",
  "milestones",
  "steps",
  "today_action",
] as const);

export type PlanningMockFlowRoute = (typeof PLANNING_MOCK_FLOW_ROUTES)[number];

export type PlanningMockFlowStatus =
  | "idle"
  | "loading"
  | "content"
  | "empty"
  | "failed"
  | "retrying"
  | "stale";

export type PlanningMockGenerationKind =
  | "initial"
  | "positioning"
  | "current_quest"
  | "milestones"
  | "steps"
  | "today_link";

export type PlanningMockEntityKind =
  | "goal"
  | "roadmap"
  | "stage"
  | "positioning_session"
  | "quest"
  | "milestone"
  | "step"
  | "today_action_link";

export type PlanningMockGenerationScope =
  | "goal_only"
  | "selected_stage_only"
  | "exactly_one_current_quest"
  | "current_quest_only"
  | "opened_milestone_only"
  | "selected_step_only";

export interface PlanningMockFlowRouteRule {
  readonly route: PlanningMockFlowRoute;
  readonly coreQuestion: string;
  readonly requires: readonly string[];
  readonly forward: readonly PlanningMockFlowRoute[];
  readonly back: PlanningMockFlowRoute | null;
  readonly backVersionPolicy: "preserve" | "decrement";
}

export interface PlanningMockGenerationRule {
  readonly kind: PlanningMockGenerationKind;
  readonly allowedEntities: readonly PlanningMockEntityKind[];
  readonly scope: PlanningMockGenerationScope;
}

export interface PlanningMockFlowKnowledgeLibrary {
  readonly routes: readonly PlanningMockFlowRouteRule[];
  readonly statuses: readonly PlanningMockFlowStatus[];
  readonly generation: readonly PlanningMockGenerationRule[];
  readonly limits: {
    readonly minimumStageCount: number;
    readonly maximumStageCount: number;
    readonly maximumPositionFollowUps: number;
    readonly questTransitionMinimumMilliseconds: number;
  };
  readonly prohibitions: readonly string[];
}

export interface PlanningMockFlowKnowledgeValidation {
  readonly ok: boolean;
  readonly errors: readonly string[];
}

export interface PlanningMockFlowFacts {
  readonly hasGoal?: boolean;
  readonly hasGoalUnderstanding?: boolean;
  readonly goalUnderstandingConfirmed?: boolean;
  readonly hasStageSkeleton?: boolean;
  readonly selectedStageId?: string | null;
  readonly positioningStatus?: "not_started" | "awaiting_follow_up" | "confirmed";
  readonly questGenerationStatus?: "not_requested" | "running" | "failed" | "confirmed";
  readonly hasCurrentQuest?: boolean;
  readonly hasMilestones?: boolean;
  readonly openedMilestoneId?: string | null;
  readonly hasOpenedMilestoneSteps?: boolean;
  readonly hasTodayActionLink?: boolean;
}
