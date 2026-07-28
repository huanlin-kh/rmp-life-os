import { describe, expect, test } from "vitest";

import type {
  PlanningMockFlowCommand,
  PlanningMockFlowState,
  PlanningMockResponsibility,
} from "../planning-mock-flow-contract";
import {
  applyPlanningMockFlowEvent,
  transitionPlanningMockFlow,
  type PlanningMockFlowEngineEvent,
} from ".";

describe("Planning Mock Flow Engine", () => {
  test("rejects a schema-invalid command", () => {
    expect(transitionPlanningMockFlow(state(), command("submit_goal", {}, { commandId: "" }))).toMatchObject({ accepted: false, code: "INVALID_COMMAND", effects: [] });
  });

  test("submits one Goal through ordered create and analysis effects", () => {
    const result = transitionPlanningMockFlow(state(), submitCommand());
    expect(result.accepted).toBe(true);
    expect(result.state).toMatchObject({ route: "goal_input", status: "loading" });
    expect(result.effects.map(({ type }) => type)).toEqual(["create_goal", "request_goal_analysis"]);
  });

  test("initial submission has no future Quest, Milestone, or Step effects", () => {
    const effects = transitionPlanningMockFlow(state(), submitCommand()).effects.map(({ type }) => type);
    expect(effects).not.toEqual(expect.arrayContaining(["request_current_quest", "request_milestones", "request_steps"]));
  });

  test("rejects a command outside its route", () => {
    expect(transitionPlanningMockFlow(state(), command("open_milestone", { milestoneId: "m1" }))).toMatchObject({ accepted: false, code: "COMMAND_NOT_ALLOWED", effects: [] });
  });

  test("rejects a duplicate command without effects", () => {
    const current = state({ processedCommandIds: ["c1"] });
    expect(transitionPlanningMockFlow(current, command("submit_goal", submitPayload()))).toMatchObject({ accepted: false, code: "DUPLICATE_COMMAND", state: current, effects: [] });
  });

  test("rejects repeated taps while a request is loading", () => {
    const current = state({ status: "loading", activeRequest: request("goal_analysis") });
    expect(transitionPlanningMockFlow(current, submitCommand())).toMatchObject({ accepted: false, code: "FLOW_BUSY", effects: [] });
  });

  test("confirms Goal understanding and starts positioning only", () => {
    const result = transitionPlanningMockFlow(
      state({ route: "goal_understanding", aggregateVersion: 3 }),
      command("confirm_goal_understanding", {}),
    );
    expect(result.state).toMatchObject({ route: "stage_selection", status: "content" });
    expect(result.effects.map(({ type }) => type)).toEqual(["start_positioning", "persist_confirmed_aggregate"]);
  });

  test("reinterpretation starts a new Goal-analysis request", () => {
    const result = transitionPlanningMockFlow(state({ route: "goal_understanding" }), command("reinterpret_goal", {}));
    expect(result.state.activeRequest?.responsibility).toBe("goal_analysis");
    expect(result.effects.map(({ type }) => type)).toEqual(["request_goal_analysis"]);
  });

  test("Stage selection requests positioning without a Quest", () => {
    const result = transitionPlanningMockFlow(state({ route: "stage_selection" }), command("select_stage", { stageId: "stage-2" }));
    expect(result.state.facts.selectedStageId).toBe("stage-2");
    expect(result.effects.map(({ type }) => type)).toEqual(["request_position_resolution"]);
  });

  test("None of These remains a positioning request", () => {
    const result = transitionPlanningMockFlow(state({ route: "stage_selection" }), command("select_stage", { stageId: null }));
    expect(result.state.activeRequest).toMatchObject({ responsibility: "positioning", targetId: null });
    expect(result.effects.map(({ type }) => type)).toEqual(["request_position_resolution"]);
  });

  test("a follow-up answer requests another position resolution", () => {
    const result = transitionPlanningMockFlow(
      state({ route: "position_follow_up", facts: { selectedStageId: "stage-2", positioningStatus: "awaiting_follow_up" } }),
      command("answer_position_follow_up", { questionId: "q1", optionId: "o1" }),
    );
    expect(result.state.status).toBe("loading");
    expect(result.effects.map(({ type }) => type)).toEqual(["request_position_resolution"]);
  });

  test("retry requires an active request", () => {
    expect(transitionPlanningMockFlow(state({ status: "failed" }), command("retry_active_request", {}))).toMatchObject({ accepted: false, code: "NO_ACTIVE_REQUEST", effects: [] });
  });

  test("retry creates a new request identity", () => {
    const current = state({ status: "failed", activeRequest: request("goal_analysis"), error: safeError("INVALID_CANDIDATE") });
    const result = transitionPlanningMockFlow(current, command("retry_active_request", {}, { commandId: "retry-1" }));
    expect(result.state.status).toBe("retrying");
    expect(result.state.activeRequest?.requestId).not.toBe(current.activeRequest?.requestId);
    expect(result.state.activeRequest?.requestFingerprint).not.toBe(current.activeRequest?.requestFingerprint);
  });

  test("retrying a Quest preserves the three-second effect", () => {
    const current = state({ route: "quest_generation", status: "failed", activeRequest: request("current_quest") });
    expect(transitionPlanningMockFlow(current, command("retry_active_request", {})).effects.map(({ type }) => type)).toEqual(["request_current_quest", "wait_for_minimum_transition"]);
  });

  test("enter Quest requires one confirmed current Quest", () => {
    const result = transitionPlanningMockFlow(state({ route: "current_quest", facts: {} }), command("enter_current_quest", { questId: "quest-1" }));
    expect(result).toMatchObject({ accepted: false, code: "CURRENT_QUEST_REQUIRED", effects: [] });
  });

  test("entering the current Quest requests only its Milestones", () => {
    const result = transitionPlanningMockFlow(
      state({ route: "current_quest", facts: { hasCurrentQuest: true } }),
      command("enter_current_quest", { questId: "quest-1" }),
    );
    expect(result.effects).toEqual([expect.objectContaining({ type: "request_milestones", questId: "quest-1" })]);
  });

  test("opening a Milestone requires confirmed Milestones", () => {
    const result = transitionPlanningMockFlow(state({ route: "milestones" }), command("open_milestone", { milestoneId: "m1" }));
    expect(result).toMatchObject({ accepted: false, code: "MILESTONES_REQUIRED", effects: [] });
  });

  test("opening one Milestone requests only its Steps", () => {
    const result = transitionPlanningMockFlow(
      state({ route: "milestones", facts: { hasMilestones: true } }),
      command("open_milestone", { milestoneId: "m1" }),
    );
    expect(result.effects).toEqual([expect.objectContaining({ type: "request_steps", milestoneId: "m1" })]);
  });

  test("Add to Today requires confirmed Steps", () => {
    const result = transitionPlanningMockFlow(state({ route: "steps" }), command("add_step_to_today", { stepId: "step-1" }));
    expect(result).toMatchObject({ accepted: false, code: "STEPS_REQUIRED", effects: [] });
  });

  test("Add to Today emits one link effect", () => {
    const result = transitionPlanningMockFlow(
      state({ route: "steps", facts: { hasOpenedMilestoneSteps: true } }),
      command("add_step_to_today", { stepId: "step-1" }),
    );
    expect(result.effects).toEqual([expect.objectContaining({ type: "link_mock_today_action", stepId: "step-1" })]);
  });

  test("duplicate Add to Today stays idempotent", () => {
    const current = state({ route: "today_action", status: "content", facts: { hasTodayActionLink: true }, processedCommandIds: ["c1"] });
    expect(transitionPlanningMockFlow(current, command("add_step_to_today", { stepId: "step-1" }))).toMatchObject({ accepted: false, code: "DUPLICATE_COMMAND", effects: [] });
  });

  test("back changes presentation route only", () => {
    const result = transitionPlanningMockFlow(state({ route: "steps", aggregateVersion: 8 }), command("navigate_back", {}));
    expect(result).toMatchObject({ accepted: true, nextRoute: "milestones", effects: [] });
    expect(result.state.route).toBe("milestones");
  });

  test("back preserves aggregate version and facts", () => {
    const current = state({ route: "steps", aggregateVersion: 8, facts: { hasMilestones: true, hasOpenedMilestoneSteps: true } });
    const result = transitionPlanningMockFlow(current, command("navigate_back", {}));
    expect(result.state.aggregateVersion).toBe(8);
    expect(result.state.facts).toEqual(current.facts);
  });

  test("Goal input has no back route", () => {
    expect(transitionPlanningMockFlow(state(), command("navigate_back", {}))).toMatchObject({ accepted: false, code: "COMMAND_NOT_ALLOWED", effects: [] });
  });

  test("resume without confirmed facts returns Goal input", () => {
    expect(transitionPlanningMockFlow(state(), command("resume", { goalId: null })).state.route).toBe("goal_input");
  });

  test("resume selects the deepest confirmed current Quest route", () => {
    const facts = confirmedThroughQuest();
    expect(transitionPlanningMockFlow(state({ facts }), command("resume", { goalId: "goal-1" })).state.route).toBe("current_quest");
  });

  test("resume marks a recovered running request stale", () => {
    const result = transitionPlanningMockFlow(
      state({ status: "loading", activeRequest: request("current_quest"), facts: { ...confirmedThroughPosition(), questGenerationStatus: "running" } }),
      command("resume", { goalId: "goal-1" }),
    );
    expect(result.state).toMatchObject({ route: "quest_generation", status: "stale", error: { code: "STALE_RESPONSE", retryable: true } });
  });

  test("Goal-analysis success closes its request", () => {
    const current = requestState("goal_analysis", "goal_input");
    const result = applyPlanningMockFlowEvent(current, matchingEvent(current, "goal_analysis_ready"));
    expect(result.state).toMatchObject({ route: "goal_understanding", status: "content", activeRequest: null });
  });

  test("a mismatched response event is rejected without mutation", () => {
    const current = requestState("goal_analysis", "goal_input");
    const result = applyPlanningMockFlowEvent(current, { type: "goal_analysis_ready", requestId: "wrong", requestFingerprint: "wrong" });
    expect(result).toMatchObject({ accepted: false, code: "STALE_EVENT", state: current, effects: [] });
  });

  test("low-confidence positioning opens follow-up without requesting a Quest", () => {
    const current = requestState("positioning", "stage_selection");
    const result = applyPlanningMockFlowEvent(current, matchingEvent(current, "position_follow_up_required"));
    expect(result.state).toMatchObject({ route: "position_follow_up", status: "content" });
    expect(result.effects).toEqual([]);
  });

  test("position confirmation requests exactly one Quest and the transition wait", () => {
    const current = requestState("positioning", "stage_selection");
    const identity = activeIdentity(current);
    const result = applyPlanningMockFlowEvent(current, { type: "position_confirmed", ...identity, currentStageId: "stage-2" });
    expect(result.state.route).toBe("quest_generation");
    expect(result.effects.map(({ type }) => type)).toEqual(["request_current_quest", "wait_for_minimum_transition"]);
  });

  test("Quest confirmation cannot bypass positioning", () => {
    const current = requestState("current_quest", "quest_generation", {});
    const result = applyPlanningMockFlowEvent(current, matchingEvent(current, "current_quest_confirmed"));
    expect(result).toMatchObject({ accepted: false, code: "POSITIONING_REQUIRED", effects: [] });
  });

  test("Quest confirmation rejects a second current Quest", () => {
    const current = requestState("current_quest", "quest_generation", { ...confirmedThroughPosition(), hasCurrentQuest: true });
    const result = applyPlanningMockFlowEvent(current, matchingEvent(current, "current_quest_confirmed"));
    expect(result).toMatchObject({ accepted: false, code: "CURRENT_QUEST_EXISTS", effects: [] });
  });

  test("Quest confirmation closes generation at one current Quest", () => {
    const current = requestState("current_quest", "quest_generation", confirmedThroughPosition());
    const result = applyPlanningMockFlowEvent(current, matchingEvent(current, "current_quest_confirmed"));
    expect(result.state).toMatchObject({ route: "current_quest", status: "content", facts: { hasCurrentQuest: true, questGenerationStatus: "confirmed" } });
  });

  test("Milestone confirmation requires a current Quest", () => {
    const current = requestState("milestones", "current_quest", {});
    const result = applyPlanningMockFlowEvent(current, matchingEvent(current, "milestones_confirmed"));
    expect(result).toMatchObject({ accepted: false, code: "CURRENT_QUEST_REQUIRED", effects: [] });
  });

  test("Milestone confirmation exposes the current Quest outcomes", () => {
    const current = requestState("milestones", "current_quest", confirmedThroughQuest());
    expect(applyPlanningMockFlowEvent(current, matchingEvent(current, "milestones_confirmed")).state).toMatchObject({ route: "milestones", facts: { hasMilestones: true } });
  });

  test("Step confirmation stays scoped to the opened Milestone", () => {
    const current = requestState("steps", "milestones", { ...confirmedThroughQuest(), hasMilestones: true, openedMilestoneId: "m1" });
    const identity = activeIdentity(current);
    const result = applyPlanningMockFlowEvent(current, { type: "steps_confirmed", ...identity, milestoneId: "m1" });
    expect(result.state).toMatchObject({ route: "steps", facts: { openedMilestoneId: "m1", hasOpenedMilestoneSteps: true } });
  });

  test("Step confirmation rejects another Milestone", () => {
    const current = requestState("steps", "milestones", { ...confirmedThroughQuest(), hasMilestones: true, openedMilestoneId: "m1" });
    const identity = activeIdentity(current);
    expect(applyPlanningMockFlowEvent(current, { type: "steps_confirmed", ...identity, milestoneId: "m2" })).toMatchObject({ accepted: false, code: "STEP_SCOPE_MISMATCH", effects: [] });
  });

  test("request failure preserves the active request for retry", () => {
    const current = requestState("milestones", "current_quest", confirmedThroughQuest());
    const result = applyPlanningMockFlowEvent(current, { type: "request_failed", ...activeIdentity(current), error: safeError("TIMED_OUT") });
    expect(result.state).toMatchObject({ status: "failed", activeRequest: current.activeRequest, error: { code: "TIMED_OUT" } });
  });

  test("stale response closes into a retryable stale state", () => {
    const current = requestState("steps", "milestones", { ...confirmedThroughQuest(), hasMilestones: true });
    const result = applyPlanningMockFlowEvent(current, { type: "response_stale", ...activeIdentity(current) });
    expect(result.state).toMatchObject({ status: "stale", error: { code: "STALE_RESPONSE", retryable: true } });
  });

  test("Today confirmation rejects a different link request", () => {
    const current = todayLoadingState();
    expect(applyPlanningMockFlowEvent(current, { type: "today_link_confirmed", requestId: "wrong", stepId: "step-1" })).toMatchObject({ accepted: false, code: "STALE_EVENT", effects: [] });
  });

  test("Today confirmation creates one terminal Planning link fact", () => {
    const current = todayLoadingState();
    const result = applyPlanningMockFlowEvent(current, { type: "today_link_confirmed", requestId: "request:c1:today_link", stepId: "step-1" });
    expect(result.state).toMatchObject({ route: "today_action", status: "content", facts: { hasTodayActionLink: true } });
  });
});

