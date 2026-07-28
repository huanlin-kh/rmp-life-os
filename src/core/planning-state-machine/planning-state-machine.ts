import {
  validatePlanningAICandidate,
  validatePlanningCommand,
  type AIGeneration,
  type PersistedEntity,
  type PlanningAggregate,
  type PlanningCommand,
  type PlanningEvent,
} from "../planning-contract";
import { canTransition, type PlanningEntityKind } from "../planning-knowledge-library";
import type {
  PlanningTransitionFailure,
  PlanningTransitionResult,
} from "./types";

const SCHEMA_VERSION = "1.0.0";

export function transitionPlanningAggregate(
  current: PlanningAggregate | null,
  command: PlanningCommand,
): PlanningTransitionResult {
  const fallback = current ? structuredClone(current) : emptyAggregate(command);
  const commandValidation = validatePlanningCommand(command);
  if (!commandValidation.ok) return failure(fallback, "INVALID_COMMAND", "Command does not match the planning protocol");
  if (command.type === "create_goal") return createGoal(current, command);
  if (!current) return failure(fallback, "AGGREGATE_NOT_FOUND", "Planning aggregate does not exist");
  if (command.aggregateId !== current.id) return failure(fallback, "AGGREGATE_ID_MISMATCH", "Command targets another aggregate");
  if (command.expectedAggregateVersion !== current.aggregateVersion) {
    return failure(fallback, "STALE_AGGREGATE_VERSION", "Aggregate version is stale");
  }
  if (current.processedCommandIds.includes(command.commandId)) {
    return failure(fallback, "DUPLICATE_COMMAND", "Command was already processed");
  }

  const aggregate = structuredClone(current);
  try {
    const event = applyCommand(aggregate, command);
    aggregate.aggregateVersion += 1;
    aggregate.processedCommandIds.push(command.commandId);
    event.aggregateVersion = aggregate.aggregateVersion;
    aggregate.events.push(event);
    return { ok: true, aggregate, events: [event] };
  } catch (error) {
    if (error instanceof TransitionError) return failure(fallback, error.code, error.message);
    throw error;
  }
}

function createGoal(
  current: PlanningAggregate | null,
  command: Extract<PlanningCommand, { type: "create_goal" }>,
): PlanningTransitionResult {
  const fallback = current ? structuredClone(current) : emptyAggregate(command);
  if (current) return failure(fallback, "AGGREGATE_ALREADY_EXISTS", "Planning aggregate already exists");
  if (command.expectedAggregateVersion !== 0) {
    return failure(fallback, "STALE_AGGREGATE_VERSION", "A new aggregate must start at version zero");
  }
  const aggregate = emptyAggregate(command);
  aggregate.aggregateVersion = 1;
  aggregate.processedCommandIds.push(command.commandId);
  const event = makeEvent(command, aggregate.goal, null, "draft");
  event.aggregateVersion = 1;
  aggregate.events.push(event);
  return { ok: true, aggregate, events: [event] };
}

