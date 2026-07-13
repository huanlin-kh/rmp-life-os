import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const policyPath =
  "mylifeos/mylifeos/Models/StarterGuideRouteGenerationPolicy.swift";
const sopSource = readFileSync(
  "mylifeos/mylifeos/Models/SOPAIService.swift",
  "utf8",
);
const starterGuideSource = readFileSync(
  "mylifeos/mylifeos/Views/StarterGuidePage.swift",
  "utf8",
);
const goalDecomposerSource = readFileSync(
  "mylifeos/mylifeos/Models/GoalDecomposerAIService.swift",
  "utf8",
);
const architectSource = readFileSync(
  "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift",
  "utf8",
);

describe("starter guide route generation latency policy", () => {
  it("uses the quality-first path flow without a fake timeout success", () => {
    expect(starterGuideSource).toContain("GoalPathArchitectAIService().generate(");
    expect(starterGuideSource).toContain("GoalPathQualityGate().evaluate(");
    expect(starterGuideSource).not.toContain("StarterGuideRouteGenerationPolicy.resolveArchitecture");
    expect(starterGuideSource).not.toContain("fallbackDecomposition(goal: goal)");
    expect(starterGuideSource).not.toContain("fallbackSummaryPath(");
    expect(starterGuideSource).toContain("goalUnderstandingStartedAt");
    expect(starterGuideSource).toContain("await waitForPrimaryRouteWithinBudget(startedAt: clickStartedAt)");
    expect(starterGuideSource).not.toContain("GoalDecomposerAIService().decompose(");
    expect(architectSource).toContain("urlRequest.timeoutInterval = 12");
    expect(architectSource).toContain("for attempt in 0 ..< 2");

    const source = existsSync(policyPath) ? readFileSync(policyPath, "utf8") : "";
    expect(source).not.toContain("static func resolveArchitecture(");
  });

  it("defines a 2.2 second AI budget and compiles every milestone with evidence", () => {
    expect(existsSync(policyPath)).toBe(true);

    const source = existsSync(policyPath) ? readFileSync(policyPath, "utf8") : "";
    expect(source).toContain(
      "static let aiWaitBudgetNanoseconds: UInt64 = 2_200_000_000",
    );
    expect(source).toContain("decomposition.milestones.enumerated().map");
    expect(source).toContain("milestone.title");
    expect(source).toContain("milestone.completionCriteria");
    expect(source).toContain('milestone.evidence.joined(separator: "；")');
    expect(source).toContain("完成标准：");
    expect(source).toContain("完成证据：");
  });

  it("provides a one-request primary route API without enrichment calls", () => {
    const start = sopSource.indexOf("func expeditionGeneratePrimaryLevels(");
    const end = sopSource.indexOf(
      "func expeditionGenerateLevels(",
      Math.max(0, start),
    );
    const method = start >= 0 && end > start ? sopSource.slice(start, end) : "";

    expect(start).toBeGreaterThanOrEqual(0);
    expect(method).toContain("Self.postJSON(");
    expect(method).toContain("Self.validateStrategicSchema(rawJSON:");
    expect(method).toContain("Self.parseExpeditionLevels(rawJSON:");
    expect(method).toContain("guard levels.count >= pathMilestones.count else { return [] }");
    expect(method).not.toContain("repairStrategicSchema(");
    expect(method).not.toContain("generateTodayFirstAction(");
    expect(method).not.toContain("qualityRefineRouteJSON(");
    expect(method).not.toContain("generateRouteConfirmationCard(");
  });

  it("prefetches after decomposition and publishes a usable route within budget", () => {
    expect(starterGuideSource).toContain("startPrimaryRoutePrefetch(");
    expect(starterGuideSource).toContain("expeditionGeneratePrimaryLevels(");
    expect(starterGuideSource).toContain(
      "StarterGuideRouteGenerationPolicy.aiWaitBudgetNanoseconds",
    );
    expect(starterGuideSource).toContain(
      "await waitForPrimaryRouteWithinBudget(startedAt: clickStartedAt)",
    );
    expect(starterGuideSource).toContain(
      "StarterGuideRouteGenerationPolicy.fallbackLevels(from: decomposition)",
    );
  });

  it("persists once before navigation and enriches behind a request fingerprint", () => {
    const start = starterGuideSource.indexOf(
      "private func publishStarterGuideRoute(",
    );
    const end = starterGuideSource.indexOf(
      "private func startRouteEnrichment(",
      Math.max(0, start),
    );
    const publishMethod =
      start >= 0 && end > start ? starterGuideSource.slice(start, end) : "";

    expect(starterGuideSource).toContain(
      'payload["routeRequestID"] = requestID.uuidString',
    );
    expect(publishMethod.indexOf("setGeneratedLevels(")).toBeLessThan(
      publishMethod.indexOf("onRouteGenerated()"),
    );
    expect(publishMethod).toContain("startRouteEnrichment(");
    expect(starterGuideSource).toContain(
      "snapshot.quickDirectionJSON == requestFingerprint",
    );
    expect(starterGuideSource).toContain("guard !enrichedLevels.isEmpty else { return }");
    expect(starterGuideSource).toContain(
      "guard enrichedLevels.count >= milestones.count else { return }",
    );
  });
});
