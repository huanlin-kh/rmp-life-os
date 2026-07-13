import { existsSync } from "node:fs";
import { describe, expect, test } from "vitest";

import { createConversationState, createGoal } from "../../src/core/conversation-state";
import { routeInput, type InputRouteType } from "../../src/core/input-router";
import {
  handleResultClarificationInput,
  runResultClarificationPipeline,
} from "../../src/core/kernel";

type UserChoice = "A" | "B" | "C" | "D" | "E" | "";

interface DogfoodingCase {
  caseId: string;
  rawInput: string;
  category: string;
  expectedRouteType: InputRouteType;
  expectedCandidateSet: string;
  expectedResult: string;
  userChoice: UserChoice;
  freeTextAnswer?: string;
  routeProbe?: "initial" | "choice" | "freeText";
}

interface CaseReport {
  caseId: string;
  rawInput: string;
  expectedRouteType: string;
  expectedCandidateSet: string;
  expectedResult: string;
  actualRouteType: string;
  actualCandidateSet: string;
  actualResult: string;
  passed: boolean;
  issueType: string;
  notes: string;
}

interface DogfoodingReport {
  module: "Result Clarification Dogfooding";
  totalCases: number;
  passedCases: number;
  score: number;
  status: "DOGFOODING_PASS" | "DOGFOODING_NOT_READY";
  topIssues: string[];
  nextStep: "Closed Beta" | "Fix high-frequency failures";
}

const REQUIRED_REGRESSION_INPUTS = [
  "我想成功",
  "我想有底气",
  "我想有选择权",
  "我想买别墅",
  "我想考第一名",
  "我想收获爱情",
  "我想有一个好身材",
  "学会编程",
  "做自媒体赚到钱",
  "我想赚钱但不知道做什么",
];

const REQUIRED_CATEGORIES = [
  "赚钱类",
  "学习考试类",
  "职业类",
  "内容创作类",
  "健康身材类",
  "关系情感类",
  "情绪抽象类",
  "人生方向类",
  "资产购买类",
  "自由输入 E 类",
];

