/* eslint-disable @typescript-eslint/no-explicit-any -- shared parity fixtures are decoded from external JSON */

// @vitest-environment node

import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

import { describe, expect, test } from "vitest";

import {
  applyPlanningMockFlowEvent,
  transitionPlanningMockFlow,
  type PlanningMockFlowEngineEvent,
} from "../../src/core/planning-mock-flow-engine";
import type {
  PlanningMockFlowCommand,
  PlanningMockFlowState,
  PlanningMockResponsibility,
} from "../../src/core/planning-mock-flow-contract";

const repoRoot = fileURLToPath(new URL("../../", import.meta.url));
const engineSourcePath = join(
  repoRoot,
  "src/core/planning-mock-flow-engine/planning-mock-flow-engine.ts",
);
const swiftEnginePath = join(
  repoRoot,
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift",
);
const compileRunner = join(repoRoot, "scripts/compile-planning-mock-flow-engine.sh");
const unitRunner = join(repoRoot, "scripts/run-planning-mock-flow-engine-tests.sh");
const domainReducerPath = join(
  repoRoot,
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift",
);

describe("Planning Mock Flow Engine boundary", () => {
  test("plans ordered effects without executing them", () => {
    const state = initialState();
    const command: PlanningMockFlowCommand = {
      schemaVersion: "1.0.0",
      commandId: "command-submit",
      goalId: null,
      expectedAggregateVersion: null,
      occurredAt: "2026-07-15T03:00:00Z",
      type: "submit_goal",
      payload: {
        goal: "上架 RMP Life OS",
        deadline: "2027-01-11",
        optionalContext: null,
      },
    };

    const result = transitionPlanningMockFlow(state, command);

    expect(result.accepted).toBe(true);
    expect(result.effects.map(({ type }) => type)).toEqual([
      "create_goal",
      "request_goal_analysis",
    ]);
    expect(state).toEqual(initialState());
  });

  test("uses a pure Event transition for asynchronous position confirmation", () => {
    const state = {
      ...initialState(),
      route: "stage_selection" as const,
      status: "loading" as const,
      aggregateVersion: 4,
      activeRequest: {
        requestId: "request-position",
        requestFingerprint: "fingerprint-position",
        responsibility: "positioning" as const,
        goalId: "goal-1",
        targetId: "stage-2",
        issuedAt: "2026-07-15T03:01:00Z",
      },
    };
    const event: PlanningMockFlowEngineEvent = {
      type: "position_confirmed",
      requestId: "request-position",
      requestFingerprint: "fingerprint-position",
      currentStageId: "stage-2",
    };

    const result = applyPlanningMockFlowEvent(state, event);

    expect(result.accepted).toBe(true);
    expect(result.state.route).toBe("quest_generation");
    expect(result.effects.map(({ type }) => type)).toEqual([
      "request_current_quest",
      "wait_for_minimum_transition",
    ]);
  });

  test("returns the original state and no effects for an illegal command", () => {
    const state = initialState();
    const command: PlanningMockFlowCommand = {
      schemaVersion: "1.0.0",
      commandId: "command-open",
      goalId: "goal-1",
      expectedAggregateVersion: 0,
      occurredAt: "2026-07-15T03:02:00Z",
      type: "open_milestone",
      payload: { milestoneId: "milestone-1" },
    };

    const result = transitionPlanningMockFlow(state, command);

    expect(result).toMatchObject({ accepted: false, code: "COMMAND_NOT_ALLOWED", effects: [] });
    expect(result.state).toBe(state);
  });

  test("keeps TypeScript and Swift Engines pure and compiles the Swift mirror", () => {
    const sources = [readFileSync(engineSourcePath, "utf8"), readFileSync(swiftEnginePath, "utf8")];
    for (const source of sources) {
      for (const forbidden of [
        "FileManager",
        "UserDefaults",
        "SwiftData",
        "SwiftUI",
        "URLSession",
        "fetch(",
        "PlanningFileRepository",
        "PlanningAggregateRepository",
        "PathStagePlanningAIService",
        "Task.sleep",
      ]) {
        expect(source).not.toContain(forbidden);
      }
    }

    expect(() =>
      execFileSync(compileRunner, [], {
        cwd: repoRoot,
        encoding: "utf8",
        timeout: 20_000,
      }),
    ).not.toThrow();
  });

  test("matches all thirty authoritative transition fixtures", () => {
    const valid = readTransitionCases("valid");
    const invalid = readTransitionCases("invalid");
    expect(valid).toHaveLength(20);
    expect(invalid).toHaveLength(10);

    for (const fixture of [...valid, ...invalid]) {
      const initial = fixtureState(fixture.initial);
      const result =
        fixture.input.kind === "command"
          ? transitionPlanningMockFlow(initial, fixtureCommand(fixture.input))
          : applyPlanningMockFlowEvent(initial, fixtureEvent(fixture.input, initial));

      expect(result.accepted, fixture.id).toBe(fixture.expected.accepted);
      expect(result.code, fixture.id).toBe(fixture.expected.code);
      expect(result.state.route, fixture.id).toBe(fixture.expected.route);
      expect(result.state.status, fixture.id).toBe(fixture.expected.status);
      expect(result.state.aggregateVersion, fixture.id).toBe(fixture.expected.aggregateVersion);
      expect(result.state.facts, fixture.id).toMatchObject(fixture.expected.facts);
      expect(result.effects.map(({ type }) => type), fixture.id).toEqual(
        fixture.expected.effectTypes,
      );
    }
  });

  test("passes the exact thirty-case Swift parity runner and pure reducer scan", () => {
    const output = execFileSync(unitRunner, [], {
      cwd: repoRoot,
      encoding: "utf8",
      timeout: 20_000,
      maxBuffer: 1024 * 1024,
    }).trim();

    expect(output).toBe('{"failures":[],"passed":30}');
    const reducerSource = readFileSync(domainReducerPath, "utf8");
    for (const forbidden of [
      "FileManager",
      "UserDefaults",
      "SwiftData",
      "SwiftUI",
      "URLSession",
      "PathStagePlanningAIService",
      "@unchecked Sendable",
    ]) {
      expect(reducerSource).not.toContain(forbidden);
    }
  }, 30_000);
});

