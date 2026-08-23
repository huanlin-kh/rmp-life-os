import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const adapterPath = "mylifeos/mylifeos/Infrastructure/Auth/SupabaseAuthSessionAdapter.swift";
const providerPath = "mylifeos/mylifeos/Infrastructure/Auth/ClientAuthSessionProvider.swift";
const resolvedPath = "mylifeos/mylifeos.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved";

describe("Supabase Auth is the only Client JWT authority", () => {
  it("adapts the pinned official Supabase session and auth state stream", () => {
    for (const path of [adapterPath, providerPath, resolvedPath]) {
      expect(existsSync(path), `${path} must be implemented`).toBe(true);
    }
    const adapter = readFileSync(adapterPath, "utf8");
    expect(adapter).toContain("SupabaseClient");
    expect(adapter).toContain("authStateChanges");
    expect(adapter).toContain("session");
    expect(adapter).toContain("session.user.id");
    expect(adapter).toContain("identities(fromAccessToken:");
    expect(adapter).toContain("identities.userID == session.user.id");
    expect(adapter).not.toContain("UserDefaults");
    expect(adapter).not.toContain("SwiftData");
    const resolved = readFileSync(resolvedPath, "utf8");
    expect(resolved).toContain("supabase-swift");
    expect(resolved).toContain("2.55.1");
  });

  it("keeps the port independent from storage and Provider details", () => {
    expect(existsSync(providerPath), `${providerPath} must be implemented`).toBe(true);
    const provider = readFileSync(providerPath, "utf8");
    expect(provider).toContain("ClientAuthSessionProvider");
    expect(provider).toContain("restoreSession");
    expect(provider).toContain("authEvents");
    expect(provider).not.toMatch(/PROVIDER_API_KEY|DEEPSEEK_API_KEY|api\.deepseek\.com|UserDefaults|SwiftData|Keychain/);
  });
});
