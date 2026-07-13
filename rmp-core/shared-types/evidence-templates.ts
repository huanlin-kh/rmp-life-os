/**
 * 蓝图本地模板 — 与 EvidenceBlueprintEngine 领域检测对齐（简化确定性层）
 */

export type BlueprintDomain =
  | "orders"
  | "revenue"
  | "productUsers"
  | "jobOffer"
  | "weightLoss"
  | "examScore"
  | "passiveIncome"
  | "generic";

export type StageTemplate = {
  name: string;
  evidenceGained: string;
  gateName: string;
  gateStateChange: string;
  firstActionTitle: string;
  firstActionStandard: string;
  firstActionEvidence: string;
};

export type BlueprintGateTemplate = {
  title: string;
  keySteps: string[];
  completionEvidence: string;
};

export type BlueprintStageTemplate = {
  title: string;
  gates: BlueprintGateTemplate[];
};

export function resolveBlueprintDomain(corpus: string): BlueprintDomain {
  const text = corpus.toLowerCase();
  if (text.includes("付费用户") || text.includes("个用户") || text.includes("位用户")) {
    if (!text.includes("订单") && !text.includes("笔订单")) return "productUsers";
  }
  if (text.includes("订单") || text.includes("成交") || text.includes("笔订单")) return "orders";
  if (text.includes("收入") || text.includes("副业") || text.includes("赚钱") || text.includes("营收")) {
    return "revenue";
  }
  if (text.includes("用户") || text.includes("mvp") || text.includes("产品") || text.includes("app")) {
    return "productUsers";
  }
  if (
    text.includes("offer") ||
    text.includes("入职") ||
    text.includes("面试") ||
    text.includes("录用") ||
    text.includes("上岸")
  ) {
    return "jobOffer";
  }
  if (
    text.includes("减重") ||
    text.includes("减脂") ||
    text.includes("体重") ||
    text.includes("公斤") ||
    text.includes("kg")
  ) {
    return "weightLoss";
  }
  if (text.includes("四级") || text.includes("六级") || text.includes("雅思") || text.includes("考试")) {
    return "examScore";
  }
  if (text.includes("被动收入") || text.includes("覆盖生活费") || text.includes("生活费")) {
    return "passiveIncome";
  }
  return "generic";
}

function milestoneGateName(goal: string): string {
  const text = goal.trim();
  if (!text) return "达成可核对的验证目标";
  if (!text.startsWith("获得") && !text.startsWith("达成") && !text.startsWith("通过")) {
    return `达成：${text}`;
  }
  return text;
}

