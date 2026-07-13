import type { ResultDepthFollowUpCandidateSet, ResultDepthGateInput, ResultDepthGateResult } from "./types";

type FollowUpSeed = Omit<ResultDepthFollowUpCandidateSet, "status" | "candidates"> & {
  candidates: Array<Omit<ResultDepthFollowUpCandidateSet["candidates"][number], "candidateId"> & { candidateId?: string }>;
};

const RESULT_DEPTH_MESSAGE = "这个目标还太大，我需要先帮你压成一个可验证的小结果。";

const FOLLOW_UP_SEEDS: FollowUpSeed[] = [
  {
    candidateSetId: "greatness_followup",
    questionId: "result_depth_greatness_followup",
    targetType: "result_depth_followup",
    prompt: `${RESULT_DEPTH_MESSAGE}\n你说的“成为伟人/实现梦想”，你最想先在哪个方向看到具体变化？`,
    candidates: [
      { option: "A", label: "完成一个具体作品或项目", result: "完成一个具体作品或项目", mappedDomain: "startup_business" },
      { option: "B", label: "获得社会影响力", result: "获得社会影响力", mappedDomain: "life_direction" },
      { option: "C", label: "创立一套思想/理论", result: "创立一套思想/理论", mappedDomain: "life_direction" },
      { option: "D", label: "获得财富或事业成就", result: "获得财富或事业成就", mappedDomain: "wealth_income" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "creator_followup",
    questionId: "result_depth_creator_followup",
    targetType: "result_depth_followup",
    prompt: `${RESULT_DEPTH_MESSAGE}\n你做自媒体，最想先达成哪种具体结果？`,
    candidates: [
      { option: "A", label: "发布10条内容", result: "发布10条内容", mappedDomain: "startup_business" },
      { option: "B", label: "获得1000个粉丝", result: "获得1000个粉丝", mappedDomain: "startup_business" },
      { option: "C", label: "获得第一笔内容收入", result: "获得第一笔内容收入", mappedDomain: "wealth_income" },
      { option: "D", label: "明确账号定位", result: "明确账号定位", mappedDomain: "startup_business" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "wealth_followup",
    questionId: "result_depth_wealth_followup",
    targetType: "result_depth_followup",
    prompt: "你说“有很多钱”，最想先看到哪种具体变化？",
    candidates: [
      { option: "A", label: "获得第一笔副业收入", result: "获得第一笔副业收入", mappedDomain: "wealth_income" },
      { option: "B", label: "每月增加3000元收入", result: "每月增加3000元收入", mappedDomain: "wealth_income" },
      { option: "C", label: "存下1万元", result: "存下1万元", mappedDomain: "wealth_income" },
      { option: "D", label: "找到一个可执行赚钱方向", result: "找到一个可执行赚钱方向", mappedDomain: "wealth_income" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "learning_followup",
    questionId: "result_depth_learning_followup",
    targetType: "result_depth_followup",
    prompt: `${RESULT_DEPTH_MESSAGE}\n你学习这件事，最想先证明什么？`,
    candidates: [
      { option: "A", label: "完成一个作品", result: "完成一个作品", mappedDomain: "exam_certificate" },
      { option: "B", label: "通过一场考试", result: "通过一场考试", mappedDomain: "exam_certificate" },
      { option: "C", label: "掌握一个可展示技能", result: "掌握一个可展示技能", mappedDomain: "exam_certificate" },
      { option: "D", label: "连续学习30天", result: "连续学习30天", mappedDomain: "execution" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
  {
    candidateSetId: "project_work_followup",
    questionId: "result_depth_project_work_followup",
    targetType: "result_depth_followup",
    prompt: "你想先完成哪种具体作品或项目？",
    candidates: [
      { option: "A", label: "一个 App / 产品", result: "完成一个可上线 App 或产品", mappedDomain: "startup_business" },
      { option: "B", label: "一个内容账号 / 作品集", result: "完成一个内容账号或作品集", mappedDomain: "startup_business" },
      { option: "C", label: "一篇论文 / 理论作品", result: "完成一篇论文或理论作品", mappedDomain: "life_direction" },
      { option: "D", label: "一个商业项目", result: "完成一个可验证商业项目", mappedDomain: "startup_business" },
      { option: "E", label: "都不是，我自己说" },
    ],
  },
];

const FOLLOW_UP_SETS: ResultDepthFollowUpCandidateSet[] = FOLLOW_UP_SEEDS.map((set) => ({
  ...set,
  status: "active",
  candidates: set.candidates.map((candidate) => ({
    ...candidate,
    candidateId: candidate.candidateId ?? `${set.candidateSetId}_${candidate.option.toLowerCase()}`,
  })),
}));

const GREATNESS_TERMS = [
  "成功",
  "改变命运",
  "成为伟人",
  "实现梦想",
  "梦想",
  "变厉害",
  "变优秀",
  "人生逆袭",
  "过上理想生活",
  "有更好的人生",
];
const CREATOR_TERMS = ["做自媒体", "自媒体", "内容创作"];
const WEALTH_TERMS = [
  "赚钱",
  "搞钱",
  "有很多钱",
  "有钱",
  "变有钱",
  "赚大钱",
  "财务自由",
  "财富自由",
  "暴富",
  "成为有钱人",
  "资产很多",
  "经济自由",
];
const LEARNING_TERMS = ["学编程", "学英语", "学技能"];
const PROJECT_WORK_TERMS = [
  "完成一个具体作品或项目",
  "做成一个具体作品或项目",
  "做成一个作品",
  "完成一个作品",
  "完成一个项目",
];
const DIRECTION_ONLY_FALLBACKS: Array<{ terms: string[]; followUpCandidateSetId: string; reason: string }> = [
  { terms: ["创业"], followUpCandidateSetId: "creator_followup", reason: "startup_goal_is_direction_only" },
  { terms: ["变美", "收获爱情"], followUpCandidateSetId: "greatness_followup", reason: "goal_is_direction_only" },
];
const ACTIONABLE_TERMS = [
  "30天内发布10条短视频",
  "考研上岸",
  "减重10斤",
  "获得第一笔副业收入",
  "每月增加3000元收入",
  "存下1万元",
  "还清一笔具体债务",
  "拿到一份高薪offer",
  "拿到一份高薪Offer",
  "拿到一个offer",
  "拿到一个Offer",
  "通过教师资格证",
  "30天内发布10条内容",
  "完成一个MVP",
  "完成一个可上线mvp",
  "完成一个可上线MVP",
  "完成一个可上线app或产品",
  "完成一个可上线App或产品",
  "完成一个可上线App 或产品",
  "完成一个内容账号或作品集",
  "完成一篇论文或理论作品",
  "完成一个可验证商业项目",
  "买到一套目标房产",
  "获得经济选择权",
];
const FOLLOW_UP_SELECTIONS_REQUIRING_CONFIRMATION = [
  "获得社会影响力",
  "创立一套思想/理论",
  "获得财富或事业成就",
  "明确账号定位",
  "找到可执行赚钱方向",
  "掌握一个可展示技能",
];

export function runResultDepthGate(input: ResultDepthGateInput): ResultDepthGateResult {
  const value = normalize(input.candidateResult ?? input.rawInput);

  if (matchesAny(value, ACTIONABLE_TERMS)) {
    return confirm("actionable_rule_matched");
  }

  if (matchesAny(value, PROJECT_WORK_TERMS)) {
    return askFollowUp("direction_only", "project_work_followup", "project_work_goal_is_direction_only");
  }

  if (matchesAny(value, FOLLOW_UP_SELECTIONS_REQUIRING_CONFIRMATION)) {
    return {
      ok: true,
      depth: "direction_only",
      shouldConfirm: false,
      shouldAskFollowUp: false,
      reason: "result_depth_followup_selection_needs_confirmation_before_verification",
    };
  }

  if (matchesAny(value, GREATNESS_TERMS)) {
    return askFollowUp("too_abstract", "greatness_followup", "greatness_goal_too_abstract");
  }

  if (matchesAny(value, CREATOR_TERMS)) {
    return askFollowUp("direction_only", "creator_followup", "creator_goal_is_direction_only");
  }

  if (matchesAny(value, WEALTH_TERMS)) {
    return askFollowUp("direction_only", "wealth_followup", "wealth_goal_is_direction_only");
  }

  if (matchesAny(value, LEARNING_TERMS)) {
    return askFollowUp("direction_only", "learning_followup", "learning_goal_is_direction_only");
  }

  const directionFallback = DIRECTION_ONLY_FALLBACKS.find(({ terms }) => matchesAny(value, terms));

  if (directionFallback) {
    return askFollowUp("direction_only", directionFallback.followUpCandidateSetId, directionFallback.reason);
  }

  return confirm("no_abstract_or_direction_rule_matched");
}

export function getResultDepthFollowUpCandidateSet(
  candidateSetId: string,
): ResultDepthFollowUpCandidateSet | undefined {
  const set = FOLLOW_UP_SETS.find((candidateSet) => candidateSet.candidateSetId === candidateSetId);

  return set ? structuredClone(set) : undefined;
}

function confirm(reason: string): ResultDepthGateResult {
  return {
    ok: true,
    depth: "actionable_result",
    shouldConfirm: true,
    shouldAskFollowUp: false,
    reason,
  };
}

function askFollowUp(
  depth: "too_abstract" | "direction_only",
  followUpCandidateSetId: string | undefined,
  reason: string,
): ResultDepthGateResult {
  return {
    ok: true,
    depth,
    shouldConfirm: false,
    shouldAskFollowUp: true,
    followUpCandidateSetId,
    reason,
  };
}

function matchesAny(value: string, terms: string[]): boolean {
  return terms.some((term) => value.includes(normalize(term)));
}

function normalize(value: string): string {
  return value.trim().toLowerCase().replace(/\s/g, "");
}
