import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

describe("MVP-T07 append-only store", () => {
  test("defines append, idempotency, collision and hash-chain recovery", () => {
    const path = "mylifeos/mylifeos/Models/GovernanceAudit/GovernanceAuditLocalStore.swift";
    expect(existsSync(path)).toBe(true);
    const source = readFileSync(path, "utf8");
    expect(source).toContain("func append(");
    expect(source).toContain("duplicateEventCollision");
    expect(source).toContain("idempotent");
    expect(source).toContain("previousEventHash");
    expect(source).toContain("verifyIntegrity");
    expect(source).not.toMatch(/func\s+(update|overwrite|replace|remove|delete)\s*\(/);
  });
});
