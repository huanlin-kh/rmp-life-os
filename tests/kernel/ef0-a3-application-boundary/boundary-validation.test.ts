import { readFileSync } from "node:fs";
import { join } from "node:path";
import { spawnSync } from "node:child_process";

import { describe, expect, it } from "vitest";

const root = process.cwd();
const ef0A2Baseline = "fcfa5f47e2c02264bddc8615101f917a38f9e6d9";
const ef0A2ContractPaths = [
  "src/core/planning-application-contract",
  "mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift",
  "tests/kernel/ef0-a2-application-contract/application-contract.test.ts",
  "tests/kernel/ef0-a2-application-contract/main.swift",
];
const ef0A3ImplementationPaths = [
  "src/core/planning-application-boundary/types.ts",
  "src/core/planning-application-boundary/validate.ts",
  "src/core/planning-application-boundary/handler.ts",
  "src/core/planning-application-boundary/session.ts",
  "src/core/planning-application-boundary/index.ts",
  "mylifeos/mylifeos/Application/Planning/PlanningEntryAuthorizationResult.swift",
  "mylifeos/mylifeos/Application/Planning/PlanningEntryHandler.swift",
  "mylifeos/mylifeos/Application/Planning/PlanningApplicationSession.swift",
];

describe("EF0-A3 application boundary enforcement", () => {
  it("has explicit Human authorization for EF0-A3 only", () => {
    const record = readFileSync(
      join(root, "docs/EngineeringFoundation/EF0-A3-Human-Authorization-Record.md"),
      "utf8",
    );

    expect(record).toContain("APPROVE EF0-A3 APPLICATION BOUNDARY ENFORCEMENT");
    expect(record).toContain("Phase 0 is not broadly authorized");
    expect(record).toContain("Freeze authority:** NOT GRANTED");
  });

  it("preserves the complete EF0-A2 frozen contract baseline", () => {
    const diff = spawnSync(
      "git",
      ["diff", "--quiet", ef0A2Baseline, "--", ...ef0A2ContractPaths],
      { cwd: root },
    );

    expect(diff.status).toBe(0);
  });

  it("keeps EF0-A3 frozen while the current foundation keeps M7 locked", () => {
    const registry = JSON.parse(
      readFileSync(
        join(root, "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
        "utf8",
      ),
    );

    expect(registry.frozenPredecessor.id).toBe("EF0-A3");
    expect(registry.frozenPredecessor.authorizationStatus).toBe("frozen");
    expect(registry.frozenPredecessor.restrictions).toContain(
      "EF0-A2 frozen boundary unchanged",
    );
    expect(registry.currentConstruction.id).toBe("EF0-A4-A");
    expect(registry.currentConstruction.authorizationStatus).toBe(
      "frozen",
    );
    expect(registry.currentConstruction.restrictions).toContain("M7 locked");
    expect(registry.currentConstruction.restrictions).toContain(
      "EF0-A4-B implementation not authorized",
    );
  });

  it("contains no forbidden infrastructure, intelligence, storage, or UI dependency", () => {
    const forbidden =
      /PlanningCoordinator|Repository|SwiftData|AIGateway|AIService|AIProvider|PersonalModel|Memory|Phase1|SwiftUI/;

    for (const path of ef0A3ImplementationPaths) {
      const source = readFileSync(join(root, path), "utf8");
      expect(source, `${path} crossed the authorized boundary`).not.toMatch(forbidden);
      expect(path).not.toMatch(/\/Views?\//);
    }
  });

  it("limits the boundary to the frozen contract and local EF0-A3 types", () => {
    const handler = readFileSync(
      join(root, "src/core/planning-application-boundary/handler.ts"),
      "utf8",
    );
    const session = readFileSync(
      join(root, "src/core/planning-application-boundary/session.ts"),
      "utf8",
    );

    expect(handler).toContain('from "../planning-application-contract"');
    expect(session).toContain('from "../planning-application-contract"');
    expect(`${handler}\n${session}`).not.toMatch(/domain|infrastructure|services|providers|storage/i);
  });
});