function state(overrides: Partial<PlanningMockFlowState> = {}): PlanningMockFlowState {
  return {
    schemaVersion: "1.0.0",
    route: "goal_input",
    status: "content",
    aggregateVersion: null,
    presentationBackStack: [],
    activeRequest: null,
    processedCommandIds: [],
    facts: {},
    error: null,
    ...overrides,
  };
}

function command(
  type: PlanningMockFlowCommand["type"],
  payload: Record<string, unknown>,
  overrides: Record<string, unknown> = {},
): PlanningMockFlowCommand {
  return {
    schemaVersion: "1.0.0",
    commandId: "c1",
    goalId: "goal-1",
    expectedAggregateVersion: 4,
    occurredAt: "2026-07-15T04:00:00Z",
    type,
    payload,
    ...overrides,
  } as PlanningMockFlowCommand;
}

function submitPayload(): Record<string, unknown> {
  return { goal: "上架 RMP Life OS", deadline: "2027-01-11", optionalContext: null };
}

function submitCommand(): PlanningMockFlowCommand {
  return command("submit_goal", submitPayload(), { goalId: null, expectedAggregateVersion: null });
}

function request(responsibility: PlanningMockResponsibility) {
  return {
    requestId: `request-old:${responsibility}`,
    requestFingerprint: `fingerprint-old:${responsibility}`,
    responsibility,
    goalId: "goal-1",
    targetId:
      responsibility === "current_quest"
        ? "stage-2"
        : responsibility === "milestones"
          ? "quest-1"
          : responsibility === "steps"
            ? "m1"
            : null,
    issuedAt: "2026-07-15T04:00:00Z",
  };
}

