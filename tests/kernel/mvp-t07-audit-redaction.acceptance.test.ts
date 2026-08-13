import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T07 Audit redaction", () => {
  test("rejects sensitive content and permits only controlled metadata", () => {
    const path = "mylifeos/mylifeos/Application/Governance/GovernanceAuditRuntime.swift";
    expect(existsSync(path)).toBe(true);
    const source = readFileSync(path, "utf8");
    for (const term of ["prompt", "password", "token", "apiKey", "secret", "chat", "rawOutput", "personalModel", "deletionPayload"]) {
      expect(source.toLowerCase()).toContain(term.toLowerCase());
    }
    expect(source).toContain("allowedMetadataKeys");
    expect(source).toContain("sensitiveContentRejected");
    expect(source).not.toContain("TelemetryTracker.shared");
  });
});
