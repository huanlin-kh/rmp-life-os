import { PLANNING_MOCK_RESPONSIBILITY_ORDER } from "./permissions";
import type {
  PlanningMockValidationIssue,
  PlanningMockValidationResult,
  PlanningMockResponsibility,
} from "./types";
import { validatePlanningMockFlowSchema } from "./validate-schema";
import { validatePlanningMockFlowViewState } from "./validate-view-state";

export function validatePlanningMockScenario(value: unknown): PlanningMockValidationResult {
  const issues: PlanningMockValidationIssue[] = [];
  const schema = validatePlanningMockFlowSchema("scenario", value);
  issues.push(
    ...schema.errors.map((message) => issue("SCHEMA_VALIDATION", "/", message)),
  );

  if (!isRecord(value)) {
    return { ok: false, issues };
  }

  const exchanges = Array.isArray(value.exchanges) ? value.exchanges : [];
  const responsibilities: PlanningMockResponsibility[] = [];
  let currentQuestCount = 0;

  exchanges.forEach((exchange, index) => {
    if (!isRecord(exchange)) return;
    const request = isRecord(exchange.request) ? exchange.request : {};
    const response = isRecord(exchange.response) ? exchange.response : {};
    const path = `/exchanges/${index}`;

    const requestFingerprint = request.requestFingerprint;
    const responseFingerprint = response.requestFingerprint;
    if (!nonEmpty(requestFingerprint)) {
      issues.push(issue("MISSING_FINGERPRINT", `${path}/request/requestFingerprint`, "request fingerprint is required"));
    }
    if (!nonEmpty(responseFingerprint)) {
      issues.push(issue("MISSING_FINGERPRINT", `${path}/response/requestFingerprint`, "response fingerprint is required"));
    }

    if (
      nonEmpty(requestFingerprint) &&
      nonEmpty(responseFingerprint) &&
      (requestFingerprint !== responseFingerprint ||
        request.requestId !== response.requestId ||
        request.responsibility !== response.responsibility)
    ) {
      issues.push(issue("STALE_RESPONSE", `${path}/response`, "response does not match its active request"));
    }

    if (isResponsibility(request.responsibility)) {
      responsibilities.push(request.responsibility);
      if (request.responsibility === "current_quest") currentQuestCount += 1;
      validateCandidate(request.responsibility, request, response.candidate, path, issues);
    }
  });

  if (currentQuestCount > 1) {
    issues.push(issue("CURRENT_QUEST_COUNT", "/exchanges", "scenario must contain exactly one current Quest response"));
  }

  validateProgressiveOrder(responsibilities, issues);

  const checkpoints = Array.isArray(value.checkpoints) ? value.checkpoints : [];
  checkpoints.forEach((checkpoint, index) => {
    const result = validatePlanningMockFlowViewState(checkpoint);
    issues.push(
      ...result.issues.map((item) => ({
        ...item,
        path: `/checkpoints/${index}${item.path === "/" ? "" : item.path}`,
      })),
    );
  });

  return { ok: issues.length === 0, issues: deduplicate(issues) };
}

function validateCandidate(
  responsibility: PlanningMockResponsibility,
  request: Record<string, unknown>,
  candidateValue: unknown,
  exchangePath: string,
  issues: PlanningMockValidationIssue[],
): void {
  if (!isRecord(candidateValue)) return;

  if (responsibility === "goal_analysis") {
    const stages = Array.isArray(candidateValue.stages) ? candidateValue.stages : [];
    if (stages.length < 3 || stages.length > 8) {
      issues.push(issue("STAGE_COUNT", `${exchangePath}/response/candidate/stages`, "goal analysis must contain 3 to 8 Stages"));
    }
    if (["quests", "milestones", "steps"].some((key) => key in candidateValue)) {
      issues.push(issue("PROGRESSIVE_GENERATION", `${exchangePath}/response/candidate`, "initial generation contains eager detail"));
    }
  }

  if (responsibility === "milestones") {
    const milestones = Array.isArray(candidateValue.milestones) ? candidateValue.milestones : [];
    if (milestones.length < 3 || milestones.length > 6) {
      issues.push(issue("MILESTONE_COUNT", `${exchangePath}/response/candidate/milestones`, "current Quest must contain 3 to 6 Milestones"));
    }
    if ("steps" in candidateValue) {
      issues.push(issue("PROGRESSIVE_GENERATION", `${exchangePath}/response/candidate`, "Milestone generation contains eager Steps"));
    }
  }

  if (responsibility === "steps") {
    const targetId = request.targetId;
    const steps = Array.isArray(candidateValue.steps) ? candidateValue.steps : [];
    if (
      !nonEmpty(targetId) ||
      steps.some((step) => !isRecord(step) || step.milestoneId !== targetId)
    ) {
      issues.push(issue("STEP_SCOPE", `${exchangePath}/response/candidate/steps`, "Steps must belong only to the requested Milestone"));
    }
  }
}

function validateProgressiveOrder(
  responsibilities: readonly PlanningMockResponsibility[],
  issues: PlanningMockValidationIssue[],
): void {
  const positions = responsibilities.map((responsibility) =>
    PLANNING_MOCK_RESPONSIBILITY_ORDER.indexOf(responsibility),
  );
  const nonDecreasing = positions.every((position, index) => index === 0 || position >= positions[index - 1]);
  const includesEveryResponsibility = PLANNING_MOCK_RESPONSIBILITY_ORDER.every((responsibility) =>
    responsibilities.includes(responsibility),
  );

  if (!nonDecreasing || !includesEveryResponsibility) {
    issues.push(
      issue(
        "PROGRESSIVE_GENERATION",
        "/exchanges",
        "generation must follow goal analysis, positioning, current Quest, Milestones, then Steps",
      ),
    );
  }
}

function deduplicate(issues: readonly PlanningMockValidationIssue[]): PlanningMockValidationIssue[] {
  const seen = new Set<string>();
  return issues.filter((item) => {
    const key = `${item.code}:${item.path}:${item.message}`;
    if (seen.has(key)) return false;
    seen.add(key);
    return true;
  });
}

function issue(
  code: PlanningMockValidationIssue["code"],
  path: string,
  message: string,
): PlanningMockValidationIssue {
  return { code, path, message };
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function nonEmpty(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function isResponsibility(value: unknown): value is PlanningMockResponsibility {
  return (
    typeof value === "string" &&
    PLANNING_MOCK_RESPONSIBILITY_ORDER.some((responsibility) => responsibility === value)
  );
}
