import { readFileSync } from "node:fs";
import { join } from "node:path";

import { describe, expect, it } from "vitest";

import { checkMilestoneGate } from "../../../scripts/check-milestone-gate";

const root = process.cwd();
const registryPath =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";
const authorizationRecordPath =
  "docs/EngineeringFoundation/EF0-A4-A-Governance-State-Migration-Human-Authorization-Record.md";

const read = (path: string) => readFileSync(join(root, path), "utf8");

describe("EF0-A4-A governance state migration", () => {
  it("records Human approval for governance migration only", () => {
    const record = read(authorizationRecordPath);

    expect(record).toContain("APPROVE EF0-A4-A GOVERNANCE STATE MIGRATION");
    expect(record).toContain(
      "Authorization baseline: `1ee8444654b28bd996c2eb13a38170195dfa440e`",
    );
    expect(record).toContain("Composition modification: FORBIDDEN");
    expect(record).toContain("EF0-A4-B: NOT AUTHORIZED");
    expect(record).toContain("Freeze authority: NOT GRANTED");
  });

  it("separates the frozen predecessor from the implemented candidate", () => {
    const registry = JSON.parse(read(registryPath));

    expect(registry.schemaVersion).toBe("2.0.0");
    expect(registry.frozenPredecessor).toMatchObject({
      id: "EF0-A3",
      baseline: "1bb40f4f186337c8bac8f2f71a807145743e8c95",
      authorizationStatus: "frozen",
      authority: "Human Approved",
      freezeRecord: "docs/EngineeringFoundation/EF0-A3-Freeze-Decision-Record.md",
    });
    expect(registry.currentConstruction).toMatchObject({
      id: "EF0-A4-A",
      authorizationStatus: "implemented_candidate",
      authorizationBaseline: "992da1c370962486dfdf64aa583a2830443eb262",
      implementationBaseline: "e7aa93998de76c7391b31c7185ae04be3d8726d5",
      authority: "Human Approved",
      freezeStatus: "pending_human_decision",
      allowedStep: "EF0-A4-A Human Freeze Decision only",
      migrationAuthorizationRecord: authorizationRecordPath,
    });
    expect(registry.currentConstruction.restrictions).toContain("M7 locked");
    expect(registry.currentConstruction.restrictions).toContain(
      "No automatic successor",
    );
    expect(registry.currentConstruction.restrictions).toContain(
      "EF0-A4-B not authorized",
    );
  });

  it("renders one consistent current state and next Foundation action", () => {
    const result = checkMilestoneGate("M7", {
      cwd: root,
      runCommands: false,
      writeDashboard: true,
    });
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(result.foundationPredecessor).toBe(
      "EF0-A3 Application Boundary — FROZEN",
    );
    expect(result.foundationAuthorization).toBe(
      "EF0-A4-A Application Composition Hardening — IMPLEMENTED CANDIDATE",
    );
    expect(result.foundationNextAction).toBe(
      "EF0-A4-A Human Freeze Decision only",
    );
    expect(dashboard).toContain(
      "- Frozen Predecessor: EF0-A3 Application Boundary — FROZEN",
    );
    expect(dashboard).toContain(
      "- Current Construction: EF0-A4-A Application Composition Hardening — IMPLEMENTED CANDIDATE",
    );
    expect(dashboard).toContain("- Human Freeze Decision — PENDING");
    expect(dashboard).toContain("- EF0-A4-A Human Freeze Decision only");
    expect(dashboard).not.toContain("EF0-A4-B — AUTHORIZED");
  });
});
