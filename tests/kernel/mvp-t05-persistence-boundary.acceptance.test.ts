import { existsSync, readFileSync, readdirSync, statSync } from "node:fs";
import { join, relative } from "node:path";
import { spawnSync } from "node:child_process";

import { describe, expect, it } from "vitest";

const root = process.cwd();
const admittedParent = "31a4408a6827496be247f2ab579fb77f76a2361b";
const immutablePersistenceRuntimePaths = [
  "mylifeos/mylifeos/Models/PlanningPersistence",
  "mylifeos/mylifeos/Models/PlanningSwiftData",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
  "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift",
];
const approvedEF0A3RuntimeExceptionPaths = [
  "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowCompatibility.swift",
  "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
];
const approvedT07AuditExceptionPaths = [
  "mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift",
  "mylifeos/mylifeos/Application/Planning/PlanningEntryHandler.swift",
  "mylifeos/mylifeos/Application/Planning/PlanningExistingFlowBridge.swift",
  "mylifeos/mylifeos/Application/Planning/RuntimeCoordination/PlanningRuntimeCoordinator.swift",
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift",
  "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift",
];
const approvedT11CompositionExceptionPaths = [
  "mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift",
];
const read = (path: string) => readFileSync(join(root, path), "utf8");

function swiftFiles(path: string): string[] {
  const absolute = join(root, path);
  if (!existsSync(absolute)) return [];
  return readdirSync(absolute).flatMap((entry) => {
    const child = join(absolute, entry);
    return statSync(child).isDirectory()
      ? swiftFiles(relative(root, child))
      : child.endsWith(".swift")
        ? [relative(root, child)]
        : [];
  });
}

