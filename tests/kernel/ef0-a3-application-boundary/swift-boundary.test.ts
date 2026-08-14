import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join, resolve } from "node:path";

import { describe, expect, it } from "vitest";

const repoRoot = resolve(import.meta.dirname, "../../..");
const swiftRoot = join(repoRoot, "mylifeos/mylifeos/Application/Planning");
const applicationRoot = join(repoRoot, "mylifeos/mylifeos/Application");
const modelsRoot = join(repoRoot, "mylifeos/mylifeos/Models");

describe("EF0-A3 Swift application boundary", () => {
  it("mirrors entry decisions and owns the in-flight request lifecycle", () => {
    const buildDirectory = mkdtempSync(join(tmpdir(), "ef0-a3-swift-boundary-"));
    const auditHome = mkdtempSync(join(tmpdir(), "ef0-a3-swift-boundary-audit-"));
    const binary = join(buildDirectory, "swift-boundary");

    try {
      expect(dirname(auditHome)).toBe(tmpdir());
      expect(basename(auditHome)).toMatch(/^ef0-a3-swift-boundary-audit-[A-Za-z0-9]{6}$/);
      execFileSync(
        "/usr/bin/xcrun",
        [
          "swiftc",
          join(applicationRoot, "Governance/GovernanceAuditContract.swift"),
          join(applicationRoot, "Governance/GovernanceAuditRuntime.swift"),
          join(applicationRoot, "Governance/GovernanceAuditComposition.swift"),
          join(modelsRoot, "GovernanceAudit/GovernanceAuditLocalStore.swift"),
          join(swiftRoot, "PlanningApplicationContract.swift"),
          join(swiftRoot, "PlanningEntryAuthorizationResult.swift"),
          join(swiftRoot, "PlanningEntryHandler.swift"),
          join(swiftRoot, "PlanningApplicationSession.swift"),
          join(import.meta.dirname, "swift-boundary-main.swift"),
          "-o",
          binary,
        ],
        { cwd: repoRoot, encoding: "utf8" },
      );

      const output = JSON.parse(execFileSync(binary, {
        cwd: repoRoot,
        encoding: "utf8",
        env: { ...process.env, CFFIXED_USER_HOME: auditHome },
      }));
      const auditFile = join(auditHome, "Library/Application Support/RMP/governance-audit-v1.jsonl");
      const auditRecords = readFileSync(auditFile, "utf8")
        .split(/\r?\n/)
        .filter(Boolean)
        .map((line) => JSON.parse(line) as { source?: string });
      expect(auditRecords.some((record) => record.source === "planning_entry_handler")).toBe(true);
      process.stderr.write(`GOVERNANCE_AUDIT_ISOLATION path=${auditHome} records=${auditRecords.length}\n`);
      expect(output).toEqual({
        directResults: [
          {
            boundaryVersion: "1.0.0",
            status: "authorized",
            requestId: "start-1",
            intentKind: "startPlanning",
            reason: "start_planning_entry_authorized",
          },
          {
            boundaryVersion: "1.0.0",
            status: "unavailable",
            requestId: "submit-1",
            intentKind: "submitGoal",
            reason: "planning_unavailable",
          },
          {
            boundaryVersion: "1.0.0",
            status: "unavailable",
            requestId: "resume-1",
            intentKind: "resumePlanning",
            reason: "planning_unavailable",
          },
        ],
        sessionResults: [
          {
            boundaryVersion: "1.0.0",
            status: "rejected",
            requestId: "start-1",
            reason: "duplicate_request",
          },
          {
            boundaryVersion: "1.0.0",
            status: "authorized",
            requestId: "start-1",
            intentKind: "startPlanning",
            reason: "start_planning_entry_authorized",
          },
          {
            boundaryVersion: "1.0.0",
            status: "authorized",
            requestId: "start-1",
            intentKind: "startPlanning",
            reason: "start_planning_entry_authorized",
          },
        ],
        handlerCalls: 2,
      });
    } finally {
      rmSync(auditHome, { recursive: true, force: true });
      rmSync(buildDirectory, { recursive: true, force: true });
    }
  }, 15_000);
});
