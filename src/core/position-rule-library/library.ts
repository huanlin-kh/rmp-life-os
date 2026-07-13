import type { PositionRuleLibrary } from "./types";

export const POSITION_RULE_LIBRARY_DATA = {
  evidence: [
    {
      evidenceId: "user_interview_count",
      title: "用户访谈次数",
      description: "已完成并留下记录的潜在用户访谈、沟通或需求验证次数。",
    },
    {
      evidenceId: "resume_submission_count",
      title: "简历投递数量",
      description: "已完成投递并可追踪记录的简历数量。",
    },
    {
      evidenceId: "interview_count",
      title: "面试次数",
      description: "已完成并留下记录的真实面试、笔试或正式沟通次数。",
    },
    {
      evidenceId: "offer_count",
      title: "Offer数量",
      description: "已获得的书面或明确口头录用机会数量。",
    },
  ],
  rules: [
    {
      id: "wealth_001_path_validation_stays_stage_1",
      stageId: "wealth_001_stage_2",
      gateId: "wealth_001_stage_2_gate_1",
      requiredEvidence: ["user_interview_count"],
      rule: (evidence) => toNumber(evidence.user_interview_count) < 3,
      confidence: 0.68,
      position: {
        currentStageId: "wealth_001_stage_1",
        currentGateId: "wealth_001_stage_1_gate_1",
        confidence: 0.68,
        reason: "用户访谈证据少于3次，路径验证尚未成立，当前位置保持在现状确认。",
        missingEvidence: ["user_interview_count"],
      },
    },
    {
      id: "wealth_001_path_validation_reached_stage_2",
      stageId: "wealth_001_stage_2",
      gateId: "wealth_001_stage_2_gate_1",
      requiredEvidence: ["user_interview_count"],
      rule: (evidence) => toNumber(evidence.user_interview_count) >= 3,
      confidence: 0.82,
      position: {
        currentStageId: "wealth_001_stage_2",
        currentGateId: "wealth_001_stage_2_gate_1",
        confidence: 0.82,
        reason: "已完成至少3次用户访谈，路径验证证据达到Stage2规则。",
        missingEvidence: [],
      },
    },
    {
      id: "career_002_resume_submission_reached_stage_2",
      stageId: "career_002_stage_2",
      gateId: "career_002_stage_2_gate_1",
      requiredEvidence: ["resume_submission_count"],
      rule: (evidence) => toNumber(evidence.resume_submission_count) >= 20,
      confidence: 0.78,
      position: {
        currentStageId: "career_002_stage_2",
        currentGateId: "career_002_stage_2_gate_1",
        confidence: 0.78,
        reason: "简历投递达到20份，求职路径已进入机会反馈验证。",
        missingEvidence: ["interview_count", "offer_count"],
      },
    },
    {
      id: "career_002_interview_reached_stage_3",
      stageId: "career_002_stage_3",
      gateId: "career_002_stage_3_gate_1",
      requiredEvidence: ["interview_count"],
      rule: (evidence) => toNumber(evidence.interview_count) >= 3,
      confidence: 0.84,
      position: {
        currentStageId: "career_002_stage_3",
        currentGateId: "career_002_stage_3_gate_1",
        confidence: 0.84,
        reason: "面试证据达到3次，当前位置进入结果推进。",
        missingEvidence: ["offer_count"],
      },
    },
    {
      id: "career_002_offer_reached_stage_4",
      stageId: "career_002_stage_4",
      gateId: "career_002_stage_4_gate_1",
      requiredEvidence: ["offer_count"],
      rule: (evidence) => toNumber(evidence.offer_count) >= 1,
      confidence: 0.95,
      position: {
        currentStageId: "career_002_stage_4",
        currentGateId: "career_002_stage_4_gate_1",
        confidence: 0.95,
        reason: "已获得至少1个Offer，结果验收规则成立。",
        missingEvidence: [],
      },
    },
  ],
} as const satisfies PositionRuleLibrary;

export const POSITION_EVIDENCE_LIBRARY = POSITION_RULE_LIBRARY_DATA.evidence;
export const POSITION_RULE_LIBRARY = POSITION_RULE_LIBRARY_DATA.rules;

function toNumber(value: unknown): number {
  return typeof value === "number" && Number.isFinite(value) ? value : 0;
}