describe("MVP-T05 Gate 2 Persistence Boundary Closure", () => {
  it("keeps persistence Runtime byte-identical except for the exact approved EF0-A3 and T07 audit cutovers", () => {
    const runtimeChanges = spawnSync(
      "git",
      [
        "diff",
        "--name-only",
        admittedParent,
        "--",
        ...immutablePersistenceRuntimePaths,
        "mylifeos/mylifeos/Application/Planning",
        "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
      ],
      { cwd: root, encoding: "utf8" },
    );
    expect(runtimeChanges.status).toBe(0);
    expect(runtimeChanges.stdout.trim().split("\n").filter(Boolean).sort()).toEqual(
      [
        ...approvedEF0A3RuntimeExceptionPaths,
        ...approvedT07AuditExceptionPaths,
        ...approvedT11CompositionExceptionPaths,
      ].sort(),
    );
    expect(read("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift"))
      .toContain("GovernanceAuditRecording");
    expect(read("mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift"))
      .toContain("GovernanceAuditRecording");
  });

  it("keeps Repository Port independent from SwiftData and UI concerns", () => {
    const contract = read(
      "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceContract.swift",
    );
    expect(contract).toContain("protocol PlanningAggregateRepository: Sendable");
    expect(contract).toContain("func save(_ request: PlanningSaveRequest)");
    expect(contract).toContain("func load(goalId: String)");
    expect(contract).toContain("func list()");
    expect(contract).toContain("func recover(goalId: String)");
    expect(contract).toContain("expectedStoredVersion");
    expect(contract).not.toMatch(/import SwiftData|ModelContext|ModelContainer|@Model|ViewState|SwiftUI/);
  });

  it("confines SwiftData types to the persistence adapter", () => {
    const forbiddenRoots = [
      "mylifeos/mylifeos/Views",
      "mylifeos/mylifeos/Application",
      "mylifeos/mylifeos/Models/Planning",
      "mylifeos/mylifeos/Models/PlanningMockFlow",
      "mylifeos/mylifeos/Models/PlanningPersistence",
    ];
    for (const path of forbiddenRoots.flatMap(swiftFiles)) {
      expect(read(path), path).not.toMatch(
        /import SwiftData|@Query|@Environment\(\\\.modelContext\)|\bModelContext\b|\bModelContainer\b|@Model\b/,
      );
    }
    for (const path of swiftFiles("mylifeos/mylifeos/Models/PlanningSwiftData")) {
      expect(path).toContain("/PlanningSwiftData/");
    }
  });

  it("keeps legacy UserDefaults and file sources read-only", () => {
    const userDefaults = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyUserDefaultsSource.swift",
    );
    const fileSource = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyFileSource.swift",
    );
    expect(userDefaults).not.toMatch(/\.set\(|\.removeObject\(|\.synchronize\(/);
    expect(fileSource).not.toMatch(/write\(|createFile|removeItem|moveItem|replaceItem/);
    expect(read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyReadOnlyRepository.swift",
    )).toContain("PlanningLegacyReadOnlyRepository");
  });

  it("uses one production persistence composition and no Next.js product authority", () => {
    const coordinator = read(
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
    );
    expect(coordinator.match(/PlanningPersistenceProductionComposition\.makeRepository\(\)/g))
      .toHaveLength(1);
    expect(read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceProductionComposition.swift",
    )).toContain("private static let productionRepository");
    for (const path of swiftFiles("mylifeos/mylifeos/Views")) {
      expect(read(path), path).not.toMatch(/PlanningAggregateRepository|PlanningSwiftDataRepository/);
    }
    for (const path of readdirSync(join(root, "app")).filter((name) => name.endsWith(".ts") || name.endsWith(".tsx"))) {
      if (path.endsWith(".test.ts") || path.endsWith(".test.tsx")) continue;
      expect(read(join("app", path)), path).not.toMatch(/PlanningSwiftData|PlanningFileRepository/);
    }
  });

  it("preserves transaction, idempotency, version, migration, and recovery fail-closed semantics", () => {
    const repository = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift",
    );
    expect(repository).toContain("try modelContext.transaction");
    expect(repository).toContain("modelContext.rollback()");
    expect(repository).toContain("processedCommandReceipt");
    expect(read(
      "mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceContract.swift",
    )).toContain("expectedStoredVersion");
    expect(repository).toContain("recoveredFromHistoricalCommit");
    const bootstrap = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift",
    );
    expect(bootstrap).toContain("PlanningPersistenceReadOnlyRepository");
    expect(bootstrap).toContain("readOnlyRecovery");
    expect(bootstrap).toContain("MISSING_FALLBACK_EVIDENCE");
    const migration = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyMigration.swift",
    );
    expect(migration).toContain("alreadyCompleted");
    expect(migration).toContain("sourceConflict");
    expect(migration).toContain("overwriteAllowed");
  });

  it("restores executable Contract and persistence validation assets", () => {
    for (const path of [
      "src/core/planning-persistence-contract/types.ts",
      "tests/kernel/planning-persistence-contract.acceptance.test.ts",
      "tests/kernel/planning-persistence-repository.integration.test.ts",
      "tests/kernel/planning-swiftdata-repository.integration.test.ts",
      "tests/kernel/planning-legacy-migration.integration.test.ts",
      "tests/kernel/planning-swiftdata-bootstrap.integration.test.ts",
      "tests/kernel/planning-swiftdata-store-guard.acceptance.test.ts",
    ]) {
      expect(existsSync(join(root, path)), path).toBe(true);
    }
  });

  it("records the current-state audit, authority map, and Repository contract", () => {
    for (const path of [
      "docs/EngineeringFoundation/Gate-2-Persistence-Current-State-Audit.md",
      "docs/EngineeringFoundation/MVP-T05-Persistence-Authority-Map.md",
      "docs/EngineeringFoundation/MVP-T05-Repository-Port-Contract.md",
      "docs/superpowers/specs/2026-08-12-mvp-t05-persistence-boundary-design.md",
    ]) {
      expect(existsSync(join(root, path)), path).toBe(true);
    }
  });

  it("records the Human-accepted Gate 2 freeze and keeps successors fail-closed", () => {
    const dashboard = read("docs/MilestoneDashboard.md");
    const registry = JSON.parse(read(
      "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json",
    ));
    expect(registry.phase0Closure.mvpDelivery.mvpT05).toBe("pass_human_accepted");
    expect(registry.phase0Closure.gate2Status).toBe("complete_frozen");
    expect(registry.phase0Closure.gate2).toMatchObject({
      candidateSha: "8070a0a8c19ddeffa0f6689d241a178f0834d5a2",
      candidateTree: "8efc9570ee762a690a22ded499cf0f916dddaaf4",
      humanResultDecision: "option_a_accepted",
      freezeStatus: "frozen",
      fourDimensionReview: "pass",
    });
    expect(dashboard).toContain("- Gate 1–4: COMPLETE / FROZEN");
    expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
    expect(registry.phase0Closure.gate3Status).toBe("complete_frozen");
    expect(registry.phase0Closure.gate4Status).toBe("complete_frozen");
    expect(registry.phase0Closure.phase0FinalFreeze).toBe("frozen_human_approved");
    expect(dashboard).toContain(
      "- Product Integration and Necessary UI Closure — Consolidated Read-Only Admission Audit and Single Construction Package only",
    );
    expect(registry.phase0Closure.mvpDelivery.mvpT08).toBe("pass_human_accepted");
    expect(registry.phase0Closure.mvpDelivery.mvpT09).toBe("pass_human_accepted");
    expect(dashboard).toContain("- MVP-T01–T15: PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE");
    expect(dashboard).toContain("- Phase 0: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- MVP-T12 Exact 76 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T13 Exact 60 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T13: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T14 Exact 58 Manifest: VERIFIED");
    expect(dashboard).toContain("- MVP-T14: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T15: PASS / HUMAN ACCEPTED");
    expect(dashboard).toContain("- MVP-T16: AUTHORIZED / NOT STARTED");
    expect(dashboard).toContain("- MVP-T17: NOT AUTHORIZED");
    expect(dashboard).toContain("- Phase 0.5: COMPLETE / FROZEN / GREEN");
    expect(dashboard).toContain("- Phase 0.5 Final Freeze: COMPLETE / HUMAN APPROVED");
    expect(dashboard).toContain("- M7: LOCKED");
    for (const path of [
      "docs/EngineeringFoundation/MVP-T05-Result-Human-Acceptance-Decision-Record.md",
      "docs/EngineeringFoundation/Gate-2-Persistence-Boundary-Freeze-Decision-Record.md",
      "docs/EngineeringFoundation/Gate-2-Persistence-Boundary-Final-Freeze-Closure-Report.md",
      "docs/EngineeringFoundation/Gate-2-Persistence-Boundary-Four-Dimension-Final-Review.md",
    ]) {
      expect(existsSync(join(root, path)), path).toBe(true);
    }
  });
});

