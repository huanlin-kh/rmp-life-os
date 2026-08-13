import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T07 Persistence audit", () => {
  test("records commit and failure at the repository result boundary", () => {
    const repository = readFileSync("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift", "utf8");
    expect(repository).toContain("GovernanceAuditRecording");
    expect(repository).toContain(".versionCommit");
    expect(repository).toContain(".persistenceFailure");
    expect(repository).toContain("outputVersion:");
    expect(repository).toContain("causationId: request.aggregate.processedCommandIds.last");
    expect(repository).not.toContain("TelemetryTracker.shared");
  });
});
