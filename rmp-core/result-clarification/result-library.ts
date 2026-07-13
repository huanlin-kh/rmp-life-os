/**
 * 20 个固定标准结果 — 与 Swift ResultClarificationResultLibraryV1 对齐。
 * 系统唯一允许收敛的结果层。
 */

import type { RMPDomain } from "../shared-types/rmp-state";

export type StandardResult = {
  id: string;
  text: string;
  domain: RMPDomain;
};

/** 禁止作为最终结果收敛（愿景/手段/方向） */
export const FORBIDDEN_NON_RESULTS = [
  "创业",
  "做自媒体",
  "成功",
  "自由",
  "改变命运",
  "赚钱",
  "学习",
  "提升自己",
  "变优秀",
  "幸福",
  "被认可",
  "有底气",
  "翻身",
  "逆袭",
  "掌控人生",
  "自由职业",
  "考证",
  "健身",
  "学英语",
  "读书",
  "考公",
  "移民",
  "找到方向",
  "找到赚钱方向",
  "找到人生方向",
  "提升能力",
  "搞钱",
] as const;

export const STANDARD_RESULTS: StandardResult[] = [
  { id: "wealth.side_income", text: "获得副业收入", domain: "wealth_income" },
  { id: "wealth.monthly_raise", text: "增加月收入（+3000以上）", domain: "wealth_income" },
  { id: "wealth.first_pot", text: "获得第一桶金（1万+）", domain: "wealth_income" },
  { id: "wealth.stable_cashflow", text: "获得稳定现金流", domain: "wealth_income" },

  { id: "job.offer", text: "获得Offer", domain: "job_hunting" },
  { id: "job.interview", text: "获得面试机会", domain: "job_hunting" },
  { id: "job.career_switch", text: "完成转行", domain: "job_hunting" },

  { id: "startup.first_paid_user", text: "获得第一位付费用户", domain: "startup_career" },
  { id: "startup.hundred_users", text: "获得100用户", domain: "startup_career" },
  { id: "startup.first_product", text: "获得第一个可上线产品", domain: "startup_career" },

  { id: "health.lose_5kg", text: "减重5kg", domain: "health_management" },
  { id: "health.lose_10kg", text: "减重10kg", domain: "health_management" },
  { id: "health.exercise_habit", text: "形成稳定运动习惯（30天）", domain: "health_management" },

  { id: "appearance.body_fat", text: "提升体脂/减脂成功", domain: "appearance" },
  { id: "appearance.skin", text: "改善皮肤状态", domain: "appearance" },
  { id: "appearance.overall_score", text: "提升整体形象评分", domain: "appearance" },

  { id: "relationship.single", text: "脱单", domain: "relationship" },
  { id: "relationship.stable", text: "建立稳定恋爱关系", domain: "relationship" },

  { id: "discipline.execute_30d", text: "连续执行计划30天（无中断）", domain: "discipline" },

  { id: "life.direction", text: "找到明确人生方向", domain: "life_direction" },
];

export const RESULT_COUNT = 20;

const DOMAIN_KEYWORDS: Record<RMPDomain, string[]> = {
  wealth_income: [
    "赚钱", "搞钱", "发财", "有钱", "收入", "工资", "月薪", "存款", "攒钱",
    "副业", "现金流", "负债", "储蓄", "投资", "暴富", "财富自由", "财务自由",
    "被动收入", "经济独立", "月入", "年入", "生活费",
  ],
  job_hunting: [
    "求职", "面试", "offer", "跳槽", "转行", "晋升", "实习", "找工作", "就业",
    "涨薪", "进大厂", "考编", "考公", "上岸", "换工作", "工作",
  ],
  startup_career: [
    "创业", "事业", "业务", "公司", "产品", "客户", "营收", "品牌", "团队",
    "自媒体", "短视频", "直播", "公众号", "项目", "付费用户", "用户", "上线", "mvp",
  ],
  health_management: [
    "健康", "减肥", "减重", "增肌", "体能", "睡眠", "饮食", "运动", "变瘦", "健身",
  ],
  appearance: [
    "变美", "变好看", "变帅", "形象", "穿搭", "护肤", "皮肤", "发型", "气质",
    "颜值", "体态", "外貌", "减脂", "塑形", "妆容",
  ],
  exam_certificate: [
    "教师资格证", "教资", "电工证", "英语六级", "四六级", "六级", "考研",
    "考公", "法考", "CPA", "cpa", "上岸", "考试", "考证", "证书", "资格证",
  ],
  relationship: [
    "脱单", "恋爱", "找对象", "伴侣", "相亲", "约会", "单身", "结婚", "谈恋爱",
  ],
  discipline: [
    "自律", "拖延", "执行力", "专注", "早起", "坚持", "完成率", "行动", "内耗",
  ],
  life_direction: [
    "迷茫", "没方向", "不知道做什么", "人生方向", "意义", "价值观", "转型",
    "成功", "改变命运", "未来", "改变人生",
  ],
};