export const DOGFOODING_CASES: DogfoodingCase[] = [
  c(1, "我想赚钱但不知道做什么", "赚钱类", "domain_unknown", "wealth_followup", "找到可执行副业方向", "E", "找到可执行副业方向", "freeText"),
  c(2, "我想搞钱但没有方向", "赚钱类", "domain_unknown", "wealth_followup", "获得第一笔副业收入", "A"),
  c(3, "我想靠副业增加收入", "赚钱类", "specific_goal", "wealth_income_candidates", "获得副业收入", "A"),
  c(4, "我想提高主业收入", "赚钱类", "domain_unknown", "unknown_fallback_wealth_candidates", "提高主业收入", "E", "提高主业收入", "freeText"),
  c(5, "我想存到人生第一桶金", "赚钱类", "domain_unknown", "wealth_unclear", "完成存款积累目标", "E", "完成存款积累目标", "freeText"),
  c(6, "我想把内容变现", "赚钱类", "specific_goal", "content_creator", "通过内容获得收入", "E", "通过内容获得收入", "freeText"),
  c(7, "我想找到商业机会赚钱", "赚钱类", "specific_goal", "wealth_income-candidates-v1", "获得副业收入", "A"),
  c(8, "我想做知识付费收入", "赚钱类", "specific_goal", "wealth_income_candidates", "获得知识付费收入", "E", "获得知识付费收入", "freeText"),
  c(9, "我想还清债务改善现金流", "赚钱类", "domain_unknown", "wealth_unclear", "改善债务或现金流状态", "E", "改善债务或现金流状态", "freeText"),
  c(10, "我想让收入稳定一点", "赚钱类", "domain_unknown", "unknown_fallback_wealth_candidates", "获得稳定现金流", "E", "获得稳定现金流", "freeText"),

  c(11, "我想考第一名", "学习考试类", "domain_unknown", "unknown_fallback_exam_candidates", "拿到班级第一名", "E", "拿到班级第一名", "freeText"),
  c(12, "我想考研上岸", "学习考试类", "specific_goal", "direct_actionable", "我想考研上岸", ""),
  c(13, "我想通过教师资格证", "学习考试类", "specific_goal", "direct_actionable", "我想通过教师资格证", ""),
  c(14, "我想提升雅思成绩", "学习考试类", "specific_goal", "study_abroad", "提升语言考试成绩", "B"),
  c(15, "我想准备托福考试", "学习考试类", "specific_goal", "study_abroad", "提升语言考试成绩", "E", "提升语言考试成绩", "freeText"),
  c(16, "我想考公上岸", "学习考试类", "specific_goal", "exam_certificate-candidates-v1", "通过考试", "A"),
  c(17, "我想拿下职业证书", "学习考试类", "domain_unknown", "unknown_fallback_exam_candidates", "通过一个资格证书", "E", "通过一个资格证书", "freeText"),
  c(18, "我想把英语学好", "学习考试类", "domain_unknown", "unknown_fallback_general_candidates", "提升英语能力", "E", "提升英语能力", "freeText"),
  c(19, "我想申请出国留学", "学习考试类", "specific_goal", "study_abroad", "完成留学申请规划", "A"),
  c(20, "我想学会编程", "学习考试类", "domain_unknown", "unknown_fallback_general_candidates", "学会编程并做出项目", "E", "学会编程并做出项目", "freeText"),

  c(21, "学会编程", "职业类", "domain_unknown", "unknown_fallback_general_candidates", "学会编程并转向技术岗位", "E", "学会编程并转向技术岗位", "freeText"),
  c(22, "我想找到工作", "职业类", "specific_goal", "career_job-candidates-v1", "找到工作机会", "A"),
  c(23, "我想转行做产品经理", "职业类", "domain_unknown", "unknown_fallback_career_candidates", "完成转行准备", "E", "完成转行准备", "freeText"),
  c(24, "我想拿到 offer", "职业类", "domain_unknown", "unknown_fallback_career_candidates", "拿到目标 Offer", "E", "拿到目标 Offer", "freeText"),
  c(25, "我想提升面试能力", "职业类", "domain_unknown", "unknown_fallback_career_candidates", "提升面试通过率", "E", "提升面试通过率", "freeText"),
  c(26, "我想优化简历", "职业类", "domain_unknown", "unknown_fallback_career_candidates", "完成简历优化", "E", "完成简历优化", "freeText"),
  c(27, "我想换工作", "职业类", "domain_unknown", "unknown_fallback_career_candidates", "找到更好的工作机会", "E", "找到更好的工作机会", "freeText"),
  c(28, "我想职业发展更好", "职业类", "domain_unknown", "unknown_fallback_general_candidates", "明确下一步职业发展", "E", "明确下一步职业发展", "freeText"),
  c(29, "我想提升核心能力", "职业类", "domain_unknown", "unknown_fallback_general_candidates", "提升核心能力", "E", "提升核心能力", "freeText"),
  c(30, "我想获得职业选择权", "职业类", "abstract_wish", "abstract_agency", "获得职业选择权", "B"),

  c(31, "做自媒体赚到钱", "内容创作类", "specific_goal", "creator_followup", "发布10条内容", "A"),
  c(32, "我想做自媒体", "内容创作类", "specific_goal", "creator_followup", "发布10条内容", "A"),
  c(33, "我想做短视频涨粉", "内容创作类", "specific_goal", "content_creator", "提升账号粉丝增长", "B"),
  c(34, "我想开始写作", "内容创作类", "specific_goal", "content_creator", "明确账号定位", "C"),
  c(35, "我想把账号定位做清楚", "内容创作类", "specific_goal", "content_creator", "明确账号定位", "C"),
  c(36, "我想持续产出内容", "内容创作类", "specific_goal", "content_creator", "建立稳定内容产出", "D"),
  c(37, "我想内容变现", "内容创作类", "specific_goal", "content_creator", "通过内容获得收入", "A"),
  c(38, "我想做小红书账号", "内容创作类", "specific_goal", "content_creator", "明确账号定位", "C"),
  c(39, "我想做公众号写作", "内容创作类", "specific_goal", "content_creator", "明确账号定位", "C"),
  c(40, "我想靠短视频赚钱", "内容创作类", "specific_goal", "wealth_followup", "获得第一笔副业收入", "A"),

  c(41, "我想有一个好身材", "健康身材类", "specific_goal", "body_health", "降低体脂并改善身材", "A"),
  c(42, "我想减肥", "健康身材类", "specific_goal", "body_health", "降低体脂并改善身材", "A"),
  c(43, "我想增肌变紧实", "健康身材类", "domain_unknown", "unknown_fallback_general_candidates", "增加肌肉并提升体态", "E", "增加肌肉并提升体态", "freeText"),
  c(44, "我想改善饮食作息", "健康身材类", "domain_unknown", "unknown_fallback_health_candidates", "建立健康饮食作息", "E", "建立健康饮食作息", "freeText"),
  c(45, "我想建立运动习惯", "健康身材类", "specific_goal", "body_health", "建立稳定运动习惯", "D"),
  c(46, "我想体重降下来", "健康身材类", "specific_goal", "body_health", "降低体脂并改善身材", "A"),
  c(47, "我想睡眠变好", "健康身材类", "domain_unknown", "unknown_fallback_health_candidates", "改善睡眠", "E", "改善睡眠", "freeText"),
  c(48, "我想吃得健康一点", "健康身材类", "domain_unknown", "unknown_fallback_health_candidates", "建立健康饮食作息", "E", "建立健康饮食作息", "freeText"),
  c(49, "我想提升体态", "健康身材类", "domain_unknown", "unknown_fallback_general_candidates", "改善体态", "E", "改善体态", "freeText"),
  c(50, "我想规律运动", "健康身材类", "specific_goal", "body_health", "建立稳定运动习惯", "D"),

  c(51, "我想收获爱情", "关系情感类", "domain_unknown", "greatness_followup", "收获一段稳定亲密关系", "E", "收获一段稳定亲密关系", "freeText"),
  c(52, "我想脱单", "关系情感类", "domain_unknown", "unknown_fallback_relationship_candidates", "进入一段稳定恋爱关系", "E", "进入一段稳定恋爱关系", "freeText"),
  c(53, "我想谈恋爱", "关系情感类", "domain_unknown", "unknown_fallback_relationship_candidates", "进入一段稳定恋爱关系", "E", "进入一段稳定恋爱关系", "freeText"),
  c(54, "我想改善婚姻关系", "关系情感类", "domain_unknown", "unknown_fallback_relationship_candidates", "改善婚姻关系", "E", "改善婚姻关系", "freeText"),
  c(55, "我想提升社交能力", "关系情感类", "domain_unknown", "unknown_fallback_relationship_candidates", "提升社交能力", "E", "提升社交能力", "freeText"),
  c(56, "我想沟通表达更好", "关系情感类", "domain_unknown", "unknown_fallback_relationship_candidates", "提升沟通表达", "E", "提升沟通表达", "freeText"),
  c(57, "我想修复亲密关系", "关系情感类", "domain_unknown", "unknown_fallback_general_candidates", "修复亲密关系", "E", "修复亲密关系", "freeText"),
  c(58, "我想扩大朋友圈", "关系情感类", "domain_unknown", "unknown_fallback_general_candidates", "扩大稳定社交圈", "E", "扩大稳定社交圈", "freeText"),
  c(59, "我想变得更会聊天", "关系情感类", "domain_unknown", "unknown_fallback_general_candidates", "提升聊天表达能力", "E", "提升聊天表达能力", "freeText"),
  c(60, "我想建立稳定关系安全感", "关系情感类", "abstract_wish", "abstract_confidence", "建立稳定关系安全感", "C"),

  c(61, "我想成功", "情绪抽象类", "abstract_wish", "greatness_followup", "做成一个具体作品或项目", "A"),
  c(62, "我想有底气", "情绪抽象类", "abstract_wish", "abstract_confidence", "获得经济安全感", "A"),
  c(63, "我想有选择权", "情绪抽象类", "abstract_wish", "abstract_agency", "获得经济选择权", "A"),
  c(64, "我想自信一点", "情绪抽象类", "abstract_wish", "abstract_confidence", "提升核心能力", "B"),
  c(65, "我想安全感更强", "情绪抽象类", "abstract_wish", "abstract_confidence", "获得经济安全感", "A"),
  c(66, "我很焦虑", "情绪抽象类", "domain_unknown", "unknown_fallback_emotional_need_candidates", "降低焦虑并稳定行动", "E", "降低焦虑并稳定行动", "freeText"),
  c(67, "我想不内耗", "情绪抽象类", "domain_unknown", "unknown_fallback_emotional_need_candidates", "减少内耗并恢复执行", "E", "减少内耗并恢复执行", "freeText"),
  c(68, "我想活得更好", "情绪抽象类", "abstract_wish", "abstract_success", "建立稳定执行能力", "D"),
  c(69, "我想改变命运", "情绪抽象类", "abstract_wish", "greatness_followup", "获得社会影响力", "B"),
  c(70, "我想变优秀", "情绪抽象类", "abstract_wish", "greatness_followup", "创立一套思想/理论", "C"),

  c(71, "我想找到人生方向", "人生方向类", "domain_unknown", "life_direction_explicit", "找到明确人生方向", "A"),
  c(72, "我想找到人生主线", "人生方向类", "domain_unknown", "life_direction_explicit", "找到明确人生方向", "A"),
  c(73, "我不知道未来做什么", "人生方向类", "domain_unknown", "life_direction_explicit", "明确长期职业方向", "B"),
  c(74, "我找不到方向", "人生方向类", "domain_unknown", "life_direction_explicit", "找到明确人生方向", "A"),
  c(75, "我想明确生活重心", "人生方向类", "domain_unknown", "unknown_fallback_general_candidates", "明确生活重心", "E", "明确生活重心", "freeText"),
  c(76, "我想明确人生优先级", "人生方向类", "domain_unknown", "life_direction_explicit", "明确人生优先级", "D"),
  c(77, "我想长期方向清楚", "人生方向类", "domain_unknown", "unknown_fallback_general_candidates", "明确长期方向", "E", "明确长期方向", "freeText"),
  c(78, "我想知道自己适合什么", "人生方向类", "domain_unknown", "unknown_fallback_general_candidates", "明确适合自己的方向", "E", "明确适合自己的方向", "freeText"),
  c(79, "我想重新规划人生", "人生方向类", "domain_unknown", "unknown_fallback_general_candidates", "完成一次人生规划", "E", "完成一次人生规划", "freeText"),
  c(80, "我想活得更有主线", "人生方向类", "domain_unknown", "unknown_fallback_general_candidates", "找到人生主线", "E", "找到人生主线", "freeText"),

  c(81, "我想买别墅", "资产购买类", "specific_goal", "property_goal_candidates", "买到一套目标房产", "A"),
  c(82, "我想买房", "资产购买类", "specific_goal", "property_goal_candidates", "买到一套目标房产", "A"),
  c(83, "我想攒够首付", "资产购买类", "specific_goal", "property_goal_candidates", "攒够购房首付款", "B"),
  c(84, "我想提高购房预算", "资产购买类", "specific_goal", "property_goal_candidates", "提高购房预算", "C"),
  c(85, "我想制定长期购房计划", "资产购买类", "specific_goal", "property_goal_candidates", "制定长期购房计划", "D"),
  c(86, "我想买一套房子", "资产购买类", "specific_goal", "property_goal_candidates", "买到一套目标房产", "A"),
  c(87, "我想做房产置业规划", "资产购买类", "specific_goal", "property_goal_candidates", "制定长期购房计划", "D"),
  c(88, "我想配置资产", "资产购买类", "specific_goal", "unknown_fallback_general_candidates", "完成资产配置计划", "E", "完成资产配置计划", "freeText"),
  c(89, "我想买车", "资产购买类", "domain_unknown", "unknown_fallback_general_candidates", "买到目标车辆", "E", "买到目标车辆", "freeText"),
  c(90, "我想做大额消费规划", "资产购买类", "domain_unknown", "unknown_fallback_general_candidates", "完成大额消费规划", "E", "完成大额消费规划", "freeText"),

  c(91, "A", "自由输入 E 类", "option_choice", "abstract_agency", "获得经济选择权", "A", undefined, "choice", "我想有选择权"),
  c(92, "B", "自由输入 E 类", "option_choice", "abstract_agency", "获得职业选择权", "B", undefined, "choice", "我想有选择权"),
  c(93, "C", "自由输入 E 类", "option_choice", "abstract_agency", "获得生活地点选择权", "C", undefined, "choice", "我想有选择权"),
  c(94, "D", "自由输入 E 类", "option_choice", "abstract_agency", "获得时间自主权", "D", undefined, "choice", "我想有选择权"),
  c(95, "E 后自己输入副业方向", "自由输入 E 类", "free_text_answer", "wealth_followup", "找到适合自己的副业方向", "E", "找到适合自己的副业方向", "freeText", "我想赚钱但不知道做什么"),
  c(96, "E 后自己输入好身材", "自由输入 E 类", "free_text_answer", "body_health", "三个月内体脂下降并改善体态", "E", "三个月内体脂下降并改善体态", "freeText", "我想有一个好身材"),
  c(97, "E 后自己输入职业选择", "自由输入 E 类", "free_text_answer", "abstract_agency", "拥有随时离职的现金储备", "E", "拥有随时离职的现金储备", "freeText", "我想有选择权"),
  c(98, "E 后自己输入关系目标", "自由输入 E 类", "free_text_answer", "unknown_fallback_relationship_candidates", "建立稳定亲密关系", "E", "建立稳定亲密关系", "freeText", "我想脱单"),
  c(99, "E 后自己输入学习目标", "自由输入 E 类", "free_text_answer", "unknown_fallback_exam_candidates", "两个月内通过资格考试", "E", "两个月内通过资格考试", "freeText", "我想考一个证书"),
  c(100, "E 后自己输入人生方向", "自由输入 E 类", "free_text_answer", "life_direction_explicit", "找到未来三年的主线", "E", "找到未来三年的主线", "freeText", "我想找到人生方向"),
];

