import { existsSync, readFileSync } from "node:fs";
import { join } from "node:path";
import { execFileSync, spawnSync } from "node:child_process";

import { describe, expect, it } from "vitest";

const root = process.cwd();
const historicalBaseline = "1bb5d2383f3a22d51fc68626efe742890d638dd7";
const ef0A2Baseline = "fcfa5f47e2c02264bddc8615101f917a38f9e6d9";
const containerPath = "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift";
const starterPath = "mylifeos/mylifeos/Views/StarterGuidePage.swift";
const bridgePath = "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift";
const compositionPath = "mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift";
const historicalRoots = [
  "mylifeos/mylifeos/Models/Planning",
  "mylifeos/mylifeos/Models/PlanningGrowthPathAI",
  "mylifeos/mylifeos/Models/PlanningMockFlow",
  "mylifeos/mylifeos/Models/PlanningPersistence",
  "mylifeos/mylifeos/Models/PlanningSwiftData",
  "mylifeos/mylifeos/Resources/PlanningMockFlow",
  "mylifeos/mylifeos/Views/PlanningMockFlow",
];
const compatibilityExceptionPaths = new Set([
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift",
  "mylifeos/mylifeos/Models/PlanningPersistence/PlanningFileRepository.swift",
  "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceContract.swift",
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyFileSource.swift",
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyReadOnlyRepository.swift",
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift",
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceProductionComposition.swift",
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift",
]);
const t07AuditExceptionPaths = new Set([
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift",
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift",
]);

describe("EF0-A3-B Boundary Integration Completion", () => {
  it("records exact Human authority and the narrow compatibility Exception", () => {
    const source = readFileSync(
      join(root, "docs/EngineeringFoundation/EF0-A3-B-Human-Authorization-Record.md"),
      "utf8",
    );
    expect(source).toContain("Compatibility Exception:** APPROVED");
    expect(source).toContain("PlanningStoredGoalSummary");
    expect(source).toContain("EF0-A3 Freeze authority:** NOT GRANTED");
    expect(source).toContain("EF0-A4 authority:** NOT GRANTED");
  });

  it("routes initial goal submission through EF0-A3 authorization before Existing Flow", () => {
    expect(existsSync(join(root, containerPath))).toBe(true);
    const source = readFileSync(join(root, containerPath), "utf8");
    const userAction = source.indexOf("PlanningMockGoalInputPage");
    const applicationSession = source.indexOf("entrySession.authorizeStartPlanning");
    const authorizationResult = source.indexOf("case .authorized");
    const existingFlow = source.indexOf("existingFlow.submitGoal");
    expect(userAction).toBeGreaterThanOrEqual(0);
    expect(applicationSession).toBeGreaterThan(userAction);
    expect(authorizationResult).toBeGreaterThan(applicationSession);
    expect(existingFlow).toBeGreaterThan(authorizationResult);
  });

  it("makes the active Starter entry a Container-only wrapper", () => {
    const source = readFileSync(join(root, starterPath), "utf8");
    const activeStart = source.indexOf("struct StarterGuidePage: View");
    const legacyStart = source.indexOf("struct LegacyStarterGuidePage: View");
    expect(activeStart).toBeGreaterThanOrEqual(0);
    expect(legacyStart).toBeGreaterThan(activeStart);
    const activeEntry = source.slice(activeStart, legacyStart);
    expect(activeEntry).toContain("PlanningMockFlowContainer");
    expect(activeEntry).not.toMatch(/AIService|Repository|SwiftData|Store\b/);
    expect(source.match(/LegacyStarterGuidePage/g)).toHaveLength(1);
  });

  it("keeps Container and its application composition free of infrastructure bypasses", () => {
    for (const path of [containerPath, bridgePath, compositionPath]) {
      const source = readFileSync(join(root, path), "utf8");
      expect(source, path).not.toMatch(/AIService|Repository|SwiftData|UserDefaults|FileManager/);
    }
    expect(readFileSync(join(root, containerPath), "utf8"))
      .not.toMatch(/makeDefaultRuntime|PlanningApplicationSession\(|PlanningCoordinator\(/);
  });

  it("restores historical assets exactly except for the approved symbol rename and T07 audit exception", () => {
    const paths = execFileSync(
      "git",
      ["ls-tree", "-r", "--name-only", historicalBaseline, "--", ...historicalRoots],
      { cwd: root, encoding: "utf8" },
    )
      .trim()
      .split("\n")
      .filter((path) => path && path !== containerPath);

    for (const path of paths) {
      const historical = execFileSync("git", ["show", `${historicalBaseline}:${path}`], {
        cwd: root,
        encoding: "utf8",
      });
      if (t07AuditExceptionPaths.has(path)) {
        const current = readFileSync(join(root, path), "utf8");
        expect(current, path).toContain("GovernanceAuditRecording");
        expect(current, path).toContain("GovernanceAuditDraft");
        continue;
      }
      const expected = compatibilityExceptionPaths.has(path)
        ? historical.replace(/\bPlanningGoalSummary\b/g, "PlanningStoredGoalSummary")
        : historical;
      expect(readFileSync(join(root, path), "utf8"), path).toBe(expected);
    }
  });

  it("preserves the EF0-A2 frozen contract without drift", () => {
    const result = spawnSync(
      "git",
      [
        "diff",
        "--quiet",
        ef0A2Baseline,
        "--",
        "src/core/planning-application-contract",
        "mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift",
        "tests/kernel/ef0-a2-application-contract/application-contract.test.ts",
        "tests/kernel/ef0-a2-application-contract/main.swift",
      ],
      { cwd: root },
    );
    expect(result.status).toBe(0);
  });
});
