import type {
  GoalAnalysisCandidate,
  PlanningAICandidate,
  PlanningBusinessValidationResult,
  PlanningValidationIssue,
} from "./types";
import { validatePlanningSchema } from "./validate-schema";

const PERSISTENCE_FIELDS = new Set([
  "status",
  "entityVersion",
  "schemaVersion",
  "createdAt",
  "updatedAt",
  "aggregateVersion",
  "activeStageId",
  "activeRoadmapVersionId",
  "history",
  "events",
]);

export function validatePlanningAICandidate(value: unknown): PlanningBusinessValidationResult {
  const issues: PlanningValidationIssue[] = [];
  if (!isRecord(value) || typeof value.responsibility !== "string") {
    return { ok: false, issues: [issue("SCHEMA_VALIDATION", "/", "candidate responsibility is missing")] };
  }

  for (const field of Object.keys(value)) {
    if (PERSISTENCE_FIELDS.has(field)) {
      issues.push(issue("PERSISTENCE_FIELD_IN_CANDIDATE", `/${field}`, `candidate cannot contain ${field}`));
    }
  }

  const schemaName = {
    goal_analysis: "goal-analysis-candidate",
    positioning: "positioning-candidate",
    current_quest: "quest-candidate",
    milestones: "milestone-candidate",
    steps: "step-candidate",
  }[value.responsibility] as
    | "goal-analysis-candidate"
    | "positioning-candidate"
    | "quest-candidate"
    | "milestone-candidate"
    | "step-candidate"
    | undefined;

  if (!schemaName) {
    issues.push(issue("SCHEMA_VALIDATION", "/responsibility", "unknown AI responsibility"));
    return { ok: false, issues };
  }

  const schema = validatePlanningSchema(schemaName, value);
  issues.push(...schema.errors.map((message) => issue("SCHEMA_VALIDATION", "/", message)));

  if (value.responsibility === "goal_analysis") {
    validateGoalAnalysis(value as unknown as GoalAnalysisCandidate, issues);
  }

  return { ok: issues.length === 0, issues };
}

function validateGoalAnalysis(
  candidate: GoalAnalysisCandidate,
  issues: PlanningValidationIssue[],
): void {
  if (candidate.confidence < 0.6 && candidate.warnings.length === 0) {
    issues.push(issue("LOW_CONFIDENCE_WITHOUT_WARNING", "/warnings", "low-confidence candidate must contain a warning"));
  }
  const stageIds = new Set(candidate.stages.map(({ id }) => id));
  for (const stage of candidate.stages) {
    for (const reference of [...stage.dependencyIds, ...stage.parallelStageIds]) {
      if (!stageIds.has(reference)) {
        issues.push(issue("DANGLING_REFERENCE", `/stages/${stage.id}`, `stage reference does not exist: ${reference}`));
      }
    }
  }
  for (const summary of candidate.summaryPath) {
    for (const reference of summary.sourceStageIds) {
      if (!stageIds.has(reference)) {
        issues.push(issue("DANGLING_REFERENCE", `/summaryPath/${summary.id}`, `summary Stage reference does not exist: ${reference}`));
      }
    }
  }
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function issue(code: string, path: string, message: string): PlanningValidationIssue {
  return { code, path, message };
}
