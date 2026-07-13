import type { ConversationState } from "../../../lib/rmp-conversation-state/conversation-state";

export type Domain =
  | "wealth_income"
  | "career_job"
  | "startup_business"
  | "health_weight"
  | "appearance"
  | "relationship"
  | "execution"
  | "life_direction"
  | "exam_certificate"
  | "family_harmony"
  | "emotion_state"
  | "unknown";

export interface IntentInput {
  state: ConversationState;
  userInput: string;
}

export interface IntentOutput {
  domain: Domain;
  confidence: number;
  reason: string;
  normalizedKeywords: string[];
}

type DomainRule = {
  domain: Exclude<Domain, "unknown">;
  label: string;
  keywords: string[];
  normalizedKeywords: string[];
};

const DOMAIN_RULES: DomainRule[] = [
  {
    domain: "exam_certificate",
    label: "考试证书目标",
    keywords: ["教师资格证", "教资", "电工证", "英语六级", "四六级", "六级", "考研", "考公", "法考", "CPA", "cpa", "上岸", "考试", "考证", "证书", "资格证"],
    normalizedKeywords: ["证书"],
  },
  {
    domain: "family_harmony",
    label: "家庭关系目标",
    keywords: ["家庭和睦", "家庭关系", "改善和父母关系", "父母关系", "父母", "妈妈", "爸爸", "亲子", "夫妻", "家人", "家庭冲突"],
    normalizedKeywords: ["家庭关系"],
  },
  {
    domain: "appearance",
    label: "形象提升目标",
    keywords: ["变美", "变漂亮", "变帅", "颜值", "皮肤", "穿搭", "气质", "发型", "形象", "体态"],
    normalizedKeywords: ["形象"],
  },
  {
    domain: "health_weight",
    label: "健康减重目标",
    keywords: ["减肥", "减重", "变瘦", "体重", "体脂", "健身", "运动", "饮食", "瘦下来"],
    normalizedKeywords: ["健康"],
  },
  {
    domain: "wealth_income",
    label: "财富收入目标",
    keywords: ["赚钱", "搞钱", "收入", "副业", "月入", "暴富", "财富自由", "存钱", "现金流", "第一桶金", "经济独立"],
    normalizedKeywords: ["收入"],
  },
  {
    domain: "career_job",
    label: "求职就业目标",
    keywords: ["工作", "求职", "Offer", "offer", "面试", "转行", "大厂", "升职", "跳槽", "职业", "简历", "岗位"],
    normalizedKeywords: ["职业"],
  },
  {
    domain: "startup_business",
    label: "创业事业目标",
    keywords: ["创业", "项目", "产品", "用户", "付费用户", "订单", "变现", "商业", "做自媒体", "做账号", "做短视频"],
    normalizedKeywords: ["创业"],
  },
  {
    domain: "relationship",
    label: "恋爱关系目标",
    keywords: ["脱单", "恋爱", "对象", "约会", "结婚", "伴侣", "亲密关系", "喜欢的人"],
    normalizedKeywords: ["恋爱"],
  },
  {
    domain: "execution",
    label: "自律执行目标",
    keywords: ["自律", "拖延", "执行", "行动", "坚持", "专注", "早起", "计划", "习惯", "做不到"],
    normalizedKeywords: ["执行"],
  },
  {
    domain: "life_direction",
    label: "人生方向目标",
    keywords: ["迷茫", "方向", "人生", "未来", "意义", "价值", "主线", "改变命运", "成功", "出人头地", "证明自己"],
    normalizedKeywords: ["人生方向"],
  },
  {
    domain: "emotion_state",
    label: "情绪状态表达",
    keywords: ["焦虑", "内耗", "痛苦", "抑郁", "压力", "害怕", "崩溃", "自卑", "情绪不稳定", "难受", "不知道怎么办"],
    normalizedKeywords: ["情绪"],
  },
];

export function IntentEngine(input: IntentInput): IntentOutput {
  const normalizedInput = input.userInput.trim().toLowerCase();
  const matches = DOMAIN_RULES.map((rule) => ({
    rule,
    keywords: matchedKeywords(normalizedInput, rule.keywords),
  })).filter((match) => match.keywords.length > 0);

  if (matches.length === 0) {
    return {
      domain: "unknown",
      confidence: 0.3,
      reason: "未检测到稳定领域入口",
      normalizedKeywords: [],
    };
  }

  const selected = matches[0];
  const hasConflict = matches.some((match) => match.rule.domain !== selected.rule.domain);

  if (hasConflict) {
    return {
      domain: selected.rule.domain,
      confidence: 0.7,
      reason: "multi_domain_input",
      normalizedKeywords: normalizeKeywords(selected.keywords, selected.rule.normalizedKeywords),
    };
  }

  return {
    domain: selected.rule.domain,
    confidence: 0.95,
    reason: `检测到${selected.keywords[0]}，属于${selected.rule.label}`,
    normalizedKeywords: normalizeKeywords(selected.keywords, selected.rule.normalizedKeywords),
  };
}

function matchedKeywords(input: string, keywords: string[]): string[] {
  return keywords.filter((keyword) => input.includes(keyword.toLowerCase()));
}

function normalizeKeywords(matched: string[], normalized: string[]): string[] {
  return Array.from(new Set([...matched, ...normalized]));
}
