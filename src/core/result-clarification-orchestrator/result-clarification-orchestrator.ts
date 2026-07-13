import { createGoal, getGoalIdentity, normalizeGoal } from "../conversation-state/state";
import { createHistoryItem } from "../conversation-state/history";
import type { CandidateSet, ConversationState, Goal, GoalSwitchAction, RMPStep } from "../conversation-state";
import { runClarificationStrategy } from "../clarification-strategy";
import { runIntentEngine } from "../intent-engine";
import {
  findFixedCandidateSetForInput,
  getFixedCandidateSet,
  parseOptionChoice,
  routeInput,
  type FixedCandidate,
  type FixedCandidateSet,
} from "../input-router";
import {
  getResultDepthFollowUpCandidateSet,
  runResultDepthGate,
} from "../result-depth-gate";
import { runResultRetrievalEngine } from "../result-retrieval-engine";
import { runUnknownFallbackLayer, type FallbackCandidate } from "../unknown-fallback-layer";
import type {
  EnginePatch,
  ResultClarificationHandler,
  ResultClarificationOrchestratorInput,
  ResultClarificationOrchestratorResult,
} from "./types";

type StrategyCandidateSet = Pick<FixedCandidateSet, "candidateSetId" | "questionId" | "targetType" | "prompt"> & {
  candidates: CandidateSet["candidates"];
};

const ALL_HANDLERS: ResultClarificationHandler[] = [
  "option_choice_handler",
  "free_text_handler",
  "goal_switch_handler",
  "intent_handler",
  "unknown_fallback_handler",
  "result_retrieval_handler",
  "result_confirm_handler",
];

const CONFIRMED_STEPS = new Set<RMPStep>([
  "verification",
  "stage_generation",
  "position",
  "blueprint",
  "action",
  "feedback",
  "complete",
]);

export function runResultClarificationOrchestrator(
  input: ResultClarificationOrchestratorInput,
): ResultClarificationOrchestratorResult {
  const activeGoal = getActiveGoal(input.state);
  const preRoute = routeInput(input);

  if (activeGoal?.result && CONFIRMED_STEPS.has(input.state.currentStep)) {
    return failure("result_confirm_handler", preRoute.routeType, "RESULT_ALREADY_CONFIRMED", "Result is already confirmed.");
  }

  if (activeGoal?.result && input.state.currentStep === "result_confirming" && parseOptionChoice(input.userInput)) {
    return failure(
      "option_choice_handler",
      preRoute.routeType,
      "CANDIDATE_SET_ALREADY_CONSUMED",
      "The active candidate set has already been consumed.",
    );
  }

  switch (preRoute.routeType) {
    case "option_choice":
      return optionChoiceHandler(input.state, preRoute.optionChoice);
    case "free_text_answer":
      return freeTextHandler(input.state, preRoute.normalizedInput);
    case "goal_switch":
      return goalSwitchHandler(input.state, "switch_to_new", preRoute.routeType);
    case "continue_current_goal":
      return goalSwitchHandler(input.state, "continue_old", preRoute.routeType);
    case "new_goal":
      return goalSwitchHandler(input.state, "create_new", preRoute.routeType);
    case "abstract_wish":
      return strategyCandidateHandler(input.state, input.userInput, "abstract_wish", "unknown_fallback_handler");
    case "domain_unknown":
      return strategyCandidateHandler(input.state, input.userInput, "domain_unknown", "unknown_fallback_handler");
    case "specific_goal":
      return strategySpecificGoalHandler(input.state, input.userInput);
  }
}

