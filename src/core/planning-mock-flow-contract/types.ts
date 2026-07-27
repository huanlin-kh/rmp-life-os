import type {
  PlanningMockFlowFacts,
  PlanningMockFlowRoute,
  PlanningMockFlowStatus,
} from "../planning-mock-flow-knowledge-library";

export type { PlanningMockFlowRoute, PlanningMockFlowStatus };

export type PlanningMockFlowErrorCode =
  | "EMPTY_RESULT"
  | "INVALID_CANDIDATE"
  | "TIMED_OUT"
  | "STALE_RESPONSE"
  | "SAVE_FAILED"
  | "NOT_FOUND";

export interface PlanningMockFlowError {
  readonly code: PlanningMockFlowErrorCode;
  readonly message: string;
  readonly retryable: boolean;
}

export interface PlanningMockFlowCommandEnvelope<TType extends string, TPayload> {
  readonly schemaVersion: "1.0.0";
  readonly commandId: string;
  readonly goalId: string | null;
  readonly expectedAggregateVersion: number | null;
  readonly occurredAt: string;
  readonly type: TType;
  readonly payload: TPayload;
}

export type PlanningMockFlowCommand =
  | PlanningMockFlowCommandEnvelope<
      "submit_goal",
      { goal: string; deadline: string; optionalContext: string | null }
    >
  | PlanningMockFlowCommandEnvelope<"confirm_goal_understanding", Record<string, never>>
  | PlanningMockFlowCommandEnvelope<"reinterpret_goal", Record<string, never>>
  | PlanningMockFlowCommandEnvelope<"select_stage", { stageId: string | null }>
  | PlanningMockFlowCommandEnvelope<
      "answer_position_follow_up",
      { questionId: string; optionId: string }
    >
  | PlanningMockFlowCommandEnvelope<"retry_active_request", Record<string, never>>
  | PlanningMockFlowCommandEnvelope<"enter_current_quest", { questId: string }>
  | PlanningMockFlowCommandEnvelope<"open_milestone", { milestoneId: string }>
  | PlanningMockFlowCommandEnvelope<"add_step_to_today", { stepId: string }>
  | PlanningMockFlowCommandEnvelope<"navigate_back", Record<string, never>>
  | PlanningMockFlowCommandEnvelope<"resume", { goalId: string | null }>;

export type PlanningMockResponsibility =
  | "goal_analysis"
  | "positioning"
  | "current_quest"
  | "milestones"
  | "steps";

export interface PlanningMockRequestMetadata {
  readonly requestId: string;
  readonly requestFingerprint: string;
  readonly responsibility: PlanningMockResponsibility;
  readonly goalId: string;
  readonly targetId: string | null;
  readonly issuedAt: string;
}

export interface PlanningMockFlowState {
  readonly schemaVersion: "1.0.0";
  readonly route: PlanningMockFlowRoute;
  readonly status: PlanningMockFlowStatus;
  readonly aggregateVersion: number | null;
  readonly presentationBackStack: readonly PlanningMockFlowRoute[];
  readonly activeRequest: PlanningMockRequestMetadata | null;
  readonly processedCommandIds: readonly string[];
  readonly facts: PlanningMockFlowFacts;
  readonly error: PlanningMockFlowError | null;
}

export type PlanningMockFlowEffect =
  | { readonly type: "create_goal"; readonly requestId: string }
  | {
      readonly type: "request_goal_analysis";
      readonly requestId: string;
      readonly requestFingerprint: string;
    }
  | { readonly type: "start_positioning"; readonly sessionId: string }
  | {
      readonly type: "request_position_resolution";
      readonly requestId: string;
      readonly sessionId: string;
    }
  | {
      readonly type: "request_current_quest";
      readonly requestId: string;
      readonly requestFingerprint: string;
    }
  | { readonly type: "wait_for_minimum_transition"; readonly milliseconds: 3000 }
  | { readonly type: "request_milestones"; readonly requestId: string; readonly questId: string }
  | { readonly type: "request_steps"; readonly requestId: string; readonly milestoneId: string }
  | {
      readonly type: "link_mock_today_action";
      readonly requestId: string;
      readonly stepId: string;
    }
  | { readonly type: "persist_confirmed_aggregate"; readonly expectedStoredVersion: number };