function applyCommand(aggregate: PlanningAggregate, command: Exclude<PlanningCommand, { type: "create_goal" }>): PlanningEvent {
  switch (command.type) {
    case "start_goal_analysis": {
      changeStatus("goal", aggregate.goal, "analyzing", command.occurredAt);
      aggregate.aiGenerations.push(generation(command, aggregate.goal.id, null, "goal_analysis"));
      return makeEvent(command, aggregate.goal, "draft", "analyzing");
    }
    case "accept_goal_analysis_candidate": {
      assertCandidate(command.payload.candidate);
      const generationRecord = matchingGeneration(aggregate, command.payload.generationId, command.payload.requestFingerprint, "goal_analysis");
      if (aggregate.goal.status !== "analyzing") invalidTransition("goal", aggregate.goal.status, "ready_for_positioning");
      const candidate = command.payload.candidate;
      const roadmapId = `roadmap:${generationRecord.id}`;
      const versionId = `roadmap-version:${generationRecord.id}`;
      aggregate.roadmapVersions.push(entity({
        id: versionId, goalId: aggregate.goal.id, roadmapId, parentVersionId: null,
        changeReason: "initial_goal_analysis", creationSource: "ai", confirmedAt: command.occurredAt,
        isActive: true, snapshot: candidate as unknown as Record<string, unknown>,
      }, command.occurredAt));
      aggregate.roadmaps.push(entity({
        id: roadmapId, goalId: aggregate.goal.id, versionId, pathType: candidate.pathType,
        status: "ready", confidence: candidate.confidence, warnings: candidate.warnings,
        tracks: [], loop: null, activeStageId: null,
      }, command.occurredAt));
      aggregate.stages.push(...candidate.stages.map((item) => entity({
        ...item, roadmapId, status: "upcoming" as const,
      }, command.occurredAt)));
      aggregate.goal.normalizedText = candidate.normalizedText;
      aggregate.goal.successDefinition = candidate.successDefinition;
      aggregate.goal.activeRoadmapVersionId = versionId;
      changeStatus("goal", aggregate.goal, "ready_for_positioning", command.occurredAt);
      acceptGeneration(generationRecord, candidate, command.occurredAt);
      return makeEvent(command, aggregate.goal, "analyzing", "ready_for_positioning");
    }
    case "start_positioning": {
      if (aggregate.goal.status !== "ready_for_positioning") throw new TransitionError("POSITIONING_NOT_READY", "Goal is not ready for positioning");
      const roadmapVersion = aggregate.goal.activeRoadmapVersionId;
      if (!roadmapVersion) throw new TransitionError("ROADMAP_NOT_FOUND", "Active Roadmap version is missing");
      const session = entity({
        id: command.payload.sessionId, goalId: aggregate.goal.id, roadmapVersionId: roadmapVersion,
        primarySelectionStageId: null, answers: [], currentQuestionIndex: 0,
        completedStageIds: [], currentStageId: null, upcomingStageIds: [], confidence: null,
        followUpReason: null, status: "collecting" as const,
      }, command.occurredAt);
      aggregate.positioningSessions.push(session);
      return makeEvent(command, session, null, "collecting", "positioning_session");
    }
    case "record_positioning_selection": {
      const session = findOrThrow(aggregate.positioningSessions, command.payload.sessionId, "POSITIONING_SESSION_NOT_FOUND");
      if (session.status !== "collecting" && session.status !== "needs_follow_up") throw new TransitionError("POSITIONING_ALREADY_RESOLVED", "Positioning session is closed");
      if (command.payload.stageId && !aggregate.stages.some(({ id }) => id === command.payload.stageId)) throw new TransitionError("STAGE_NOT_FOUND", "Selected Stage does not exist");
      session.primarySelectionStageId = command.payload.stageId;
      touch(session, command.occurredAt);
      return makeEvent(command, session, session.status, session.status, "positioning_session");
    }
    case "record_positioning_answer": {
      const session = findOrThrow(aggregate.positioningSessions, command.payload.sessionId, "POSITIONING_SESSION_NOT_FOUND");
      if (session.answers.length >= 3) throw new TransitionError("FOLLOW_UP_LIMIT_REACHED", "Positioning supports at most three follow-up answers");
      if (session.status !== "collecting" && session.status !== "needs_follow_up") throw new TransitionError("POSITIONING_ALREADY_RESOLVED", "Positioning session is closed");
      const from = session.status;
      session.answers.push(command.payload.answer);
      session.currentQuestionIndex = session.answers.length;
      session.status = "needs_follow_up";
      touch(session, command.occurredAt);
      return makeEvent(command, session, from, session.status, "positioning_session");
    }
    case "resolve_positioning": {
      assertCandidate(command.payload.candidate);
      const session = findOrThrow(aggregate.positioningSessions, command.payload.sessionId, "POSITIONING_SESSION_NOT_FOUND");
      if (session.status !== "collecting" && session.status !== "needs_follow_up") throw new TransitionError("POSITIONING_ALREADY_RESOLVED", "Positioning session is closed");
      const candidate = command.payload.candidate;
      const known = new Set(aggregate.stages.map(({ id }) => id));
      for (const id of [...candidate.completedStageIds, candidate.currentStageId, ...candidate.upcomingStageIds]) {
        if (!known.has(id)) throw new TransitionError("STAGE_NOT_FOUND", `Positioning references missing Stage ${id}`);
      }
      if (aggregate.stages.filter(({ id }) => id === candidate.currentStageId).length !== 1) throw new TransitionError("INVALID_CURRENT_STAGE", "Positioning must select exactly one current Stage");
      for (const stage of aggregate.stages) {
        if (candidate.completedStageIds.includes(stage.id)) stage.status = "completed";
        else if (stage.id === candidate.currentStageId) stage.status = "current";
        else stage.status = "upcoming";
        touch(stage, command.occurredAt);
      }
      session.completedStageIds = [...candidate.completedStageIds];
      session.currentStageId = candidate.currentStageId;
      session.upcomingStageIds = [...candidate.upcomingStageIds];
      session.confidence = candidate.confidence;
      session.followUpReason = candidate.followUpReason;
      session.status = "resolved";
      touch(session, command.occurredAt);
      const roadmap = findOrThrow(aggregate.roadmaps, aggregate.goal.activeRoadmapVersionId
        ? findOrThrow(aggregate.roadmapVersions, aggregate.goal.activeRoadmapVersionId, "ROADMAP_VERSION_NOT_FOUND").roadmapId
        : "", "ROADMAP_NOT_FOUND");
      roadmap.activeStageId = candidate.currentStageId;
      roadmap.status = "active";
      touch(roadmap, command.occurredAt);
      changeStatus("goal", aggregate.goal, "active", command.occurredAt);
      return makeEvent(command, session, null, "resolved", "positioning_session");
    }
    case "request_current_quest": {
      if (!aggregate.positioningSessions.some(({ status }) => status === "resolved")) throw new TransitionError("POSITIONING_NOT_RESOLVED", "Positioning must be resolved first");
      if (aggregate.quests.some(({ status }) => !["completed", "replaced"].includes(status))) throw new TransitionError("CURRENT_QUEST_EXISTS", "A current Quest already exists");
      const stage = aggregate.stages.find(({ status }) => status === "current");
      if (!stage || !aggregate.goal.activeRoadmapVersionId) throw new TransitionError("CURRENT_STAGE_NOT_FOUND", "Current Stage is missing");
      aggregate.aiGenerations.push(generation(command, aggregate.goal.id, stage.id, "current_quest"));
      const quest = entity({
        id: `quest:${command.payload.generationId}`, goalId: aggregate.goal.id,
        roadmapVersionId: aggregate.goal.activeRoadmapVersionId, stageId: stage.id,
        title: "Pending Quest", objective: "Pending Quest", whyNow: "Pending Quest",
        estimatedEffort: "Pending", completionCriteria: ["Pending"], status: "generating" as const,
        generationId: command.payload.generationId,
      }, command.occurredAt);
      aggregate.quests.push(quest);
      return makeEvent(command, quest, null, "generating", "quest");
    }
    case "accept_current_quest_candidate": {
      assertCandidate(command.payload.candidate);
      const generationRecord = matchingGeneration(aggregate, command.payload.generationId, command.payload.requestFingerprint, "current_quest");
      const quest = findOrThrow(aggregate.quests, `quest:${generationRecord.id}`, "QUEST_NOT_FOUND");
      const from = quest.status;
      if (!canTransition("quest", from, "ready")) invalidTransition("quest", from, "ready");
      Object.assign(quest, command.payload.candidate.quest, { status: "ready" });
      touch(quest, command.occurredAt);
      acceptGeneration(generationRecord, command.payload.candidate, command.occurredAt);
      return makeEvent(command, quest, from, "ready", "quest");
    }
    case "activate_quest": {
      const quest = findOrThrow(aggregate.quests, command.payload.questId, "QUEST_NOT_FOUND");
      const from = quest.status;
      changeStatus("quest", quest, "active", command.occurredAt);
      return makeEvent(command, quest, from, "active", "quest");
    }
    case "request_milestones": {
      const quest = findOrThrow(aggregate.quests, command.payload.questId, "QUEST_NOT_FOUND");
      if (quest.status !== "active") throw new TransitionError("QUEST_NOT_ACTIVE", "Milestones require an active Quest");
      if (aggregate.milestones.some(({ questId }) => questId === quest.id)) throw new TransitionError("MILESTONES_EXIST", "Quest already has Milestones");
      const record = generation(command, aggregate.goal.id, quest.id, "milestones");
      aggregate.aiGenerations.push(record);
      return makeEvent(command, record, null, "queued", "ai_generation");
    }
    case "accept_milestone_candidate": {
      assertCandidate(command.payload.candidate);
      const generationRecord = matchingGeneration(aggregate, command.payload.generationId, command.payload.requestFingerprint, "milestones");
      const quest = findOrThrow(aggregate.quests, command.payload.questId, "QUEST_NOT_FOUND");
      if (quest.status !== "active" || generationRecord.targetId !== quest.id) throw new TransitionError("QUEST_NOT_ACTIVE", "Candidate does not target the active Quest");
      aggregate.milestones.push(...command.payload.candidate.milestones.map((item, index) => entity({
        ...item, questId: quest.id, status: index === 0 ? "ready" as const : "locked" as const, generationId: generationRecord.id,
      }, command.occurredAt)));
      acceptGeneration(generationRecord, command.payload.candidate, command.occurredAt);
      return makeEvent(command, generationRecord, "queued", "succeeded", "ai_generation");
    }
    case "activate_milestone": {
      const milestone = findOrThrow(aggregate.milestones, command.payload.milestoneId, "MILESTONE_NOT_FOUND");
      const quest = findOrThrow(aggregate.quests, milestone.questId, "QUEST_NOT_FOUND");
      if (quest.status !== "active") throw new TransitionError("QUEST_NOT_ACTIVE", "Milestone parent is not active");
      const from = milestone.status;
      changeStatus("milestone", milestone, "active", command.occurredAt);
      return makeEvent(command, milestone, from, "active", "milestone");
    }
    case "request_steps": {
      const milestone = findOrThrow(aggregate.milestones, command.payload.milestoneId, "MILESTONE_NOT_FOUND");
      if (milestone.status !== "active") throw new TransitionError("MILESTONE_NOT_ACTIVE", "Steps require an active Milestone");
      if (aggregate.steps.some(({ milestoneId }) => milestoneId === milestone.id)) throw new TransitionError("STEPS_EXIST", "Milestone already has Steps");
      const record = generation(command, aggregate.goal.id, milestone.id, "steps");
      aggregate.aiGenerations.push(record);
      return makeEvent(command, record, null, "queued", "ai_generation");
    }
    case "accept_step_candidate": {
      assertCandidate(command.payload.candidate);
      const generationRecord = matchingGeneration(aggregate, command.payload.generationId, command.payload.requestFingerprint, "steps");
      const milestone = findOrThrow(aggregate.milestones, command.payload.milestoneId, "MILESTONE_NOT_FOUND");
      if (milestone.status !== "active" || generationRecord.targetId !== milestone.id) throw new TransitionError("MILESTONE_NOT_ACTIVE", "Candidate does not target the active Milestone");
      aggregate.steps.push(...command.payload.candidate.steps.map((item) => entity({
        ...item, milestoneId: milestone.id, status: "pending" as const, generationId: generationRecord.id,
      }, command.occurredAt)));
      acceptGeneration(generationRecord, command.payload.candidate, command.occurredAt);
      return makeEvent(command, generationRecord, "queued", "succeeded", "ai_generation");
    }
    case "link_today_action": {
      const step = findOrThrow(aggregate.steps, command.payload.stepId, "STEP_NOT_FOUND");
      const from = step.status;
      changeStatus("step", step, "today", command.occurredAt);
      aggregate.todayActionLinks.push(entity({
        id: command.payload.linkId, stepId: step.id, taskItemId: command.payload.taskItemId,
        linkedAt: command.occurredAt, unlinkedAt: null,
      }, command.occurredAt));
      return makeEvent(command, step, from, "today", "step");
    }
    case "record_verified_completion": {
      if (!command.payload.evidenceId) throw new TransitionError("EVIDENCE_REQUIRED", "Verified evidence is required");
      const collection = command.payload.entityType === "step" ? aggregate.steps
        : command.payload.entityType === "milestone" ? aggregate.milestones
          : command.payload.entityType === "quest" ? aggregate.quests : aggregate.stages;
      const item = findOrThrow(
        collection as Array<PersistedEntity & { status: string }>,
        command.payload.entityId,
        "ENTITY_NOT_FOUND",
      );
      const from = item.status;
      changeStatus(command.payload.entityType, item, "completed", command.occurredAt);
      return makeEvent(command, item, from, "completed", command.payload.entityType, { evidenceId: command.payload.evidenceId });
    }
    case "pause_goal": {
      const from = aggregate.goal.status;
      changeStatus("goal", aggregate.goal, "paused", command.occurredAt);
      return makeEvent(command, aggregate.goal, from, "paused");
    }
    case "resume_goal": {
      const from = aggregate.goal.status;
      changeStatus("goal", aggregate.goal, "active", command.occurredAt);
      return makeEvent(command, aggregate.goal, from, "active");
    }
    case "transition_generation": {
      const record = findOrThrow(aggregate.aiGenerations, command.payload.generationId, "GENERATION_NOT_FOUND");
      const from = record.status;
      changeStatus("ai_generation", record, command.payload.toStatus, command.occurredAt);
      if (record.status === "retrying") record.retryCount += 1;
      if (record.status === "running" && !record.startedAt) record.startedAt = command.occurredAt;
      if (["succeeded", "failed", "cancelled", "stale"].includes(record.status)) record.completedAt = command.occurredAt;
      return makeEvent(command, record, from, record.status, "ai_generation");
    }
  }
}

