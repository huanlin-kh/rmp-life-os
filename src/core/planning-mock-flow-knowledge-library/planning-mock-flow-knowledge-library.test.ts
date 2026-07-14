import { describe, expect, test } from "vitest";

import {
  PLANNING_MOCK_FLOW_KNOWLEDGE,
  PLANNING_MOCK_FLOW_ROUTES,
  canNavigate,
  deriveResumeRoute,
  flowRule,
  generationRule,
  validatePlanningMockFlowKnowledgeLibrary,
  type PlanningMockFlowKnowledgeLibrary,
} from ".";

type Mutable<T> = {
  -readonly [Key in keyof T]: T[Key] extends readonly (infer Item)[]
    ? Mutable<Item>[]
    : T[Key] extends object
      ? Mutable<T[Key]>
      : T[Key];
};

function cloneLibrary(): Mutable<PlanningMockFlowKnowledgeLibrary> {
  return structuredClone(
    PLANNING_MOCK_FLOW_KNOWLEDGE,
  ) as unknown as Mutable<PlanningMockFlowKnowledgeLibrary>;
}

describe("Planning Mock Flow Knowledge Library", () => {
  test("defines the nine canonical routes in product order", () => {
    expect(PLANNING_MOCK_FLOW_ROUTES).toEqual([
      "goal_input",
      "goal_understanding",
      "stage_selection",
      "position_follow_up",
      "quest_generation",
      "current_quest",
      "milestones",
      "steps",
      "today_action",
    ]);
  });

  test("passes complete Library integrity validation", () => {
    expect(validatePlanningMockFlowKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("locks route prerequisites and legal forward navigation", () => {
    expect(flowRule("current_quest").requires).toContain("exactly_one_current_quest");
    expect(canNavigate("current_quest", "milestones")).toBe(true);
    expect(canNavigate("goal_understanding", "milestones")).toBe(false);
    expect(canNavigate("stage_selection", "position_follow_up")).toBe(true);
    expect(canNavigate("stage_selection", "quest_generation")).toBe(true);
  });

  test("locks progressive generation scope", () => {
    expect(generationRule("initial").allowedEntities).toEqual(["goal", "roadmap", "stage"]);
    expect(generationRule("current_quest").scope).toBe("exactly_one_current_quest");
    expect(generationRule("milestones").scope).toBe("current_quest_only");
    expect(generationRule("steps").scope).toBe("opened_milestone_only");
    expect(PLANNING_MOCK_FLOW_KNOWLEDGE.limits.questTransitionMinimumMilliseconds).toBe(3000);
  });

  test("resumes at the deepest legal confirmed route", () => {
    expect(deriveResumeRoute({})).toBe("goal_input");
    expect(deriveResumeRoute({ hasGoal: true, hasGoalUnderstanding: true })).toBe(
      "goal_understanding",
    );
    expect(
      deriveResumeRoute({
        hasGoal: true,
        hasGoalUnderstanding: true,
        goalUnderstandingConfirmed: true,
        hasStageSkeleton: true,
      }),
    ).toBe("stage_selection");
    expect(
      deriveResumeRoute({
        hasGoal: true,
        hasGoalUnderstanding: true,
        goalUnderstandingConfirmed: true,
        hasStageSkeleton: true,
        selectedStageId: "stage-2",
        positioningStatus: "awaiting_follow_up",
      }),
    ).toBe("position_follow_up");
  });

  test("does not infer Quest success from a running generation", () => {
    expect(
      deriveResumeRoute({
        hasGoal: true,
        hasGoalUnderstanding: true,
        goalUnderstandingConfirmed: true,
        hasStageSkeleton: true,
        selectedStageId: "stage-2",
        positioningStatus: "confirmed",
        questGenerationStatus: "running",
      }),
    ).toBe("quest_generation");
  });

  test("resumes confirmed Quest, Milestones, Steps, and Today link in depth order", () => {
    const base = {
      hasGoal: true,
      hasGoalUnderstanding: true,
      goalUnderstandingConfirmed: true,
      hasStageSkeleton: true,
      selectedStageId: "stage-2",
      positioningStatus: "confirmed" as const,
      questGenerationStatus: "confirmed" as const,
      hasCurrentQuest: true,
    };

    expect(deriveResumeRoute(base)).toBe("current_quest");
    expect(deriveResumeRoute({ ...base, hasMilestones: true })).toBe("milestones");
    expect(
      deriveResumeRoute({
        ...base,
        hasMilestones: true,
        openedMilestoneId: "milestone-1",
        hasOpenedMilestoneSteps: true,
      }),
    ).toBe("steps");
    expect(
      deriveResumeRoute({
        ...base,
        hasMilestones: true,
        openedMilestoneId: "milestone-1",
        hasOpenedMilestoneSteps: true,
        hasTodayActionLink: true,
      }),
    ).toBe("today_action");
  });

  test("deep-freezes the complete authoritative knowledge graph", () => {
    expectFrozenGraph(PLANNING_MOCK_FLOW_KNOWLEDGE);
    expectFrozenGraph(PLANNING_MOCK_FLOW_ROUTES);

    const mutable = PLANNING_MOCK_FLOW_KNOWLEDGE as unknown as {
      limits: { maximumPositionFollowUps: number };
    };
    expect(() => {
      mutable.limits.maximumPositionFollowUps = 4;
    }).toThrow(TypeError);
  });

  test("rejects duplicate routes and missing core questions", () => {
    const library = cloneLibrary();
    library.routes.push(structuredClone(library.routes[0]));
    library.routes[1].coreQuestion = "";

    expect(validatePlanningMockFlowKnowledgeLibrary(library).errors).toEqual(
      expect.arrayContaining([
        "routes contains duplicate route: goal_input",
        "routes.goal_understanding.coreQuestion must not be empty",
      ]),
    );
  });

  test("rejects more than three positioning follow-ups", () => {
    const library = cloneLibrary();
    library.limits.maximumPositionFollowUps = 4;

    expect(validatePlanningMockFlowKnowledgeLibrary(library).errors).toContain(
      "limits.maximumPositionFollowUps must be 3",
    );
  });

  test("rejects a route graph that skips confirmed positioning", () => {
    const library = cloneLibrary();
    const currentQuest = library.routes.find((rule) => rule.route === "current_quest");
    if (!currentQuest) {
      throw new Error("missing current_quest test fixture");
    }
    currentQuest.requires = currentQuest.requires.filter(
      (requirement) => requirement !== "position_confirmed",
    );

    expect(validatePlanningMockFlowKnowledgeLibrary(library).errors).toContain(
      "routes.current_quest.requires must include position_confirmed",
    );
  });

  test("rejects eager future Quest generation", () => {
    const library = cloneLibrary();
    const initial = library.generation.find((rule) => rule.kind === "initial");
    if (!initial) {
      throw new Error("missing initial generation test fixture");
    }
    initial.allowedEntities.push("quest");

    expect(validatePlanningMockFlowKnowledgeLibrary(library).errors).toContain(
      "generation.initial.allowedEntities must contain only goal, roadmap, stage",
    );
  });

  test("rejects eager Milestone and Step generation", () => {
    const library = cloneLibrary();
    const initial = library.generation.find((rule) => rule.kind === "initial");
    const milestones = library.generation.find((rule) => rule.kind === "milestones");
    if (!initial || !milestones) {
      throw new Error("missing generation test fixture");
    }
    initial.allowedEntities.push("milestone");
    milestones.allowedEntities.push("step");

    expect(validatePlanningMockFlowKnowledgeLibrary(library).errors).toEqual(
      expect.arrayContaining([
        "generation.initial.allowedEntities must contain only goal, roadmap, stage",
        "generation.milestones.allowedEntities must contain only milestone",
      ]),
    );
  });

  test("rejects back navigation that decrements aggregate version", () => {
    const library = cloneLibrary();
    library.routes[1].backVersionPolicy = "decrement";

    expect(validatePlanningMockFlowKnowledgeLibrary(library).errors).toContain(
      "routes.goal_understanding.backVersionPolicy must be preserve",
    );
  });
});

function expectFrozenGraph(value: unknown): void {
  if (value === null || typeof value !== "object") {
    return;
  }

  expect(Object.isFrozen(value)).toBe(true);
  for (const nested of Object.values(value as Record<string, unknown>)) {
    expectFrozenGraph(nested);
  }
}