export function applyResultClarificationOrchestratorResult(
  state: ConversationState,
  result: ResultClarificationOrchestratorResult,
): ConversationState {
  if (!result.ok || !result.statePatch) {
    const now = Date.now();

    return {
      ...state,
      version: state.version + 1,
      updatedAt: now,
      status: "error",
      lastError: result.error
        ? {
            code: result.error.code,
            message: result.error.message,
            engine: "conversation_state",
            timestamp: now,
          }
        : state.lastError,
      history: [
        ...state.history,
        createHistoryItem({
          type: "error",
          engine: "conversation_state",
          goalId: state.activeGoalId ?? undefined,
          reason: result.error?.code ?? "rco_error",
          errorCode: result.error?.code,
          patch: {
            routeType: result.meta.routeType,
            handlerCalled: result.meta.handlerCalled,
            blockedHandlers: result.meta.blockedHandlers,
          },
        }),
      ],
    };
  }

  const patch = result.statePatch;
  const now = Date.now();
  const activeGoal = getActiveGoal(state);
  const goals =
    activeGoal && state.activeGoalId
      ? {
          ...state.goals,
          [state.activeGoalId]: {
            ...activeGoal,
            ...patch.activeGoalPatch,
            activeCandidateSet: patch.activeCandidateSet ?? activeGoal.activeCandidateSet,
            goalId: activeGoal.goalId,
            createdAt: activeGoal.createdAt,
            updatedAt: now,
          },
        }
      : state.goals;

  const next: ConversationState = {
    ...state,
    version: state.version + 1,
    updatedAt: now,
    goals,
    history: [
      ...state.history,
      createHistoryItem({
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId ?? undefined,
        fromStep: state.currentStep,
        toStep: patch.currentStep,
        reason: patch.historyReason,
        questionId: patch.questionId,
        candidateSetId: patch.candidateSetId,
        patch,
      }),
    ],
  };

  if (patch.selectedCandidate) {
    next.history = [
      ...next.history,
      createHistoryItem({
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId ?? undefined,
        fromStep: state.currentStep,
        toStep: patch.currentStep,
        reason: "candidate_selected",
        questionId: patch.selectedCandidate.questionId,
        candidateSetId: patch.selectedCandidate.candidateSetId,
        patch: {
          candidateId: patch.selectedCandidate.candidateId,
          option: patch.selectedCandidate.option,
          result: patch.selectedCandidate.result,
        },
      }),
    ];
  }

  if (patch.currentStep) {
    next.currentStep = patch.currentStep;
  }
  if (patch.status) {
    next.status = patch.status;
  }
  if (patch.activeCandidateSet) {
    next.activeCandidateSet = patch.activeCandidateSet;
  }
  if (patch.clearActiveCandidateSet) {
    next.activeCandidateSet = undefined;
    if (state.activeGoalId && next.goals[state.activeGoalId]) {
      next.goals[state.activeGoalId] = {
        ...next.goals[state.activeGoalId],
        activeCandidateSet: undefined,
      };
    }
  }
  if (Object.hasOwn(patch, "activeClarificationTarget")) {
    next.activeClarificationTarget = patch.activeClarificationTarget;
  }
  if (patch.clearActiveClarificationTarget) {
    next.activeClarificationTarget = undefined;
  }
  if (patch.clearLastQuestionId) {
    next.lastQuestionId = undefined;
  } else if (patch.lastQuestionId) {
    next.lastQuestionId = patch.lastQuestionId;
  }
  if (patch.clearLastCandidateSetId) {
    next.lastCandidateSetId = undefined;
  } else if (patch.lastCandidateSetId) {
    next.lastCandidateSetId = patch.lastCandidateSetId;
  }
  if (patch.clearLastAskedAt) {
    next.lastAskedAt = undefined;
  } else if (patch.lastQuestionId || patch.lastCandidateSetId) {
    next.lastAskedAt = now;
  }

  return next;
}

function strategyCandidateHandler(
  state: ConversationState,
  userInput: string,
  routeType: string,
  handler: ResultClarificationHandler,
): ResultClarificationOrchestratorResult {
  const strategy = runStrategyForInput(state, {
    rawInput: userInput,
    routeType,
    activeCandidateSet: state.activeCandidateSet,
  });

  if (strategy.strategyType === "specific_result_confirm") {
    return confirmRawResult(handler, routeType, userInput);
  }

  const strategyPatch = candidateQuestionPatchForStrategy(state, strategy);
  if (strategyPatch) {
    if (strategyPatch.repeatedQuestion) {
      return failure(handler, routeType, "REPEATED_QUESTION", "The same question cannot be asked twice in a row.");
    }

    return success(handler, routeType, strategyPatch.patch);
  }

  return fixedCandidateHandler(state, userInput, routeType, handler);
}

function strategySpecificGoalHandler(state: ConversationState, userInput: string): ResultClarificationOrchestratorResult {
  const strategy = runStrategyForInput(state, {
    rawInput: userInput,
    routeType: "specific_goal",
    activeCandidateSet: state.activeCandidateSet,
  });

  if (strategy.strategyType === "specific_result_confirm") {
    return confirmRawResult("result_confirm_handler", "specific_goal", userInput);
  }

  const strategyPatch = candidateQuestionPatchForStrategy(state, strategy);
  if (strategyPatch) {
    if (strategyPatch.repeatedQuestion) {
      return failure("result_retrieval_handler", "specific_goal", "REPEATED_QUESTION", "The same question cannot be asked twice in a row.");
    }

    return success("result_retrieval_handler", "specific_goal", strategyPatch.patch);
  }

  return resultRetrievalHandler(state, userInput);
}

