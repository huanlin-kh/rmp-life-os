import type { StageRoute } from "./types";

export const STAGE_LIBRARY = [
  {
    id: "stage_route_wealth_001",
    domain: "wealth_income",
    resultCandidateId: "wealth_001",
    verificationTemplateId: "vt_income",
    title: "获得副业收入阶段路线",
    description: "获得副业收入的固定阶段路线，用于从现状确认推进到收入证据验收。",
    stages: [
      {
        stageId: "wealth_001_stage_1",
        name: "现状确认",
        order: 1,
        purpose: "明确可变现资源和当前收入现状",
        evidenceGoal: "记录当前可用技能、资源、时间和收入现状",
        gates: [
          {
            gateId: "wealth_001_stage_1_gate_1",
            name: "资源现状记录",
            evidence: "完成技能、资源、可投入时间和当前收入现状记录",
            required: true,
          },
        ],
      },
      {
        stageId: "wealth_001_stage_2",
        name: "路径验证",
        order: 2,
        purpose: "验证一个可变现方向是否有人需要",
        evidenceGoal: "完成至少3次潜在用户沟通或需求验证",
        gates: [
          {
            gateId: "wealth_001_stage_2_gate_1",
            name: "需求验证记录",
            evidence: "留下至少3次潜在用户沟通、问询或需求反馈记录",
            required: true,
          },
        ],
      },
      {
        stageId: "wealth_001_stage_3",
        name: "结果推进",
        order: 3,
        purpose: "推进第一次真实成交",
        evidenceGoal: "完成报价、邀约或服务交付尝试",
        gates: [
          {
            gateId: "wealth_001_stage_3_gate_1",
            name: "成交动作记录",
            evidence: "完成一次真实报价、邀约、试交付或服务推进记录",
            required: true,
          },
        ],
      },
      {
        stageId: "wealth_001_stage_4",
        name: "结果验收",
        order: 4,
        purpose: "确认是否产生副业收入",
        evidenceGoal: "获得第一笔副业收入或累计达到验证目标金额",
        gates: [
          {
            gateId: "wealth_001_stage_4_gate_1",
            name: "收入验收记录",
            evidence: "记录第一笔副业收入或累计金额达到目标的凭证",
            required: true,
          },
        ],
      },
    ],
  },
  {
    id: "stage_route_career_002",
    domain: "career_job",
    resultCandidateId: "career_002",
    verificationTemplateId: "vt_career_opportunity",
    title: "获得Offer阶段路线",
    description: "获得Offer的固定阶段路线，用于从求职现状确认推进到Offer证据验收。",
    stages: [
      {
        stageId: "career_002_stage_1",
        name: "现状确认",
        order: 1,
        purpose: "明确目标岗位、当前能力和求职材料现状",
        evidenceGoal: "记录目标岗位、能力差距、简历状态和可投递范围",
        gates: [
          {
            gateId: "career_002_stage_1_gate_1",
            name: "求职现状记录",
            evidence: "完成岗位目标、能力差距和简历状态记录",
            required: true,
          },
        ],
      },
      {
        stageId: "career_002_stage_2",
        name: "路径验证",
        order: 2,
        purpose: "验证目标岗位路径是否能获得真实回应",
        evidenceGoal: "完成岗位调研、简历投递或内推反馈验证",
        gates: [
          {
            gateId: "career_002_stage_2_gate_1",
            name: "机会反馈记录",
            evidence: "获得至少一次投递、内推、猎头或目标岗位反馈记录",
            required: true,
          },
        ],
      },
      {
        stageId: "career_002_stage_3",
        name: "结果推进",
        order: 3,
        purpose: "推进面试流程和录用机会",
        evidenceGoal: "完成面试准备、面试沟通或后续跟进",
        gates: [
          {
            gateId: "career_002_stage_3_gate_1",
            name: "面试推进记录",
            evidence: "留下真实面试、笔试、沟通或跟进记录",
            required: true,
          },
        ],
      },
      {
        stageId: "career_002_stage_4",
        name: "结果验收",
        order: 4,
        purpose: "确认是否获得正式录用机会",
        evidenceGoal: "获得书面或明确口头Offer证据",
        gates: [
          {
            gateId: "career_002_stage_4_gate_1",
            name: "Offer验收记录",
            evidence: "记录正式Offer、录用通知或明确录用沟通证据",
            required: true,
          },
        ],
      },
    ],
  },
  {
    id: "stage_route_exam_002",
    domain: "exam_certificate",
    resultCandidateId: "exam_002",
    verificationTemplateId: "vt_credential",
    title: "获得证书阶段路线",
    description: "获得证书的固定阶段路线，用于从备考现状确认推进到证书证据验收。",
    stages: [
      {
        stageId: "exam_002_stage_1",
        name: "现状确认",
        order: 1,
        purpose: "明确目标证书、报名条件和当前备考基础",
        evidenceGoal: "记录证书要求、考试时间、当前分数或知识基础",
        gates: [
          {
            gateId: "exam_002_stage_1_gate_1",
            name: "证书现状记录",
            evidence: "完成证书要求、考试节点和当前基础评估记录",
            required: true,
          },
        ],
      },
      {
        stageId: "exam_002_stage_2",
        name: "路径验证",
        order: 2,
        purpose: "验证备考路径是否能带来分数或掌握度提升",
        evidenceGoal: "完成一次诊断测试、学习计划或章节验证",
        gates: [
          {
            gateId: "exam_002_stage_2_gate_1",
            name: "备考路径记录",
            evidence: "留下诊断测试、计划排期或章节练习验证记录",
            required: true,
          },
        ],
      },
      {
        stageId: "exam_002_stage_3",
        name: "结果推进",
        order: 3,
        purpose: "推进报名、学习和模拟测试",
        evidenceGoal: "完成报名、核心学习任务或模拟考试",
        gates: [
          {
            gateId: "exam_002_stage_3_gate_1",
            name: "备考推进记录",
            evidence: "记录报名凭证、学习进度或模拟考试结果",
            required: true,
          },
        ],
      },
      {
        stageId: "exam_002_stage_4",
        name: "结果验收",
        order: 4,
        purpose: "确认是否获得目标证书或资格证明",
        evidenceGoal: "获得证书、通过证明或官方成绩达标记录",
        gates: [
          {
            gateId: "exam_002_stage_4_gate_1",
            name: "证书验收记录",
            evidence: "记录证书、通过证明、官方成绩或资格认定凭证",
            required: true,
          },
        ],
      },
    ],
  },
  {
    id: "stage_route_health_001",
    domain: "health_weight",
    resultCandidateId: "health_001",
    verificationTemplateId: "vt_body_management",
    title: "减重5kg阶段路线",
    description: "减重5kg的固定阶段路线，用于从身体基线确认推进到减重结果验收。",
    stages: [
      {
        stageId: "health_001_stage_1",
        name: "现状确认",
        order: 1,
        purpose: "明确当前体重、身体状态和生活习惯基线",
        evidenceGoal: "记录当前体重、围度、饮食、运动和睡眠现状",
        gates: [
          {
            gateId: "health_001_stage_1_gate_1",
            name: "身体基线记录",
            evidence: "完成体重、围度、饮食、运动和睡眠基线记录",
            required: true,
          },
        ],
      },
      {
        stageId: "health_001_stage_2",
        name: "路径验证",
        order: 2,
        purpose: "验证饮食或运动方案是否可持续执行",
        evidenceGoal: "完成至少7天饮食、运动或体重追踪验证",
        gates: [
          {
            gateId: "health_001_stage_2_gate_1",
            name: "方案验证记录",
            evidence: "留下连续7天饮食、运动或体重追踪记录",
            required: true,
          },
        ],
      },
      {
        stageId: "health_001_stage_3",
        name: "结果推进",
        order: 3,
        purpose: "推进稳定减重过程并处理波动",
        evidenceGoal: "持续执行方案并记录阶段体重变化",
        gates: [
          {
            gateId: "health_001_stage_3_gate_1",
            name: "减重推进记录",
            evidence: "记录连续执行、体重变化和调整动作",
            required: true,
          },
        ],
      },
      {
        stageId: "health_001_stage_4",
        name: "结果验收",
        order: 4,
        purpose: "确认是否完成5kg减重目标",
        evidenceGoal: "记录体重较基线下降5kg的可对比证据",
        gates: [
          {
            gateId: "health_001_stage_4_gate_1",
            name: "减重验收记录",
            evidence: "记录基线体重与验收体重对比，确认下降5kg",
            required: true,
          },
        ],
      },
    ],
  },
  {
    id: "stage_route_family_001",
    domain: "family_harmony",
    resultCandidateId: "family_001",
    verificationTemplateId: "vt_family_relationship",
    title: "改善家庭沟通阶段路线",
    description: "改善家庭沟通的固定阶段路线，用于从沟通现状确认推进到改善证据验收。",
    stages: [
      {
        stageId: "family_001_stage_1",
        name: "现状确认",
        order: 1,
        purpose: "明确家庭沟通对象、冲突场景和当前沟通模式",
        evidenceGoal: "记录主要沟通对象、冲突触发点、频率和典型对话",
        gates: [
          {
            gateId: "family_001_stage_1_gate_1",
            name: "沟通现状记录",
            evidence: "完成沟通对象、冲突场景、频率和典型对话记录",
            required: true,
          },
        ],
      },
      {
        stageId: "family_001_stage_2",
        name: "路径验证",
        order: 2,
        purpose: "验证低冲突表达方式是否能降低对抗",
        evidenceGoal: "完成至少一次低冲突沟通尝试并记录反馈",
        gates: [
          {
            gateId: "family_001_stage_2_gate_1",
            name: "沟通方式验证",
            evidence: "记录一次使用低冲突表达、倾听或确认需求的沟通尝试",
            required: true,
          },
        ],
      },
      {
        stageId: "family_001_stage_3",
        name: "结果推进",
        order: 3,
        purpose: "推进多次家庭沟通修复和正向互动",
        evidenceGoal: "完成多次低冲突沟通或共同事项协商",
        gates: [
          {
            gateId: "family_001_stage_3_gate_1",
            name: "沟通推进记录",
            evidence: "留下多次沟通尝试、协商结果或冲突降低记录",
            required: true,
          },
        ],
      },
      {
        stageId: "family_001_stage_4",
        name: "结果验收",
        order: 4,
        purpose: "确认家庭沟通是否出现可感知改善",
        evidenceGoal: "记录冲突减少、沟通顺畅或正向反馈证据",
        gates: [
          {
            gateId: "family_001_stage_4_gate_1",
            name: "沟通改善验收",
            evidence: "记录家庭成员正向反馈、冲突减少或沟通结果改善证据",
            required: true,
          },
        ],
      },
    ],
  },
] as const satisfies StageRoute[];

export type { StageDefinition, StageGate, StageLibraryValidation, StageRoute } from "./types";
