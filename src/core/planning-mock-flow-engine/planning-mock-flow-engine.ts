import {
  PLANNING_MOCK_COMMAND_ROUTE_PERMISSIONS,
  validatePlanningMockFlowCommand,
  type PlanningMockFlowCommand,
  type PlanningMockFlowEffect,
  type PlanningMockFlowError,
  type PlanningMockFlowState,
  type PlanningMockRequestMetadata,
  type PlanningMockResponsibility,
} from "../planning-mock-flow-contract";
import {
  deriveResumeRoute,
  flowRule,
  type PlanningMockFlowRoute,
} from "../planning-mock-flow-knowledge-library";
import type {
  PlanningMockFlowEngineEvent,
  PlanningMockFlowTransitionResult,
} from "./types";

export function transitionPlanningMockFlow(
  state: PlanningMockFlowState,
  command: PlanningMockFlowCommand,
): PlanningMockFlowTransitionResult {
  if (!validatePlanningMockFlowCommand(command).ok) {
    return reject(state, "INVALID_COMMAND");
  }
  if (state.processedCommandIds.includes(command.commandId)) {
    return reject(state, "DUPLICATE_COMMAND");
  }
  if (!PLANNING_MOCK_COMMAND_ROUTE_PERMISSIONS[command.type].includes(state.route)) {
    return reject(state, "COMMAND_NOT_ALLOWED");
  }
  if (
    ["loading", "retrying"].includes(state.status) &&
    !["retry_active_request", "navigate_back", "resume"].includes(command.type)
  ) {
    return reject(state, "FLOW_BUSY");
  }
  if (
    !["submit_goal", "resume", "navigate_back", "retry_active_request"].includes(command.type) &&
    !command.goalId
  ) {
    return reject(state, "GOAL_REQUIRED");
  }

  switch (command.type) {
    case "submit_goal": {
      const goalId = `goal:${command.commandId}`;
      const request = makeRequest(command, "goal_analysis", goalId, null);
      return accept(
        state,
        withCommand(state, command.commandId, {
          status: "loading",
          activeRequest: request,
          error: null,
        }),
        [
          { type: "create_goal", requestId: request.requestId },
          requestEffect(request),
        ],
      );
    }
    case "confirm_goal_understanding": {
      const sessionId = `session:${requiredGoalId(state, command.goalId)}`;
      return accept(
        state,
        withCommand(state, command.commandId, {
          route: "stage_selection",
          status: "content",
          activeRequest: null,
          error: null,
          facts: {
            ...state.facts,
            goalUnderstandingConfirmed: true,
            hasStageSkeleton: true,
          },
        }),
        [
          { type: "start_positioning", sessionId },
          {
            type: "persist_confirmed_aggregate",
            expectedStoredVersion: state.aggregateVersion ?? 0,
          },
        ],
      );
    }
    case "reinterpret_goal": {
      const goalId = requiredGoalId(state, command.goalId);
      const request = makeRequest(command, "goal_analysis", goalId, null);
      return accept(
        state,
        withCommand(state, command.commandId, {
          status: "loading",
          activeRequest: request,
          error: null,
        }),
        [requestEffect(request)],
      );
    }
    case "select_stage": {
      const goalId = requiredGoalId(state, command.goalId);
      const request = makeRequest(command, "positioning", goalId, command.payload.stageId);
      return accept(
        state,
        withCommand(state, command.commandId, {
          status: "loading",
          activeRequest: request,
          error: null,
          facts: { ...state.facts, selectedStageId: command.payload.stageId },
        }),
        [
          {
            type: "request_position_resolution",
            requestId: request.requestId,
            sessionId: `session:${goalId}`,
          },
        ],
      );
    }
    case "answer_position_follow_up": {
      const goalId = requiredGoalId(state, command.goalId);
      const request = makeRequest(
        command,
        "positioning",
        goalId,
        state.facts.selectedStageId ?? null,
      );
      return accept(
        state,
        withCommand(state, command.commandId, {
          status: "loading",
          activeRequest: request,
          error: null,
        }),
        [
          {
            type: "request_position_resolution",
            requestId: request.requestId,
            sessionId: `session:${goalId}`,
          },
        ],
      );
    }
    case "retry_active_request":
      return retryActiveRequest(state, command);
    case "enter_current_quest": {
      if (state.facts.hasCurrentQuest !== true) {
        return reject(state, "CURRENT_QUEST_REQUIRED");
      }
      const request = makeRequest(
        command,
        "milestones",
        requiredGoalId(state, command.goalId),
        command.payload.questId,
      );
      return accept(
        state,
        withCommand(state, command.commandId, {
          status: "loading",
          activeRequest: request,
          error: null,
        }),
        [requestEffect(request)],
      );
    }
    case "open_milestone": {
      if (state.facts.hasMilestones !== true) {
        return reject(state, "MILESTONES_REQUIRED");
      }
      const request = makeRequest(
        command,
        "steps",
        requiredGoalId(state, command.goalId),
        command.payload.milestoneId,
      );
      return accept(
        state,
        withCommand(state, command.commandId, {
          status: "loading",
          activeRequest: request,
          error: null,
          facts: { ...state.facts, openedMilestoneId: command.payload.milestoneId },
        }),
        [requestEffect(request)],
      );
    }
    case "add_step_to_today": {
      if (state.facts.hasOpenedMilestoneSteps !== true) {
        return reject(state, "STEPS_REQUIRED");
      }
      return accept(
        state,
        withCommand(state, command.commandId, { status: "loading", error: null }),
        [
          {
            type: "link_mock_today_action",
            requestId: `request:${command.commandId}:today_link`,
            stepId: command.payload.stepId,
          },
        ],
      );
    }
    case "navigate_back": {
      const back = flowRule(state.route).back;
      if (!back) return reject(state, "BACK_NOT_AVAILABLE");
      return accept(
        state,
        withCommand(state, command.commandId, {
          route: back,
          status: "content",
          activeRequest: null,
          error: null,
          presentationBackStack: [...state.presentationBackStack, state.route],
        }),
        [],
      );
    }
    case "resume": {
      const route = deriveResumeRoute(state.facts);
      const recoveredRequest = state.activeRequest;
      return accept(
        state,
        withCommand(state, command.commandId, {
          route,
          status: recoveredRequest ? "stale" : "content",
          activeRequest: recoveredRequest,
          error: recoveredRequest ? staleError() : null,
        }),
        [],
      );
    }
  }
}