function runStrategyForInput(
  state: ConversationState,
  input: {
    rawInput: string;
    routeType: string;
    activeCandidateSet?: CandidateSet;
  },
): ReturnType<typeof runClarificationStrategy> {
  const activeGoal = getActiveGoal(state);
  const gate = runResultDepthGate({ rawInput: input.rawInput, activeGoal });
  const depth =
    gate.shouldAskFollowUp || gate.reason === "actionable_rule_matched"
      ? gate.depth
      : undefined;

  return runClarificationStrategy({
    rawInput: input.rawInput,
    routeType: input.routeType,
    currentStep: state.currentStep,
    activeGoal,
    activeCandidateSet: input.activeCandidateSet,
    depth,
    depthCandidateSetId: depth ? gate.followUpCandidateSetId : undefined,
  });
}

function optionChoiceHandler(
  state: ConversationState,
  optionChoice: "A" | "B" | "C" | "D" | "E" | undefined,
): ResultClarificationOrchestratorResult {
  const activeGoal = getActiveGoal(state);
  const candidateSet = state.activeCandidateSet ?? activeGoal?.activeCandidateSet;

  if (!activeGoal || !candidateSet || !optionChoice || candidateSet.consumed || candidateSet.status === "consumed") {
    return failure("option_choice_handler", "option_choice", "NO_ACTIVE_CANDIDATE_SET", "No active candidate set exists.");
  }

  const consumedSet = consumeCandidateSet(candidateSet);

  const freeTextStrategy = runClarificationStrategy({
    rawInput: optionChoice,
    routeType: "option_choice",
    currentStep: state.currentStep,
    activeGoal,
    activeCandidateSet: candidateSet,
    selectedCandidateId: optionChoice,
  });

  if (freeTextStrategy.strategyType === "free_text_required") {
    return success("option_choice_handler", "option_choice", {
      activeCandidateSet: consumedSet,
      currentStep: "free_text_pending",
      status: "waiting_user",
      historyReason: "free_text_pending_entered",
    });
  }

  const candidate = candidateSet.candidates.find((item) => item.option === optionChoice);

  if (!candidate) {
    return failure("option_choice_handler", "option_choice", "INVALID_OPTION", "Option does not exist in active candidate set.");
  }

  if (candidate.nextCandidateSetId) {
    const nextSet = getFixedCandidateSet(candidate.nextCandidateSetId);

    if (!nextSet) {
      return failure("option_choice_handler", "option_choice", "NEXT_CANDIDATE_SET_NOT_FOUND", "Next candidate set is missing.");
    }

    const nextCandidateSet = toConversationCandidateSet(nextSet, false);
    return success("option_choice_handler", "option_choice", {
      activeGoalPatch: {
        domain: candidate.mappedDomain ?? candidate.domain ?? activeGoal.domain,
        intentType: candidate.mappedIntentType ?? candidate.intentType ?? activeGoal.intentType,
      },
      activeCandidateSet: nextCandidateSet,
      activeClarificationTarget: clarificationTargetFor(state, nextSet.targetType),
      lastQuestionId: nextSet.questionId,
      lastCandidateSetId: nextSet.candidateSetId,
      currentStep: nextStepForCandidateSet(nextSet),
      status: "waiting_user",
      historyReason: "rco_option_choice_next_candidate_set",
      questionId: nextSet.questionId,
      candidateSetId: nextSet.candidateSetId,
    });
  }

  if (!candidate.result) {
    return failure("option_choice_handler", "option_choice", "CANDIDATE_RESULT_MISSING", "Selected candidate has no result.");
  }

  const strategy = runClarificationStrategy({
    rawInput: activeGoal.rawInput,
    routeType: "option_choice",
    currentStep: state.currentStep,
    activeGoal,
    activeCandidateSet: candidateSet,
    selectedCandidateId: candidate.option,
    selectedResult: candidate.result,
  });
  const depthPatch = resultDepthPatchForStrategy(state, strategy);
  if (depthPatch) {
    return success("option_choice_handler", "option_choice", {
      ...depthPatch,
      activeGoalPatch: {
        ...depthPatch.activeGoalPatch,
        domain: candidate.mappedDomain ?? candidate.domain ?? activeGoal.domain,
        intentType: candidate.mappedIntentType ?? candidate.intentType ?? activeGoal.intentType,
      },
    });
  }

  return success("option_choice_handler", "option_choice", {
    activeGoalPatch: {
      result: candidate.result,
      resultCandidateId: candidate.candidateId,
      domain: candidate.mappedDomain ?? candidate.domain ?? activeGoal.domain,
      intentType: candidate.mappedIntentType ?? candidate.intentType ?? activeGoal.intentType,
    },
    activeCandidateSet: consumedSet,
    clearActiveClarificationTarget: true,
    currentStep: "result_confirming",
    status: "running",
    historyReason: "option_choice_consumed",
    selectedCandidate: {
      candidateSetId: candidateSet.candidateSetId,
      questionId: candidateSet.questionId,
      candidateId: candidate.candidateId ?? "",
      option: candidate.option,
      result: candidate.result,
    },
  });
}

