import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

import { describe, expect, it } from "vitest";

import { checkMilestoneGate } from "../../../scripts/check-milestone-gate";

const root = process.cwd();

const implementationBaseline = "1bb40f4f186337c8bac8f2f71a807145743e8c95";
const freezeRecordPath =
  "docs/EngineeringFoundation/EF0-A3-Freeze-Decision-Record.md";
const closureReportPath =
  "docs/EngineeringFoundation/EF0-A3-Final-Freeze-Closure-Report.md";
const canonicalClientRelayAllowedStep =
  "Phase 0–0.5 Canonical Exact 73 Client Authentication、Client↔Relay E2E and Release Closure Consolidated Construction and Validation only";

function read(path: string): string {
  return readFileSync(join(root, path), "utf8");
}

function canonicalAllowedStep(): string {
  return JSON.parse(
    read("docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
  ).governanceSynchronization.allowedStep;
}

describe("EF0-A3 Human Freeze Decision", () => {
  it("records a Human-approved freeze without authorizing EF0-A4 implementation", () => {
    const decision = read(freezeRecordPath);
    const closure = read(closureReportPath);

    expect(decision).toContain(`Baseline Commit SHA: \`${implementationBaseline}\``);
    expect(decision).toContain("Artifact: EF0-A3 Application Boundary Enforcement");
    expect(decision).toContain("Status: FROZEN");
    expect(decision).toContain("Authority: Human Approved");
    expect(decision).toContain("EF0-A4 Implementation: NOT AUTHORIZED");
    expect(closure).toContain("EF0-A3 Status: PASS");
    expect(closure).toContain("EF0-A3 Application Boundary is FROZEN");
    expect(closure).toContain("EF0-A4 Authorization Request only");
  });

  it("preserves the exact frozen EF0-A3 boundary as the predecessor", () => {
    const registry = JSON.parse(
      read("docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
    ) as Record<string, unknown>;

    expect(registry.frozenPredecessor).toEqual({
      id: "EF0-A3",
      name: "Application Boundary Foundation",
      phase: "Phase0",
      boundaryVersion: "1.0.0",
      baseline: implementationBaseline,
      authorizationStatus: "frozen",
      authority: "Human Approved",
      scope: "Application boundary enforcement and governed SwiftUI integration",
      allowedStep: "EF0-A4 Authorization Request only",
      freezeRecord: freezeRecordPath,
      evidenceRecord:
        "docs/EngineeringFoundation/EF0-A3-B-Integration-Evidence-Report.md",
      restrictions: [
        "EF0-A2 frozen boundary unchanged",
        "No EF0-A4 implementation",
        "No Repository expansion",
        "No SwiftData expansion",
        "No AI Gateway expansion",
        "No Memory",
        "No Personal Model",
        "No Phase 1",
        "No UI redesign",
        "M7 locked",
        "No automatic successor",
      ],
    });
  });

  it("renders EF0-A3 and EF0-A4-A frozen beside authorized EF0-A4-B", () => {
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(canonicalAllowedStep()).toBe(canonicalClientRelayAllowedStep);
    expect(dashboard).toContain(
      "- Frozen Predecessor: EF0-A3 Application Boundary — FROZEN",
    );
    expect(dashboard).toContain(
      "- Frozen Foundation: EF0-A4-A Application Composition Hardening — FROZEN",
    );
    expect(dashboard).toContain(
      `## Allowed Next Step\n\n- ${canonicalAllowedStep()}`,
    );
    expect(dashboard).toContain(
      "- Current Foundation: EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
    );
    expect(dashboard).toContain(
      "| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |",
    );
  });

  it("recognizes EF0-A3 as frozen predecessor without granting activation authority", () => {
    const fixtureRoot = mkdtempSync(join(tmpdir(), "ef0-a3-freeze-gate-"));
    try {
      mkdirSync(join(fixtureRoot, "docs/EngineeringFoundation"), { recursive: true });
      writeFileSync(
        join(fixtureRoot, "docs/RMP-Roadmap.md"),
        "# Roadmap\n## M7: Feedback\nStatus: Not Started\n",
      );
      const currentRegistry = JSON.parse(
        read("docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json"),
      );
      writeFileSync(
        join(
          fixtureRoot,
          "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json",
        ),
        JSON.stringify({
          schemaVersion: "3.0.0",
          frozenPredecessor: currentRegistry.frozenPredecessor,
          frozenFoundation: currentRegistry.frozenFoundation,
          currentConstruction: currentRegistry.currentConstruction,
        }),
      );

      const result = checkMilestoneGate("M7", {
        cwd: fixtureRoot,
        runCommands: false,
        writeDashboard: false,
      });

      expect(result.foundationPredecessor).toBe(
        "EF0-A3 Application Boundary — FROZEN",
      );
      expect(result.foundationFrozenFoundation).toBe(
        "EF0-A4-A Application Composition Hardening — FROZEN",
      );
      expect(result.foundationAuthorization).toBe(
        "EF0-A4-B Runtime Coordination Authority Foundation — FROZEN",
      );
      expect(result.foundationNextAction).toBe(
        "Next Foundation Authorization Request only",
      );
      expect(result.gate).toBe("LOCKED");
    } finally {
      rmSync(fixtureRoot, { recursive: true, force: true });
    }
  });
});
