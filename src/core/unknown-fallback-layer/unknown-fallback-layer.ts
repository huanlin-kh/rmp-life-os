import type { FallbackCandidate, UnknownFallbackInput, UnknownFallbackResult } from "./types";

type FallbackRule = {
  questionId: string;
  keywords: string[];
  fallbackType: UnknownFallbackResult["fallbackType"];
  candidates: FallbackCandidate[];
};

const FREE_TEXT_CANDIDATE: FallbackCandidate = {
  id: "free_text",
  label: "都不是，我自己说",
};

const RULES: FallbackRule[] = [
  {
    questionId: "unknown_fallback_study_abroad",
    keywords: ["出国留学", "留学", "申请学校", "语言成绩", "雅思", "托福", "奖学金"],
    fallbackType: "domain_disambiguation",
    candidates: [
      {
        id: "study_application",
        label: "申请学校 / 留学规划",
        mappedDomain: "study_abroad",
        mappedIntentType: "application_planning",
      },
      {
        id: "language_score",
        label: "提升语言成绩",
        mappedDomain: "exam_certificate",
        mappedIntentType: "language_score",
      },
      {
        id: "funding_scholarship",
        label: "准备资金 / 奖学金",
        mappedDomain: "wealth_income",
        mappedIntentType: "funding_scholarship",
      },
      {
        id: "career_development",
        label: "为未来职业发展铺路",
        mappedDomain: "career_job",
        mappedIntentType: "career_development",
      },
    ],
  },
  {
    questionId: "unknown_fallback_abstract_destiny",
    keywords: ["改变命运"],
    fallbackType: "goal_type_disambiguation",
    candidates: [
      { id: "earn_more", label: "赚到更多钱", mappedDomain: "wealth_income" },
      { id: "better_career", label: "找到更好的职业方向", mappedDomain: "career_job" },
      { id: "discipline", label: "变得更自律", mappedDomain: "execution" },
      { id: "life_mainline", label: "找到人生主线", mappedDomain: "life_direction" },
    ],
  },
  {
    questionId: "unknown_fallback_emotional_need",
    keywords: ["有底气", "安全感", "自信", "安心", "内耗", "焦虑", "不内耗", "变好"],
    fallbackType: "goal_type_disambiguation",
    candidates: [
      {
        id: "economic_grounding",
        label: "经济上的底气",
        mappedDomain: "abstract_state",
        mappedIntentType: "emotional_need",
      },
      { id: "ability_grounding", label: "能力上的底气", mappedDomain: "career_job" },
      { id: "emotional_grounding", label: "情感上的底气", mappedDomain: "abstract_state", mappedIntentType: "emotional_need" },
      { id: "life_control", label: "生活掌控感", mappedDomain: "execution" },
    ],
  },
  {
    questionId: "unknown_fallback_wealth",
    keywords: ["赚钱", "搞钱", "副业", "收入", "存钱", "还债", "变现", "不知道做什么"],
    fallbackType: "domain_disambiguation",
    candidates: [
      { id: "side_income_direction", label: "找副业方向", mappedDomain: "wealth_income" },
      { id: "main_income", label: "提高主业收入", mappedDomain: "wealth_income" },
      { id: "content_monetization", label: "做内容/自媒体变现", mappedDomain: "startup_business", mappedIntentType: "content_monetization" },
      { id: "business_opportunity", label: "找商业机会", mappedDomain: "startup_business" },
    ],
  },
  {
    questionId: "unknown_fallback_career",
    keywords: ["找工作", "转行", "offer", "面试", "简历"],
    fallbackType: "domain_disambiguation",
    candidates: [
      { id: "job_search", label: "找工作", mappedDomain: "career_job" },
      { id: "career_change", label: "转行", mappedDomain: "career_job" },
      { id: "interview", label: "面试 / Offer", mappedDomain: "career_job" },
      { id: "resume", label: "简历优化", mappedDomain: "career_job" },
    ],
  },
  {
    questionId: "unknown_fallback_exam",
    keywords: ["考研", "考公", "证书", "考试", "上岸"],
    fallbackType: "domain_disambiguation",
    candidates: [
      { id: "graduate_exam", label: "考研", mappedDomain: "exam_certificate" },
      { id: "civil_service", label: "考公", mappedDomain: "exam_certificate" },
      { id: "certificate", label: "证书 / 资格考试", mappedDomain: "exam_certificate" },
      { id: "pass_exam", label: "上岸 / 通过考试", mappedDomain: "exam_certificate" },
    ],
  },
  {
    questionId: "unknown_fallback_content",
    keywords: ["自媒体", "短视频", "写作", "账号", "涨粉", "内容"],
    fallbackType: "domain_disambiguation",
    candidates: [
      { id: "content_monetization", label: "内容变现", mappedDomain: "startup_business" },
      { id: "followers", label: "涨粉增长", mappedDomain: "startup_business" },
      { id: "account_positioning", label: "打造账号定位", mappedDomain: "startup_business" },
      { id: "consistent_output", label: "持续产出内容", mappedDomain: "startup_business" },
    ],
  },
  {
    questionId: "unknown_fallback_health",
    keywords: ["减肥", "运动", "睡眠", "饮食"],
    fallbackType: "domain_disambiguation",
    candidates: [
      { id: "weight_loss", label: "减肥", mappedDomain: "health_weight" },
      { id: "exercise", label: "运动习惯", mappedDomain: "health_weight" },
      { id: "sleep", label: "改善睡眠", mappedDomain: "health_weight" },
      { id: "diet", label: "改善饮食", mappedDomain: "health_weight" },
    ],
  },
  {
    questionId: "unknown_fallback_relationship",
    keywords: ["脱单", "恋爱", "婚姻", "社交"],
    fallbackType: "domain_disambiguation",
    candidates: [
      { id: "dating", label: "脱单 / 恋爱", mappedDomain: "relationship" },
      { id: "marriage", label: "婚姻关系", mappedDomain: "relationship" },
      { id: "social", label: "社交能力", mappedDomain: "relationship" },
      { id: "communication", label: "沟通表达", mappedDomain: "relationship" },
    ],
  },
  {
    questionId: "unknown_fallback_life_direction",
    keywords: ["人生方向", "人生主线", "未来做什么", "找不到方向"],
    fallbackType: "goal_type_disambiguation",
    candidates: [
      { id: "life_direction", label: "找到明确人生方向", mappedDomain: "life_direction" },
      { id: "career_direction", label: "明确长期职业方向", mappedDomain: "career_job" },
      { id: "life_focus", label: "明确生活重心", mappedDomain: "life_direction" },
      { id: "life_priority", label: "明确人生优先级", mappedDomain: "life_direction" },
    ],
  },
];

const DEFAULT_CANDIDATES: FallbackCandidate[] = [
  { id: "wealth", label: "财富 / 收入", mappedDomain: "wealth_income" },
  { id: "career", label: "职业 / 工作", mappedDomain: "career_job" },
  { id: "study_exam", label: "学习 / 考试", mappedDomain: "exam_certificate" },
  { id: "emotion_execution", label: "状态 / 执行", mappedDomain: "abstract_state", mappedIntentType: "emotional_need" },
];

export function runUnknownFallbackLayer(input: UnknownFallbackInput): UnknownFallbackResult {
  const normalizedInput = input.rawInput.trim().toLowerCase();
  const rule = RULES.find((candidateRule) =>
    candidateRule.keywords.some((keyword) => normalizedInput.includes(keyword.toLowerCase())),
  );

  const selected = rule ?? {
    questionId: "unknown_fallback_general",
    fallbackType: "domain_disambiguation" as const,
    candidates: DEFAULT_CANDIDATES,
  };

  return {
    ok: true,
    fallbackType: selected.fallbackType,
    candidates: [...selected.candidates.map((candidate) => ({ ...candidate })), { ...FREE_TEXT_CANDIDATE }],
    questionId: selected.questionId,
  };
}