function freeTextHandler(state: ConversationState, userInput: string): ResultClarificationOrchestratorResult {
  if (!getActiveGoal(state)) {
    return failure("free_text_handler", "free_text_answer", "NO_ACTIVE_GOAL", "No active goal exists.");
  }

  const trimmedInput = userInput.trim();
  const candidateSet = findFixedCandidateSetForInput(trimmedInput);

  const strategy = runStrategyForInput(state, {
    rawInput: trimmedInput,
    routeType: "free_text_answer",
  });

  if (strategy.strategyType === "specific_result_confirm") {
    return success("free_text_handler", "free_text_answer", {
      activeGoalPatch: {
        result: trimmedInput,
        freeTextResult: trimmedInput,
      },
      clearActiveCandidateSet: true,
      clearActiveClarificationTarget: true,
      clearLastQuestionId: true,
      clearLastCandidateSetId: true,
      clearLastAskedAt: true,
      currentStep: "result_confirming",
      status: "running",
      historyReason: "free_text_actionable_confirmed",
    });
  }

  const depthPatch = resultDepthPatchForStrategy(state, strategy, true);
  if (depthPatch) {
    return success("free_text_handler", "free_text_answer", depthPatch);
  }

  const strategyPatch =
    strategy.strategyType === "depth_followup" || strategy.nextStep === "result_depth_followup"
      ? candidateQuestionPatchForStrategy(state, strategy, true)
      : null;
  if (strategyPatch) {
    return success("free_text_handler", "free_text_answer", strategyPatch.patch);
  }

  if (
    state.currentStep !== "direct_free_text_pending" &&
    candidateSet &&
    candidateSet.targetType === "abstract_wish" &&
    state.lastQuestionId !== candidateSet.questionId
  ) {
    return success("free_text_handler", "free_text_answer", {
      activeGoalPatch: {
        domain: domainForFixedSet(candidateSet.candidateSetId),
        intentType: intentForFixedSet(candidateSet.candidateSetId),
        ...(candidateSet.targetType === "result_depth_followup"
          ? {
              result: undefined,
              freeTextResult: undefined,
              resultCandidateId: undefined,
            }
          : {}),
      },
      activeCandidateSet: toConversationCandidateSet(candidateSet, false),
      activeClarificationTarget: clarificationTargetFor(state, candidateSet.targetType),
      lastQuestionId: candidateSet.questionId,
      lastCandidateSetId: candidateSet.candidateSetId,
      currentStep: nextStepForCandidateSet(candidateSet),
      status: "waiting_user",
      historyReason: "free_text_needs_more_clarification",
      questionId: candidateSet.questionId,
      candidateSetId: candidateSet.candidateSetId,
    });
  }

  return success("free_text_handler", "free_text_answer", {
    activeGoalPatch: {
      result: trimmedInput,
      freeTextResult: trimmedInput,
    },
    clearActiveCandidateSet: true,
    activeClarificationTarget: trimmedInput,
    clearLastQuestionId: true,
    clearLastCandidateSetId: true,
    clearLastAskedAt: true,
    currentStep: "result_confirming",
    status: "running",
    historyReason: "free_text_consumed",
  });
}

function goalSwitchHandler(
  state: ConversationState,
  action: GoalSwitchAction,
  routeType: string,
): ResultClarificationOrchestratorResult {
  if (action === "continue_old") {
    return success("goal_switch_handler", routeType, {
      currentStep: state.currentStep === "goal_switch_pending" ? "result_selecting" : state.currentStep,
      status: "running",
      historyReason: "rco_goal_switch_continue",
    });
  }

  if (!state.switchPending) {
    return failure("goal_switch_handler", routeType, "NO_SWITCH_PENDING", "No switch pending state exists.");
  }

  return success("goal_switch_handler", routeType, {
    activeGoalPatch: {
      status: action === "switch_to_new" ? "abandoned" : "paused",
    },
    currentStep: "intent",
    status: "running",
    clearActiveClarificationTarget: true,
    clearLastQuestionId: true,
    clearLastCandidateSetId: true,
    clearLastAskedAt: true,
    historyReason: action === "switch_to_new" ? "rco_goal_switch" : "rco_new_goal",
  });
}

