import type {
  PLANNING_STATUS_VALUES,
  PlanningEntityKind,
  PlanningPathType,
} from "../planning-knowledge-library";

type StatusOf<K extends keyof typeof PLANNING_STATUS_VALUES> =
  (typeof PLANNING_STATUS_VALUES)[K][number];

export type GoalStatus = StatusOf<"goal">;
export type RoadmapStatus = StatusOf<"roadmap">;
export type StageStatus = StatusOf<"stage">;
export type QuestStatus = StatusOf<"quest">;
export type MilestoneStatus = StatusOf<"milestone">;
export type StepStatus = StatusOf<"step">;
export type PositioningSessionStatus = StatusOf<"positioning_session">;
export type AIGenerationStatus = StatusOf<"ai_generation">;

export interface PersistedEntity {
  id: string;
  schemaVersion: string;
  entityVersion: number;
  createdAt: string;
  updatedAt: string;
}

export interface Goal extends PersistedEntity {
  originalText: string;
  normalizedText: string;
  successDefinition: string;
  deadline: string;
  optionalContext: string | null;
  status: GoalStatus;
  activeRoadmapVersionId: string | null;
}

export interface RoadmapTrack {
  id: string;
  title: string;
  stageIds: string[];
}

export interface RoadmapLoop {
  fromStageId: string;
  toStageId: string;
  condition: string;
  maxIterations: number | null;
}

export interface Roadmap extends PersistedEntity {
  goalId: string;
  versionId: string;
  pathType: PlanningPathType;
  status: RoadmapStatus;
  confidence: number;
  warnings: string[];
  tracks: RoadmapTrack[];
  loop: RoadmapLoop | null;
  activeStageId: string | null;
}

export interface RoadmapVersion extends PersistedEntity {
  goalId: string;
  roadmapId: string;
  parentVersionId: string | null;
  changeReason: string;
  creationSource: "ai" | "user" | "migration" | "system";
  confirmedAt: string | null;
  isActive: boolean;
  snapshot: Record<string, unknown>;
}

export interface Stage extends PersistedEntity {
  roadmapId: string;
  title: string;
  summary: string;
  stateBefore: string;
  stateAfter: string;
  goalContribution: string;
  entryEvidence: string[];
  completionEvidence: string[];
  dependencyIds: string[];
  parallelStageIds: string[];
  status: StageStatus;
  order: number;
}

export interface Quest extends PersistedEntity {
  goalId: string;
  roadmapVersionId: string;
  stageId: string;
  title: string;
  objective: string;
  whyNow: string;
  estimatedEffort: string;
  completionCriteria: string[];
  status: QuestStatus;
  generationId: string;
}

export interface Milestone extends PersistedEntity {
  questId: string;
  title: string;
  objective: string;
  completionEvidence: string[];
  dependencyIds: string[];
  status: MilestoneStatus;
  order: number;
  generationId: string;
}

export interface Step extends PersistedEntity {
  milestoneId: string;
  title: string;
  instruction: string;
  completionCriterion: string;
  estimatedMinutes: number;
  order: number;
  status: StepStatus;
  isRecommended: boolean;
  generationId: string;
}

export interface PositioningAnswer {
  questionId: string;
  optionId: string;
  evidence: string;
  answeredAt: string;
}

export interface PositioningSession extends PersistedEntity {
  goalId: string;
  roadmapVersionId: string;
  primarySelectionStageId: string | null;
  answers: PositioningAnswer[];
  currentQuestionIndex: number;
  completedStageIds: string[];
  currentStageId: string | null;
  upcomingStageIds: string[];
  confidence: number | null;
  followUpReason: string | null;
  status: PositioningSessionStatus;
}

export type AIGenerationResponsibility =
  | "goal_analysis"
  | "positioning"
  | "current_quest"
  | "milestones"
  | "steps";

export interface AIGeneration extends PersistedEntity {
  goalId: string;
  targetId: string | null;
  responsibility: AIGenerationResponsibility;
  requestFingerprint: string;
  outputSchemaVersion: string;
  model: string;
  promptVersion: string;
  providerRequestId: string | null;
  rawResponse: string | null;
  parsedCandidate: unknown;
  validationResult: unknown;
  retryCount: number;
  startedAt: string | null;
  completedAt: string | null;
  latencyMs: number | null;
  status: AIGenerationStatus;
}

export interface UserCorrection extends PersistedEntity {
  goalId: string;
  targetType: PlanningEntityKind;
  targetId: string;
  originalValue: unknown;
  proposedValue: unknown;
  reason: string;
  resultingVersionId: string | null;
  status: "proposed" | "accepted" | "rejected";
}

export interface PlanningEvent extends PersistedEntity {
  aggregateId: string;
  aggregateVersion: number;
  commandId: string;
  actor: "user" | "system";
  eventType: string;
  entityType: PlanningEntityKind;
  entityId: string;
  fromStatus: string | null;
  toStatus: string | null;
  payload: Record<string, unknown>;
  occurredAt: string;
}

export interface TodayActionLink extends PersistedEntity {
  stepId: string;
  taskItemId: string;
  linkedAt: string;
  unlinkedAt: string | null;
}

export interface PlanningAggregate {
  id: string;
  schemaVersion: string;
  aggregateVersion: number;
  goal: Goal;
  roadmapVersions: RoadmapVersion[];
  roadmaps: Roadmap[];
  stages: Stage[];
  quests: Quest[];
  milestones: Milestone[];
  steps: Step[];
  positioningSessions: PositioningSession[];
  aiGenerations: AIGeneration[];
  userCorrections: UserCorrection[];
  events: PlanningEvent[];
  todayActionLinks: TodayActionLink[];
  processedCommandIds: string[];
}