export function applyPlanningMockFlowEvent(
  state: PlanningMockFlowState,
  event: PlanningMockFlowEngineEvent,
): PlanningMockFlowTransitionResult {
  if (event.type === "today_link_confirmed") {
    if (state.status !== "loading") return reject(state, "EVENT_NOT_ALLOWED");
    const commandId = state.processedCommandIds.at(-1);
    if (!commandId || event.requestId !== `request:${commandId}:today_link`) {
      return reject(state, "STALE_EVENT");
    }
    return accept(
      state,
      changed(state, {
        route: "today_action",
        status: "content",
        activeRequest: null,
        error: null,
        facts: { ...state.facts, hasTodayActionLink: true },
      }),
      [],
    );
  }

  if (!matchesActiveRequest(state, event.requestId, event.requestFingerprint)) {
    return reject(state, "STALE_EVENT");
  }

  switch (event.type) {
    case "goal_analysis_ready":
      return accept(
        state,
        changed(state, {
          route: "goal_understanding",
          status: "content",
          activeRequest: null,
          error: null,
          facts: {
            ...state.facts,
            hasGoal: true,
            hasGoalUnderstanding: true,
            hasStageSkeleton: true,
          },
        }),
        [],
      );
    case "position_follow_up_required":
      return accept(
        state,
        changed(state, {
          route: "position_follow_up",
          status: "content",
          activeRequest: null,
          error: null,
          facts: { ...state.facts, positioningStatus: "awaiting_follow_up" },
        }),
        [],
      );
    case "position_confirmed": {
      const active = state.activeRequest!;
      const request: PlanningMockRequestMetadata = {
        requestId: `request:${event.requestId}:current_quest`,
        requestFingerprint: fingerprint(
          active.goalId,
          state.aggregateVersion,
          "current_quest",
          event.currentStageId,
          event.requestId,
        ),
        responsibility: "current_quest",
        goalId: active.goalId,
        targetId: event.currentStageId,
        issuedAt: active.issuedAt,
      };
      return accept(
        state,
        changed(state, {
          route: "quest_generation",
          status: "loading",
          activeRequest: request,
          error: null,
          facts: {
            ...state.facts,
            selectedStageId: event.currentStageId,
            positioningStatus: "confirmed",
            questGenerationStatus: "running",
          },
        }),
        [requestEffect(request), { type: "wait_for_minimum_transition", milliseconds: 3000 }],
      );
    }
    case "current_quest_confirmed":
      if (state.facts.positioningStatus !== "confirmed") {
        return reject(state, "POSITIONING_REQUIRED");
      }
      if (state.facts.hasCurrentQuest === true) {
        return reject(state, "CURRENT_QUEST_EXISTS");
      }
      return accept(
        state,
        changed(state, {
          route: "current_quest",
          status: "content",
          activeRequest: null,
          error: null,
          facts: {
            ...state.facts,
            questGenerationStatus: "confirmed",
            hasCurrentQuest: true,
          },
        }),
        [],
      );
    case "milestones_confirmed":
      if (state.facts.hasCurrentQuest !== true) {
        return reject(state, "CURRENT_QUEST_REQUIRED");
      }
      return accept(
        state,
        changed(state, {
          route: "milestones",
          status: "content",
          activeRequest: null,
          error: null,
          facts: { ...state.facts, hasMilestones: true },
        }),
        [],
      );
    case "steps_confirmed":
      if (state.facts.openedMilestoneId !== event.milestoneId) {
        return reject(state, "STEP_SCOPE_MISMATCH");
      }
      return accept(
        state,
        changed(state, {
          route: "steps",
          status: "content",
          activeRequest: null,
          error: null,
          facts: {
            ...state.facts,
            openedMilestoneId: event.milestoneId,
            hasOpenedMilestoneSteps: true,
          },
        }),
        [],
      );
    case "request_failed":
      return accept(
        state,
        changed(state, { status: "failed", error: event.error }),
        [],
      );
    case "response_stale":
      return accept(
        state,
        changed(state, { status: "stale", error: staleError() }),
        [],
      );
  }
}