function fixedCandidateHandler(
  state: ConversationState,
  userInput: string,
  routeType: string,
  handler: ResultClarificationHandler,
): ResultClarificationOrchestratorResult {
  const candidateSet = findFixedCandidateSetForInput(userInput) ?? buildFallbackCandidateSet(userInput, state);

  if (state.lastQuestionId === candidateSet.questionId) {
    return failure(handler, routeType, "REPEATED_QUESTION", "The same question cannot be asked twice in a row.");
  }

  const activeCandidateSet = toConversationCandidateSet(candidateSet, false);

  return success(handler, routeType, {
    activeGoalPatch: {
      domain: domainForFixedSet(candidateSet.candidateSetId),
      intentType: intentForFixedSet(candidateSet.candidateSetId),
    },
    activeCandidateSet,
    activeClarificationTarget: clarificationTargetFor(state, candidateSet.targetType),
    lastQuestionId: candidateSet.questionId,
    lastCandidateSetId: candidateSet.candidateSetId,
    currentStep: nextStepForCandidateSet(candidateSet),
    status: "waiting_user",
    historyReason: "candidate_question_asked",
    questionId: candidateSet.questionId,
    candidateSetId: candidateSet.candidateSetId,
  });
}

function resultRetrievalHandler(state: ConversationState, userInput: string): ResultClarificationOrchestratorResult {
  const fixedSet = findFixedCandidateSetForInput(userInput);

  if (fixedSet) {
    if (state.lastQuestionId === fixedSet.questionId) {
      return failure("result_retrieval_handler", "specific_goal", "REPEATED_QUESTION", "The same question cannot be asked twice in a row.");
    }

    return success("result_retrieval_handler", "specific_goal", {
      activeGoalPatch: {
        domain: domainForFixedSet(fixedSet.candidateSetId),
        intentType: intentForFixedSet(fixedSet.candidateSetId),
      },
      activeCandidateSet: toConversationCandidateSet(fixedSet, false),
      activeClarificationTarget: clarificationTargetFor(state, fixedSet.targetType),
      lastQuestionId: fixedSet.questionId,
      lastCandidateSetId: fixedSet.candidateSetId,
      currentStep: nextStepForCandidateSet(fixedSet),
      status: "waiting_user",
      historyReason: "candidate_question_asked",
      questionId: fixedSet.questionId,
      candidateSetId: fixedSet.candidateSetId,
    });
  }

  const intent = runIntentEngine({ state, userInput });
  const domain = intent.ok ? intent.patch?.domain ?? "unknown" : "unknown";
  const retrieval = runResultRetrievalEngine({ state, domain });

  if (!intent.ok || !retrieval.ok || !retrieval.patch) {
    const fallbackSet = buildFallbackCandidateSet(userInput, state);

    if (state.lastQuestionId === fallbackSet.questionId) {
      return failure("unknown_fallback_handler", "domain_unknown", "REPEATED_QUESTION", "The same question cannot be asked twice in a row.");
    }

    return success("unknown_fallback_handler", "domain_unknown", {
      activeGoalPatch: {
        domain: domainForFixedSet(fallbackSet.candidateSetId),
        intentType: intentForFixedSet(fallbackSet.candidateSetId),
      },
      activeCandidateSet: toConversationCandidateSet(fallbackSet, false),
      activeClarificationTarget: clarificationTargetFor(state, fallbackSet.targetType),
      lastQuestionId: fallbackSet.questionId,
      lastCandidateSetId: fallbackSet.candidateSetId,
      currentStep: nextStepForCandidateSet(fallbackSet),
      status: "waiting_user",
      historyReason: "candidate_question_asked",
      questionId: fallbackSet.questionId,
      candidateSetId: fallbackSet.candidateSetId,
    });
  }

  const resultCandidateSet = resultCandidatesToCandidateSet(domain, retrieval.patch.resultCandidates);

  return success("result_retrieval_handler", "specific_goal", {
    activeGoalPatch: {
      domain,
      intentType: intent.patch?.intentType,
      resultCandidates: retrieval.patch.resultCandidates,
    },
    activeCandidateSet: resultCandidateSet,
    activeClarificationTarget: clarificationTargetFor(state, "result"),
    lastQuestionId: resultCandidateSet.questionId,
    lastCandidateSetId: resultCandidateSet.candidateSetId,
    currentStep: "result_selecting",
    status: "waiting_user",
    historyReason: "rco_result_candidates_retrieved",
    questionId: resultCandidateSet.questionId,
    candidateSetId: resultCandidateSet.candidateSetId,
  });
}

