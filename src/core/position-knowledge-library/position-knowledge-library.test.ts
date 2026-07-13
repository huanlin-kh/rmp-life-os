import { describe, expect, test } from "vitest";

import {
  POSITION_KNOWLEDGE_LIBRARY,
  validateLibrary,
  validatePositionKnowledgeLibrary,
} from "./index";
import type {
  DecisionRule,
  EvidenceRequirement,
  PositionKnowledge,
  PositionOutput,
  RuleCondition,
} from "./types";

describe("Position Knowledge Library", () => {
  test("passes library integrity validation", () => {
    expect(validatePositionKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("exports validateLibrary alias", () => {
    expect(validateLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("contains knowledge entries", () => {
    expect(POSITION_KNOWLEDGE_LIBRARY.length).toBeGreaterThan(0);
  });

  test("supports the first-version routes with four stages and at least two rules per stage", () => {
    const expectedRoutes = [
      "wealth_001",
      "career_002",
      "exam_002",
      "health_001",
      "family_001",
    ];

    for (const resultCandidateId of expectedRoutes) {
      const routeKnowledge = POSITION_KNOWLEDGE_LIBRARY.filter(
        (knowledge) => knowledge.resultCandidateId === resultCandidateId,
      );
      const stageIds = new Set(routeKnowledge.map((knowledge) => knowledge.stageId));

      expect(stageIds.size, `${resultCandidateId} should cover at least 4 stages`).toBeGreaterThanOrEqual(4);

      for (const stageId of stageIds) {
        const stageRuleCount = routeKnowledge.filter((knowledge) => knowledge.stageId === stageId).length;

        expect(stageRuleCount, `${stageId} should have at least 2 rules`).toBeGreaterThanOrEqual(2);
      }
    }
  });

  test("keeps all position knowledge ids unique", () => {
    const ids = POSITION_KNOWLEDGE_LIBRARY.map((knowledge) => knowledge.id);

    expect(new Set(ids).size).toBe(ids.length);
  });

  test("contains complete position knowledge fields", () => {
    expect(
      POSITION_KNOWLEDGE_LIBRARY.every(
        (knowledge) =>
          knowledge.id &&
          knowledge.domain &&
          knowledge.resultCandidateId &&
          knowledge.verificationTemplateId &&
          knowledge.stageId &&
          knowledge.gateId &&
          knowledge.requiredEvidence.length > 0 &&
          knowledge.decisionRule.conditions.length > 0 &&
          knowledge.output.currentStageId &&
          knowledge.output.currentGateId,
      ),
    ).toBe(true);
  });

  test("keeps decision rules serializable instead of executable", () => {
    const knowledge = findKnowledge("wealth_001_path_validation_reached_stage_2");

    expect(typeof knowledge.decisionRule).toBe("object");
    expect("rule" in knowledge).toBe(false);
    expect(Object.values(knowledge).some((value) => typeof value === "function")).toBe(false);
  });

  test("uses AND decision logic for all required conditions by default", () => {
    const knowledge = findKnowledge("career_002_interview_reached_stage_3");

    expect(knowledge.decisionRule.logic).toBe("AND");
    expect(knowledge.decisionRule.conditions).toEqual([
      {
        evidenceId: "interview_count",
        operator: ">=",
        expected: 3,
      },
    ]);
  });

  test("supports OR decision logic in validation input", () => {
    const valid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    valid.id = "valid_or_rule";
    valid.requiredEvidence = [
      evidence("trial_delivery_done", "试交付完成", "已完成一次真实试交付。", "boolean"),
      evidence("proposal_sent_count", "报价次数", "已发送真实报价的次数。", "count"),
    ];
    valid.decisionRule = {
      logic: "OR",
      minimumConfidence: 0.7,
      conditions: [
        { evidenceId: "trial_delivery_done", operator: "==", expected: true },
        { evidenceId: "proposal_sent_count", operator: ">=", expected: 1 },
      ],
    };
    valid.output.missingEvidence = ["trial_delivery_done"];

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [valid] })).toEqual({ ok: true, errors: [] });
  });

  test("supports value operator for textual evidence", () => {
    const knowledge = findKnowledge("wealth_001_status_confirmed_stage_1");

    expect(knowledge.decisionRule.conditions).toContainEqual({
      evidenceId: "resource_status_text",
      operator: "value",
      expected: "present",
    });
  });

  test("requires evidence ids to be unique inside one knowledge item", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.requiredEvidence = [invalid.requiredEvidence[0], { ...invalid.requiredEvidence[0] }];

    const result = validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Knowledge ${invalid.id} has duplicate evidence id: ${invalid.requiredEvidence[0].id}`);
  });

  test("requires evidence type to be known", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.requiredEvidence[0] = {
      ...invalid.requiredEvidence[0],
      type: "date" as EvidenceRequirement["type"],
    };

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} evidence ${invalid.requiredEvidence[0].id} has invalid type: date`],
    });
  });

  test("requires evidence title and description", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.requiredEvidence[0] = {
      ...invalid.requiredEvidence[0],
      title: "",
      description: "",
    };

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [
        `Knowledge ${invalid.id} evidence ${invalid.requiredEvidence[0].id} must have title`,
        `Knowledge ${invalid.id} evidence ${invalid.requiredEvidence[0].id} must have description`,
      ],
    });
  });

  test("requires at least one required evidence item", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.requiredEvidence = [{ ...invalid.requiredEvidence[0], required: false }];

    const result = validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Knowledge ${invalid.id} must include at least one required evidence`);
  });

  test("detects duplicate knowledge ids", () => {
    const duplicate = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [POSITION_KNOWLEDGE_LIBRARY[0], duplicate] })).toEqual({
      ok: false,
      errors: [`Duplicate position knowledge id: ${duplicate.id}`],
    });
  });

  test("requires stage id to exist", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.stageId = "missing_stage";

    const result = validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Knowledge ${invalid.id} binds missing stageId: missing_stage`);
  });

  test("requires gate id to exist under the bound stage", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.gateId = "missing_gate";

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} binds missing gateId: missing_gate`],
    });
  });

  test("requires decision logic to be valid", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.decisionRule.logic = "XOR" as DecisionRule["logic"];

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} decisionRule.logic must be AND or OR`],
    });
  });

  test("requires decision rule minimum confidence between 0 and 1", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.decisionRule.minimumConfidence = 1.5;

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} decisionRule.minimumConfidence must be between 0 and 1`],
    });
  });

  test("requires decision rules to have conditions", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.decisionRule.conditions = [];

    const result = validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Knowledge ${invalid.id} decisionRule.conditions must not be empty`);
  });

  test("requires rule conditions to reference required evidence", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.decisionRule.conditions = [{ evidenceId: "missing_evidence", operator: ">=", expected: 1 }];

    const result = validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Knowledge ${invalid.id} decisionRule references missing evidence: missing_evidence`);
  });

  test("requires rule condition operators to be valid", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.decisionRule.conditions[0] = {
      ...invalid.decisionRule.conditions[0],
      operator: "<=" as RuleCondition["operator"],
    };

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} decisionRule has invalid operator: <=`],
    });
  });

  test("requires numeric comparison operators to use numeric expected values", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.decisionRule.conditions[0] = {
      ...invalid.decisionRule.conditions[0],
      operator: ">=",
      expected: "3",
    };

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} decisionRule condition ${invalid.decisionRule.conditions[0].evidenceId} expected must be a number for operator >=`],
    });
  });

  test("requires output stage id to exist", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.output.currentStageId = "missing_stage";

    const result = validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] });

    expect(result.ok).toBe(false);
    expect(result.errors).toContain(`Knowledge ${invalid.id} output.currentStageId must exist`);
  });

  test("requires output gate id to exist under output stage", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.output.currentGateId = "wealth_001_stage_2_gate_1";

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} output.currentGateId must exist`],
    });
  });

  test("requires output confidence between 0 and 1", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.output.confidence = -0.1;

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} output.confidence must be between 0 and 1`],
    });
  });

  test("requires output reason template", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.output.reasonTemplate = "";

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} output.reasonTemplate must exist`],
    });
  });

  test("requires missingEvidence to reference required evidence", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.output.missingEvidence = ["missing_evidence"];

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} output.missingEvidence references missing evidence: missing_evidence`],
    });
  });

  test("detects orphan required evidence not used by rule or output", () => {
    const invalid = cloneKnowledge(POSITION_KNOWLEDGE_LIBRARY[0]);
    invalid.requiredEvidence.push(evidence("orphan_evidence", "孤立证据", "没有被规则或输出引用的证据。", "boolean"));

    expect(validatePositionKnowledgeLibrary({ knowledgeLibrary: [invalid] })).toEqual({
      ok: false,
      errors: [`Knowledge ${invalid.id} evidence is orphaned: orphan_evidence`],
    });
  });

  test("exports position output with confidence and reason template", () => {
    const output: PositionOutput = findKnowledge("wealth_001_path_validation_reached_stage_2").output;

    expect(output).toEqual({
      currentStageId: "wealth_001_stage_2",
      currentGateId: "wealth_001_stage_2_gate_1",
      confidence: 0.92,
      reasonTemplate: "已经完成需求验证，路径验证证据达到Stage2。",
      missingEvidence: ["first_real_transaction"],
    });
  });
});

function findKnowledge(id: string): PositionKnowledge {
  const knowledge = POSITION_KNOWLEDGE_LIBRARY.find((candidate) => candidate.id === id);

  if (!knowledge) {
    throw new Error(`Missing test knowledge: ${id}`);
  }

  return knowledge;
}

function cloneKnowledge(knowledge: PositionKnowledge): PositionKnowledge {
  return structuredClone(knowledge);
}

function evidence(
  id: string,
  title: string,
  description: string,
  type: EvidenceRequirement["type"],
): EvidenceRequirement {
  return {
    id,
    type,
    title,
    description,
    required: true,
  };
}