function emptyAggregate(command: Extract<PlanningCommand, { type: "create_goal" }> | PlanningCommand): PlanningAggregate {
  const payload = command.type === "create_goal" ? command.payload : { goalId: command.aggregateId, originalText: "Unavailable", deadline: "Unavailable", optionalContext: null };
  return {
    id: payload.goalId, schemaVersion: SCHEMA_VERSION, aggregateVersion: 0,
    goal: entity({
      id: payload.goalId, originalText: payload.originalText, normalizedText: payload.originalText,
      successDefinition: "Pending analysis", deadline: payload.deadline, optionalContext: payload.optionalContext,
      status: "draft" as const, activeRoadmapVersionId: null,
    }, command.occurredAt),
    roadmapVersions: [], roadmaps: [], stages: [], quests: [], milestones: [], steps: [],
    positioningSessions: [], aiGenerations: [], userCorrections: [], events: [],
    todayActionLinks: [], processedCommandIds: [],
  };
}

function generation(
  command: Extract<PlanningCommand, { payload: { generationId: string; requestFingerprint: string } }>,
  goalId: string,
  targetId: string | null,
  responsibility: AIGeneration["responsibility"],
): AIGeneration {
  return entity({
    id: command.payload.generationId, goalId, targetId, responsibility,
    requestFingerprint: command.payload.requestFingerprint, outputSchemaVersion: SCHEMA_VERSION,
    model: "unassigned", promptVersion: "unassigned", providerRequestId: null,
    rawResponse: null, parsedCandidate: null, validationResult: null, retryCount: 0,
    startedAt: null, completedAt: null, latencyMs: null, status: "queued" as const,
  }, command.occurredAt);
}