function confirmRawResult(
  handler: ResultClarificationHandler,
  routeType: string,
  userInput: string,
): ResultClarificationOrchestratorResult {
  const result = userInput.trim();

  return success(handler, routeType, {
    activeGoalPatch: {
      result,
      freeTextResult: result,
    },
    clearActiveCandidateSet: true,
    clearActiveClarificationTarget: true,
    clearLastQuestionId: true,
    clearLastCandidateSetId: true,
    clearLastAskedAt: true,
    currentStep: "result_confirming",
    status: "running",
    historyReason: "clarification_strategy_actionable_confirmed",
  });
}

function candidateQuestionPatchForStrategy(
  state: ConversationState,
  strategy: ReturnType<typeof runClarificationStrategy>,
  allowRepeatedQuestion = false,
): { patch: EnginePatch; repeatedQuestion?: boolean } | null {
  if (!strategy.candidateSetId) {
    return null;
  }

  const candidateSet = getStrategyCandidateSet(strategy.candidateSetId);

  if (!candidateSet) {
    return null;
  }

  if (!allowRepeatedQuestion && state.lastQuestionId === candidateSet.questionId) {
    return {
      patch: { historyReason: "clarification_strategy_repeated_question" },
      repeatedQuestion: true,
    };
  }

  return {
    patch: {
      activeGoalPatch: {
        domain: domainForFixedSet(candidateSet.candidateSetId),
        intentType: intentForFixedSet(candidateSet.candidateSetId),
        ...(candidateSet.targetType === "result_depth_followup"
          ? {
              result: undefined,
              freeTextResult: undefined,
              resultCandidateId: undefined,
            }
          : {}),
      },
      activeCandidateSet: toConversationCandidateSet(candidateSet, false),
      activeClarificationTarget: clarificationTargetFor(state, candidateSet.targetType),
      lastQuestionId: candidateSet.questionId,
      lastCandidateSetId: candidateSet.candidateSetId,
      currentStep: nextStepForCandidateSet(candidateSet),
      status: "waiting_user",
      historyReason:
        strategy.strategyType === "depth_followup" ||
        strategy.nextStep === "result_depth_followup" ||
        candidateSet.targetType === "result_depth_followup"
          ? "result_depth_followup_asked"
          : "candidate_question_asked",
      questionId: candidateSet.questionId,
      candidateSetId: candidateSet.candidateSetId,
    },
  };
}

function resultDepthPatchForInput(
  state: ConversationState,
  userInput: string,
  routeType: string,
): { handler: ResultClarificationHandler; patch: EnginePatch; repeatedQuestion?: boolean } | null {
  const activeGoal = getActiveGoal(state);
  const gate = runResultDepthGate({ rawInput: userInput, activeGoal });

  if (gate.shouldAskFollowUp && gate.followUpCandidateSetId) {
    const followUpSet = getResultDepthFollowUpCandidateSet(gate.followUpCandidateSetId);
    const handler = routeType === "specific_goal" ? "result_retrieval_handler" : "unknown_fallback_handler";

    if (followUpSet && state.lastQuestionId === followUpSet.questionId) {
      return {
        handler,
        patch: { historyReason: "result_depth_followup_repeated" },
        repeatedQuestion: true,
      };
    }

    const patch = resultDepthFollowUpPatch(state, gate.followUpCandidateSetId, gate.reason);

    return patch
      ? {
          handler,
          patch,
        }
      : null;
  }

  if (gate.shouldConfirm && gate.reason === "actionable_rule_matched") {
    const result = userInput.trim();

    return {
      handler: "result_confirm_handler",
      patch: {
        activeGoalPatch: {
          result,
          freeTextResult: result,
        },
        clearActiveCandidateSet: true,
        clearActiveClarificationTarget: true,
        clearLastQuestionId: true,
        clearLastCandidateSetId: true,
        clearLastAskedAt: true,
        currentStep: "result_confirming",
        status: "running",
        historyReason: "result_depth_actionable_confirmed",
      },
    };
  }

  return null;
}

function resultDepthPatchForCandidate(
  state: ConversationState,
  candidateResult: string,
  targetType: string | undefined,
): EnginePatch | null {
  const activeGoal = getActiveGoal(state);
  const gate = runResultDepthGate({ rawInput: activeGoal?.rawInput ?? candidateResult, candidateResult, activeGoal });

  if (!gate.shouldAskFollowUp || !gate.followUpCandidateSetId) {
    return null;
  }

  return resultDepthFollowUpPatch(state, gate.followUpCandidateSetId, gate.reason);
}