describe("Result Clarification Dogfooding", () => {
  test("dogfooding docs exist", () => {
    expect(existsSync("docs/Dogfooding/ResultClarificationDogfooding.md")).toBe(true);
    expect(existsSync("docs/Dogfooding/ResultClarificationCaseTemplate.md")).toBe(true);
  });

  test("runs 100 real input cases and emits readiness report", () => {
    expect(DOGFOODING_CASES).toHaveLength(100);
    expect(new Set(DOGFOODING_CASES.map((item) => item.caseId)).size).toBe(100);
    expect(REQUIRED_CATEGORIES.every((category) => DOGFOODING_CASES.some((item) => item.category === category))).toBe(true);
    expect(REQUIRED_REGRESSION_INPUTS.every((input) => DOGFOODING_CASES.some((item) => item.rawInput === input))).toBe(true);

    const caseReports = DOGFOODING_CASES.map(runCase);
    const report = buildReport(caseReports);

    expect(report).toMatchObject({
      module: "Result Clarification Dogfooding",
      totalCases: 100,
    });
    expect(report.status).toBe(report.score >= 90 ? "DOGFOODING_PASS" : "DOGFOODING_NOT_READY");
    expect(report.nextStep).toBe(report.score >= 90 ? "Closed Beta" : "Fix high-frequency failures");
    expect(caseReports.find((item) => item.rawInput === "我想成功")?.actualCandidateSet).toBe("greatness_followup");
    expect(caseReports.find((item) => item.rawInput === "我想成功")?.actualResult).not.toBe("找到明确人生方向");
    expect(caseReports.find((item) => item.rawInput === "我想买别墅")?.actualCandidateSet).toBe("property_goal_candidates");
    expect(caseReports.find((item) => item.rawInput === "我想买别墅")?.actualResult).not.toContain("副业");
    expect(caseReports.filter((item) => item.expectedRouteType === "free_text_answer").every((item) => item.actualRouteType === "free_text_answer")).toBe(true);

    console.log(JSON.stringify(report, null, 2));
    if (report.score < 90) {
      console.log(
        caseReports
          .filter((item) => !item.passed)
          .slice(0, 40)
          .map((item) =>
            [
              item.caseId,
              item.rawInput,
              `route=${item.actualRouteType}/${item.expectedRouteType}`,
              `set=${item.actualCandidateSet}/${item.expectedCandidateSet}`,
              `result=${item.actualResult}/${item.expectedResult}`,
              `issues=${item.issueType}`,
            ].join(" | "),
          )
          .join("\n"),
      );
    }
    expect(report.score).toBeGreaterThanOrEqual(90);
    expect(report.status).toBe("DOGFOODING_PASS");
  });
});