export function stageLabelsForDomain(domain: BlueprintDomain, goal: string): StageTemplate[] {
  const milestone = milestoneGateName(goal);

  switch (domain) {
    case "revenue":
      return [
        {
          name: "明确变现方向",
          evidenceGained: "知道向谁、用什么方式收钱",
          gateName: "确定可收费的细分与报价",
          gateStateChange: "从模糊想法变成可描述的收费方案",
          firstActionTitle: "列出3个可能付费对象并写出各自痛点",
          firstActionStandard: "产出3条可核对的付费对象与痛点记录",
          firstActionEvidence: "变现方向被写清",
        },
        {
          name: "获得第一笔收入",
          evidenceGained: "出现第一笔真实付款",
          gateName: "获得1笔真实付款",
          gateStateChange: "从0收入变成有可核对交易",
          firstActionTitle: "向1位目标对象发出报价或收款请求",
          firstActionStandard: "完成1次报价/收款动作并记录反馈",
          firstActionEvidence: "付款意愿被验证",
        },
        {
          name: "验证稳定收入",
          evidenceGained: "收入可重复出现",
          gateName: milestone,
          gateStateChange: `从单次收入变成「${milestone}」`,
          firstActionTitle: "对照验证目标核对当前收入进度",
          firstActionStandard: "收入记录与验证目标可核对",
          firstActionEvidence: "达成验证目标",
        },
      ];
    case "jobOffer":
      return [
        {
          name: "明确目标岗位",
          evidenceGained: "目标岗位与要求被写清",
          gateName: "确定目标岗位与胜任标准",
          gateStateChange: "从模糊求职变成有目标岗位画像",
          firstActionTitle: "写出目标岗位JD与自身差距清单",
          firstActionStandard: "产出1份岗位画像与差距表",
          firstActionEvidence: "求职方向被写清",
        },
        {
          name: "获得面试机会",
          evidenceGained: "出现有效面试邀请",
          gateName: "获得面试机会",
          gateStateChange: "从无面试变成有市场反馈",
          firstActionTitle: "投递或联系3个目标岗位并记录回复",
          firstActionStandard: "完成3次投递/联系并记录",
          firstActionEvidence: "市场反馈被收集",
        },
        {
          name: "获得Offer",
          evidenceGained: "达成录用结果",
          gateName: milestone,
          gateStateChange: `从面试阶段变成「${milestone}」`,
          firstActionTitle: "准备并参加1次面试或跟进Offer进度",
          firstActionStandard: "面试或Offer进度可核对",
          firstActionEvidence: "达成验证目标",
        },
      ];
    case "weightLoss":
      return [
        {
          name: "建立可追踪基线",
          evidenceGained: "体重/围度基线被记录",
          gateName: "记录体重与围度基线",
          gateStateChange: "从无记录变成有可对比基线",
          firstActionTitle: "测量并记录今日体重与关键围度",
          firstActionStandard: "完成1次测量并写入记录",
          firstActionEvidence: "基线被建立",
        },
        {
          name: "出现可观察变化",
          evidenceGained: "身体指标出现变化",
          gateName: "体重或围度出现可观察下降",
          gateStateChange: "从基线变成有变化趋势",
          firstActionTitle: "执行1次计划运动并记录饮食",
          firstActionStandard: "运动与饮食记录各1条",
          firstActionEvidence: "变化趋势可观察",
        },
        {
          name: "达成减重目标",
          evidenceGained: "达成验证目标",
          gateName: milestone,
          gateStateChange: `从部分进展变成「${milestone}」`,
          firstActionTitle: "对照验证目标测量并记录",
          firstActionStandard: "测量结果可核对",
          firstActionEvidence: "达成验证目标",
        },
      ];
    case "productUsers":
      return [
        {
          name: "验证需求假设",
          evidenceGained: "核心假设被初步验证",
          gateName: "获得第一份用户反馈",
          gateStateChange: "从仅有想法变成有用户反馈",
          firstActionTitle: "与3位目标用户完成15分钟访谈",
          firstActionStandard: "完成3次访谈并记录要点",
          firstActionEvidence: "需求假设被验证",
        },
        {
          name: "获得真实用户",
          evidenceGained: "出现真实使用者",
          gateName: "获得真实用户体验产品",
          gateStateChange: "从无用户变成有真实用户",
          firstActionTitle: "邀请1位用户完成体验并收集反馈",
          firstActionStandard: "1份体验反馈可核对",
          firstActionEvidence: "真实用户被获得",
        },
        {
          name: "达成用户目标",
          evidenceGained: "达成验证目标",
          gateName: milestone,
          gateStateChange: `从部分验证变成「${milestone}」`,
          firstActionTitle: "对照验证目标统计用户进度",
          firstActionStandard: "用户数据可核对",
          firstActionEvidence: "达成验证目标",
        },
      ];
    default:
      return [
        {
          name: "假设验证",
          evidenceGained: "核心假设被初步验证",
          gateName: "获得第一份验证证据",
          gateStateChange: "从仅有目标变成有第一份可核对证据",
          firstActionTitle: "完成一次最小验证实验",
          firstActionStandard: "产出1条可核对的结果证据",
          firstActionEvidence: "核心假设被初步验证",
        },
        {
          name: "重复验证",
          evidenceGained: "结果可重复出现",
          gateName: "获得第二次相同类型证据",
          gateStateChange: "从单次证据变成可重复验证",
          firstActionTitle: "用相同方法再完成一次验证",
          firstActionStandard: "获得与第一次同类型的第二条证据",
          firstActionEvidence: "结果可重复出现",
        },
        {
          name: "目标验证",
          evidenceGained: "达成验证目标",
          gateName: milestone,
          gateStateChange: `从部分验证变成「${milestone}」`,
          firstActionTitle: "对照验证目标完成最终验收",
          firstActionStandard: "验收标准可核对通过",
          firstActionEvidence: "达成验证目标",
        },
      ];
  }
}