describe("MVP-T13 persistence exception", () => {
  it("maps persistence failures without creating a second persistence authority", () => {
    const mapper = readFileSync(join(root, "mylifeos/mylifeos/Application/Intent/ApplicationSafeErrorMapper.swift"), "utf8");
    expect(mapper).toContain(".dataUnavailable");
    expect(mapper).not.toMatch(/UserDefaults\.standard|ModelContext\(|Repository\(/);
  });
});

describe("MVP-T12 persistence exception", () => {
  it("moves Problem Archive construction and confirmed deletion behind the Application entry", () => {
    const view = readFileSync(join(root, "mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift"), "utf8");
    const router = readFileSync(join(root, "mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift"), "utf8");
    expect(view).not.toContain("UserDefaultsProblemArchiveRepository(");
    expect(view).toContain("applicationIntent.deleteProblemArchiveModule");
    expect(router).toContain("operation: .delete");
    expect(router).toContain("humanConfirmed: true");
  });
});

describe("MVP-T14 persistence ownership exception", () => {
  it("keeps production-flow persistence behind the existing Application router", () => {
    const router = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift");
    const state = read("mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift");
    expect(router).toContain("refreshProductionFlowViewState()");
    expect(router).toContain("mutateProductionPreferences");
    expect(state).toContain("struct ProductionFlowApplicationViewState");
    expect(state).not.toMatch(/UserDefaults\.standard|ModelContext\(|Repository\(/);
  });
});
