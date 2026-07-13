import { describe, expect, test } from "vitest";

import {
  BLUEPRINT_KNOWLEDGE_LIBRARY,
  VALID_BLUEPRINT_ACTION_TYPES,
  validateBlueprintKnowledgeLibrary,
  validateLibrary,
} from "./index";
import type { BlueprintKnowledge, BlueprintKeyStep } from "./types";

describe("Blueprint Knowledge Library", () => {
  test("passes library integrity validation", () => {
    expect(validateBlueprintKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("exports validateLibrary alias", () => {
    expect(validateLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("supports the first five required routes across at least 4 stages each", () => {
    const requiredRouteIds = ["wealth_001", "career_002", "exam_002", "health_001", "family_001"];

    for (const resultCandidateId of requiredRouteIds) {
      const stageIds = new Set(
        BLUEPRINT_KNOWLEDGE_LIBRARY.filter((blueprint) => blueprint.resultCandidateId === resultCandidateId).map(
          (blueprint) => blueprint.stageId,
        ),
      );

      expect(stageIds.size).toBeGreaterThanOrEqual(4);
    }
  });

  test("detects duplicate blueprint ids", () => {
    const duplicate = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    duplicate.keySteps = duplicate.keySteps.map((step) => ({
      ...step,
      stepId: `${step.stepId}_duplicate_id_case`,
    }));

    expect(validateBlueprintKnowledgeLibrary({ blueprintLibrary: [BLUEPRINT_KNOWLEDGE_LIBRARY[0], duplicate] })).toEqual({
      ok: false,
      errors: [`Duplicate blueprint id: ${duplicate.id}`],
    });
  });

  test("detects duplicate step ids globally", () => {
    const first = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    const second = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[1]);
    second.keySteps[0] = { ...second.keySteps[0], stepId: first.keySteps[0].stepId };

    const result = validateBlueprintKnowledgeLibrary({ blueprintLibrary: [first, second] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Duplicate blueprint stepId: ${first.keySteps[0].stepId}`);
  });

  test("requires every blueprint to have at least 3 keySteps", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.keySteps = invalid.keySteps.slice(0, 2);

    expect(validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Blueprint ${invalid.id} must have at least 3 keySteps`],
    });
  });

  test("requires keyStep orders to start at 1 and be continuous", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.keySteps[1] = { ...invalid.keySteps[1], order: 3 };

    const result = validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Blueprint ${invalid.id} keyStep.order must be 1..${invalid.keySteps.length}`);
  });

  test("requires every keyStep to have successCriteria", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.keySteps[0] = { ...invalid.keySteps[0], successCriteria: "" };

    expect(validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Blueprint ${invalid.id} keyStep ${invalid.keySteps[0].stepId} must have successCriteria`],
    });
  });

  test("requires every keyStep to have expectedEvidence", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.keySteps[0] = { ...invalid.keySteps[0], expectedEvidence: "" };

    expect(validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Blueprint ${invalid.id} keyStep ${invalid.keySteps[0].stepId} must have expectedEvidence`],
    });
  });

  test("requires suggestedActionType to be valid", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.keySteps[0] = { ...invalid.keySteps[0], suggestedActionType: "wait" as BlueprintKeyStep["suggestedActionType"] };

    expect(validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Blueprint ${invalid.id} keyStep ${invalid.keySteps[0].stepId} has invalid suggestedActionType: wait`],
    });
  });

  test("requires domain to be non-empty", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.domain = "";

    expect(validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Blueprint ${invalid.id} must have domain`],
    });
  });

  test("requires stageId and gateId to be non-empty", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.stageId = "";
    invalid.gateId = "";

    const result = validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Blueprint ${invalid.id} must have stageId`);
    expect(result.errors).toContain(`Blueprint ${invalid.id} must have gateId`);
  });

  test("requires currentPositionId to be non-empty", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.currentPositionId = "";

    expect(validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Blueprint ${invalid.id} must have currentPositionId`],
    });
  });

  test("requires resultCandidateId and verificationTemplateId to be non-empty", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.resultCandidateId = "";
    invalid.verificationTemplateId = "";

    const result = validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Blueprint ${invalid.id} must have resultCandidateId`);
    expect(result.errors).toContain(`Blueprint ${invalid.id} must have verificationTemplateId`);
  });

  test("rejects orphan blueprints that bind missing stage or gate", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.stageId = "missing_stage";
    invalid.gateId = "missing_gate";

    const result = validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Blueprint ${invalid.id} binds missing stageId: missing_stage`);
    expect(result.errors).toContain(`Blueprint ${invalid.id} binds missing gateId: missing_gate`);
  });

  test("rejects orphan blueprints that bind missing currentPositionId", () => {
    const invalid = cloneBlueprint(BLUEPRINT_KNOWLEDGE_LIBRARY[0]);
    invalid.currentPositionId = "missing_position";

    const result = validateBlueprintKnowledgeLibrary({ blueprintLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Blueprint ${invalid.id} binds missing currentPositionId: missing_position`);
  });

  test("all built-in blueprints bind a currentPositionId", () => {
    expect(BLUEPRINT_KNOWLEDGE_LIBRARY.every((blueprint) => blueprint.currentPositionId.trim().length > 0)).toBe(true);
  });

  test("all built-in suggestedActionType values are from the allowed set", () => {
    const allowed = new Set(VALID_BLUEPRINT_ACTION_TYPES);

    expect(
      BLUEPRINT_KNOWLEDGE_LIBRARY.every((blueprint) =>
        blueprint.keySteps.every((step) => allowed.has(step.suggestedActionType)),
      ),
    ).toBe(true);
  });
});

function cloneBlueprint(blueprint: BlueprintKnowledge): BlueprintKnowledge {
  return {
    ...blueprint,
    keySteps: blueprint.keySteps.map((step) => ({ ...step })),
  };
}