export interface PlanningMockFlowTransitionPlan {
  readonly accepted: boolean;
  readonly code: string;
  readonly state: PlanningMockFlowState;
  readonly effects: readonly PlanningMockFlowEffect[];
}

export interface GoalInputPresentation {
  readonly route: "goal_input";
  readonly initialGoal: string;
  readonly initialDeadline: string;
  readonly optionalContext: string | null;
  readonly canSubmit: boolean;
}

export interface GoalUnderstandingPresentation {
  readonly route: "goal_understanding";
  readonly originalGoal: string;
  readonly normalizedGoal: string;
  readonly successDefinition: string;
  readonly summaryPath: ReadonlyArray<{ id: string; title: string; summary: string }>;
  readonly warnings: readonly string[];
}

export interface StageSelectionPresentation {
  readonly route: "stage_selection";
  readonly stages: ReadonlyArray<{ id: string; title: string; evidenceDescription: string }>;
  readonly noneOptionLabel: string;
}

export interface PositionFollowUpPresentation {
  readonly route: "position_follow_up";
  readonly questionId: string;
  readonly prompt: string;
  readonly options: ReadonlyArray<{ id: string; label: string }>;
  readonly questionNumber: number;
  readonly maximumQuestions: 3;
}

export interface QuestGenerationPresentation {
  readonly route: "quest_generation";
  readonly title: string;
  readonly requestId: string;
  readonly minimumDurationMilliseconds: 3000;
}

export interface CurrentQuestPresentation {
  readonly route: "current_quest";
  readonly quest: {
    readonly id: string;
    readonly title: string;
    readonly objective: string;
    readonly whyNow: string;
    readonly estimatedEffort: string;
    readonly completionCriteria: readonly string[];
  };
}

export interface MilestonesPresentation {
  readonly route: "milestones";
  readonly questId: string;
  readonly milestones: ReadonlyArray<{
    id: string;
    title: string;
    objective: string;
    completionEvidence: readonly string[];
  }>;
}

export interface StepsPresentation {
  readonly route: "steps";
  readonly milestoneId: string;
  readonly steps: ReadonlyArray<{
    id: string;
    title: string;
    instruction: string;
    completionCriterion: string;
    estimatedMinutes: number;
    order: number;
    isRecommended: boolean;
  }>;
}

export interface TodayActionPresentation {
  readonly route: "today_action";
  readonly step: { readonly id: string; readonly title: string };
  readonly link: { readonly taskItemId: string; readonly linkedAt: string } | null;
  readonly canAdd: boolean;
}

export type PlanningMockFlowPresentation =
  | GoalInputPresentation
  | GoalUnderstandingPresentation
  | StageSelectionPresentation
  | PositionFollowUpPresentation
  | QuestGenerationPresentation
  | CurrentQuestPresentation
  | MilestonesPresentation
  | StepsPresentation
  | TodayActionPresentation;

export interface PlanningMockFlowViewState {
  readonly schemaVersion: "1.0.0";
  readonly route: PlanningMockFlowRoute;
  readonly status: PlanningMockFlowStatus;
  readonly aggregateVersion: number | null;
  readonly presentation: PlanningMockFlowPresentation;
  readonly error: PlanningMockFlowError | null;
}

