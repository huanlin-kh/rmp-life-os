import { existsSync, readFileSync } from "node:fs";
import { describe, expect, it } from "vitest";

const rootPath = "mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift";
const appPath = "mylifeos/mylifeos/mylifeosApp.swift";
const gatePath = "mylifeos/mylifeos/Views/ClientAuthenticationGateView.swift";

describe("application-owned Client authentication lifecycle", () => {
  it("wires the sole auth lifecycle through ApplicationCompositionRoot", () => {
    expect(existsSync(gatePath), `${gatePath} must be implemented`).toBe(true);
    const root = readFileSync(rootPath, "utf8");
    expect(root).toContain("ClientAuthLifecycleController");
    expect(root).toContain("restoreClientAuthSession");
    expect(root).toContain("suspendClientAuthSession");
    expect(root).toContain("destroyClientAuthSession");
    expect(root).not.toContain("PROVIDER_API_KEY");
  });

  it("gates product content and maps foreground/background transitions", () => {
    const app = readFileSync(appPath, "utf8");
    expect(app).toContain("ClientAuthenticationGateView");
    expect(app).toContain("restoreClientAuthSession");
    expect(app).toContain("suspendClientAuthSession");
    expect(app).toContain("UIApplication.willTerminateNotification");
    expect(app).toContain("applicationCompositionRoot.destroy()");
    expect(app).not.toContain("accessToken");
  });

  it("bakes the authorized non-secret configuration channel into installed builds", () => {
    const project = readFileSync("mylifeos/mylifeos.xcodeproj/project.pbxproj", "utf8");
    for (const name of ["RMP_SUPABASE_URL", "RMP_SUPABASE_PUBLISHABLE_KEY", "RMP_RELAY_URL"]) {
      expect(project).toContain(`INFOPLIST_KEY_${name}`);
    }
  });
});
