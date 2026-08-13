import { execFileSync } from "node:child_process";
import { mkdtempSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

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
    const binary = join(buildDirectory, "runtime-coordination");

    try {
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
          join(import.meta.dirname, "swift-runtime-coordination-main.swift"),
          "-o",
          binary,
        ],
        { cwd: repoRoot, encoding: "utf8" },
      );

      const output = JSON.parse(
        execFileSync(binary, { cwd: repoRoot, encoding: "utf8" }),
      );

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
      rmSync(buildDirectory, { recursive: true, force: true });
    }
  }, 20_000);
});