export interface PlanningMockGoalAnalysisCandidate {
  readonly originalText: string;
  readonly normalizedText: string;
  readonly successDefinition: string;
  readonly domain: string;
  readonly pathType: "linear" | "parallel" | "iterative" | "exploratory" | "maintenance" | "hybrid";
  readonly confidence: number;
  readonly warnings: readonly string[];
  readonly stages: ReadonlyArray<{
    id: string;
    title: string;
    summary: string;
    stateBefore: string;
    stateAfter: string;
    goalContribution: string;
    entryEvidence: readonly string[];
    completionEvidence: readonly string[];
    dependencyIds: readonly string[];
    parallelStageIds: readonly string[];
    order: number;
  }>;
  readonly summaryPath: ReadonlyArray<{
    id: string;
    title: string;
    summary: string;
    sourceStageIds: readonly string[];
    order: number;
  }>;
}

export interface PlanningMockPositioningCandidate {
  readonly completedStageIds: readonly string[];
  readonly currentStageId: string;
  readonly upcomingStageIds: readonly string[];
  readonly confidence: number;
  readonly followUpReason: string | null;
  readonly questions: ReadonlyArray<{
    id: string;
    prompt: string;
    options: ReadonlyArray<{ id: string; label: string; evidence: string }>;
  }>;
}

export interface PlanningMockQuestCandidate {
  readonly quest: {
    readonly id: string;
    readonly stageId: string;
    readonly title: string;
    readonly objective: string;
    readonly whyNow: string;
    readonly estimatedEffort: string;
    readonly completionCriteria: readonly string[];
  };
}

export interface PlanningMockMilestoneCandidate {
  readonly milestones: ReadonlyArray<{
    id: string;
    questId: string;
    title: string;
    objective: string;
    completionEvidence: readonly string[];
    dependencyIds: readonly string[];
    order: number;
  }>;
}

export interface PlanningMockStepCandidate {
  readonly steps: ReadonlyArray<{
    id: string;
    milestoneId: string;
    title: string;
    instruction: string;
    completionCriterion: string;
    estimatedMinutes: number;
    order: number;
    isRecommended: boolean;
  }>;
}

export type PlanningMockCandidate =
  | PlanningMockGoalAnalysisCandidate
  | PlanningMockPositioningCandidate
  | PlanningMockQuestCandidate
  | PlanningMockMilestoneCandidate
  | PlanningMockStepCandidate;

export interface PlanningMockCandidateEnvelope {
  readonly requestId: string;
  readonly requestFingerprint: string;
  readonly responsibility: PlanningMockResponsibility;
  readonly candidate: PlanningMockCandidate;
}

export interface PlanningMockScenarioExchange {
  readonly request: PlanningMockRequestMetadata;
  readonly response: PlanningMockCandidateEnvelope;
}

export interface PlanningMockScenario {
  readonly scenarioId: string;
  readonly scenarioVersion: "1.0.0";
  readonly goalInput: {
    readonly goal: string;
    readonly deadline: string;
    readonly optionalContext: string | null;
  };
  readonly exchanges: readonly PlanningMockScenarioExchange[];
  readonly checkpoints: readonly PlanningMockFlowViewState[];
  readonly expectedTodayLink: {
    readonly stepId: string;
    readonly taskItemId: string;
  } | null;
  readonly resume: {
    readonly goalId: string;
    readonly aggregateVersion: number;
    readonly expectedRoute: PlanningMockFlowRoute;
  } | null;
}

export type PlanningMockValidationIssueCode =
  | "SCHEMA_VALIDATION"
  | "EMPTY_ID"
  | "MISSING_FINGERPRINT"
  | "ROUTE_PRESENTATION_MISMATCH"
  | "CURRENT_QUEST_COUNT"
  | "STAGE_COUNT"
  | "MILESTONE_COUNT"
  | "STEP_SCOPE"
  | "PUBLIC_DIAGNOSTIC"
  | "ABSOLUTE_PATH"
  | "PROGRESSIVE_GENERATION"
  | "STALE_RESPONSE"
  | "IDEMPOTENCY_REQUIRED";

export interface PlanningMockValidationIssue {
  readonly code: PlanningMockValidationIssueCode;
  readonly path: string;
  readonly message: string;
}

export interface PlanningMockValidationResult {
  readonly ok: boolean;
  readonly issues: readonly PlanningMockValidationIssue[];
}