function requestState(
  responsibility: PlanningMockResponsibility,
  route: PlanningMockFlowState["route"],
  facts: PlanningMockFlowState["facts"] = {},
): PlanningMockFlowState {
  return state({ route, status: "loading", aggregateVersion: 4, activeRequest: request(responsibility), facts });
}

function activeIdentity(current: PlanningMockFlowState) {
  if (!current.activeRequest) throw new Error("missing active request");
  return {
    requestId: current.activeRequest.requestId,
    requestFingerprint: current.activeRequest.requestFingerprint,
  };
}

function matchingEvent(
  current: PlanningMockFlowState,
  type: "goal_analysis_ready" | "position_follow_up_required" | "current_quest_confirmed" | "milestones_confirmed",
): PlanningMockFlowEngineEvent {
  return { type, ...activeIdentity(current) };
}

function confirmedThroughPosition(): PlanningMockFlowState["facts"] {
  return {
    hasGoal: true,
    hasGoalUnderstanding: true,
    goalUnderstandingConfirmed: true,
    hasStageSkeleton: true,
    selectedStageId: "stage-2",
    positioningStatus: "confirmed",
  };
}

function confirmedThroughQuest(): PlanningMockFlowState["facts"] {
  return {
    ...confirmedThroughPosition(),
    questGenerationStatus: "confirmed",
    hasCurrentQuest: true,
  };
}

function safeError(code: "INVALID_CANDIDATE" | "TIMED_OUT") {
  return { code, message: "安全错误", retryable: true } as const;
}

function todayLoadingState(): PlanningMockFlowState {
  return state({
    route: "steps",
    status: "loading",
    aggregateVersion: 8,
    processedCommandIds: ["c1"],
    facts: { ...confirmedThroughQuest(), hasMilestones: true, openedMilestoneId: "m1", hasOpenedMilestoneSteps: true },
  });
}
