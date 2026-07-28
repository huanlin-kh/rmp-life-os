import { describe, expect, test } from "vitest";

import {
  PLANNING_HIERARCHY,
  PLANNING_KNOWLEDGE_LIBRARY,
  PLANNING_PATH_TYPES,
  canTransition,
  validatePlanningKnowledgeLibrary,
  type PlanningKnowledgeLibrary,
} from ".";

function cloneLibrary(): PlanningKnowledgeLibrary {
  return structuredClone(PLANNING_KNOWLEDGE_LIBRARY);
}

describe("Planning Knowledge Library", () => {
  test("passes library integrity validation", () => {
    expect(validatePlanningKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("defines the canonical planning hierarchy", () => {
    expect(PLANNING_HIERARCHY).toEqual([
      "goal",
      "roadmap",
      "stage",
      "quest",
      "milestone",
      "step",
    ]);
  });

  test("supports all approved path types", () => {
    expect(PLANNING_PATH_TYPES).toEqual([
      "linear",
      "parallel",
      "iterative",
      "exploratory",
      "maintenance",
      "hybrid",
    ]);
  });

  test("allows only documented status transitions", () => {
    expect(canTransition("goal", "draft", "analyzing")).toBe(true);
    expect(canTransition("goal", "draft", "active")).toBe(false);
    expect(canTransition("roadmap", "active", "replanning")).toBe(true);
    expect(canTransition("stage", "current", "completed")).toBe(true);
    expect(canTransition("step", "today", "pending")).toBe(true);
    expect(canTransition("ai_generation", "invalid", "retrying")).toBe(true);
    expect(canTransition("ai_generation", "failed", "running")).toBe(false);
  });

  test("locks generation cardinalities and lazy timing", () => {
    expect(PLANNING_KNOWLEDGE_LIBRARY.generation).toEqual({
      initialStageCount: { min: 3, max: 8 },
      summaryNodeCount: { min: 3, max: 6 },
      milestoneCount: { min: 3, max: 6 },
      positioningFollowUpCount: { min: 1, max: 3 },
      initialGeneratesFutureQuests: false,
      questGenerationRequiresResolvedPosition: true,
      milestoneGenerationRequiresActiveQuest: true,
      stepGenerationRequiresOpenedMilestone: true,
    });
  });

  test("requires evidence-gated completion", () => {
    expect(PLANNING_KNOWLEDGE_LIBRARY.evidence).toEqual({
      stageCompletionRequiresEvidence: true,
      milestoneCompletionRequiresEvidence: true,
      stepCompletionRequiresEvidence: true,
      uiCheckmarkCanCompleteDomainEntity: false,
    });
  });

  test("rejects duplicate entity statuses", () => {
    const library = cloneLibrary();
    library.lifecycles.goal.statuses.push("draft");

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "goal has duplicate status: draft",
    );
  });

  test("rejects transition endpoints outside the entity status set", () => {
    const library = cloneLibrary();
    library.lifecycles.goal.transitions.push({ from: "draft", to: "missing" });

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "goal transition draft->missing references unknown status",
    );
  });

  test("rejects a lifecycle without an initial status", () => {
    const library = cloneLibrary();
    library.lifecycles.quest.initialStatuses = [];

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "quest must define at least one initial status",
    );
  });

  test("rejects duplicate transition edges", () => {
    const library = cloneLibrary();
    library.lifecycles.stage.transitions.push({ from: "upcoming", to: "current" });

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "stage has duplicate transition: upcoming->current",
    );
  });

  test("rejects stage cardinality outside 3 to 8", () => {
    const library = cloneLibrary();
    library.generation.initialStageCount = { min: 2, max: 8 };

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "initialStageCount must be exactly 3...8",
    );
  });

  test("rejects milestone cardinality outside 3 to 6", () => {
    const library = cloneLibrary();
    library.generation.milestoneCount = { min: 3, max: 7 };

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "milestoneCount must be exactly 3...6",
    );
  });

  test("rejects eager future Quest generation", () => {
    const library = cloneLibrary();
    library.generation.initialGeneratesFutureQuests = true;

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "initial planning must not generate future Quests",
    );
  });

  test("rejects path type drift", () => {
    const library = cloneLibrary();
    library.pathTypes.push("waterfall");

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "pathTypes must match the six approved path types",
    );
  });

  test("rejects hierarchy naming drift", () => {
    const library = cloneLibrary();
    library.hierarchy[3] = "boss";

    expect(validatePlanningKnowledgeLibrary(library).errors).toContain(
      "hierarchy must be Goal -> Roadmap -> Stage -> Quest -> Milestone -> Step",
    );
  });
});
