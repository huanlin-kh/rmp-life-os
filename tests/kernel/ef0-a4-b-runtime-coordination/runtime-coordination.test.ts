import { execFileSync } from "node:child_process";
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { basename, dirname, join, resolve } from "node:path";

import { describe, expect, it } from "vitest";

const repoRoot = resolve(import.meta.dirname, "../../..");
const runtimeRoot = join(
  repoRoot,
  "mylifeos/mylifeos/Application/Planning/RuntimeCoordination",
);
const applicationRoot = join(repoRoot, "mylifeos/mylifeos/Application");
const modelsRoot = join(repoRoot, "mylifeos/mylifeos/Models");

describe("EF0-A4-B isolated Runtime Coordination", () => {
  it("closes every authorization lifecycle without creating execution ownership", () => {
    const buildDirectory = mkdtempSync(join(tmpdir(), "ef0-a4-b-runtime-"));
    const auditHome = mkdtempSync(join(tmpdir(), "ef0-a4-b-runtime-audit-"));
    const binary = join(buildDirectory, "runtime-coordination");
    const generatedMain = join(buildDirectory, "swift-runtime-coordination-main.swift");

    try {
      expect(dirname(auditHome)).toBe(tmpdir());
      expect(basename(auditHome)).toMatch(/^ef0-a4-b-runtime-audit-[A-Za-z0-9]{6}$/);
      const harnessSource = readFileSync(
        join(import.meta.dirname, "swift-runtime-coordination-main.swift"),
        "utf8",
      );
      expect(harnessSource.match(/PlanningRuntimeCoordinator\(\)/g)).toHaveLength(6);
      writeFileSync(
        generatedMain,
        harnessSource.replaceAll(
          "PlanningRuntimeCoordinator()",
          "PlanningRuntimeCoordinator(governanceAudit: GovernanceAuditComposition.live)",
        ),
      );
      execFileSync(
        "/usr/bin/xcrun",
        [
          "swiftc",
          join(applicationRoot, "Governance/GovernanceAuditContract.swift"),
          join(applicationRoot, "Governance/GovernanceAuditRuntime.swift"),
          join(applicationRoot, "Governance/GovernanceAuditComposition.swift"),
          join(modelsRoot, "GovernanceAudit/GovernanceAuditLocalStore.swift"),
          join(runtimeRoot, "PlanningRuntimeCoordinationContract.swift"),
          join(runtimeRoot, "PlanningRuntimeCoordinator.swift"),
          generatedMain,
          "-o",
          binary,
        ],
        { cwd: repoRoot, encoding: "utf8" },
      );

      const output = JSON.parse(
        execFileSync(binary, {
          cwd: repoRoot,
          encoding: "utf8",
          env: { ...process.env, CFFIXED_USER_HOME: auditHome },
        }),
      );
      const auditFile = join(auditHome, "Library/Application Support/RMP/governance-audit-v1.jsonl");
      const auditRecords = readFileSync(auditFile, "utf8")
        .split(/\r?\n/)
        .filter(Boolean)
        .map((line) => JSON.parse(line) as { source?: string });
      expect(auditRecords.some((record) => record.source === "planning_runtime_coordinator")).toBe(true);
      process.stderr.write(`GOVERNANCE_AUDIT_ISOLATION path=${auditHome} records=${auditRecords.length}\n`);

      expect(output).toEqual({
        rejected: {
          outcome: "closed:rejected:rejected-1",
          state: "closed",
          delegateCalls: 0,
        },
        unavailable: {
          outcome: "closed:unavailable:unavailable-1",
          state: "closed",
          delegateCalls: 0,
        },
        completed: {
          outcome: "completed:completed-1",
          state: "completed",
          delegateCalls: 1,
          delegatedRequestId: "completed-1",
          proofPreserved: true,
        },
        concurrentDuplicate: {
          outcomes: ["completed:duplicate-1", "closed:duplicate_request:duplicate-1"],
          state: "completed",
          delegateCalls: 1,
        },
        terminalDuplicate: {
          outcome: "closed:duplicate_request:completed-1",
          state: "completed",
          delegateCalls: 1,
        },
        failed: {
          outcome: "failed:execution_failed:failed-1",
          state: "failed",
          delegateCalls: 1,
        },
        cancelled: {
          outcome: "cancelled:cancelled-1",
          state: "cancelled",
          delegateCalls: 1,
        },
      });
    } finally {
      rmSync(auditHome, { recursive: true, force: true });
      rmSync(buildDirectory, { recursive: true, force: true });
    }
  }, 20_000);
});
