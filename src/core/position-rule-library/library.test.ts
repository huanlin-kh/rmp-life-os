import { describe, expect, test } from "vitest";

import { POSITION_EVIDENCE_LIBRARY, POSITION_RULE_LIBRARY } from "./library";
import type { PositionEvidenceSnapshot, PositionRule } from "./types";
import { validatePositionRuleLibrary } from "./validate-library";

describe("RMP Position Rule Library", () => {
  test("passes library integrity validation", () => {
    expect(validatePositionRuleLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("contains complete position rules", () => {
    expect(POSITION_RULE_LIBRARY.length).toBeGreaterThan(0);
    expect(
      POSITION_RULE_LIBRARY.every(
        (rule) =>
          rule.id &&
          rule.stageId &&
          rule.gateId &&
          rule.requiredEvidence.length > 0 &&
          typeof rule.rule === "function" &&
          rule.confidence >= 0 &&
          rule.confidence <= 1 &&
          rule.position.currentStageId &&
          rule.position.currentGateId &&
          rule.position.reason &&
          Array.isArray(rule.position.missingEvidence),
      ),
    ).toBe(true);
  });

  test("detects duplicate rules", () => {
    const duplicate = POSITION_RULE_LIBRARY[0];

    expect(validatePositionRuleLibrary({ rules: [...POSITION_RULE_LIBRARY, { ...duplicate }] })).toEqual({
      ok: false,
      errors: [`Duplicate position rule id: ${duplicate.id}`],
    });
  });

  test("rules can match evidence snapshots", () => {
    const pathValidationRule = findRule("wealth_001_path_validation_reached_stage_2");
    const offerRule = findRule("career_002_offer_reached_stage_4");

    expect(pathValidationRule.rule({ user_interview_count: 3 })).toBe(true);
    expect(pathValidationRule.rule({ user_interview_count: 2 })).toBe(false);
    expect(offerRule.rule({ resume_submission_count: 20, interview_count: 3, offer_count: 1 })).toBe(true);
    expect(offerRule.rule({ resume_submission_count: 20, interview_count: 3, offer_count: 0 })).toBe(false);
  });

  test("detects orphan evidence definitions", () => {
    expect(
      validatePositionRuleLibrary({
        evidenceLibrary: [
          ...POSITION_EVIDENCE_LIBRARY,
          {
            evidenceId: "orphan_evidence",
            title: "Orphan Evidence",
            description: "This evidence is not required by any position rule.",
          },
        ],
      }),
    ).toEqual({
      ok: false,
      errors: ["Orphan position evidence not required by any rule: orphan_evidence"],
    });
  });

  test("detects missing stage, gate, evidence, confidence, and position errors", () => {
    const valid = POSITION_RULE_LIBRARY[0];
    const invalidRule: PositionRule = {
      ...valid,
      id: "invalid_position_rule",
      stageId: "missing_stage",
      gateId: "missing_gate",
      requiredEvidence: ["missing_evidence"],
      confidence: 2,
      position: {
        currentStageId: "",
        currentGateId: "",
        confidence: -1,
        reason: "",
        missingEvidence: ["missing_evidence"],
      },
    };

    expect(validatePositionRuleLibrary({ rules: [...POSITION_RULE_LIBRARY, invalidRule] })).toEqual({
      ok: false,
      errors: [
        "Rule invalid_position_rule binds missing stageId: missing_stage",
        "Rule invalid_position_rule binds missing gateId: missing_gate",
        "Rule invalid_position_rule requires missing evidence: missing_evidence",
        "Rule invalid_position_rule confidence must be between 0 and 1",
        "Rule invalid_position_rule position.currentStageId must exist",
        "Rule invalid_position_rule position.currentGateId must exist",
        "Rule invalid_position_rule position.confidence must be between 0 and 1",
        "Rule invalid_position_rule position.reason must exist",
        "Rule invalid_position_rule position.missingEvidence references missing evidence: missing_evidence",
      ],
    });
  });
});

function findRule(id: string): PositionRule {
  const rule = POSITION_RULE_LIBRARY.find((candidate) => candidate.id === id);

  if (!rule) {
    throw new Error(`Missing test rule: ${id}`);
  }

  return rule;
}

const _typeCheckEvidenceSnapshot: PositionEvidenceSnapshot = {};
void _typeCheckEvidenceSnapshot;
