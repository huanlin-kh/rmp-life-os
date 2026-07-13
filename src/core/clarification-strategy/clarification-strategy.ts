import {
  ACTIONABLE_RESULTS,
  CLARIFICATION_STRATEGY_TABLE,
  DEPTH_FOLLOWUP_BY_SELECTED_RESULT,
  DREAM_STRATEGY,
} from "./strategy-table";
import type { ClarificationStrategyInput, ClarificationStrategyResult } from "./types";

export function runClarificationStrategy(input: ClarificationStrategyInput): ClarificationStrategyResult {
  if (input.activeGoal?.resultStatus === "confirmed" || input.currentStep === "verification") {
    return {
      ok: true,
      strategyType: "blocked_already_confirmed",
      nextStep: "verification",
      reason: "result_already_confirmed",
    };
  }

  if (normalize(input.selectedCandidateId ?? input.rawInput) === "e") {
    return {
      ok: true,
      strategyType: "free_text_required",
      nextStep: "free_text_pending",
      reason: "option_e_requires_free_text",
    };
  }

  const selectedResult = input.selectedResult?.trim();
  if (selectedResult) {
    const followUpCandidateSetId = DEPTH_FOLLOWUP_BY_SELECTED_RESULT[selectedResult];

    if (followUpCandidateSetId) {
      return {
        ok: true,
        strategyType: "depth_followup",
        candidateSetId: followUpCandidateSetId,
        nextStep: "result_depth_followup",
        reason: "selected_result_requires_depth_followup",
      };
    }

    if (matchesAny(selectedResult, ACTIONABLE_RESULTS)) {
      return {
        ok: true,
        strategyType: "specific_result_confirm",
        nextStep: "result_confirming",
        reason: "selected_result_is_actionable",
      };
    }
  }

  if (input.depth === "actionable_result") {
    return {
      ok: true,
      strategyType: "specific_result_confirm",
      nextStep: "result_confirming",
      reason: "depth_is_actionable",
    };
  }

  if (input.depth === "too_abstract" || input.depth === "direction_only") {
    const candidateSetId = selectedResult
      ? DEPTH_FOLLOWUP_BY_SELECTED_RESULT[selectedResult]
      : input.depthCandidateSetId ?? findStrategy(input.rawInput)?.candidateSetId;

    if (candidateSetId) {
      return {
        ok: true,
        strategyType: "depth_followup",
        candidateSetId,
        nextStep: "result_depth_followup",
        reason: "depth_requires_followup",
      };
    }
  }

  if (matchesAny(input.rawInput, ACTIONABLE_RESULTS)) {
    return {
      ok: true,
      strategyType: "specific_result_confirm",
      nextStep: "result_confirming",
      reason: "raw_input_is_actionable",
    };
  }

  const dream = findMatchingStrategy(input.rawInput, [DREAM_STRATEGY]);
  if (dream) {
    return {
      ok: true,
      strategyType: "domain_disambiguation",
      candidateSetId: dream.candidateSetId,
      nextStep: dream.nextStep,
      reason: `strategy_table:${dream.strategyId}`,
    };
  }

  const strategy = findStrategy(input.rawInput);
  if (strategy) {
    const isAbstract = strategy.depth === "too_abstract";
    const isFollowUp = strategy.nextStep === "result_depth_followup";

    return {
      ok: true,
      strategyType: isAbstract ? "domain_disambiguation" : isFollowUp ? "result_type_disambiguation" : "domain_disambiguation",
      candidateSetId: strategy.candidateSetId,
      nextStep: isFollowUp ? "fallback_disambiguation" : strategy.nextStep,
      reason: `strategy_table:${strategy.strategyId}`,
    };
  }

  return {
    ok: true,
    strategyType: "verification_ready",
    nextStep: "verification",
    reason: "no_clarification_strategy_matched",
  };
}

function findStrategy(rawInput: string) {
  return findMatchingStrategy(rawInput, CLARIFICATION_STRATEGY_TABLE);
}

function findMatchingStrategy(rawInput: string, strategies: typeof CLARIFICATION_STRATEGY_TABLE) {
  const value = normalize(rawInput);

  return strategies.find((item) => item.triggerKeywords.some((keyword) => value.includes(normalize(keyword))));
}

function matchesAny(value: string, terms: string[]): boolean {
  const normalizedValue = normalize(value);

  return terms.some((term) => normalizedValue.includes(normalize(term)));
}

function normalize(value: string): string {
  return value.trim().toLowerCase().replace(/\s/g, "");
}
