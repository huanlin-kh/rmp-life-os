import { findFixedCandidateSetForInput } from "./fixed-candidate-table";
import type { InputRouterInput, InputRouterResult } from "./types";

const ABSTRACT_WISH_SETS = new Set([
  "abstract_success",
  "abstract_confidence",
  "abstract_agency",
  "abstract_dream",
  "unknown_fallback_relationship_candidates",
]);
const ABSTRACT_WISH_TERMS = ["不内耗", "更自由", "梦想"];
const SPECIFIC_GOAL_TERMS = [
  "考研上岸",
  "减重",
  "减肥",
  "找到工作",
  "赚钱",
  "赚到",
  "副业",
  "增加收入",
  "做自媒体赚到钱",
  "考公",
  "上岸",
  "通过教师资格证",
  "教师资格证",
  "出国留学",
  "申请出国留学",
  "雅思",
  "托福",
  "留学",
  "买房",
  "买别墅",
  "买房子",
  "首付",
  "房产",
  "购房",
  "资产",
  "置业",
  "学会编程",
];

export function routeInput(input: InputRouterInput): InputRouterResult {
  const normalizedInput = input.userInput.trim();

  if (isFreeTextPendingStep(input.state.currentStep) && normalizedInput.length > 0) {
    return {
      routeType: "free_text_answer",
      normalizedInput,
      confidence: 1,
      reason: `${input.state.currentStep}_has_highest_priority`,
      nextStepHint: "result_confirming",
    };
  }

  const goalSwitchRoute = routeGoalSwitch(input.state.currentStep, normalizedInput);
  if (goalSwitchRoute) {
    return goalSwitchRoute;
  }

  const optionChoice = parseOptionChoice(normalizedInput);
  if (optionChoice && hasActiveCandidateSet(input.state)) {
    return {
      routeType: "option_choice",
      normalizedInput,
      confidence: 1,
      reason: "active_candidate_set_option_choice",
      optionChoice,
      candidateSetId: getActiveCandidateSetId(input.state),
    };
  }

  const candidateSet = findFixedCandidateSetForInput(normalizedInput);
  if (candidateSet) {
    return {
      routeType: routeTypeForFixedCandidateSet(candidateSet),
      normalizedInput,
      confidence: 0.95,
      reason: `fixed_candidate_set:${candidateSet.candidateSetId}`,
      candidateSetId: candidateSet.candidateSetId,
      nextStepHint: "result_selecting",
    };
  }

  if (isSpecificGoal(normalizedInput)) {
    return {
      routeType: "specific_goal",
      normalizedInput,
      confidence: 0.85,
      reason: "specific_goal_terms_detected",
      nextStepHint: "intent",
    };
  }

  if (isAbstractWish(normalizedInput)) {
    return {
      routeType: "abstract_wish",
      normalizedInput,
      confidence: 0.8,
      reason: "abstract_wish_terms_detected",
      nextStepHint: "result_selecting",
    };
  }

  return {
    routeType: "domain_unknown",
    normalizedInput,
    confidence: 0.3,
    reason: "no_router_rule_matched",
    nextStepHint: "unknown_fallback",
  };
}

function isFreeTextPendingStep(currentStep: string): boolean {
  return currentStep === "free_text_pending" || currentStep === "direct_free_text_pending";
}

function routeGoalSwitch(currentStep: string, normalizedInput: string): InputRouterResult | null {
  if (currentStep !== "goal_switch_pending") {
    return null;
  }

  const choice = parseOptionChoice(normalizedInput);

  if (choice === "A") {
    return { routeType: "continue_current_goal", normalizedInput, confidence: 1, reason: "goal_switch_continue" };
  }

  if (choice === "B") {
    return { routeType: "goal_switch", normalizedInput, confidence: 1, reason: "goal_switch_confirmed" };
  }

  if (choice === "C") {
    return { routeType: "new_goal", normalizedInput, confidence: 1, reason: "goal_switch_new_goal" };
  }

  return null;
}

export function parseOptionChoice(input: string): "A" | "B" | "C" | "D" | "E" | null {
  const normalized = input.trim().toLowerCase();
  const letterChoice = /^(?:选|选择)?([a-e])$/.exec(normalized)?.[1];

  if (letterChoice) {
    return letterChoice.toUpperCase() as "A" | "B" | "C" | "D" | "E";
  }

  switch (normalized) {
    case "第一个":
    case "1":
      return "A";
    case "第二个":
    case "2":
      return "B";
    case "第三个":
    case "3":
      return "C";
    case "第四个":
    case "4":
      return "D";
    case "第五个":
    case "5":
    case "都不是":
    case "以上都不是":
    case "我自己说":
      return "E";
    default:
      return null;
  }
}

function hasActiveCandidateSet(state: InputRouterInput["state"]): boolean {
  if (state.activeCandidateSet && !state.activeCandidateSet.consumed) {
    return true;
  }

  const activeGoal = state.activeGoalId ? state.goals[state.activeGoalId] : undefined;

  return activeGoal?.activeCandidateSet?.status === "active";
}

function getActiveCandidateSetId(state: InputRouterInput["state"]): string | undefined {
  if (state.activeCandidateSet && !state.activeCandidateSet.consumed) {
    return state.activeCandidateSet.candidateSetId;
  }

  const activeGoal = state.activeGoalId ? state.goals[state.activeGoalId] : undefined;

  return activeGoal?.activeCandidateSet?.candidateSetId;
}

function routeSpecificOrUnknown(input: string): "specific_goal" | "domain_unknown" {
  return isSpecificGoal(input) ? "specific_goal" : "domain_unknown";
}

function routeTypeForFixedCandidateSet(
  candidateSet: NonNullable<ReturnType<typeof findFixedCandidateSetForInput>>,
): "specific_goal" | "abstract_wish" | "domain_unknown" {
  if (ABSTRACT_WISH_SETS.has(candidateSet.candidateSetId)) {
    return "abstract_wish";
  }

  if (candidateSet.candidateSetId === "study_abroad" || candidateSet.candidateSetId === "unknown_fallback_exam_candidates") {
    return "specific_goal";
  }

  if (candidateSet.targetType === "specific_goal") {
    return "specific_goal";
  }

  return "domain_unknown";
}

function isSpecificGoal(input: string): boolean {
  return SPECIFIC_GOAL_TERMS.some((term) => input.includes(term));
}

function isAbstractWish(input: string): boolean {
  return ABSTRACT_WISH_TERMS.some((term) => input.includes(term));
}
