import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync } from "node:fs";
import { join, resolve } from "node:path";

import { describe, expect, it } from "vitest";

const root = resolve(import.meta.dirname, "../../..");
const runtimeDirectory =
  "mylifeos/mylifeos/Application/Planning/RuntimeCoordination";
const runtimeFiles = [
  `${runtimeDirectory}/PlanningRuntimeCoordinationContract.swift`,
  `${runtimeDirectory}/PlanningRuntimeCoordinator.swift`,
];

const read = (path: string) => readFileSync(join(root, path), "utf8");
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

const diffNames = (baseline: string, paths: string[]) =>
  execFileSync("git", ["diff", "--name-only", baseline, "--", ...paths], {
    cwd: root,
    encoding: "utf8",
  }).trim();

describe("EF0-A4-B Runtime Coordination boundary", () => {
  it("contains exactly the isolated contract and reference coordinator", () => {
    expect(readdirSync(join(root, runtimeDirectory)).sort()).toEqual([
      "PlanningRuntimeCoordinationContract.swift",
      "PlanningRuntimeCoordinator.swift",
    ]);

    const source = runtimeFiles.map(read).join("\n");
    expect(source).not.toMatch(
      /SwiftUI|PlanningExistingFlowBridge|\bPlanningCoordinator\b|Repository|SwiftData|AIGateway|AIService|AIProvider|Memory|PersonalModel|Phase1|UserDefaults|FileManager|URLSession/,
    );
    expect(source).not.toMatch(/:\s*PlanningExecutionDelegating\b/);
  });

  it("has no product call site or second production execution entry", () => {
    const references = execFileSync(
      "rg",
      [
        "-l",
        "PlanningRuntimeCoordinator|PlanningExecutionDelegating|PlanningRuntimeAuthorizationEvidence",
        "mylifeos/mylifeos",
      ],
      { cwd: root, encoding: "utf8" },
    )
      .trim()
      .split("\n")
      .filter(Boolean)
      .sort();

    expect(references).toEqual(runtimeFiles.slice().sort());
  });

  it("preserves EF0-A2, EF0-A3, and EF0-A4-A frozen assets", () => {
    expect(
      diffNames("fcfa5f47e2c02264bddc8615101f917a38f9e6d9", [
        "src/core/planning-application-contract",
        "mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift",
      ]),
    ).toBe("");

    expect(
      diffNames(ef0A3Baseline, [
        "src/core/planning-application-boundary",
        "mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift",
        "mylifeos/mylifeos/Application/Planning/PlanningEntryAuthorizationResult.swift",
        "mylifeos/mylifeos/Application/Planning/PlanningEntryHandler.swift",
        "mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift",
        "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift",
        "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowCompatibility.swift",
        "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
        "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
      ]).split("\n").filter(Boolean),
    ).toEqual([
      ...t07AuditExceptionPaths,
      ...t11CompositionExceptionPaths,
      persistenceExceptionPath,
    ].sort());

    const baselineException = execFileSync(
      "git", ["show", `${ef0A3Baseline}:${persistenceExceptionPath}`],
      { cwd: root, encoding: "utf8" },
    );
    expect(baselineException).toContain(removedNoOpProjection);
    expect(read(persistenceExceptionPath)).toBe(
      baselineException.replace(removedNoOpProjection, ""),
    );
    for (const path of t07AuditExceptionPaths) {
      expect(read(path), path).toContain("GovernanceAuditRecording");
    }

    expect(
      diffNames("e7aa93998de76c7391b31c7185ae04be3d8726d5", [
        "mylifeos/mylifeos/Application/Planning/Composition",
      ]),
    ).toBe("");
  });

  it("leaves the active product path unchanged except for exact T07 and T11 Exceptions", () => {
    expect(
      diffNames("7470584b46edc2d5c0e5f07d1401935e2c5dcad8", [
        "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
        "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift",
        "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
      ]),
    ).toBe([
      "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift",
      "mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift",
    ].join("\n"));
    expect(read("mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift"))
      .toContain("GovernanceAuditRecording");
  });
});
