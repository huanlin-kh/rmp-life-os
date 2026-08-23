import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const lifecyclePath = "mylifeos/mylifeos/Infrastructure/Auth/ClientAuthLifecycleController.swift";
const sessionPath = "mylifeos/mylifeos/Infrastructure/Auth/ClientAuthSession.swift";
const fixture = JSON.parse(readFileSync(
  "tests/fixtures/phase-0-0.5/client-relay/client-auth-lifecycle-matrix.json",
  "utf8",
)) as { cases: Array<{ name: string; expected: string }> };

describe("client auth session lifecycle", () => {
  it("defines every Human-accepted lifecycle transition", () => {
    expect(existsSync(lifecyclePath), `${lifecyclePath} must be implemented`).toBe(true);
    expect(existsSync(sessionPath), `${sessionPath} must be implemented`).toBe(true);
    const lifecycle = readFileSync(lifecyclePath, "utf8");
    for (const testCase of fixture.cases) {
      expect(lifecycle, `missing lifecycle case ${testCase.name}`).toContain(testCase.name);
    }
    expect(lifecycle).toContain("RelaySessionAuthority");
    expect(lifecycle).toContain("configure");
    expect(lifecycle).toContain("clear");
  });

  it("models a validated, expiring Supabase projection without Provider credentials", () => {
    expect(existsSync(sessionPath), `${sessionPath} must be implemented`).toBe(true);
    const session = readFileSync(sessionPath, "utf8");
    for (const field of ["accessToken", "sessionID", "expiresAt"]) {
      expect(session).toContain(field);
    }
    expect(session).not.toMatch(/PROVIDER_API_KEY|DEEPSEEK_API_KEY|api\.deepseek\.com/);
  });
});
