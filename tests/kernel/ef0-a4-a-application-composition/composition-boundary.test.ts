import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import { join, resolve } from "node:path";

import { describe, expect, it } from "vitest";

const repoRoot = resolve(import.meta.dirname, "../../..");
const compositionRoot = join(
  repoRoot,
  "mylifeos/mylifeos/Application/Planning/Composition",
);

const read = (path: string) => readFileSync(join(repoRoot, path), "utf8");
const ef0A3Baseline = "1bb40f4f186337c8bac8f2f71a807145743e8c95";
const persistenceExceptionPath =
  "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowCompatibility.swift";
const t07AuditExceptionPaths = [
  "mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift",
  "mylifeos/mylifeos/Application/Planning/PlanningEntryHandler.swift",
  "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift",
];
const t11CompositionExceptionPaths = [
  "mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift",
  "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
];
const t13SafeErrorMappingExceptionPath =
  "mylifeos/mylifeos/Views/StarterGuidePage.swift";
const removedNoOpProjection = `
@MainActor
protocol ExpeditionBlueprintAuthoritativeProjectionPublishing {
    func publish(_ snapshot: ExpeditionTerritorySnapshot)
}

@MainActor
private struct PlanningExistingFlowNoOpProjectionPublisher:
    ExpeditionBlueprintAuthoritativeProjectionPublishing
{
    func publish(_ snapshot: ExpeditionTerritorySnapshot) {}
}

@MainActor
enum PlanningCoordinatorExpeditionProjectionCapability {
    static let publisher: any ExpeditionBlueprintAuthoritativeProjectionPublishing =
        PlanningExistingFlowNoOpProjectionPublisher()
}
`;

describe("EF0-A4-A application composition boundary", () => {
  it("defines one explicit dependency creation authority with no execution behavior", () => {
    const assembly = read(
      "mylifeos/mylifeos/Application/Planning/Composition/PlanningApplicationAssembly.swift",
    );
    const dependencies = read(
      "mylifeos/mylifeos/Application/Planning/Composition/PlanningCompositionDependencies.swift",
    );
    const context = read(
      "mylifeos/mylifeos/Application/Planning/Composition/PlanningCompositionContext.swift",
    );
    const source = `${assembly}\n${dependencies}\n${context}`;

    expect(assembly).toContain("func makeContext() -> PlanningCompositionContext");
    expect(assembly.match(/dependencies\.makeEntrySession\(\)/g)).toHaveLength(1);
    expect(assembly.match(/dependencies\.makeExistingFlow\(\)/g)).toHaveLength(1);
    expect(dependencies).toContain("let makeEntrySession: () -> PlanningApplicationSession");
    expect(dependencies).toContain("let makeExistingFlow: () -> PlanningExistingFlowBridge");
    expect(context).toContain("let entrySession: PlanningApplicationSession");
    expect(context).toContain("let existingFlow: PlanningExistingFlowBridge");

    expect(source).not.toMatch(
      /PlanningCoordinator|Repository|SwiftData|UserDefaults|FileManager|AIService|AIGateway|Store|submitGoal|resumeLatest|\.handle\(|\.submit\(|SwiftUI/,
    );
  });

  it("records composition lifetime and unchanged execution ownership", () => {
    const contract = read(
      "docs/EngineeringFoundation/EF0-A4-A-Application-Composition-Contract.md",
    );
    const knowledge = read(
      "docs/EngineeringFoundation/EF0-A4-A-Application-Composition-Knowledge-Record.md",
    );

    expect(contract).toContain("PlanningApplicationAssembly.makeContext()");
    expect(contract).toContain("non-optional factory");
    expect(contract).toContain("No execution side effects");
    expect(knowledge).toContain("Existing Authorized Flow remains the execution owner");
    expect(knowledge).toContain("Composition does not create PlanningCoordinator");
    expect(knowledge).toContain("per composition context");
  });

  it("leaves the authorized flow and all EF0-A3 frozen product paths unchanged", () => {
    const container = read(
      "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
    );
    const authorization = container.indexOf("guard case .authorized");
    const execution = container.indexOf("existingFlow.submitGoal");
    expect(authorization).toBeGreaterThanOrEqual(0);
    expect(execution).toBeGreaterThan(authorization);
    expect(container).toContain("applicationCompositionRoot.planningContext");
    expect(container).not.toContain("existingFlow.resumeLatest()");

    const frozenPaths = [
      "src/core/planning-application-boundary",
      "mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift",
      "mylifeos/mylifeos/Application/Planning/PlanningEntryAuthorizationResult.swift",
      "mylifeos/mylifeos/Application/Planning/PlanningEntryHandler.swift",
      "mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift",
      "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift",
      "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowCompatibility.swift",
      "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
      "mylifeos/mylifeos/Views/StarterGuidePage.swift",
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
    ];
    const drift = execFileSync(
      "git",
      ["diff", "--name-only", ef0A3Baseline, "--", ...frozenPaths],
      { cwd: repoRoot, encoding: "utf8" },
    ).trim().split("\n").filter(Boolean);
    expect(drift).toEqual([
      ...t07AuditExceptionPaths,
      ...t11CompositionExceptionPaths,
      persistenceExceptionPath,
      t13SafeErrorMappingExceptionPath,
    ].sort());

    const baselineStarterGuide = execFileSync(
      "git",
      ["show", `${ef0A3Baseline}:${t13SafeErrorMappingExceptionPath}`],
      { cwd: repoRoot, encoding: "utf8" },
    );
    const rawFailureMapping =
      "failGoalReadiness(error.localizedDescription, requestID: requestID)";
    const safeFailureMapping =
      "failGoalReadiness(ApplicationSafeErrorMapper.message(for: error), requestID: requestID)";
    expect(baselineStarterGuide.split(rawFailureMapping)).toHaveLength(6);
    expect(read(t13SafeErrorMappingExceptionPath).split(safeFailureMapping)).toHaveLength(6);
    expect(read(t13SafeErrorMappingExceptionPath)).toBe(
      baselineStarterGuide.replaceAll(rawFailureMapping, safeFailureMapping),
    );

    const baselineException = execFileSync(
      "git", ["show", `${ef0A3Baseline}:${persistenceExceptionPath}`],
      { cwd: repoRoot, encoding: "utf8" },
    );
    expect(baselineException).toContain(removedNoOpProjection);
    expect(read(persistenceExceptionPath)).toBe(
      baselineException.replace(removedNoOpProjection, ""),
    );
    for (const path of t07AuditExceptionPaths) {
      expect(read(path), path).toContain("GovernanceAuditRecording");
    }
  });

  it("contains only the three authorized Swift composition assets", () => {
    expect(readdirSync(compositionRoot).sort()).toEqual([
      "PlanningApplicationAssembly.swift",
      "PlanningCompositionContext.swift",
      "PlanningCompositionDependencies.swift",
    ]);
  });
});

describe("MVP-T12 composition exception", () => {
  it("keeps one App-owned Intent router and does not alter the three frozen Planning assembly assets", () => {
    const root = read("mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift");
    const app = read("mylifeos/mylifeos/mylifeosApp.swift");
    expect(root.match(/let intentRouter: ApplicationIntentRouter/g)).toHaveLength(1);
    expect(app.match(/\.environment\(\\\.applicationIntent/g)).toHaveLength(1);
    expect(app).not.toContain("ApplicationIntentSession(");
  });
});