const METHOD_ANCHORS: { label: string; keywords: string[]; domain: RMPDomain }[] = [
  { label: "创业", keywords: ["创业", "开公司", "开店"], domain: "startup_career" },
  { label: "做项目", keywords: ["做项目"], domain: "startup_career" },
  { label: "做产品", keywords: ["做产品"], domain: "startup_career" },
  { label: "做自媒体", keywords: ["做自媒体", "自媒体", "短视频", "直播", "公众号"], domain: "startup_career" },
  { label: "做副业", keywords: ["做副业", "副业"], domain: "wealth_income" },
  { label: "搞钱", keywords: ["搞钱"], domain: "wealth_income" },
  { label: "投资", keywords: ["投资", "理财"], domain: "wealth_income" },
  { label: "健身", keywords: ["健身", "锻炼"], domain: "health_management" },
  { label: "学英语", keywords: ["学英语", "英语"], domain: "job_hunting" },
  { label: "考证", keywords: ["考证", "考个证", "拿证"], domain: "exam_certificate" },
  { label: "考公", keywords: ["考公", "考编", "上岸"], domain: "job_hunting" },
  { label: "读书", keywords: ["读书", "阅读"], domain: "discipline" },
  { label: "学习", keywords: ["学习", "学编程", "编程"], domain: "life_direction" },
];

const VISION_MARKERS = [
  "成功", "发财", "逆袭", "翻身", "改变命运", "掌控人生", "有底气", "优秀", "幸福",
];

function strip(text: string): string {
  return text.trim().replace(/\s+/g, "");
}

export function resultsForDomain(domain: RMPDomain): StandardResult[] {
  return STANDARD_RESULTS.filter((r) => r.domain === domain);
}

export function candidateTextsForDomain(domain: RMPDomain, alternateSet = 0): string[] {
  const pool = resultsForDomain(domain).map((r) => r.text);
  if (pool.length <= 4) return pool;
  const offset = (alternateSet * 4) % pool.length;
  const rotated = [...pool.slice(offset), ...pool.slice(0, offset)];
  return rotated.slice(0, 4);
}

export function matchStandardResult(text: string): StandardResult | null {
  const trimmed = strip(text);
  if (!trimmed) return null;
  const corpus = trimmed.toLowerCase();
  const exact = STANDARD_RESULTS.find((r) => r.text.toLowerCase() === corpus);
  if (exact) return exact;
  return STANDARD_RESULTS.find((r) => {
    const rt = r.text.toLowerCase();
    return corpus.includes(rt) || rt.includes(corpus);
  }) ?? null;
}

export function isStandardResult(text: string): boolean {
  return matchStandardResult(text) !== null;
}

export function isForbiddenNonResult(text: string): boolean {
  const corpus = strip(text).toLowerCase();
  if (!corpus) return false;
  if (isStandardResult(text)) return false;

  for (const marker of FORBIDDEN_NON_RESULTS) {
    if (corpus.includes(marker.toLowerCase())) return true;
  }

  const methodHit = METHOD_ANCHORS.some((a) =>
    a.keywords.some((k) => corpus.includes(k))
  );
  if (methodHit) {
    const hasResultVerb = ["获得", "通过", "完成", "达到", "建立", "形成", "连续"].some(
      (v) => corpus.includes(v)
    );
    return !hasResultVerb;
  }

  if (["成功", "自由", "优秀", "幸福", "改变命运"].some((m) => corpus.includes(m))) {
    return !corpus.includes("获得") && !corpus.includes("完成") && !corpus.includes("建立");
  }
  return false;
}

export function detectMethod(corpus: string): { label: string; domain: RMPDomain } | null {
  for (const anchor of METHOD_ANCHORS) {
    if (anchor.keywords.some((k) => corpus.includes(k))) {
      return { label: anchor.label, domain: anchor.domain };
  }
  }
  return null;
}

export function isVisionExpression(corpus: string): boolean {
  return VISION_MARKERS.some((m) => corpus.includes(m));
}

export function resolveIntentDomain(userInput: string): RMPDomain {
  const corpus = strip(userInput).toLowerCase();
  if (!corpus) return "life_direction";

  const method = detectMethod(corpus);
  if (method) return method.domain;

  let best: { domain: RMPDomain; score: number } | null = null;
  for (const [domain, keywords] of Object.entries(DOMAIN_KEYWORDS) as [RMPDomain, string[]][]) {
    const score = keywords.reduce(
      (sum, kw) => (corpus.includes(kw) ? sum + kw.length : sum),
      0
    );
    if (score > 0 && score > (best?.score ?? 0)) {
      best = { domain, score };
    }
  }
  if (best) return best.domain;

  if (["钱", "赚", "收入", "发财"].some((k) => corpus.includes(k))) return "wealth_income";
  if (["美", "帅", "颜值"].some((k) => corpus.includes(k))) return "appearance";
  if (["迷茫", "方向", "未来"].some((k) => corpus.includes(k))) return "life_direction";

  return "life_direction";
}

export function detectMixedDomains(text: string): boolean {
  const corpus = strip(text).toLowerCase();
  if (!corpus) return false;
  const hitDomains = new Set<RMPDomain>();
  for (const [domain, keywords] of Object.entries(DOMAIN_KEYWORDS) as [RMPDomain, string[]][]) {
    if (keywords.some((k) => corpus.includes(k))) hitDomains.add(domain);
  }
  for (const result of STANDARD_RESULTS) {
    if (corpus.includes(result.text.toLowerCase())) hitDomains.add(result.domain);
  }
  return hitDomains.size > 1;
}
