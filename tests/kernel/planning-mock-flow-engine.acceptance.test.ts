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
