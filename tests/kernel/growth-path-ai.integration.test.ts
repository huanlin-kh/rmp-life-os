import { readFileSync } from "node:fs";

import { describe, expect, test } from "vitest";

import type {
  GoalAnalysisCandidate,
  PlanningAICandidate,
  PlanningAggregate,
  PlanningCommand,
} from "../../src/core/planning-contract";
import type {
  GrowthPathAIRequest,
  GrowthPathAIResponse,
} from "../../src/core/growth-path-ai-contract";
import { runGrowthPathAIEngine } from "../../src/core/growth-path-ai-engine";
import { transitionPlanningAggregate } from "../../src/core/planning-state-machine";

const occurredAt = "2026-07-27T03:00:00.000Z";

describe("Growth Path AI integration", () => {
  test("accepts one validated growth-path candidate through the frozen Command lifecycle", () => {
    let aggregate: PlanningAggregate | null = null;
    aggregate = apply(aggregate, command("create_goal", 0, {
      goalId: "goal-1",
      originalText: "上架应用",
      deadline: "2027-01-09",
      optionalContext: "本地优先",
    }));
    aggregate = apply(aggregate, command("start_goal_analysis", aggregate.aggregateVersion, {
      generationId: "generation-analysis",
      requestFingerprint: "fingerprint-analysis",
    }));

    const request = makeRequest(aggregate);
    const response = makeResponse(request);
    const fixtureCandidate = sharedFixtureCandidate();
    expect(response.candidate).toEqual(fixtureCandidate);
    expect(response.candidate.domain).toBe(fixtureCandidate.domain);
    expect(response.candidate.stages).toEqual(fixtureCandidate.stages);
    expect(response.candidate.summaryPath).toEqual(fixtureCandidate.summaryPath);
    const engineResult = runGrowthPathAIEngine(request, response);
    expect(engineResult.ok).toBe(true);
    if (!engineResult.ok) return;

    aggregate = apply(
      aggregate,
      command("accept_goal_analysis_candidate", aggregate.aggregateVersion, engineResult.patch),
    );

    expect(aggregate.aggregateVersion).toBe(3);
    expect(aggregate.goal.status).toBe("ready_for_positioning");
    expect(aggregate.goal.normalizedText).toBe(response.candidate.normalizedText);
    expect(aggregate.roadmaps).toHaveLength(1);
    expect(aggregate.stages).toHaveLength(3);
    expect(aggregate.quests).toEqual([]);
    expect(aggregate.milestones).toEqual([]);
    expect(aggregate.steps).toEqual([]);
    expect(aggregate.aiGenerations).toHaveLength(1);
    expect(aggregate.aiGenerations[0]).toMatchObject({
      id: request.generationId,
      responsibility: "goal_analysis",
      requestFingerprint: request.requestFingerprint,
      status: "succeeded",
    });
    expect(aggregate.events).toHaveLength(3);
    expect(aggregate.events.map(({ aggregateVersion }) => aggregateVersion)).toEqual([1, 2, 3]);
  });

  test("stale output cannot produce a Command or change canonical state", () => {
    let aggregate: PlanningAggregate | null = null;
    aggregate = apply(aggregate, command("create_goal", 0, {
      goalId: "goal-1",
      originalText: "上架应用",
      deadline: "2027-01-09",
      optionalContext: null,
    }));
    aggregate = apply(aggregate, command("start_goal_analysis", aggregate.aggregateVersion, {
      generationId: "generation-analysis",
      requestFingerprint: "fingerprint-analysis",
    }));
    const before = structuredClone(aggregate);
    const request = makeRequest(aggregate);
    const stale = { ...makeResponse(request), requestFingerprint: "fingerprint-stale" };

    expect(runGrowthPathAIEngine(request, stale)).toEqual({
      ok: false,
      errors: ["response requestFingerprint does not match the active request"],
    });
    expect(aggregate).toEqual(before);
    expect(aggregate.goal.status).toBe("analyzing");
    expect(aggregate.roadmaps).toEqual([]);
    expect(aggregate.events).toHaveLength(2);
  });
});

function makeRequest(aggregate: PlanningAggregate): GrowthPathAIRequest {
  return {
    schemaVersion: "1.0.0",
    requestId: "request-analysis",
    generationId: "generation-analysis",
    aggregateId: aggregate.id,
    expectedAggregateVersion: aggregate.aggregateVersion,
    requestFingerprint: "fingerprint-analysis",
    knowledgeVersion: "1.0.0",
    promptVersion: "growth-path-ai.prompt.v1",
    outputSchemaVersion: "1.0.0",
    input: {
      goalText: aggregate.goal.originalText,
      deadline: aggregate.goal.deadline,
      optionalContext: aggregate.goal.optionalContext,
    },
  };
}

function makeResponse(request: GrowthPathAIRequest): GrowthPathAIResponse {
  const candidate = sharedFixtureCandidate();
  return {
    schemaVersion: "1.0.0",
    requestId: request.requestId,
    generationId: request.generationId,
    requestFingerprint: request.requestFingerprint,
    responsibility: "goal_analysis",
    candidate,
    audit: {
      knowledgeVersion: request.knowledgeVersion,
      promptVersion: request.promptVersion,
      outputSchemaVersion: request.outputSchemaVersion,
      modelIdentifier: "provider/model-version",
      providerRequestId: "provider-request-1",
      startedAt: occurredAt,
      completedAt: "2026-07-27T03:00:01.000Z",
      latencyMilliseconds: 1000,
      rawResponse: "raw",
      validationResult: { ok: true, errors: [] },
    },
  };
}

function sharedFixtureCandidate(): GoalAnalysisCandidate {
  const fixture = JSON.parse(
    readFileSync("tests/fixtures/planning/valid/ai-candidates.json", "utf8"),
  ) as { value: PlanningAICandidate[] };
  return fixture.value[0] as GoalAnalysisCandidate;
}

function apply(
  aggregate: PlanningAggregate | null,
  planningCommand: PlanningCommand,
): PlanningAggregate {
  const before = aggregate ? structuredClone(aggregate) : null;
  const result = transitionPlanningAggregate(aggregate, planningCommand);
  expect(aggregate).toEqual(before);
  if (!result.ok) throw new Error(`${result.code}: ${result.message}`);
  return result.aggregate;
}

function command<T extends PlanningCommand["type"]>(
  type: T,
  expectedAggregateVersion: number,
  payload: Extract<PlanningCommand, { type: T }>["payload"],
): Extract<PlanningCommand, { type: T }> {
  return {
    commandId: `growth-path-${type}-${expectedAggregateVersion}`,
    aggregateId: "goal-1",
    expectedAggregateVersion,
    actor: "user",
    occurredAt,
    type,
    payload,
  } as Extract<PlanningCommand, { type: T }>;
}
