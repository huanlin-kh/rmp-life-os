import type {
  PlanningEntityKind,
  PlanningKnowledgeLibrary,
  PlanningPathType,
} from "./types";

export const PLANNING_HIERARCHY = [
  "goal",
  "roadmap",
  "stage",
  "quest",
  "milestone",
  "step",
] as const;

export const PLANNING_PATH_TYPES = [
  "linear",
  "parallel",
  "iterative",
  "exploratory",
  "maintenance",
  "hybrid",
] as const satisfies readonly PlanningPathType[];

export const PLANNING_ENTITY_KINDS = [
  "goal",
  "roadmap",
  "stage",
  "quest",
  "milestone",
  "step",
  "positioning_session",
  "ai_generation",
] as const satisfies readonly PlanningEntityKind[];

export const PLANNING_KNOWLEDGE_LIBRARY: PlanningKnowledgeLibrary = {
  hierarchy: [...PLANNING_HIERARCHY],
  pathTypes: [...PLANNING_PATH_TYPES],
  lifecycles: {
    goal: {
      statuses: ["draft", "analyzing", "ready_for_positioning", "active", "paused", "completed"],
      initialStatuses: ["draft"],
      terminalStatuses: ["completed"],
      transitions: [
        { from: "draft", to: "analyzing" },
        { from: "analyzing", to: "ready_for_positioning" },
        { from: "analyzing", to: "draft" },
        { from: "ready_for_positioning", to: "active" },
        { from: "active", to: "paused" },
        { from: "paused", to: "active" },
        { from: "active", to: "completed" },
      ],
    },
    roadmap: {
      statuses: ["generating", "ready", "active", "replanning", "failed", "archived"],
      initialStatuses: ["generating"],
      terminalStatuses: ["failed", "archived"],
      transitions: [
        { from: "generating", to: "ready" },
        { from: "generating", to: "failed" },
        { from: "ready", to: "active" },
        { from: "ready", to: "failed" },
        { from: "active", to: "replanning" },
        { from: "replanning", to: "active" },
        { from: "replanning", to: "failed" },
        { from: "active", to: "archived" },
      ],
    },
    stage: {
      statuses: ["upcoming", "current", "completed", "skipped"],
      initialStatuses: ["upcoming"],
      terminalStatuses: ["completed", "skipped"],
      transitions: [
        { from: "upcoming", to: "current" },
        { from: "current", to: "completed" },
        { from: "upcoming", to: "skipped" },
        { from: "current", to: "skipped" },
      ],
    },
    quest: {
      statuses: ["generating", "ready", "active", "blocked", "completed", "replaced"],
      initialStatuses: ["generating"],
      terminalStatuses: ["completed", "replaced"],
      transitions: [
        { from: "generating", to: "ready" },
        { from: "ready", to: "active" },
        { from: "ready", to: "blocked" },
        { from: "active", to: "blocked" },
        { from: "blocked", to: "active" },
        { from: "active", to: "completed" },
        { from: "generating", to: "replaced" },
        { from: "ready", to: "replaced" },
        { from: "active", to: "replaced" },
        { from: "blocked", to: "replaced" },
      ],
    },
    milestone: {
      statuses: ["locked", "ready", "active", "completed", "skipped"],
      initialStatuses: ["locked"],
      terminalStatuses: ["completed", "skipped"],
      transitions: [
        { from: "locked", to: "ready" },
        { from: "ready", to: "active" },
        { from: "active", to: "completed" },
        { from: "ready", to: "skipped" },
        { from: "active", to: "skipped" },
      ],
    },
    step: {
      statuses: ["pending", "today", "in_progress", "completed", "blocked"],
      initialStatuses: ["pending"],
      terminalStatuses: ["completed"],
      transitions: [
        { from: "pending", to: "today" },
        { from: "today", to: "in_progress" },
        { from: "in_progress", to: "completed" },
        { from: "pending", to: "blocked" },
        { from: "today", to: "blocked" },
        { from: "in_progress", to: "blocked" },
        { from: "blocked", to: "pending" },
        { from: "today", to: "pending" },
      ],
    },
    positioning_session: {
      statuses: ["collecting", "needs_follow_up", "resolved", "failed", "cancelled"],
      initialStatuses: ["collecting"],
      terminalStatuses: ["resolved", "failed", "cancelled"],
      transitions: [
        { from: "collecting", to: "needs_follow_up" },
        { from: "collecting", to: "resolved" },
        { from: "needs_follow_up", to: "resolved" },
        { from: "collecting", to: "failed" },
        { from: "needs_follow_up", to: "failed" },
        { from: "collecting", to: "cancelled" },
        { from: "needs_follow_up", to: "cancelled" },
      ],
    },
    ai_generation: {
      statuses: ["queued", "running", "succeeded", "invalid", "retrying", "failed", "cancelled", "stale"],
      initialStatuses: ["queued"],
      terminalStatuses: ["succeeded", "failed", "cancelled", "stale"],
      transitions: [
        { from: "queued", to: "running" },
        { from: "running", to: "succeeded" },
        { from: "running", to: "invalid" },
        { from: "invalid", to: "retrying" },
        { from: "retrying", to: "running" },
        { from: "running", to: "failed" },
        { from: "retrying", to: "failed" },
        { from: "queued", to: "cancelled" },
        { from: "running", to: "cancelled" },
        { from: "retrying", to: "cancelled" },
        { from: "running", to: "stale" },
      ],
    },
  },
  generation: {
    initialStageCount: { min: 3, max: 8 },
    summaryNodeCount: { min: 3, max: 6 },
    milestoneCount: { min: 3, max: 6 },
    positioningFollowUpCount: { min: 1, max: 3 },
    initialGeneratesFutureQuests: false,
    questGenerationRequiresResolvedPosition: true,
    milestoneGenerationRequiresActiveQuest: true,
    stepGenerationRequiresOpenedMilestone: true,
  },
  evidence: {
    stageCompletionRequiresEvidence: true,
    milestoneCompletionRequiresEvidence: true,
    stepCompletionRequiresEvidence: true,
    uiCheckmarkCanCompleteDomainEntity: false,
  },
};

export function canTransition(
  entity: PlanningEntityKind,
  from: string,
  to: string,
): boolean {
  return PLANNING_KNOWLEDGE_LIBRARY.lifecycles[entity].transitions.some(
    (transition) => transition.from === from && transition.to === to,
  );
}
