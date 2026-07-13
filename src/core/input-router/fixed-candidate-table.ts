import type { FixedCandidateSet } from "./types";

type CandidateSeed = Omit<FixedCandidateSet, "candidates"> & {
  candidates: Array<Partial<Pick<FixedCandidateSet["candidates"][number], "candidateId">> & Omit<FixedCandidateSet["candidates"][number], "candidateId">>;
};

const CANDIDATE_SEEDS: CandidateSeed[] = [
  {
    candidateSetId: "abstract_success",
    questionId: "fixed_abstract_success",
    targetType: "abstract_wish",
    prompt: "你说的成功，更接近下面哪一种？",
    candidates: [
      { option: "A", label: "做成一个项目", result: "完成一个具体作品或项目", mappedDomain: "startup_business" },
      { option: "B", label: "赚到更多钱", result: "获得财富或事业成就", mappedDomain: "wealth_income" },
      { option: "C", label: "学习/考试有结果", result: "获得学习或考试成果", mappedDomain: "exam_certificate" },
      { option: "D", label: "变得更自律", result: "建立稳定执行能力", mappedDomain: "execution" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "abstract_confidence",
    questionId: "fixed_abstract_confidence",
    targetType: "abstract_wish",
    prompt: "你想要的底气，更接近下面哪一种？",
    candidates: [
      { option: "A", label: "经济上的底气", result: "获得经济安全感" },
      { option: "B", label: "能力上的底气", result: "提升核心能力" },
      { option: "C", label: "情感上的底气", result: "建立稳定关系安全感" },
      { option: "D", label: "生活掌控感", result: "提升生活掌控感" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "abstract_agency",
    questionId: "fixed_abstract_agency",
    targetType: "abstract_wish",
    prompt: "你想要的选择权，更接近下面哪一种？",
    candidates: [
      { candidateId: "A001", option: "A", label: "经济选择权", result: "获得经济选择权", mappedDomain: "wealth_income", mappedIntentType: "agency_need" },
      { option: "B", label: "职业选择权", result: "获得职业选择权", mappedDomain: "career_job" },
      { option: "C", label: "生活地点选择权", result: "获得生活地点选择权", mappedDomain: "life_location" },
      { option: "D", label: "时间自主权", result: "获得时间自主权", mappedDomain: "execution" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "abstract_dream",
    questionId: "fixed_abstract_dream",
    targetType: "abstract_wish",
    prompt: "你说的梦想，更接近哪一个层面？",
    candidates: [
      { option: "A", label: "收入 / 财富层面", result: "实现一个收入或财富目标", mappedDomain: "wealth_income" },
      { option: "B", label: "事业 / 项目层面", result: "完成一个事业或项目目标", mappedDomain: "startup_business" },
      { option: "C", label: "学习 / 能力层面", result: "实现一个学习或能力目标", mappedDomain: "exam_certificate" },
      { option: "D", label: "关系 / 生活层面", result: "实现一个关系或生活目标", mappedDomain: "relationship" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "wealth_unclear",
    questionId: "fixed_wealth_unclear",
    targetType: "domain_unknown",
    prompt: "你说的财富目标，更接近下面哪一种？",
    candidates: [
      { option: "A", label: "收入增长", result: "获得收入增长", mappedDomain: "wealth_income" },
      { option: "B", label: "资产购买", mappedDomain: "asset_purchase", nextCandidateSetId: "property_goal_candidates" },
      { option: "C", label: "存款积累", result: "完成存款积累目标", mappedDomain: "wealth_asset" },
      { option: "D", label: "债务/现金流", result: "改善债务或现金流状态", mappedDomain: "wealth_cashflow" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "wealth_income_candidates",
    questionId: "fixed_wealth_income_candidates",
    targetType: "specific_goal",
    prompt: "你更想通过它获得哪种收入？",
    candidates: [
      { option: "A", label: "副业收入", result: "获得副业收入", mappedDomain: "wealth_income" },
      { option: "B", label: "全职收入", result: "提高全职收入", mappedDomain: "wealth_income" },
      { option: "C", label: "知识付费收入", result: "获得知识付费收入", mappedDomain: "wealth_income" },
      { option: "D", label: "带货/广告收入", result: "获得带货或广告收入", mappedDomain: "wealth_income" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "property_goal_candidates",
    questionId: "fixed_property_goal_candidates",
    targetType: "specific_goal",
    prompt: "你说的买房目标，更接近下面哪一种？",
    candidates: [
      { candidateId: "P001", option: "A", label: "买到一套目标房产", result: "买到一套目标房产", mappedDomain: "asset_purchase", mappedIntentType: "property_goal" },
      { option: "B", label: "攒够购房首付款", result: "攒够购房首付款", mappedDomain: "asset_purchase", mappedIntentType: "property_goal" },
      { option: "C", label: "提高购房预算", result: "提高购房预算", mappedDomain: "asset_purchase", mappedIntentType: "property_goal" },
      { option: "D", label: "制定长期购房计划", result: "制定长期购房计划", mappedDomain: "asset_purchase", mappedIntentType: "property_goal" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "study_abroad",
    questionId: "unknown_fallback_study_abroad",
    targetType: "domain_unknown",
    prompt: "出国留学这件事，你当前最想推进哪一块？",
    candidates: [
      { option: "A", label: "申请学校/留学规划", result: "完成留学申请规划", mappedDomain: "study_abroad", mappedIntentType: "application_planning" },
      { option: "B", label: "提升语言成绩", result: "提升语言考试成绩", mappedDomain: "exam_certificate" },
      { option: "C", label: "准备资金/奖学金", result: "完成留学资金准备", mappedDomain: "wealth_income" },
      { option: "D", label: "为未来职业发展铺路", result: "用留学提升职业发展机会", mappedDomain: "career_job" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "content_creator",
    questionId: "fixed_content_creator",
    targetType: "specific_goal",
    prompt: "做内容这件事，你当前最想要哪个结果？",
    candidates: [
      { option: "A", label: "内容变现", result: "通过内容获得收入", mappedDomain: "startup_business" },
      { option: "B", label: "涨粉增长", result: "提升账号粉丝增长", mappedDomain: "startup_business" },
      { option: "C", label: "打造账号定位", result: "明确账号定位", mappedDomain: "startup_business" },
      { option: "D", label: "持续产出内容", result: "建立稳定内容产出", mappedDomain: "execution" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "body_health",
    questionId: "fixed_body_health",
    targetType: "specific_goal",
    prompt: "你想改善身体状态，当前更接近哪一种？",
    candidates: [
      { option: "A", label: "减脂塑形", result: "降低体脂并改善身材", mappedDomain: "health_weight" },
      { option: "B", label: "增肌变紧实", result: "增加肌肉并提升体态", mappedDomain: "health_weight" },
      { option: "C", label: "改善饮食作息", result: "建立健康饮食作息", mappedDomain: "health_weight" },
      { option: "D", label: "提升运动习惯", result: "建立稳定运动习惯", mappedDomain: "health_weight" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "unknown_fallback_health_candidates",
    questionId: "unknown_fallback_health",
    targetType: "domain_unknown",
    prompt: "健康状态这件事，你当前最想推进哪一块？",
    candidates: [
      { option: "A", label: "减肥", result: "降低体脂并改善身材", mappedDomain: "health_weight" },
      { option: "B", label: "运动习惯", result: "建立稳定运动习惯", mappedDomain: "health_weight" },
      { option: "C", label: "改善睡眠", result: "改善睡眠", mappedDomain: "health_weight" },
      { option: "D", label: "改善饮食", result: "建立健康饮食作息", mappedDomain: "health_weight" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "unknown_fallback_relationship_candidates",
    questionId: "unknown_fallback_relationship",
    targetType: "domain_unknown",
    prompt: "关系情感这件事，你当前最想推进哪一块？",
    candidates: [
      { option: "A", label: "脱单 / 恋爱", result: "进入一段稳定恋爱关系", mappedDomain: "relationship" },
      { option: "B", label: "婚姻关系", result: "改善婚姻关系", mappedDomain: "relationship" },
      { option: "C", label: "社交能力", result: "提升社交能力", mappedDomain: "relationship" },
      { option: "D", label: "沟通表达", result: "提升沟通表达", mappedDomain: "relationship" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "unknown_fallback_career_candidates",
    questionId: "unknown_fallback_career",
    targetType: "domain_unknown",
    prompt: "职业这件事，你当前最想推进哪一块？",
    candidates: [
      { option: "A", label: "找工作", result: "找到工作机会", mappedDomain: "career_job" },
      { option: "B", label: "转行", result: "完成转行准备", mappedDomain: "career_job" },
      { option: "C", label: "面试 / Offer", result: "拿到目标 Offer", mappedDomain: "career_job" },
      { option: "D", label: "简历优化", result: "完成简历优化", mappedDomain: "career_job" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "unknown_fallback_exam_candidates",
    questionId: "unknown_fallback_exam",
    targetType: "domain_unknown",
    prompt: "学习考试这件事，你当前最想推进哪一块？",
    candidates: [
      { option: "A", label: "考研", result: "通过考试", mappedDomain: "exam_certificate" },
      { option: "B", label: "考公", result: "通过考试", mappedDomain: "exam_certificate" },
      { option: "C", label: "证书 / 资格考试", result: "通过一个资格证书", mappedDomain: "exam_certificate" },
      { option: "D", label: "上岸 / 通过考试", result: "通过考试或证书", mappedDomain: "exam_certificate" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "life_direction_explicit",
    questionId: "fixed_life_direction_explicit",
    targetType: "domain_unknown",
    prompt: "你说的人生方向，更接近下面哪一种？",
    candidates: [
      { option: "A", label: "找到明确人生方向", result: "找到明确人生方向", mappedDomain: "life_direction" },
      { option: "B", label: "明确长期职业方向", result: "明确长期职业方向", mappedDomain: "career_job" },
      { option: "C", label: "明确生活重心", result: "明确生活重心", mappedDomain: "life_direction" },
      { option: "D", label: "明确人生优先级", result: "明确人生优先级", mappedDomain: "life_direction" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
];

const FIXED_CANDIDATE_TABLE: FixedCandidateSet[] = CANDIDATE_SEEDS.map((set) => ({
  ...set,
  candidates: set.candidates.map((candidate) => ({
    ...candidate,
    candidateId: candidate.candidateId ?? `${set.candidateSetId}_${candidate.option.toLowerCase()}`,
  })),
}));

const MATCHERS: Array<{ candidateSetId: string; terms: string[] }> = [
  { candidateSetId: "property_goal_candidates", terms: ["买别墅", "买一套房子", "买房子", "买房", "首付", "房产", "购房", "置业"] },
  { candidateSetId: "study_abroad", terms: ["出国留学", "留学", "申请学校", "雅思", "托福", "语言成绩"] },
  { candidateSetId: "content_creator", terms: ["内容变现", "自媒体", "短视频", "写作", "账号", "涨粉", "持续产出内容"] },
  { candidateSetId: "body_health", terms: ["好身材", "减肥", "体重", "运动习惯", "规律运动"] },
  { candidateSetId: "unknown_fallback_health_candidates", terms: ["睡眠", "饮食", "健康"] },
  { candidateSetId: "unknown_fallback_relationship_candidates", terms: ["爱情", "脱单", "恋爱", "婚姻", "社交", "沟通表达"] },
  { candidateSetId: "unknown_fallback_career_candidates", terms: ["换工作", "转行", "offer", "面试", "简历"] },
  { candidateSetId: "unknown_fallback_exam_candidates", terms: ["第一名", "证书", "资格考试"] },
  { candidateSetId: "life_direction_explicit", terms: ["人生方向", "人生主线", "未来做什么", "找不到方向", "人生优先级"] },
  { candidateSetId: "wealth_income_candidates", terms: ["副业", "增加收入", "知识付费收入"] },
  { candidateSetId: "wealth_unclear", terms: ["赚钱但不知道做什么", "搞钱", "第一桶金", "存款", "债务", "现金流", "不知道做什么"] },
  { candidateSetId: "abstract_confidence", terms: ["有底气", "安全感", "自信"] },
  { candidateSetId: "abstract_agency", terms: ["选择权", "自主权", "有退路", "自由选择"] },
  { candidateSetId: "abstract_dream", terms: ["实现梦想", "梦想", "达成梦想"] },
  { candidateSetId: "abstract_success", terms: ["成功", "变好", "改变命运", "活得更好", "变优秀"] },
];

export function getFixedCandidateSet(candidateSetId: string): FixedCandidateSet | undefined {
  const set = FIXED_CANDIDATE_TABLE.find((candidateSet) => candidateSet.candidateSetId === candidateSetId);

  return set ? structuredClone(set) : undefined;
}

export function findFixedCandidateSetForInput(userInput: string): FixedCandidateSet | undefined {
  const normalizedInput = normalize(userInput);
  const matched = MATCHERS.find(({ terms }) => terms.some((term) => normalizedInput.includes(normalize(term))));

  return matched ? getFixedCandidateSet(matched.candidateSetId) : undefined;
}

export function listFixedCandidateSets(): FixedCandidateSet[] {
  return FIXED_CANDIDATE_TABLE.map((set) => structuredClone(set));
}

function normalize(value: string): string {
  return value.trim().toLowerCase().replace(/\s/g, "");
}
