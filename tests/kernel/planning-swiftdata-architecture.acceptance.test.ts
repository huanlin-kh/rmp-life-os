// @vitest-environment node

import { readFileSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

function read(path: string): string {
  return readFileSync(path, "utf8");
}

function swiftSources(root: string): string {
  return readdirSync(root, { withFileTypes: true })
    .flatMap((entry) => {
      const path = join(root, entry.name);
      if (entry.isDirectory()) return swiftSources(path);
      return entry.isFile() && entry.name.endsWith(".swift") ? [read(path)] : [];
    })
    .join("\n");
}

describe("CBP2-EX1 Planning SwiftData Architecture Review", () => {
  test("keeps PlanningCoordinator as the only application writer", () => {
    const coordinator = read(
      "mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift",
    );
    const composition = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceProductionComposition.swift",
    );
    const views = swiftSources("mylifeos/mylifeos/Views");

    expect(coordinator).toContain(
      "private let repository: any PlanningAggregateRepository",
    );
    expect(coordinator).toContain(
      "PlanningPersistenceProductionComposition.makeRepository()",
    );
    expect(composition).toContain(
      "PlanningSwiftDataRepository(modelContainer: container)",
    );
    expect(views).not.toMatch(/import\s+SwiftData|\bModelContext\b|\bModelContainer\b/);
  });

  test("keeps the SwiftData repository atomic, versioned, and recoverable", () => {
    const repository = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningSwiftDataRepository.swift",
    );

    expect(repository).toMatch(
      /actor\s+PlanningSwiftDataRepository\s*:\s*PlanningAggregateRepository/,
    );
    expect(repository).toContain("PlanningPersistenceEngine.makeCommitPlan");
    expect(repository).toContain("modelContext.transaction");
    expect(repository.match(/modelContext\.save\(\)/g)).toHaveLength(1);
    expect(repository).toContain("modelContext.rollback()");
    expect(repository).toContain("rollbackAndRefetchCurrentMigrationRecord");
    expect(repository).not.toMatch(
      /FileManager|UserDefaults|SwiftUI|URLSession|CloudKit|OpenAI|Anthropic|Gemini/,
    );
  });

  test("fails closed around migration, relaunch, and the legacy expedition store", () => {
    const bootstrap = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningPersistenceBootstrap.swift",
    );
    const migration = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyMigration.swift",
    );
    const userDefaultsSource = read(
      "mylifeos/mylifeos/Models/PlanningSwiftData/PlanningLegacyUserDefaultsSource.swift",
    );
    const legacyStore = read(
      "mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift",
    );

    expect(bootstrap).toContain("PlanningPersistenceReadOnlyRepository");
    expect(bootstrap).toContain("PlanningPersistenceRejectedRepository");
    expect(migration).toContain("PlanningLegacyFileSourcePort");
    expect(migration).toContain("PlanningLegacyUserDefaultsSourcePort");
    expect(userDefaultsSource).not.toMatch(/removeObject|\.set\s*\(/);
    expect(legacyStore.match(/guard source != \.expedition else/g)?.length)
      .toBe(18);
    expect(legacyStore).toContain("lastLegacyWriteRejection");
    expect(legacyStore).toContain("applyAuthoritativeProjection");
  });

  test("records a passing review against concrete executable evidence", () => {
    const review = read("docs/PlanningSwiftDataArchitectureReview.md");

    expect(review).toContain("Status: PASS");
    expect(review).toContain("## Single Entry and Authority");
    expect(review).toContain("## Transaction, History, and Idempotency");
    expect(review).toContain("## Migration and Relaunch");
    expect(review).toContain("## Verification Evidence");
    expect(review).toContain("Architecture Review: PASS");
    expect(review).toContain("M1–M6 remain unchanged");
  });

  test("freezes CBP2-EX1 without opening Personal Evolution or M7", () => {
    const milestone = read("docs/Milestones/CBP2-EX1.md");
    const roadmap = read("docs/RMP-Roadmap.md");
    const policy = read("docs/FreezePolicy.md");
    const changelog = read("docs/CHANGELOG.md");

    expect(milestone).toContain("Milestone: CBP2-EX1");
    expect(milestone).toContain("Status: Frozen");
    expect(milestone).toContain("Architecture Review: PASS");
    expect(milestone).toContain("Allowed Next Module: Growth Path AI (CBP4)");
    expect(roadmap).toMatch(
      /## Freeze Exception: CBP2-EX1[\s\S]*?Status:\s*Frozen[\s\S]*?## CBP4:/,
    );
    expect(policy).toContain("CBP2-EX1 Status: Frozen");
    expect(changelog).toContain("CBP2-EX1 SwiftData Freeze Exception");
    expect(changelog).toContain("Status: Frozen");
    expect(roadmap).toContain("## M7: Feedback\n\nStatus: Not Started");
  });
});
