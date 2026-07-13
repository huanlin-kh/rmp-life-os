import { readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const starterSource = readFileSync(
  "mylifeos/mylifeos/Views/StarterGuidePage.swift",
  "utf8",
);
const policySource = readFileSync(
  "mylifeos/mylifeos/Models/StarterGuideRouteGenerationPolicy.swift",
  "utf8",
);
const storeSource = readFileSync(
  "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
  "utf8",
);

describe("starter guide goal readiness and accepted path flow", () => {
  it("clarifies before generating an architecture", () => {
    expect(starterSource).toContain("enum StarterGuideGoalReadinessFlowState");
    expect(starterSource).toContain("case clarifying(GoalReadinessProfile, GoalClarificationQuestion)");
    expect(starterSource).toContain("GoalProfileAnalysisAIService().analyze(");
    expect(starterSource).toContain("GoalReadinessEngine.evaluate(");
    expect(starterSource).toContain("GoalClarificationAIService().generateQuestion(");
    expect(starterSource).toContain("StarterGuideGoalClarificationView(");
  });

  it("reviews architecture before success", () => {
    expect(starterSource).toContain("case reviewingArchitecture(GoalReadinessProfile)");
    expect(starterSource).toContain("GoalPathQualityGate().evaluate(");
    expect(starterSource).toContain("case .accepted(let acceptedArchitecture)");
    expect(starterSource.indexOf("case .accepted(let acceptedArchitecture)")).toBeLessThan(
      starterSource.indexOf("goalDecompositionState = .succeeded(decomposition)"),
    );
  });

  it("does not convert an architecture failure into fallback success", () => {
    expect(starterSource).not.toContain("fallbackSummaryPath(from:");
    expect(starterSource).not.toContain("fallbackDecomposition(goal:");
    expect(starterSource).not.toContain("StarterGuideRouteGenerationPolicy.resolveArchitecture");
    expect(policySource).not.toContain("func fallbackSummaryPath(");
  });

  it("persists only an accepted architecture with a matching profile", () => {
    expect(storeSource).toContain("var goalReadinessProfile: GoalReadinessProfile?");
    expect(storeSource).toContain("var goalFingerprint: String?");
    expect(storeSource).toContain("func updateAcceptedGoalPathArchitecture(");
    expect(starterSource).toContain("updateAcceptedGoalPathArchitecture(");
  });
});