function resultDepthPatchForStrategy(
  state: ConversationState,
  strategy: ReturnType<typeof runClarificationStrategy>,
  allowRepeatedQuestion = false,
): EnginePatch | null {
  if (strategy.strategyType !== "depth_followup" || !strategy.candidateSetId) {
    return null;
  }

  return resultDepthFollowUpPatch(state, strategy.candidateSetId, strategy.reason, allowRepeatedQuestion);
}

function resultDepthPatchForFreeText(state: ConversationState, rawInput: string): EnginePatch | null {
  const activeGoal = getActiveGoal(state);
  const gate = runResultDepthGate({ rawInput, activeGoal });

  if (gate.shouldAskFollowUp && gate.followUpCandidateSetId) {
    return resultDepthFollowUpPatch(state, gate.followUpCandidateSetId, gate.reason, true);
  }

  return null;
}

function resultDepthFollowUpPatch(
  state: ConversationState,
  followUpCandidateSetId: string,
  reason: string,
  allowRepeatedQuestion = false,
): EnginePatch | null {
  const candidateSet = getStrategyCandidateSet(followUpCandidateSetId);

  if (!candidateSet || (!allowRepeatedQuestion && state.lastQuestionId === candidateSet.questionId)) {
    return null;
  }

  return {
    activeCandidateSet: toConversationCandidateSet(candidateSet, false),
    activeClarificationTarget: clarificationTargetFor(state, candidateSet.targetType),
    lastQuestionId: candidateSet.questionId,
    lastCandidateSetId: candidateSet.candidateSetId,
    currentStep: "result_depth_followup",
    status: "waiting_user",
    historyReason: "result_depth_followup_asked",
    questionId: candidateSet.questionId,
    candidateSetId: candidateSet.candidateSetId,
    activeGoalPatch: {
      domain: domainForFixedSet(candidateSet.candidateSetId),
      intentType: intentForFixedSet(candidateSet.candidateSetId),
      result: undefined,
      freeTextResult: undefined,
      resultCandidateId: undefined,
    },
  };
}

function buildFallbackCandidateSet(userInput: string, state: ConversationState): FixedCandidateSet {
  const fallback = runUnknownFallbackLayer({
    rawInput: userInput,
    currentDomain: getActiveGoal(state)?.domain ?? "unknown",
  });

  return {
    candidateSetId: `${fallback.questionId}_candidates`,
    questionId: fallback.questionId,
    targetType: "domain_unknown",
    prompt: "请选择最接近的一项",
    candidates: fallback.candidates.map((candidate, index) => fallbackToFixedCandidate(candidate, index)),
  };
}

function fallbackToFixedCandidate(candidate: FallbackCandidate, index: number): FixedCandidate {
  const option = ["A", "B", "C", "D", "E"][index] as FixedCandidate["option"];

  return {
    candidateId: candidate.id,
    option,
    label: candidate.label,
    mappedDomain: candidate.mappedDomain,
    mappedIntentType: candidate.mappedIntentType,
  };
}

function resultCandidatesToCandidateSet(
  domain: string,
  candidates: NonNullable<ReturnType<typeof runResultRetrievalEngine>["patch"]>["resultCandidates"],
): CandidateSet & { consumed: boolean; createdAt: number } {
  return {
    candidateSetId: `${domain}-candidates-v1`,
    questionId: `${domain}_result_candidates`,
    targetType: "result",
    prompt: "请选择你最想确认的结果",
    status: "active",
    consumed: false,
    createdAt: Date.now(),
    candidates: candidates.map((candidate, index) => ({
      candidateId: candidate.id,
      option: ["A", "B", "C", "D"][index] as "A" | "B" | "C" | "D",
      label: candidate.title,
      result: candidate.title,
      mappedDomain: candidate.domain,
    })),
  };
}

function toConversationCandidateSet(
  fixedSet: StrategyCandidateSet,
  consumed: boolean,
): CandidateSet & { consumed: boolean; createdAt: number } {
  return {
    ...fixedSet,
    status: consumed ? "consumed" : "active",
    consumed,
    createdAt: Date.now(),
    candidates: fixedSet.candidates.map((candidate) => ({
      ...candidate,
      result: candidate.result ?? candidate.label,
      domain: candidate.mappedDomain ?? (candidate.option === "E" ? "free_text" : domainForFixedSet(fixedSet.candidateSetId)),
      intentType: candidate.mappedIntentType ?? intentForFixedSet(fixedSet.candidateSetId),
    })),
  };
}

function consumeCandidateSet(candidateSet: CandidateSet): CandidateSet & { consumed: boolean; createdAt: number } {
  return {
    ...candidateSet,
    status: "consumed",
    consumed: true,
    createdAt: candidateSet.createdAt ?? Date.now(),
  };
}

