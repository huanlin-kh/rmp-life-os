import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const authDirectory = "mylifeos/mylifeos/Infrastructure/Auth";
const environmentPath = `${authDirectory}/ClientAuthEnvironment.swift`;
const lifecyclePath = `${authDirectory}/ClientAuthLifecycleController.swift`;
const relayPath = "mylifeos/mylifeos/Infrastructure/Relay/RelaySessionAuthority.swift";

describe("Client authentication security boundary", () => {
  it("centralizes only validated non-secret endpoints and the publishable key", () => {
    expect(existsSync(environmentPath), `${environmentPath} must be implemented`).toBe(true);
    const environment = readFileSync(environmentPath, "utf8");
    for (const name of ["RMP_SUPABASE_URL", "RMP_SUPABASE_PUBLISHABLE_KEY", "RMP_RELAY_URL"]) {
      expect(environment).toContain(name);
    }
    expect(environment).toContain("validatedPublishableKey");
    expect(environment).toContain("sb_publishable_");
    expect(environment).toContain('role == "anon"');
    expect(environment).toContain("invalidPublishableKey");
    expect(environment).not.toMatch(/PROVIDER_API_KEY|SERVICE_ROLE|DEEPSEEK_API_KEY/);
  });

  it("never persists or emits tokens outside the in-memory Relay projection", () => {
    expect(existsSync(lifecyclePath), `${lifecyclePath} must be implemented`).toBe(true);
    const lifecycle = readFileSync(lifecyclePath, "utf8");
    expect(lifecycle).not.toMatch(/UserDefaults|SwiftData|print\(|debugPrint\(|os_log|Logger/);
    const relay = readFileSync(relayPath, "utf8");
    expect(relay).toContain("accessToken");
    expect(relay).not.toMatch(/UserDefaults|SwiftData|PROVIDER_API_KEY/);
  });

  it("fails closed before Relay configuration for invalid or expired sessions", () => {
    expect(existsSync(lifecyclePath), `${lifecyclePath} must be implemented`).toBe(true);
    const lifecycle = readFileSync(lifecyclePath, "utf8");
    expect(lifecycle).toContain("invalid_session");
    expect(lifecycle).toContain("expired_session");
    expect(lifecycle).toContain("beginTransition");
    expect(lifecycle).toContain("operationGeneration");
    expect(lifecycle).toContain("isCurrent");
  });
});