export function structuredStagesForDomain(domain: BlueprintDomain, goal: string): BlueprintStageTemplate[] {
  const milestone = milestoneGateName(goal);

  if (domain === "revenue") {
    return [
      {
        title: "找到变现方向",
        gates: [
          {
            title: "获得第一位潜在用户回应",
            keySteps: ["联系3个潜在用户", "写出1个明确痛点", "记录回应或拒绝原因"],
            completionEvidence: "至少1个潜在用户给出真实回应",
          },
          {
            title: "形成可收费方案",
            keySteps: ["发送一个服务方案", "说明交付物和价格", "收集1条方案反馈"],
            completionEvidence: "方案被目标对象看见并反馈",
          },
        ],
      },
      {
        title: "获得潜在用户",
        gates: [
          {
            title: "获得第一位愿意继续沟通的用户",
            keySteps: ["约1次15分钟沟通", "确认对方当前痛点", "判断是否有付费场景"],
            completionEvidence: "出现1位愿意继续沟通的潜在用户",
          },
        ],
      },
      {
        title: "完成第一次成交",
        gates: [
          {
            title: "完成第一次报价",
            keySteps: ["进行一次报价测试", "给出付款方式", "记录成交或拒绝原因"],
            completionEvidence: "出现1次真实报价反馈",
          },
          {
            title: "完成第一次成交",
            keySteps: ["确认交付范围", "收取第一笔费用", "记录成交金额"],
            completionEvidence: "获得1笔可核对收入",
          },
        ],
      },
      {
        title: "稳定收入验证",
        gates: [
          {
            title: milestone,
            keySteps: ["复盘成交来源", "重复最有效获客动作", "核对收入流水"],
            completionEvidence: milestone,
          },
        ],
      },
    ];
  }

  const stages = stageLabelsForDomain(domain, goal);
  return stages.map((stage) => ({
    title: stage.name,
    gates: [
      {
        title: stage.gateName,
        keySteps: [stage.firstActionTitle, stage.firstActionStandard],
        completionEvidence: stage.firstActionEvidence,
      },
    ],
  }));
}

export function buildBlueprintFromTemplates(
  result: string,
  verificationGoal: string,
  positionLabel: string,
  positionReason: string
) {
  const corpus = `${verificationGoal} ${result}`.toLowerCase();
  const domain = resolveBlueprintDomain(corpus);
  const stages = stageLabelsForDomain(domain, verificationGoal);
  const structuredStages = structuredStagesForDomain(domain, verificationGoal);
  const activeStage = structuredStages[0];
  const activeGate = activeStage.gates[0];
  const active = stages[0];

  const evidenceStages = structuredStages.map((s) => s.title);
  const keySteps = structuredStages.flatMap((s) => s.gates.flatMap((g) => g.keySteps));

  return {
    goalResult: result,
    verificationGoal,
    stages: structuredStages,
    currentPosition: positionLabel,
    positionReason,
    currentGap: stages[1]?.name ?? "下一阶段证据",
    evidenceStages,
    currentEvidenceGate: activeGate.title,
    keySteps,
    firstFlag: activeGate.keySteps[0],
    causalReason: `当前最缺「${active.evidenceGained}」，这一步是获得下一份证据的最小动作`,
    newEvidenceAfterDone: activeGate.completionEvidence,
    riskPrediction: `若跳过本步，容易在「${activeStage.title}」阶段空转`,
    routeAdjustment: `若本轮未完成，明天重复同一最小验证动作，不换方向`,
    gateStateChange: `${activeGate.title}后，${active.gateStateChange}`,
  };
}