function initialState(): PlanningMockFlowState {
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
  };
}

type TransitionFixture = {
  id: string;
  initial: Record<string, any>;
  input: Record<string, any>;
  expected: {
    accepted: boolean;
    code: string;
    route: PlanningMockFlowState["route"];
    status: PlanningMockFlowState["status"];
    effectTypes: string[];
    aggregateVersion: number | null;
    facts: Record<string, unknown>;
  };
};

function readTransitionCases(group: "valid" | "invalid"): TransitionFixture[] {
  const file = join(
    repoRoot,
    `tests/fixtures/planning-mock-flow-engine/${group}/transitions.json`,
  );
  return JSON.parse(readFileSync(file, "utf8")).cases as TransitionFixture[];
}

function fixtureState(input: Record<string, any>): PlanningMockFlowState {
  const active = input.activeRequest;
  const responsibility = active?.responsibility as PlanningMockResponsibility | undefined;
  return {
    ...initialState(),
    route: input.route,
    status: input.status,
    aggregateVersion: input.aggregateVersion,
    processedCommandIds: input.processedCommandIds ?? [],
    facts: input.facts ?? {},
    activeRequest: responsibility
      ? {
          requestId: active.requestId ?? `request-old:${responsibility}`,
          requestFingerprint:
            active.requestFingerprint ?? `fingerprint-old:${responsibility}`,
          responsibility,
          goalId: active.goalId ?? "goal-1",
          targetId:
            active.targetId ??
            (responsibility === "current_quest"
              ? "stage-2"
              : responsibility === "milestones"
                ? "quest-1"
                : responsibility === "steps"
                  ? "milestone-1"
                  : null),
          issuedAt: active.issuedAt ?? "2026-07-15T04:00:00Z",
        }
      : null,
  };
}

function fixtureCommand(input: Record<string, any>): PlanningMockFlowCommand {
  return {
    schemaVersion: "1.0.0",
    commandId: input.commandId ?? "fixture-command",
    goalId: input.goalId === undefined ? "goal-1" : input.goalId,
    expectedAggregateVersion:
      input.expectedAggregateVersion === undefined ? 4 : input.expectedAggregateVersion,
    occurredAt: "2026-07-15T04:00:00Z",
    type: input.type,
    payload: input.payload,
  } as PlanningMockFlowCommand;
}

function fixtureEvent(
  input: Record<string, any>,
  state: PlanningMockFlowState,
): PlanningMockFlowEngineEvent {
  const identity = {
    requestId: input.requestId ?? state.activeRequest?.requestId ?? "missing-request",
    requestFingerprint:
      input.requestFingerprint ?? state.activeRequest?.requestFingerprint ?? "missing-fingerprint",
  };
  switch (input.type) {
    case "goal_analysis_ready":
    case "position_follow_up_required":
    case "current_quest_confirmed":
    case "milestones_confirmed":
    case "response_stale":
      return { type: input.type, ...identity };
    case "position_confirmed":
      return { type: input.type, ...identity, currentStageId: input.currentStageId };
    case "steps_confirmed":
      return { type: input.type, ...identity, milestoneId: input.milestoneId };
    case "request_failed":
      return { type: input.type, ...identity, error: input.error };
    case "today_link_confirmed":
      return { type: input.type, requestId: input.requestId, stepId: input.stepId };
    default:
      throw new Error(`unknown fixture event: ${String(input.type)}`);
  }
}