function matchingGeneration(
  aggregate: PlanningAggregate,
  generationId: string,
  fingerprint: string,
  responsibility: AIGeneration["responsibility"],
): AIGeneration {
  const record = findOrThrow(aggregate.aiGenerations, generationId, "GENERATION_NOT_FOUND");
  if (record.requestFingerprint !== fingerprint || record.responsibility !== responsibility || !["queued", "running"].includes(record.status)) {
    throw new TransitionError("STALE_GENERATION", "Candidate does not match the active generation request");
  }
  return record;
}

function acceptGeneration(record: AIGeneration, candidate: unknown, at: string): void {
  record.parsedCandidate = candidate;
  record.validationResult = { ok: true };
  record.status = "succeeded";
  record.completedAt = at;
  touch(record, at);
}

function assertCandidate(candidate: unknown): void {
  const result = validatePlanningAICandidate(candidate);
  if (!result.ok) throw new TransitionError("INVALID_AI_CANDIDATE", result.issues.map(({ message }) => message).join("; "));
}

function changeStatus(
  kind: PlanningEntityKind,
  item: PersistedEntity & { status: string },
  to: string,
  at: string,
): void {
  if (!canTransition(kind, item.status, to)) invalidTransition(kind, item.status, to);
  item.status = to;
  touch(item, at);
}