function c(
  caseNumber: number,
  rawInput: string,
  category: string,
  expectedRouteType: InputRouteType,
  expectedCandidateSet: string,
  expectedResult: string,
  userChoice: UserChoice,
  freeTextAnswer?: string,
  routeProbe: DogfoodingCase["routeProbe"] = "initial",
  setupInput = rawInput,
): DogfoodingCase {
  return {
    caseId: `RC-${String(caseNumber).padStart(3, "0")}`,
    rawInput,
    category,
    expectedRouteType,
    expectedCandidateSet,
    expectedResult,
    userChoice,
    freeTextAnswer,
    routeProbe,
    ...(setupInput !== rawInput ? { setupInput } : {}),
  } as DogfoodingCase & { setupInput?: string };
}

export function runCase(testCase: DogfoodingCase): CaseReport {
  const setupInput = "setupInput" in testCase && typeof testCase.setupInput === "string" ? testCase.setupInput : testCase.rawInput;
  const initialState = createGoal(createConversationState(), setupInput);
  const initialRoute = routeInput({ state: initialState, userInput: setupInput });
  const initial = runResultClarificationPipeline({ rawInput: setupInput, userChoice: "" });
  const initialCandidateSet =
    initial.state.activeCandidateSet?.candidateSetId ??
    (initial.state.currentStep === "result_confirming" ? "direct_actionable" : "");
  let actualRouteType = initialRoute.routeType;
  let finalState = initial.state;

  if (testCase.userChoice) {
    const choiceRoute = routeInput({ state: initial.state, userInput: testCase.userChoice });
    actualRouteType = testCase.routeProbe === "choice" ? choiceRoute.routeType : actualRouteType;
    finalState = handleResultClarificationInput(initial.state, testCase.userChoice);

    if (testCase.userChoice === "E" && testCase.freeTextAnswer) {
      const freeTextRoute = routeInput({ state: finalState, userInput: testCase.freeTextAnswer });
      actualRouteType = shouldScoreFreeTextRoute(testCase) ? freeTextRoute.routeType : actualRouteType;
      finalState = handleResultClarificationInput(finalState, testCase.freeTextAnswer);
    } else {
      finalState = runResultClarificationPipeline({ rawInput: setupInput, userChoice: testCase.userChoice }).state;
    }
  }

  const goal = finalState.activeGoalId ? finalState.goals[finalState.activeGoalId] : undefined;
  const actualResult = goal?.result ?? "";
  const checks = {
    routeType: actualRouteType === testCase.expectedRouteType,
    candidateSet: initialCandidateSet === testCase.expectedCandidateSet,
    choiceEffective: isChoiceEffective(testCase, actualResult, finalState.currentStep),
    resultAccurate: actualResult === testCase.expectedResult,
    stableFlow: isStableFlow(finalState, setupInput),
  };
  const issues = Object.entries(checks)
    .filter(([, passed]) => !passed)
    .map(([issue]) => issue);

  return {
    caseId: testCase.caseId,
    rawInput: testCase.rawInput,
    expectedRouteType: testCase.expectedRouteType,
    expectedCandidateSet: testCase.expectedCandidateSet,
    expectedResult: testCase.expectedResult,
    actualRouteType,
    actualCandidateSet: initialCandidateSet,
    actualResult,
    passed: issues.length === 0,
    issueType: issues.join(", "),
    notes: notesFor(testCase, finalState.currentStep, finalState.history.map((item) => item.reason)),
  };
}

