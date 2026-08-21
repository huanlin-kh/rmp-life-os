import { execFileSync } from "node:child_process";
import { readdirSync, readFileSync } from "node:fs";
import { relative, resolve } from "node:path";
import { describe, expect, test } from "vitest";

const root = process.cwd();
const sourcePath = resolve(root, "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift");

function swiftFiles(directory: string): string[] {
  return readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = resolve(directory, entry.name);
    if (entry.isDirectory()) return swiftFiles(path);
    return entry.isFile() && entry.name.endsWith(".swift") ? [path] : [];
  });
}

describe("Planning SwiftData legacy Store guard", () => {
  test("Swift behavior blocks every expedition mutator and keeps projection non-persistent", () => {
    const output = execFileSync(
      resolve(root, "scripts/run-planning-swiftdata-store-guard-tests.sh"),
      { cwd: root, encoding: "utf8", timeout: 120_000 },
    );
    expect(output).toContain("70 cases, 183 checks PASS");
  }, 120_000);

  test("the authoritative projection has no persistence or policy-enabling surface", () => {
    const source = readFileSync(sourcePath, "utf8");
    const projection = source.match(
      /protocol\s+ExpeditionBlueprintAuthoritativeProjectionPublishing[\s\S]*?private\s+struct\s+PlanningCoordinatorExpeditionProjectionAdapter[\s\S]*?\n\}/,
    )?.[0] ?? "";
    expect(projection).toContain("ExpeditionBlueprintStore.shared");
    expect(projection).not.toMatch(/persist\s*\(|UserDefaults|source\s*:|let\s+store\s*:/);
    expect(source).toContain("fileprivate static let applyAuthoritativeProjection");
    expect(source).toContain("TaskItemSource.expedition.rawValue");
    expect(source).toContain("PlanningCoordinatorExpeditionProjectionCapability");
    expect(source).not.toContain("enum AuthoritativeProjection");
    expect(source).toContain("@Published private(set) var root");
    expect(source).not.toMatch(/legacyWritesEnabled|enableLegacy|allowLegacy/);

    const allowedCapabilityPaths = new Set([
      "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift",
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
    ]);
    const sensitiveNames = [
      "PlanningCoordinatorExpeditionProjectionCapability",
      "PlanningCoordinatorExpeditionProjectionAdapter",
    ];
    const references = swiftFiles(resolve(root, "mylifeos/mylifeos"))
      .filter((path) => sensitiveNames.some((name) => readFileSync(path, "utf8").includes(name)))
      .map((path) => relative(root, path));
    expect(references).toContain("mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift");
    expect(references.every((path) => allowedCapabilityPaths.has(path))).toBe(true);
    expect(references.some((path) => path.includes("/Views/"))).toBe(false);

    const sinkName = "applyAuthoritativeProjection";
    const sinkReferencePaths = swiftFiles(resolve(root, "mylifeos/mylifeos"))
      .filter((path) => readFileSync(path, "utf8").includes(sinkName))
      .map((path) => relative(root, path));
    expect(sinkReferencePaths).toEqual([
      "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
    ]);
    expect(source.match(/\bapplyAuthoritativeProjection\b/g)).toHaveLength(3);
    expect(source.match(/ExpeditionBlueprintStore\.applyAuthoritativeProjection\s*\(/g))
      .toHaveLength(2);
    expect(source.match(/fileprivate\s+static\s+let\s+applyAuthoritativeProjection\s*:/g))
      .toHaveLength(1);
    expect(source).toMatch(
      /#if\s+PLANNING_SWIFTDATA_STORE_GUARD_TESTING[\s\S]*?PlanningCoordinatorExpeditionProjectionTestingAdapter[\s\S]*?ExpeditionBlueprintStore\.applyAuthoritativeProjection\s*\(snapshot,\s*store\)/,
    );
  });

  test("production construction stays private and test injection is compile-flag-only", () => {
    const source = readFileSync(sourcePath, "utf8");
    expect(source).toMatch(/private\s+convenience\s+init\(\)\s*\{/);
    expect(source).toMatch(/private\s+init\(userDefaults:\s*UserDefaults\)\s*\{/);
    expect(source).toMatch(
      /#if\s+PLANNING_SWIFTDATA_STORE_GUARD_TESTING[\s\S]*?convenience\s+init\(planningSwiftDataStoreGuardTesting\s+userDefaults:\s*UserDefaults\)/,
    );
    expect(source).not.toMatch(/^\s{4}init\(userDefaults:/m);
  });
});
