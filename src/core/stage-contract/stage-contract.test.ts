import { describe, expect, test } from "vitest";

import { validatePatchFields } from "../engine-contract";
import { validateStagePatch } from "./validate-stage-patch";

function validStagePatch() {
  return {
    stages: [
      {
        stageId: "stage-1",
        name: "Current State",
        evidenceGoal: "Confirm current baseline.",
        gates: [
          {
            gateId: "gate-1",
            name: "Baseline",
            evidence: "Baseline evidence",
            status: "current",
          },
        ],
        status: "current",
      },
      {
        stageId: "stage-2",
        name: "Path Validation",
        evidenceGoal: "Validate the path.",
        gates: [
          {
            gateId: "gate-2",
            name: "Path",
            evidence: "Path evidence",
            status: "locked",
          },
        ],
        status: "locked",
      },
      {
        stageId: "stage-3",
        name: "Result Progress",
        evidenceGoal: "Move the result forward.",
        gates: [
          {
            gateId: "gate-3",
            name: "Progress",
            evidence: "Progress evidence",
            status: "locked",
          },
        ],
        status: "locked",
      },
      {
        stageId: "stage-4",
        name: "Result Acceptance",
        evidenceGoal: "Accept the final result.",
        gates: [
          {
            gateId: "gate-4",
            name: "Acceptance",
            evidence: "Acceptance evidence",
            status: "locked",
          },
        ],
        status: "locked",
      },
    ],
  };
}

describe("Stage Contract", () => {
  test("valid StagePatch passes", () => {
    expect(validateStagePatch(validStagePatch())).toBe(true);
  });

  test("patch containing currentStep fails", () => {
    expect(validateStagePatch({ ...validStagePatch(), currentStep: "position" })).toBe(false);
  });

  test("patch containing verificationGoal fails", () => {
    expect(validateStagePatch({ ...validStagePatch(), verificationGoal: "verify result" })).toBe(false);
  });

  test("patch containing result fails", () => {
    expect(validateStagePatch({ ...validStagePatch(), result: "earn income" })).toBe(false);
  });

  test("patch containing blueprint fails", () => {
    expect(validateStagePatch({ ...validStagePatch(), blueprint: { currentGateId: "gate-1", keySteps: [] } })).toBe(false);
  });

  test("patch containing currentAction fails", () => {
    expect(validateStagePatch({ ...validStagePatch(), currentAction: { actionId: "action-1" } })).toBe(false);
  });

  test("patch containing version history goals or activeGoalId fails", () => {
    for (const field of ["version", "history", "goals", "activeGoalId"]) {
      expect(validateStagePatch({ ...validStagePatch(), [field]: field })).toBe(false);
    }
  });

  test("stages must be an array", () => {
    expect(validateStagePatch({ stages: "stage-1" })).toBe(false);
  });

  test("stages length must be 4", () => {
    expect(validateStagePatch({ stages: validStagePatch().stages.slice(0, 3) })).toBe(false);
  });

  test("stage missing stageId fails", () => {
    const patch = validStagePatch();
    const { stageId: _stageId, ...stage } = patch.stages[0];
    patch.stages[0] = stage as (typeof patch.stages)[number];

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("stage missing name fails", () => {
    const patch = validStagePatch();
    const { name: _name, ...stage } = patch.stages[0];
    patch.stages[0] = stage as (typeof patch.stages)[number];

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("stage missing evidenceGoal fails", () => {
    const patch = validStagePatch();
    const { evidenceGoal: _evidenceGoal, ...stage } = patch.stages[0];
    patch.stages[0] = stage as (typeof patch.stages)[number];

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("stage missing gates fails", () => {
    const patch = validStagePatch();
    const { gates: _gates, ...stage } = patch.stages[0];
    patch.stages[0] = stage as (typeof patch.stages)[number];

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("stage without gates fails", () => {
    const patch = validStagePatch();
    patch.stages[0] = { ...patch.stages[0], gates: [] };

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("stage status must be valid", () => {
    const patch = validStagePatch();
    patch.stages[0] = { ...patch.stages[0], status: "pending" };

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("multiple current stages fail", () => {
    const patch = validStagePatch();
    patch.stages[1] = { ...patch.stages[1], status: "current" };

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("no current stage fails", () => {
    const patch = validStagePatch();
    patch.stages[0] = { ...patch.stages[0], status: "locked" };

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("first stage must be current", () => {
    const patch = validStagePatch();
    patch.stages[0] = { ...patch.stages[0], status: "locked" };
    patch.stages[1] = { ...patch.stages[1], status: "current" };

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("gate missing gateId fails", () => {
    const patch = validStagePatch();
    const { gateId: _gateId, ...gate } = patch.stages[0].gates[0];
    patch.stages[0].gates[0] = gate as (typeof patch.stages)[number]["gates"][number];

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("gate missing name fails", () => {
    const patch = validStagePatch();
    const { name: _name, ...gate } = patch.stages[0].gates[0];
    patch.stages[0].gates[0] = gate as (typeof patch.stages)[number]["gates"][number];

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("gate missing evidence fails", () => {
    const patch = validStagePatch();
    const { evidence: _evidence, ...gate } = patch.stages[0].gates[0];
    patch.stages[0].gates[0] = gate as (typeof patch.stages)[number]["gates"][number];

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("gate status must be valid", () => {
    const patch = validStagePatch();
    patch.stages[0].gates[0] = { ...patch.stages[0].gates[0], status: "pending" };

    expect(validateStagePatch(patch)).toBe(false);
  });

  test("valid patch passes validatePatchFields for stage_retrieval", () => {
    expect(validatePatchFields("stage_retrieval", validStagePatch())).toBe(true);
  });
});