function isChoiceEffective(testCase: DogfoodingCase, actualResult: string, currentStep: string): boolean {
  if (!testCase.userChoice) {
    return ["result_selecting", "unknown_disambiguation", "result_depth_followup", "result_confirming"].includes(currentStep);
  }

  if (testCase.userChoice === "E") {
    return actualResult === testCase.freeTextAnswer && currentStep !== "free_text_pending";
  }

  return Boolean(actualResult);
}

function shouldScoreFreeTextRoute(testCase: DogfoodingCase): boolean {
  return testCase.category === "自由输入 E 类" && testCase.routeProbe === "freeText";
}

function isStableFlow(finalState: ReturnType<typeof runResultClarificationPipeline>["state"], setupInput: string): boolean {
  const reasons = finalState.history.map((item) => item.reason);
  const goal = finalState.activeGoalId ? finalState.goals[finalState.activeGoalId] : undefined;
  const repeatedQuestion = finalState.lastError?.code === "REPEATED_QUESTION" || reasons.includes("candidate_question_repeated");
  const targetMixed = goal?.rawInput !== setupInput;
  const stuck = finalState.currentStep === "free_text_pending" && Boolean(goal?.result);

  return !repeatedQuestion && !targetMixed && !stuck;
}

function notesFor(testCase: DogfoodingCase, currentStep: string, reasons: string[]): string {
  return [
    `choice=${testCase.userChoice || "none"}`,
    `step=${currentStep}`,
    `verification=${currentStep === "verification"}`,
    `history=${reasons.join(">")}`,
  ].join("; ");
}

