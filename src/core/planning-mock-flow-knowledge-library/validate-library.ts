import { PLANNING_MOCK_FLOW_KNOWLEDGE } from "./library";
import type {
  PlanningMockFlowKnowledgeLibrary,
  PlanningMockFlowKnowledgeValidation,
  PlanningMockFlowRoute,
} from "./types";

const EXPECTED_ROUTES = [
  "goal_input",
  "goal_understanding",
  "stage_selection",
  "position_follow_up",
  "quest_generation",
  "current_quest",
  "milestones",
  "steps",
  "today_action",
] as const satisfies readonly PlanningMockFlowRoute[];

const EXPECTED_STATUSES = [
  "idle",
  "loading",
  "content",
  "empty",
  "failed",
  "retrying",
  "stale",
] as const;

const EXPECTED_FORWARD: Readonly<Record<PlanningMockFlowRoute, readonly PlanningMockFlowRoute[]>> = {
  goal_input: ["goal_understanding"],
  goal_understanding: ["stage_selection"],
  stage_selection: ["position_follow_up", "quest_generation"],
  position_follow_up: ["position_follow_up", "quest_generation"],
  quest_generation: ["current_quest"],
  current_quest: ["milestones"],
  milestones: ["steps"],
  steps: ["today_action"],
  today_action: [],
};

const EXPECTED_GENERATION = {
  initial: { allowedEntities: ["goal", "roadmap", "stage"], scope: "goal_only" },
  positioning: { allowedEntities: ["positioning_session"], scope: "selected_stage_only" },
  current_quest: { allowedEntities: ["quest"], scope: "exactly_one_current_quest" },
  milestones: { allowedEntities: ["milestone"], scope: "current_quest_only" },
  steps: { allowedEntities: ["step"], scope: "opened_milestone_only" },
  today_link: { allowedEntities: ["today_action_link"], scope: "selected_step_only" },
} as const;

export function validatePlanningMockFlowKnowledgeLibrary(
  library: PlanningMockFlowKnowledgeLibrary = PLANNING_MOCK_FLOW_KNOWLEDGE,
): PlanningMockFlowKnowledgeValidation {
  const errors: string[] = [];
  const seenRoutes = new Set<string>();

  for (const rule of library.routes) {
    if (seenRoutes.has(rule.route)) {
      errors.push(`routes contains duplicate route: ${rule.route}`);
    }
    seenRoutes.add(rule.route);

    if (rule.coreQuestion.trim().length === 0) {
      errors.push(`routes.${rule.route}.coreQuestion must not be empty`);
    }
    if (rule.backVersionPolicy !== "preserve") {
      errors.push(`routes.${rule.route}.backVersionPolicy must be preserve`);
    }

    const expectedForward = EXPECTED_FORWARD[rule.route];
    if (!sameValues(rule.forward, expectedForward)) {
      errors.push(
        `routes.${rule.route}.forward must contain only ${expectedForward.join(", ")}`,
      );
    }
  }

  if (!sameValues(library.routes.map((rule) => rule.route), EXPECTED_ROUTES)) {
    errors.push("routes must contain the nine canonical routes in product order");
  }

  if (!sameValues(library.statuses, EXPECTED_STATUSES)) {
    errors.push("statuses must contain the seven canonical lifecycle statuses");
  }

  const currentQuest = library.routes.find((rule) => rule.route === "current_quest");
  if (!currentQuest?.requires.includes("position_confirmed")) {
    errors.push("routes.current_quest.requires must include position_confirmed");
  }
  if (!currentQuest?.requires.includes("exactly_one_current_quest")) {
    errors.push("routes.current_quest.requires must include exactly_one_current_quest");
  }

  const seenGeneration = new Set<string>();
  for (const rule of library.generation) {
    if (seenGeneration.has(rule.kind)) {
      errors.push(`generation contains duplicate kind: ${rule.kind}`);
    }
    seenGeneration.add(rule.kind);

    const expected = EXPECTED_GENERATION[rule.kind];
    if (!sameValues(rule.allowedEntities, expected.allowedEntities)) {
      errors.push(
        `generation.${rule.kind}.allowedEntities must contain only ${expected.allowedEntities.join(", ")}`,
      );
    }
    if (rule.scope !== expected.scope) {
      errors.push(`generation.${rule.kind}.scope must be ${expected.scope}`);
    }
  }

  if (!sameValues([...seenGeneration], Object.keys(EXPECTED_GENERATION))) {
    errors.push("generation must contain the six canonical progressive generation rules");
  }

  expectNumber(library.limits.minimumStageCount, 3, "limits.minimumStageCount", errors);
  expectNumber(library.limits.maximumStageCount, 8, "limits.maximumStageCount", errors);
  expectNumber(
    library.limits.maximumPositionFollowUps,
    3,
    "limits.maximumPositionFollowUps",
    errors,
  );
  expectNumber(
    library.limits.questTransitionMinimumMilliseconds,
    3000,
    "limits.questTransitionMinimumMilliseconds",
    errors,
  );

  return { ok: errors.length === 0, errors };
}

function expectNumber(actual: number, expected: number, path: string, errors: string[]): void {
  if (actual !== expected) {
    errors.push(`${path} must be ${expected}`);
  }
}

function sameValues(actual: readonly string[], expected: readonly string[]): boolean {
  return actual.length === expected.length && actual.every((value, index) => value === expected[index]);
}