function invalidTransition(kind: PlanningEntityKind, from: string, to: string): never {
  throw new TransitionError("INVALID_STATUS_TRANSITION", `Cannot move ${kind} from ${from} to ${to}`);
}

function entity<T extends { id: string }>(value: T, at: string): T & PersistedEntity {
  return { ...value, schemaVersion: SCHEMA_VERSION, entityVersion: 1, createdAt: at, updatedAt: at };
}

function touch(item: PersistedEntity, at: string): void {
  item.entityVersion += 1;
  item.updatedAt = at;
}

function findOrThrow<T extends { id: string }>(items: T[], id: string, code: string): T {
  const item = items.find((candidate) => candidate.id === id);
  if (!item) throw new TransitionError(code, `${id} was not found`);
  return item;
}

function makeEvent(
  command: PlanningCommand,
  item: PersistedEntity,
  fromStatus: string | null,
  toStatus: string | null,
  entityType: PlanningEntityKind = "goal",
  payload: Record<string, unknown> = {},
): PlanningEvent {
  return entity({
    id: `event:${command.commandId}`, aggregateId: command.aggregateId, aggregateVersion: 0,
    commandId: command.commandId, actor: command.actor, eventType: command.type,
    entityType, entityId: item.id, fromStatus, toStatus, payload, occurredAt: command.occurredAt,
  }, command.occurredAt);
}

function failure(aggregate: PlanningAggregate, code: string, message: string): PlanningTransitionFailure {
  return { ok: false, code, message, aggregate, events: [] };
}

class TransitionError extends Error {
  constructor(readonly code: string, message: string) {
    super(message);
  }
}
