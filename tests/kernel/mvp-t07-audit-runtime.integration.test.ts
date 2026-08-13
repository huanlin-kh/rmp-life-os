import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T07 Audit Runtime", () => {
  test("owns validation and append but no Domain mutation or decision authority", () => {
    const runtimePath = "mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift";
    const compositionPath = "mylifeos/mylifeos/Application/Governance/GovernanceAuditComposition.swift";
    expect(existsSync(runtimePath)).toBe(true);
    expect(existsSync(compositionPath)).toBe(true);
    const runtime = readFileSync(runtimePath, "utf8");
    const composition = readFileSync(compositionPath, "utf8");
    expect(runtime).toContain("GovernanceAuditContractValidator.validate");
    expect(runtime).toContain("try await store.append");
    expect(runtime).toContain("incompleteCorrelations");
    expect(composition).toContain("GovernanceAuditRuntime");
    for (const forbidden of ["PlanningCoordinator", "ModelContext", "SOPAIService", "ConversationState", "RepositoryPort"]) {
      expect(runtime).not.toContain(forbidden);
    }
  });
});
