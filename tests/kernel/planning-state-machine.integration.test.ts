import { readFileSync } from "node:fs";
import { describe, expect, test, vi } from "vitest";

import type {
  GoalAnalysisCandidate,
  MilestoneCandidate,
  PlanningAICandidate,
  PlanningAggregate,
  PlanningCommand,
  PositioningCandidate,
  QuestCandidate,
  StepCandidate,
} from "../../src/core/planning-contract";
import { transitionPlanningAggregate } from "../../src/core/planning-state-machine";

const occurredAt = "2026-07-13T12:00:00.000Z";

describe("Planning Phase 1 command integration", () => {
  test("drives the lazy planning chain through one Today Action link", () => {
    const fixturePath = "tests/fixtures/planning/valid/ai-candidates.json";
    const fixtureBefore = readFileSync(fixturePath, "utf8");
    const [analysis, positioning, quest, milestones, steps] = candidates();
    const networkCall = vi.fn();
    vi.stubGlobal("fetch", networkCall);

    let aggregate: PlanningAggregate | null = null;
    aggregate = apply(aggregate, command("create_goal", 0, {
      goalId: "goal-1", originalText: "上架应用", deadline: "2027-01-09", optionalContext: "本地优先",
    }));
    aggregate = apply(aggregate, command("start_goal_analysis", aggregate.aggregateVersion, {
      generationId: "generation-analysis", requestFingerprint: "fingerprint-analysis",
    }));
    aggregate = apply(aggregate, command("accept_goal_analysis_candidate", aggregate.aggregateVersion, {
      generationId: "generation-analysis", requestFingerprint: "fingerprint-analysis", candidate: analysis,
    }));
    expect(aggregate.roadmaps[0].status).toBe("ready");
    expect(aggregate.quests).toEqual([]);

    aggregate = apply(aggregate, command("start_positioning", aggregate.aggregateVersion, { sessionId: "positioning-1" }));
    aggregate = apply(aggregate, command("resolve_positioning", aggregate.aggregateVersion, {
      sessionId: "positioning-1", candidate: positioning,
    }));
    aggregate = apply(aggregate, command("request_current_quest", aggregate.aggregateVersion, {
      generationId: "generation-quest", requestFingerprint: "fingerprint-quest",
    }));
    aggregate = apply(aggregate, command("accept_current_quest_candidate", aggregate.aggregateVersion, {
      generationId: "generation-quest", requestFingerprint: "fingerprint-quest", candidate: quest,
    }));
    aggregate = apply(aggregate, command("activate_quest", aggregate.aggregateVersion, { questId: "quest:generation-quest" }));
    expect(aggregate.quests).toHaveLength(1);
    expect(aggregate.quests[0].status).toBe("active");

    aggregate = apply(aggregate, command("request_milestones", aggregate.aggregateVersion, {
      generationId: "generation-milestones", requestFingerprint: "fingerprint-milestones", questId: "quest:generation-quest",
    }));
    aggregate = apply(aggregate, command("accept_milestone_candidate", aggregate.aggregateVersion, {
      generationId: "generation-milestones", requestFingerprint: "fingerprint-milestones",
      questId: "quest:generation-quest", candidate: milestones,
    }));
    expect(aggregate.milestones.length).toBeGreaterThanOrEqual(3);
    expect(aggregate.milestones.length).toBeLessThanOrEqual(6);
    expect(aggregate.steps).toEqual([]);

    const activeMilestoneId = aggregate.milestones[0].id;
    aggregate = apply(aggregate, command("activate_milestone", aggregate.aggregateVersion, { milestoneId: activeMilestoneId }));
    aggregate = apply(aggregate, command("request_steps", aggregate.aggregateVersion, {
      generationId: "generation-steps", requestFingerprint: "fingerprint-steps", milestoneId: activeMilestoneId,
    }));
    aggregate = apply(aggregate, command("accept_step_candidate", aggregate.aggregateVersion, {
      generationId: "generation-steps", requestFingerprint: "fingerprint-steps",
      milestoneId: activeMilestoneId, candidate: steps,
    }));
    aggregate = apply(aggregate, command("link_today_action", aggregate.aggregateVersion, {
      linkId: "today-link-1", stepId: aggregate.steps[0].id, taskItemId: "task-item-1",
    }));

    expect(aggregate.steps.every(({ milestoneId }) => milestoneId === activeMilestoneId)).toBe(true);
    expect(aggregate.milestones.slice(1).every(({ id }) => aggregate!.steps.every(({ milestoneId }) => milestoneId !== id))).toBe(true);
    expect(aggregate.todayActionLinks).toHaveLength(1);
    expect(aggregate.todayActionLinks[0]).not.toHaveProperty("title");
    expect(aggregate.todayActionLinks[0]).not.toHaveProperty("instruction");
    expect(aggregate.events).toHaveLength(aggregate.aggregateVersion);
    expect(aggregate.events.map(({ aggregateVersion }) => aggregateVersion)).toEqual(
      Array.from({ length: aggregate.aggregateVersion }, (_, index) => index + 1),
    );
    expect(networkCall).not.toHaveBeenCalled();
    expect(aggregate.aiGenerations.every(({ rawResponse }) => rawResponse === null)).toBe(true);
    expect(readFileSync(fixturePath, "utf8")).toBe(fixtureBefore);
    vi.unstubAllGlobals();
  });
});

function apply(aggregate: PlanningAggregate | null, planningCommand: PlanningCommand): PlanningAggregate {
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
    commandId: `integration-${type}-${expectedAggregateVersion}`,
    aggregateId: "goal-1", expectedAggregateVersion, actor: "user", occurredAt, type, payload,
  } as Extract<PlanningCommand, { type: T }>;
}

function candidates(): [GoalAnalysisCandidate, PositioningCandidate, QuestCandidate, MilestoneCandidate, StepCandidate] {
  const fixture = JSON.parse(readFileSync("tests/fixtures/planning/valid/ai-candidates.json", "utf8")) as { value: PlanningAICandidate[] };
  return fixture.value as [GoalAnalysisCandidate, PositioningCandidate, QuestCandidate, MilestoneCandidate, StepCandidate];
}
