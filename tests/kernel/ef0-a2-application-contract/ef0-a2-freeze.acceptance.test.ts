import { existsSync, readFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { join } from "node:path";
import { describe, expect, test } from "vitest";

import fixtures from "../../../src/core/planning-application-contract/fixtures/v1.json";
import {
  validatePlanningIntent,
  validatePlanningQueryResult,
} from "../../../src/core/planning-application-contract/validate";

const ROOT = process.cwd();
const BASELINE = "fcfa5f47e2c02264bddc8615101f917a38f9e6d9";
const CONTRACT_PATHS = [
  "src/core/planning-application-contract",
  "mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift",
  "tests/kernel/ef0-a2-application-contract/application-contract.test.ts",
  "tests/kernel/ef0-a2-application-contract/main.swift",
];

const EVIDENCE_REPORT =
  "docs/EngineeringFoundation/EF0-A2-Freeze-Evidence-Report.md";
const DECISION_RECORD =
  "docs/EngineeringFoundation/EF0-A2-Freeze-Decision-Record.md";
const CLOSURE_REPORT =
  "docs/EngineeringFoundation/EF0-A2-Final-Freeze-Closure-Report.md";
const REGISTRY =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";

describe("EF0-A2 freeze closure", () => {
  test("records the exact frozen contract authority and boundary", () => {
    const registry = JSON.parse(readFileSync(join(ROOT, REGISTRY), "utf8"));

    expect(registry).toEqual({
      id: "EF0-A2",
      name: "Application Contract Foundation",
      phase: "Phase0",
      contractVersion: "1.0.0",
      baseline: BASELINE,
      authorizationStatus: "frozen",
      authority: "Human Approved",
      scope: "Contract only",
      allowedStep: "EF0-A3 Authorization Request only",
      freezeRecord: DECISION_RECORD,
      restrictions: [
        "No Application Session",
        "No Handler Runtime",
        "No PlanningCoordinator",
        "No Repository",
        "No SwiftData",
        "No AI Gateway",
        "No UI Migration",
        "No Phase 1",
        "No Personal Model",
        "No Memory",
        "M7 locked",
        "No automatic successor",
      ],
    });
  });

  test("keeps the evidence, decision, and closure records executable and traceable", () => {
    for (const path of [EVIDENCE_REPORT, DECISION_RECORD, CLOSURE_REPORT]) {
      expect(existsSync(join(ROOT, path)), `${path} must exist`).toBe(true);
      const source = readFileSync(join(ROOT, path), "utf8");
      expect(source).toContain(BASELINE);
      expect(source).toContain("Contract only");
    }

    expect(readFileSync(join(ROOT, DECISION_RECORD), "utf8")).toContain(
      "Status: FROZEN",
    );
    expect(readFileSync(join(ROOT, CLOSURE_REPORT), "utf8")).toContain(
      "EF0-A2 Status: PASS",
    );
  });

  test("reproduces the frozen baseline without contract drift", () => {
    const commit = spawnSync("git", ["cat-file", "-e", `${BASELINE}^{commit}`], {
      cwd: ROOT,
    });
    expect(commit.status).toBe(0);

    const diff = spawnSync("git", ["diff", "--quiet", BASELINE, "--", ...CONTRACT_PATHS], {
      cwd: ROOT,
    });
    expect(diff.status).toBe(0);
  });

  test("contains no runtime implementation in the frozen contract paths", () => {
    const result = spawnSync(
      "rg",
      [
        "-n",
        "ApplicationSession|HandlerRuntime|PlanningCoordinator|Repository|SwiftData|AIGateway",
        ...CONTRACT_PATHS,
      ],
      { cwd: ROOT, encoding: "utf8" },
    );

    expect(result.status).toBe(1);
    expect(result.stdout).toBe("");
  });

  test("rejects missing fields and invalid enums at the semantic authority", () => {
    const { requestId: _requestId, ...missingRequestId } = fixtures.intents[0];
    expect(validatePlanningIntent(missingRequestId).ok).toBe(false);

    expect(
      validatePlanningQueryResult({
        ...fixtures.results[0],
        value: { ...fixtures.results[0].value, status: "inventedStatus" },
      }).ok,
    ).toBe(false);
  });

  test("maps the public error contract without infrastructure leakage", () => {
    const failure = fixtures.results[3];
    expect(validatePlanningQueryResult(failure)).toEqual({ ok: true, value: failure });
    expect(failure).toEqual({
      version: "1.0.0",
      kind: "failure",
      error: {
        code: expect.any(String),
        message: expect.any(String),
        retryable: expect.any(Boolean),
      },
    });
  });
});
