import type {
  PlanningMockFlowCommand,
  PlanningMockFlowRoute,
  PlanningMockResponsibility,
} from "./types";

export type PlanningMockFlowCommandType = PlanningMockFlowCommand["type"];

export const PLANNING_MOCK_COMMAND_ROUTE_PERMISSIONS: Readonly<
  Record<PlanningMockFlowCommandType, readonly PlanningMockFlowRoute[]>
> = Object.freeze({
  submit_goal: ["goal_input"],
  confirm_goal_understanding: ["goal_understanding"],
  reinterpret_goal: ["goal_understanding"],
  select_stage: ["stage_selection"],
  answer_position_follow_up: ["position_follow_up"],
  retry_active_request: [
    "goal_input",
    "goal_understanding",
    "stage_selection",
    "position_follow_up",
    "quest_generation",
    "current_quest",
    "milestones",
    "steps",
    "today_action",
  ],
  enter_current_quest: ["current_quest"],
  open_milestone: ["milestones"],
  add_step_to_today: ["steps", "today_action"],
  navigate_back: [
    "goal_understanding",
    "stage_selection",
    "position_follow_up",
    "quest_generation",
    "current_quest",
    "milestones",
    "steps",
    "today_action",
  ],
  resume: [
    "goal_input",
    "goal_understanding",
    "stage_selection",
    "position_follow_up",
    "quest_generation",
    "current_quest",
    "milestones",
    "steps",
    "today_action",
  ],
});

export const PLANNING_MOCK_RESPONSIBILITY_ORDER = Object.freeze([
  "goal_analysis",
  "positioning",
  "current_quest",
  "milestones",
  "steps",
] as const satisfies readonly PlanningMockResponsibility[]);
