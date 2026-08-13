import type {
  Milestone,
  PlanningAggregate,
  PlanningBusinessValidationResult,
  PlanningValidationIssue,
  Stage,
} from "./types";
import { validatePlanningSchema } from "./validate-schema";

export function validatePlanningAggregate(value: unknown): PlanningBusinessValidationResult {
  const schema = validatePlanningSchema("planning-aggregate", value);
  if (!schema.valid) {
    return {
      ok: false,
      issues: schema.errors.map((message) => issue("SCHEMA_VALIDATION", "/", message)),
    };
  }

  const aggregate = value as PlanningAggregate;
  const issues: PlanningValidationIssue[] = [];
  validateIds(aggregate, issues);
  validateReferences(aggregate, issues);
  validateOrders(aggregate, issues);
  validateCycles(aggregate.stages, "stages", issues);
  validateCycles(aggregate.milestones, "milestones", issues);
  validateCardinalities(aggregate, issues);
  validateCurrentEntities(aggregate, issues);
  validateRecommendedSteps(aggregate, issues);

  return { ok: issues.length === 0, issues };
}

function validateIds(aggregate: PlanningAggregate, issues: PlanningValidationIssue[]): void {
  const entities = [
    aggregate.goal,
    ...aggregate.roadmapVersions,
    ...aggregate.roadmaps,
    ...aggregate.stages,
    ...aggregate.quests,
    ...aggregate.milestones,
    ...aggregate.steps,
    ...aggregate.positioningSessions,
    ...aggregate.aiGenerations,
    ...aggregate.userCorrections,
    ...aggregate.events,
    ...aggregate.todayActionLinks,
  ];
  const seen = new Set<string>();
  for (const entity of entities) {
    if (seen.has(entity.id)) {
      issues.push(issue("DUPLICATE_ID", `/entities/${entity.id}`, `duplicate entity id: ${entity.id}`));
    }
    seen.add(entity.id);
  }
}

function validateReferences(aggregate: PlanningAggregate, issues: PlanningValidationIssue[]): void {
  const roadmapIds = new Set(aggregate.roadmaps.map(({ id }) => id));
  const versionIds = new Set(aggregate.roadmapVersions.map(({ id }) => id));
  const stageIds = new Set(aggregate.stages.map(({ id }) => id));
  const questIds = new Set(aggregate.quests.map(({ id }) => id));
  const milestoneIds = new Set(aggregate.milestones.map(({ id }) => id));
  const stepIds = new Set(aggregate.steps.map(({ id }) => id));

  if (aggregate.goal.activeRoadmapVersionId && !versionIds.has(aggregate.goal.activeRoadmapVersionId)) {
    addDangling("/goal/activeRoadmapVersionId", aggregate.goal.activeRoadmapVersionId, issues);
  }
  for (const roadmap of aggregate.roadmaps) {
    checkReference(roadmapIds, roadmap.id, `/roadmaps/${roadmap.id}/id`, issues);
    checkReference(versionIds, roadmap.versionId, `/roadmaps/${roadmap.id}/versionId`, issues);
    if (roadmap.activeStageId) {
      checkReference(stageIds, roadmap.activeStageId, `/roadmaps/${roadmap.id}/activeStageId`, issues);
    }
  }
  for (const stage of aggregate.stages) {
    checkReference(roadmapIds, stage.roadmapId, `/stages/${stage.id}/roadmapId`, issues);
    for (const reference of [...stage.dependencyIds, ...stage.parallelStageIds]) {
      checkReference(stageIds, reference, `/stages/${stage.id}/references`, issues);
    }
  }
  for (const quest of aggregate.quests) {
    checkReference(versionIds, quest.roadmapVersionId, `/quests/${quest.id}/roadmapVersionId`, issues);
    checkReference(stageIds, quest.stageId, `/quests/${quest.id}/stageId`, issues);
  }
  for (const milestone of aggregate.milestones) {
    checkReference(questIds, milestone.questId, `/milestones/${milestone.id}/questId`, issues);
    for (const reference of milestone.dependencyIds) {
      checkReference(milestoneIds, reference, `/milestones/${milestone.id}/dependencyIds`, issues);
    }
  }
  for (const step of aggregate.steps) {
    checkReference(milestoneIds, step.milestoneId, `/steps/${step.id}/milestoneId`, issues);
  }
  for (const session of aggregate.positioningSessions) {
    checkReference(versionIds, session.roadmapVersionId, `/positioningSessions/${session.id}/roadmapVersionId`, issues);
    for (const reference of [
      ...session.completedStageIds,
      ...session.upcomingStageIds,
      ...(session.currentStageId ? [session.currentStageId] : []),
    ]) {
      checkReference(stageIds, reference, `/positioningSessions/${session.id}/stageIds`, issues);
    }
  }
  for (const link of aggregate.todayActionLinks) {
    checkReference(stepIds, link.stepId, `/todayActionLinks/${link.id}/stepId`, issues);
  }
}

