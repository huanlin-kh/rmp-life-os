import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T07 AI boundary audit", () => {
  test("fails closed through one injected recorder and cannot create Human Decision", () => {
    const source = readFileSync("mylifeos/mylifeos/Application/AI/ApplicationAICapability.swift", "utf8");
    const composition = readFileSync("mylifeos/mylifeos/Application/AI/ApplicationAIComposition.swift", "utf8");
    expect(source).toContain("GovernanceAuditRecording");
    expect(source).toContain(".aiGeneration");
    expect(source).toContain(".candidateCreated");
    expect(source).toContain("causationId: causationId");
    expect(source).toContain("resultStatus:");
    expect(source).toContain("ApplicationAIExecutionResult");
    expect(source).toContain("auditUnavailable");
    expect(source).toContain("try await governanceAudit.record");
    expect(source).not.toContain("try? await governanceAudit.record");
    expect(composition).toContain("GovernanceAuditComposition.live");
    expect(source).not.toMatch(/eventType:\s*\.humanDecision/);
    expect(source).not.toMatch(/metadata:[\s\S]{0,200}(prompt|rawOutput|response|streamingText)/i);
  });

  test("maps all active nonthrowing AI results in SwiftUI without Store access", () => {
    for (const path of [
      "mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift",
      "mylifeos/mylifeos/Views/TerritoryPlanningSetSpecificGoalPage.swift",
      "mylifeos/mylifeos/Views/BlueprintPageLayout.swift",
      "mylifeos/mylifeos/Views/SOPDetailView.swift",
      "mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift",
    ]) {
      const view = readFileSync(path, "utf8");
      expect(view).toContain("case .failure");
      expect(view).not.toContain("GovernanceAuditLocalStore");
      expect(view).not.toContain("GovernanceAuditStoring");
      expect(view).not.toContain("fatalError(");
    }
  });
});