function retryActiveRequest(
  state: PlanningMockFlowState,
  command: Extract<PlanningMockFlowCommand, { type: "retry_active_request" }>,
): PlanningMockFlowTransitionResult {
  const active = state.activeRequest;
  if (!active) return reject(state, "NO_ACTIVE_REQUEST");
  const request: PlanningMockRequestMetadata = {
    ...active,
    requestId: `request:${command.commandId}:${active.responsibility}`,
    requestFingerprint: fingerprint(
      active.goalId,
      state.aggregateVersion,
      active.responsibility,
      active.targetId,
      command.commandId,
    ),
    issuedAt: command.occurredAt,
  };
  const effects =
    active.responsibility === "current_quest"
      ? [requestEffect(request), { type: "wait_for_minimum_transition", milliseconds: 3000 } as const]
      : [requestEffect(request)];
  return accept(
    state,
    withCommand(state, command.commandId, {
      status: "retrying",
      activeRequest: request,
      error: null,
    }),
    effects,
  );
}

function requestEffect(request: PlanningMockRequestMetadata): PlanningMockFlowEffect {
  switch (request.responsibility) {
    case "goal_analysis":
      return {
        type: "request_goal_analysis",
        requestId: request.requestId,
        requestFingerprint: request.requestFingerprint,
      };
    case "positioning":
      return {
        type: "request_position_resolution",
        requestId: request.requestId,
        sessionId: `session:${request.goalId}`,
      };
    case "current_quest":
      return {
        type: "request_current_quest",
        requestId: request.requestId,
        requestFingerprint: request.requestFingerprint,
      };
    case "milestones":
      return {
        type: "request_milestones",
        requestId: request.requestId,
        questId: requiredTarget(request),
      };
    case "steps":
      return {
        type: "request_steps",
        requestId: request.requestId,
        milestoneId: requiredTarget(request),
      };
  }
}

function makeRequest(
  command: PlanningMockFlowCommand,
  responsibility: PlanningMockResponsibility,
  goalId: string,
  targetId: string | null,
): PlanningMockRequestMetadata {
  return {
    requestId: `request:${command.commandId}:${responsibility}`,
    requestFingerprint: fingerprint(
      goalId,
      command.expectedAggregateVersion,
      responsibility,
      targetId,
      command.commandId,
    ),
    responsibility,
    goalId,
    targetId,
    issuedAt: command.occurredAt,
  };
}

function fingerprint(
  goalId: string,
  aggregateVersion: number | null,
  responsibility: PlanningMockResponsibility,
  targetId: string | null,
  requestSeed: string,
): string {
  return ["flow-v1", goalId, aggregateVersion ?? "new", responsibility, targetId ?? "goal", requestSeed].join("|");
}

function matchesActiveRequest(
  state: PlanningMockFlowState,
  requestId: string,
  requestFingerprint: string,
): boolean {
  return (
    state.activeRequest?.requestId === requestId &&
    state.activeRequest.requestFingerprint === requestFingerprint
  );
}

function withCommand(
  state: PlanningMockFlowState,
  commandId: string,
  patch: Partial<PlanningMockFlowState>,
): PlanningMockFlowState {
  return changed(state, {
    ...patch,
    processedCommandIds: [...state.processedCommandIds, commandId],
  });
}

function changed(
  state: PlanningMockFlowState,
  patch: Partial<PlanningMockFlowState>,
): PlanningMockFlowState {
  return deepFreeze({ ...state, ...patch });
}

function accept(
  previous: PlanningMockFlowState,
  state: PlanningMockFlowState,
  effects: readonly PlanningMockFlowEffect[],
): PlanningMockFlowTransitionResult {
  return {
    accepted: true,
    code: "OK",
    state,
    nextRoute: previous.route === state.route ? null : state.route,
    effects: deepFreeze([...effects]),
  };
}

function reject(state: PlanningMockFlowState, code: string): PlanningMockFlowTransitionResult {
  return { accepted: false, code, state, nextRoute: null, effects: [] };
}

function requiredGoalId(state: PlanningMockFlowState, goalId: string | null): string {
  if (goalId) return goalId;
  const activeGoalId = state.activeRequest?.goalId;
  if (activeGoalId) return activeGoalId;
  throw new Error("Contract-valid command requires a Goal ID at this route");
}

function requiredTarget(request: PlanningMockRequestMetadata): string {
  if (!request.targetId) throw new Error(`${request.responsibility} requires a target ID`);
  return request.targetId;
}

function staleError(): PlanningMockFlowError {
  return {
    code: "STALE_RESPONSE",
    message: "请求已过期，请重试。",
    retryable: true,
  };
}

function deepFreeze<T>(value: T): T {
  if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
    for (const nested of Object.values(value as Record<string, unknown>)) deepFreeze(nested);
    Object.freeze(value);
  }
  return value;
}