function validateOrders(aggregate: PlanningAggregate, issues: PlanningValidationIssue[]): void {
  for (const roadmap of aggregate.roadmaps) {
    checkContiguous(
      aggregate.stages.filter(({ roadmapId }) => roadmapId === roadmap.id),
      `/roadmaps/${roadmap.id}/stages`,
      issues,
    );
  }
  for (const quest of aggregate.quests) {
    checkContiguous(
      aggregate.milestones.filter(({ questId }) => questId === quest.id),
      `/quests/${quest.id}/milestones`,
      issues,
    );
  }
  for (const milestone of aggregate.milestones) {
    checkContiguous(
      aggregate.steps.filter(({ milestoneId }) => milestoneId === milestone.id),
      `/milestones/${milestone.id}/steps`,
      issues,
    );
  }
}

function validateCycles(
  entities: Array<Stage | Milestone>,
  path: string,
  issues: PlanningValidationIssue[],
): void {
  const dependencies = new Map(entities.map((entity) => [entity.id, entity.dependencyIds]));
  const visiting = new Set<string>();
  const visited = new Set<string>();

  const visit = (id: string): boolean => {
    if (visiting.has(id)) return true;
    if (visited.has(id)) return false;
    visiting.add(id);
    for (const dependency of dependencies.get(id) ?? []) {
      if (dependencies.has(dependency) && visit(dependency)) return true;
    }
    visiting.delete(id);
    visited.add(id);
    return false;
  };

  if (entities.some(({ id }) => visit(id))) {
    issues.push(issue("DEPENDENCY_CYCLE", `/${path}`, `${path} dependency graph contains a cycle`));
  }
}

function validateCardinalities(aggregate: PlanningAggregate, issues: PlanningValidationIssue[]): void {
  for (const roadmap of aggregate.roadmaps) {
    const count = aggregate.stages.filter(({ roadmapId }) => roadmapId === roadmap.id).length;
    if (count < 3 || count > 8) {
      issues.push(issue("INVALID_STAGE_COUNT", `/roadmaps/${roadmap.id}/stages`, "roadmap must contain 3 to 8 Stages"));
    }
  }
  for (const quest of aggregate.quests) {
    const count = aggregate.milestones.filter(({ questId }) => questId === quest.id).length;
    if (count > 0 && (count < 3 || count > 6)) {
      issues.push(issue("INVALID_MILESTONE_COUNT", `/quests/${quest.id}/milestones`, "generated Quest must contain 3 to 6 Milestones"));
    }
  }
}

function validateCurrentEntities(aggregate: PlanningAggregate, issues: PlanningValidationIssue[]): void {
  for (const roadmap of aggregate.roadmaps.filter(({ status }) => status === "active")) {
    const current = aggregate.stages.filter(
      ({ roadmapId, status }) => roadmapId === roadmap.id && status === "current",
    );
    if (current.length !== 1 || roadmap.activeStageId !== current[0]?.id) {
      issues.push(issue("CURRENT_STAGE_COUNT", `/roadmaps/${roadmap.id}/activeStageId`, "active Roadmap must have exactly one matching current Stage"));
    }
  }
  const currentQuestStatuses = new Set(["generating", "ready", "active", "blocked"]);
  const currentQuests = aggregate.quests.filter(({ status }) => currentQuestStatuses.has(status));
  if (currentQuests.length > 1) {
    issues.push(issue("CURRENT_QUEST_COUNT", "/quests", "Goal may have at most one current Quest"));
  }
}

function validateRecommendedSteps(aggregate: PlanningAggregate, issues: PlanningValidationIssue[]): void {
  for (const milestone of aggregate.milestones) {
    const steps = aggregate.steps.filter(({ milestoneId }) => milestoneId === milestone.id);
    if (steps.length > 0 && steps.filter(({ isRecommended }) => isRecommended).length !== 1) {
      issues.push(issue("RECOMMENDED_STEP_COUNT", `/milestones/${milestone.id}/steps`, "generated Step set must have exactly one recommended Step"));
    }
  }
}

function checkContiguous(
  entities: Array<{ order: number }>,
  path: string,
  issues: PlanningValidationIssue[],
): void {
  if (entities.length === 0) return;
  const actual = entities.map(({ order }) => order).sort((a, b) => a - b);
  if (actual.some((order, index) => order !== index + 1)) {
    issues.push(issue("NON_CONTIGUOUS_ORDER", path, "order values must be contiguous and start at 1"));
  }
}

function checkReference(
  validIds: Set<string>,
  reference: string,
  path: string,
  issues: PlanningValidationIssue[],
): void {
  if (!validIds.has(reference)) addDangling(path, reference, issues);
}

function addDangling(path: string, reference: string, issues: PlanningValidationIssue[]): void {
  issues.push(issue("DANGLING_REFERENCE", path, `reference does not exist: ${reference}`));
}

function issue(code: string, path: string, message: string): PlanningValidationIssue {
  return { code, path, message };
}