export function buildReport(caseReports: CaseReport[]): DogfoodingReport {
  const totalPoints = caseReports.reduce((sum, item) => sum + pointsFor(item), 0);
  const score = Math.round((totalPoints / caseReports.length) * 10);
  const issueCounts = new Map<string, number>();

  for (const item of caseReports) {
    for (const issue of item.issueType.split(", ").filter(Boolean)) {
      issueCounts.set(issue, (issueCounts.get(issue) ?? 0) + 1);
    }
  }

  const topIssues = [...issueCounts.entries()]
    .sort((a, b) => b[1] - a[1])
    .slice(0, 5)
    .map(([issue, count]) => `${issue}:${count}`);

  return {
    module: "Result Clarification Dogfooding",
    totalCases: caseReports.length,
    passedCases: caseReports.filter((item) => item.passed).length,
    score,
    status: score >= 90 ? "DOGFOODING_PASS" : "DOGFOODING_NOT_READY",
    topIssues,
    nextStep: score >= 90 ? "Closed Beta" : "Fix high-frequency failures",
  };
}

function pointsFor(item: CaseReport): number {
  const issues = new Set(item.issueType.split(", ").filter(Boolean));

  return [
    !issues.has("routeType"),
    !issues.has("candidateSet"),
    !issues.has("choiceEffective"),
    !issues.has("resultAccurate"),
    !issues.has("stableFlow"),
  ].filter(Boolean).length * 2;
}