function clarificationTargetFor(
  state: ConversationState,
  targetType: string | undefined,
): NonNullable<EnginePatch["activeClarificationTarget"]> | undefined {
  const activeGoal = getActiveGoal(state);

  if (!activeGoal) {
    return undefined;
  }

  return {
    goalId: activeGoal.goalId,
    rawInput: activeGoal.rawInput,
    normalizedGoal: activeGoal.normalizedGoal,
    targetType: targetType === "result" || targetType === "specific_goal" ? "result" : "fallback",
  };
}

function nextStepForCandidateSet(candidateSet: Pick<StrategyCandidateSet, "targetType">): RMPStep {
  if (candidateSet.targetType === "result_depth_followup") {
    return "result_depth_followup";
  }

  return candidateSet.targetType === "domain_unknown" ? "unknown_disambiguation" : "result_selecting";
}

function getStrategyCandidateSet(candidateSetId: string): StrategyCandidateSet | undefined {
  const fixedSet = getFixedCandidateSet(candidateSetId);

  if (fixedSet) {
    return fixedSet;
  }

  const followUpSet = getResultDepthFollowUpCandidateSet(candidateSetId);

  return followUpSet;
}

function domainForFixedSet(candidateSetId: string): string | undefined {
  switch (candidateSetId) {
    case "abstract_success":
    case "abstract_confidence":
      return "abstract_state";
    case "abstract_agency":
      return "life_agency";
    case "property_goal_candidates":
      return "asset_purchase";
    case "wealth_income_candidates":
    case "wealth_unclear":
      return "wealth_income";
    case "study_abroad":
      return "study_abroad";
    case "content_creator":
    case "creator_followup":
    case "project_work_followup":
      return "startup_business";
    case "greatness_followup":
      return "abstract_state";
    case "wealth_followup":
      return "wealth_income";
    case "learning_followup":
      return "exam_certificate";
    case "body_health":
    case "unknown_fallback_health_candidates":
      return "health_weight";
    case "unknown_fallback_relationship_candidates":
      return "relationship";
    case "unknown_fallback_career_candidates":
      return "career_job";
    case "unknown_fallback_exam_candidates":
      return "exam_certificate";
    case "life_direction_explicit":
      return "life_direction";
    default:
      return undefined;
  }
}

function intentForFixedSet(candidateSetId: string): string | undefined {
  switch (candidateSetId) {
    case "abstract_success":
    case "abstract_confidence":
      return "emotional_need";
    case "abstract_agency":
      return "agency_need";
    case "property_goal_candidates":
      return "property_goal";
    case "greatness_followup":
    case "creator_followup":
    case "wealth_followup":
    case "learning_followup":
    case "project_work_followup":
      return "result_depth_followup";
    default:
      return undefined;
  }
}

function getActiveGoal(state: ConversationState): Goal | undefined {
  return state.activeGoalId ? state.goals[state.activeGoalId] : undefined;
}

function success(
  handler: ResultClarificationHandler,
  routeType: string,
  statePatch: EnginePatch,
): ResultClarificationOrchestratorResult {
  return {
    ok: true,
    statePatch,
    nextStep: statePatch.currentStep,
    consumedBy: handler,
    meta: {
      routeType,
      handlerCalled: handler,
      blockedHandlers: blockedHandlers(handler),
    },
  };
}

function failure(
  handler: ResultClarificationHandler,
  routeType: string,
  code: string,
  message: string,
): ResultClarificationOrchestratorResult {
  return {
    ok: false,
    consumedBy: handler,
    error: { code, message },
    meta: {
      routeType,
      handlerCalled: handler,
      blockedHandlers: blockedHandlers(handler),
    },
  };
}

function blockedHandlers(handler: ResultClarificationHandler): ResultClarificationHandler[] {
  return ALL_HANDLERS.filter((candidate) => candidate !== handler);
}

export function createGoalFromSwitchForRco(state: ConversationState): ConversationState {
  if (!state.switchPending) {
    return state;
  }

  const oldGoalId = state.switchPending.oldGoalId;
  const oldGoalStatus = state.goals[oldGoalId]?.status;
  const next = createGoal(state, state.switchPending.newRawInput);

  if (!oldGoalStatus || !next.goals[oldGoalId]) {
    return next;
  }

  return {
    ...next,
    goals: {
      ...next.goals,
      [oldGoalId]: {
        ...next.goals[oldGoalId],
        status: oldGoalStatus,
      },
    },
  };
}

export function goalIdentityForRco(rawInput: string): string {
  return getGoalIdentity(normalizeGoal(rawInput));
}