export interface GoalAnalysisStageCandidate {
  id: string;
  title: string;
  summary: string;
  stateBefore: string;
  stateAfter: string;
  goalContribution: string;
  entryEvidence: string[];
  completionEvidence: string[];
  dependencyIds: string[];
  parallelStageIds: string[];
  order: number;
}

export interface SummaryPathNodeCandidate {
  id: string;
  title: string;
  summary: string;
  sourceStageIds: string[];
  order: number;
}

export interface GoalAnalysisCandidate {
  responsibility: "goal_analysis";
  originalText: string;
  normalizedText: string;
  successDefinition: string;
  domain: string;
  pathType: PlanningPathType;
  confidence: number;
  warnings: string[];
  stages: GoalAnalysisStageCandidate[];
  summaryPath: SummaryPathNodeCandidate[];
}

export interface PositioningQuestionCandidate {
  id: string;
  prompt: string;
  options: Array<{ id: string; label: string; evidence: string }>;
}

export interface PositioningCandidate {
  responsibility: "positioning";
  completedStageIds: string[];
  currentStageId: string;
  upcomingStageIds: string[];
  confidence: number;
  followUpReason: string | null;
  questions: PositioningQuestionCandidate[];
}

export interface QuestCandidate {
  responsibility: "current_quest";
  quest: Pick<Quest, "title" | "objective" | "whyNow" | "estimatedEffort" | "completionCriteria">;
}

export interface MilestoneCandidateItem {
  id: string;
  title: string;
  objective: string;
  completionEvidence: string[];
  dependencyIds: string[];
  order: number;
}

export interface MilestoneCandidate {
  responsibility: "milestones";
  milestones: MilestoneCandidateItem[];
}

export interface StepCandidateItem {
  id: string;
  title: string;
  instruction: string;
  completionCriterion: string;
  estimatedMinutes: number;
  order: number;
  isRecommended: boolean;
}

export interface StepCandidate {
  responsibility: "steps";
  steps: StepCandidateItem[];
}

export type PlanningAICandidate =
  | GoalAnalysisCandidate
  | PositioningCandidate
  | QuestCandidate
  | MilestoneCandidate
  | StepCandidate;

export interface PlanningCommandEnvelope<TType extends string, TPayload> {
  commandId: string;
  aggregateId: string;
  expectedAggregateVersion: number;
  actor: "user" | "system";
  occurredAt: string;
  type: TType;
  payload: TPayload;
}

export type PlanningCommand =
  | PlanningCommandEnvelope<"create_goal", { goalId: string; originalText: string; deadline: string; optionalContext: string | null }>
  | PlanningCommandEnvelope<"start_goal_analysis", { generationId: string; requestFingerprint: string }>
  | PlanningCommandEnvelope<"accept_goal_analysis_candidate", { generationId: string; requestFingerprint: string; candidate: GoalAnalysisCandidate }>
  | PlanningCommandEnvelope<"start_positioning", { sessionId: string }>
  | PlanningCommandEnvelope<"record_positioning_selection", { sessionId: string; stageId: string | null }>
  | PlanningCommandEnvelope<"record_positioning_answer", { sessionId: string; answer: PositioningAnswer }>
  | PlanningCommandEnvelope<"resolve_positioning", { sessionId: string; candidate: PositioningCandidate }>
  | PlanningCommandEnvelope<"request_current_quest", { generationId: string; requestFingerprint: string }>
  | PlanningCommandEnvelope<"accept_current_quest_candidate", { generationId: string; requestFingerprint: string; candidate: QuestCandidate }>
  | PlanningCommandEnvelope<"activate_quest", { questId: string }>
  | PlanningCommandEnvelope<"request_milestones", { generationId: string; requestFingerprint: string; questId: string }>
  | PlanningCommandEnvelope<"accept_milestone_candidate", { generationId: string; requestFingerprint: string; questId: string; candidate: MilestoneCandidate }>
  | PlanningCommandEnvelope<"activate_milestone", { milestoneId: string }>
  | PlanningCommandEnvelope<"request_steps", { generationId: string; requestFingerprint: string; milestoneId: string }>
  | PlanningCommandEnvelope<"accept_step_candidate", { generationId: string; requestFingerprint: string; milestoneId: string; candidate: StepCandidate }>
  | PlanningCommandEnvelope<"link_today_action", { linkId: string; stepId: string; taskItemId: string }>
  | PlanningCommandEnvelope<"record_verified_completion", { entityType: "step" | "milestone" | "quest" | "stage"; entityId: string; evidenceId: string }>
  | PlanningCommandEnvelope<"pause_goal", Record<string, never>>
  | PlanningCommandEnvelope<"resume_goal", Record<string, never>>
  | PlanningCommandEnvelope<"transition_generation", { generationId: string; toStatus: AIGenerationStatus }>;

export type PlanningViewStatus =
  | "idle"
  | "loading"
  | "content"
  | "empty"
  | "failed"
  | "retrying"
  | "stale";

export type PlanningScreen =
  | "goal_input"
  | "goal_understanding"
  | "stage_selection"
  | "position_follow_up"
  | "quest_generation"
  | "current_quest"
  | "milestones"
  | "steps"
  | "roadmap_overview";

export interface PlanningViewState {
  status: PlanningViewStatus;
  screen: PlanningScreen;
  aggregateVersion: number | null;
  data: Record<string, unknown> | null;
  error: { code: string; message: string; retryable: boolean } | null;
}

export interface PlanningValidationResult {
  ok: boolean;
  errors: string[];
}

export interface PlanningValidationIssue {
  code: string;
  path: string;
  message: string;
}

export interface PlanningBusinessValidationResult {
  ok: boolean;
  issues: PlanningValidationIssue[];
}
