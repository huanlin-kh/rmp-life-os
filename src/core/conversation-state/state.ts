import { validatePatchFields, type EngineName as PatchEngineName } from "../engine-contract";
import { ConversationErrorMessages, type ConversationErrorCode } from "./errors";
import { createHistoryItem } from "./history";
import type {
  ActiveClarificationTarget,
  CandidateSet,
  ConversationState,
  EngineName,
  Goal,
  GoalStatus,
  HistoryItem,
  SwitchPending,
} from "./types";
import type { FallbackCandidate, UnknownFallbackResult } from "../unknown-fallback-layer";
import { validateEnginePatch } from "./validators";
import { getResultDepthFollowUpCandidateSet, runResultDepthGate } from "../result-depth-gate";

export type GoalSimilarity = "same_goal" | "goal_update" | "new_goal";
export type GoalSwitchAction = "continue_old" | "switch_to_new" | "create_new";

let idCounter = 0;

const GOAL_IDENTITY_ALIASES: Array<{ identity: string; terms: string[] }> = [
  { identity: "wealth_income", terms: ["赚钱", "搞钱", "财富自由", "暴富", "有钱", "收入", "月收入"] },
  { identity: "wealth_asset", terms: ["资产", "存款", "理财", "被动收入", "现金流"] },
  { identity: "appearance", terms: ["变美", "变漂亮", "漂亮", "颜值提升", "好看", "皮肤", "穿搭", "气质"] },
  { identity: "weight_loss", terms: ["减肥", "变瘦", "瘦", "减脂", "体重", "体脂"] },
  {
    identity: "exam_certificate",
    terms: ["教师资格证", "教资", "电工证", "英语六级", "四六级", "六级", "法考", "CPA", "证书", "考试", "考过", "上岸"],
  },
  { identity: "family_harmony", terms: ["家庭和睦", "改善家庭关系", "家庭关系", "婚姻", "亲子"] },
  { identity: "relationship", terms: ["脱单", "恋爱", "对象", "伴侣", "亲密关系"] },
  { identity: "execution", terms: ["自律", "拖延", "坚持不下来", "执行", "坚持"] },
  { identity: "life_direction", terms: ["人生迷茫", "找方向", "改变命运", "成功", "方向", "主线", "意义"] },
  { identity: "career_offer", terms: ["offer", "工作", "跳槽", "大厂", "岗位", "入职"] },
];

const NORMALIZED_GOAL_ALIASES: Array<{ normalized: string; terms: string[] }> = [
  { normalized: "赚钱", terms: ["赚钱", "搞钱", "财富自由", "暴富", "有钱"] },
  { normalized: "变美", terms: ["变美", "变漂亮", "颜值提升", "漂亮"] },
  { normalized: "减肥", terms: ["减肥", "变瘦", "减脂"] },
  { normalized: "家庭和睦", terms: ["家庭和睦", "改善家庭关系"] },
  { normalized: "脱单", terms: ["脱单", "恋爱"] },
  { normalized: "自律", terms: ["自律", "拖延", "坚持不下来"] },
  { normalized: "找方向", terms: ["人生迷茫", "找方向"] },
];

const CERTIFICATE_TERMS = ["教师资格证", "电工证", "英语六级", "四六级", "六级", "法考", "CPA"];

export function createConversationState(): ConversationState {
  const now = Date.now();

  return {
    sessionId: createId("session"),
    version: 1,
    createdAt: now,
    updatedAt: now,
    status: "idle",
    currentStep: "idle",
    activeGoalId: null,
    goals: {},
    history: [],
  };
}

export function normalizeGoal(rawInput: string): string {
  const compact = stripGoalDecorations(rawInput);
  const certificate = CERTIFICATE_TERMS.find((term) => compact.includes(term));

  if (certificate) {
    return certificate;
  }

  const alias = NORMALIZED_GOAL_ALIASES.find(({ terms }) => terms.some((term) => compact.includes(term)));

  return alias?.normalized ?? compact;
}

export function getGoalIdentity(normalizedGoal: string): string {
  const compact = normalizedGoal.trim();
  const alias = GOAL_IDENTITY_ALIASES.find(({ terms }) => terms.some((term) => compact.includes(term)));

  return alias?.identity ?? "unknown";
}

export function compareGoalSimilarity(currentGoalIdentity: string, newGoalIdentity: string): GoalSimilarity {
  if (currentGoalIdentity === newGoalIdentity) {
    return "same_goal";
  }

  if (goalFamily(currentGoalIdentity) === goalFamily(newGoalIdentity)) {
    return "goal_update";
  }

  return "new_goal";
}

export function createGoal(state: ConversationState, rawInput: string): ConversationState {
  return createGoalWithPreviousStatus(state, rawInput, "paused", "create_goal");
}

export function applyEnginePatch(
  state: ConversationState,
  engine: PatchEngineName,
  patch: unknown,
  reason = "engine_patch",
): ConversationState {
  if (!state.activeGoalId) {
    return withError(state, "NO_ACTIVE_GOAL", engine, reason);
  }

  if (!validatePatchFields(engine, patch) || !validateEnginePatch(engine, patch)) {
    return withError(state, "INVALID_ENGINE_PATCH", engine, reason, patch);
  }

  const activeGoal = state.goals[state.activeGoalId];
  const now = Date.now();
  const patchGoal = patch as Partial<Goal>;
  const retrievedCandidateSet =
    engine === "result_retrieval" && Array.isArray(patchGoal.resultCandidates)
      ? resultCandidatesToCandidateSet(activeGoal.domain ?? "unknown", patchGoal.resultCandidates)
      : undefined;
  const consumedCandidateSet =
    engine === "result_confirm" && activeGoal.activeCandidateSet
      ? {
          ...activeGoal.activeCandidateSet,
          status: "consumed" as const,
          consumed: true,
          createdAt: activeGoal.activeCandidateSet.createdAt ?? now,
        }
      : undefined;
  const updatedGoal: Goal = {
    ...activeGoal,
    ...patchGoal,
    goalId: activeGoal.goalId,
    createdAt: activeGoal.createdAt,
    updatedAt: now,
    activeCandidateSet: retrievedCandidateSet ?? consumedCandidateSet ?? activeGoal.activeCandidateSet,
  };

  return updateState(state, {
    goals: {
      ...state.goals,
      [state.activeGoalId]: updatedGoal,
    },
    activeCandidateSet: retrievedCandidateSet ?? consumedCandidateSet ?? state.activeCandidateSet,
    status: "running",
    lastError: undefined,
    historyItem: {
      type: "engine_patch",
      engine,
      goalId: state.activeGoalId,
      reason,
      patch,
    },
    now,
  });
}

function resultCandidatesToCandidateSet(
  domain: string,
  candidates: NonNullable<Goal["resultCandidates"]>,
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
      domain: candidate.domain,
    })),
  };
}

export function confirmActiveResult(state: ConversationState, reason = "result_confirmed"): ConversationState {
  if (!state.activeGoalId) {
    return withError(state, "NO_ACTIVE_GOAL", "conversation_state", reason);
  }

  const activeGoal = state.goals[state.activeGoalId];
  if (!activeGoal.result) {
    return withError(state, "STEP_REQUIREMENT_NOT_MET", "conversation_state", reason);
  }

  const depth = runResultDepthGate({
    rawInput: activeGoal.rawInput,
    candidateResult: activeGoal.result,
    activeGoal,
  });

  if (depth.depth !== "actionable_result") {
    if (depth.shouldAskFollowUp && depth.followUpCandidateSetId) {
      const followUpSet = getResultDepthFollowUpCandidateSet(depth.followUpCandidateSetId);

      if (followUpSet) {
        const now = Date.now();
        const activeCandidateSet = toDepthGateCandidateSet(followUpSet, now);
        const updatedGoal: Goal = {
          ...activeGoal,
          result: undefined,
          freeTextResult: undefined,
          resultCandidateId: undefined,
          activeCandidateSet,
          updatedAt: now,
        };

        return updateState(state, {
          goals: {
            ...state.goals,
            [state.activeGoalId]: updatedGoal,
          },
          activeCandidateSet,
          activeClarificationTarget: {
            goalId: activeGoal.goalId,
            rawInput: activeGoal.rawInput,
            normalizedGoal: activeGoal.normalizedGoal,
            targetType: "result",
          },
          lastQuestionId: followUpSet.questionId,
          lastCandidateSetId: followUpSet.candidateSetId,
          lastAskedAt: now,
          currentStep: "result_depth_followup",
          status: "waiting_user",
          lastError: undefined,
          historyItem: {
            type: "update_goal",
            engine: "conversation_state",
            goalId: state.activeGoalId,
            fromStep: state.currentStep,
            toStep: "result_depth_followup",
            reason: "result_depth_followup_asked",
            questionId: followUpSet.questionId,
            candidateSetId: followUpSet.candidateSetId,
            patch: {
              historyReason: "result_depth_followup_asked",
              candidateSetId: followUpSet.candidateSetId,
              reason: depth.reason,
            },
          },
          now,
        });
      }
    }

    return updateState(state, {
      status: "waiting_user",
      currentStep: state.currentStep,
      lastError: undefined,
      historyItem: {
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        fromStep: state.currentStep,
        toStep: state.currentStep,
        reason: "result_depth_not_actionable",
        patch: {
          depth: depth.depth,
          reason: depth.reason,
        },
      },
    });
  }

  return updateState(state, {
    status: "confirmed",
    activeClarificationTarget: undefined,
    lastError: undefined,
    historyItem: {
      type: "update_goal",
      engine: "conversation_state",
      goalId: state.activeGoalId,
      reason,
      patch: { status: "confirmed" },
    },
  });
}

function toDepthGateCandidateSet(
  candidateSet: CandidateSet,
  createdAt: number,
): CandidateSet & { consumed: boolean; createdAt: number } {
  return {
    ...candidateSet,
    status: "active",
    consumed: false,
    createdAt,
    candidates: candidateSet.candidates.map((candidate) => ({ ...candidate })),
  };
}

export function markCandidateQuestionAsked(
  state: ConversationState,
  question: {
    questionId: string;
    candidateSetId: string;
    target?: ActiveClarificationTarget;
    candidateSet?: CandidateSet;
    step?: "result_selecting" | "unknown_disambiguation";
  },
): ConversationState {
  const now = Date.now();

  if (state.lastQuestionId === question.questionId) {
    return {
      ...state,
      status: "blocked",
      version: state.version + 1,
      updatedAt: now,
      lastError: {
        code: "REPEATED_QUESTION",
        message: ConversationErrorMessages.REPEATED_QUESTION,
        engine: "conversation_state",
        timestamp: now,
      },
      history: [
        ...state.history,
        createHistoryItem({
          type: "error",
          engine: "conversation_state",
          goalId: state.activeGoalId ?? undefined,
          reason: "candidate_question_repeated",
          errorCode: "REPEATED_QUESTION",
        }),
      ],
    };
  }

  return updateState(state, {
    goals:
      question.candidateSet && state.activeGoalId
        ? {
            ...state.goals,
            [state.activeGoalId]: {
              ...state.goals[state.activeGoalId],
              activeCandidateSet: question.candidateSet,
            },
          }
        : state.goals,
    lastQuestionId: question.questionId,
    lastCandidateSetId: question.candidateSetId,
    lastAskedAt: now,
    activeClarificationTarget: question.target,
    currentStep: question.step ?? "result_selecting",
    status: "waiting_user",
    lastError: undefined,
    historyItem: {
      type: "update_goal",
      engine: "conversation_state",
      goalId: state.activeGoalId ?? undefined,
      reason: "candidate_question_asked",
      questionId: question.questionId,
      candidateSetId: question.candidateSetId,
    },
    now,
  });
}

export function markUnknownFallbackAsked(
  state: ConversationState,
  fallback: UnknownFallbackResult,
): ConversationState {
  const activeGoal = state.activeGoalId ? state.goals[state.activeGoalId] : undefined;
  const candidateSet: CandidateSet = {
    candidateSetId: `${fallback.questionId}_candidates`,
    questionId: fallback.questionId,
    targetType: "domain_unknown",
    status: "active",
    consumed: false,
    createdAt: Date.now(),
    candidates: fallback.candidates.map((candidate, index) => ({
      candidateId: candidate.id,
      option: ["A", "B", "C", "D", "E"][index] as "A" | "B" | "C" | "D" | "E",
      label: candidate.label,
      mappedDomain: candidate.mappedDomain,
      mappedIntentType: candidate.mappedIntentType,
      domain: candidate.mappedDomain,
      intentType: candidate.mappedIntentType,
    })),
  };

  return markCandidateQuestionAsked(state, {
    questionId: fallback.questionId,
    candidateSetId: `${fallback.questionId}_candidates`,
    candidateSet,
    step: "unknown_disambiguation",
    target: {
      goalId: state.activeGoalId ?? "",
      rawInput: activeGoal?.rawInput ?? "",
      normalizedGoal: activeGoal?.normalizedGoal ?? "",
      targetType: "fallback",
    },
  });
}

export function applyUnknownFallbackChoice(state: ConversationState, userChoice: string): ConversationState {
  const choice = parseFallbackChoice(userChoice);

  if (choice === null || !isStructuredClarificationTarget(state.activeClarificationTarget) || !state.activeGoalId) {
    return withError(state, "INVALID_ENGINE_PATCH", "conversation_state", "unknown_fallback_invalid_choice");
  }

  if (choice === "free_text") {
    const consumedSet = state.activeCandidateSet
      ? {
          ...state.activeCandidateSet,
          status: "consumed" as const,
          consumed: true,
        }
      : state.activeCandidateSet;

    return updateState(state, {
      currentStep: "free_text_pending",
      status: "waiting_user",
      activeCandidateSet: consumedSet,
      goals: state.activeGoalId
        ? {
            ...state.goals,
            [state.activeGoalId]: {
              ...state.goals[state.activeGoalId],
              activeCandidateSet: consumedSet,
            },
          }
        : state.goals,
      historyItem: {
        type: "transition_step",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        fromStep: state.currentStep,
        toStep: "free_text_pending",
        reason: "unknown_fallback_free_text",
      },
    });
  }

  const fallback = getFallbackCandidateForState(state, choice);

  if (!fallback?.mappedDomain) {
    return withError(state, "INVALID_ENGINE_PATCH", "conversation_state", "unknown_fallback_unmapped_choice");
  }

  const now = Date.now();
  const activeGoal = state.goals[state.activeGoalId];
  const consumedSet = state.activeCandidateSet
    ? {
        ...state.activeCandidateSet,
        status: "consumed" as const,
        consumed: true,
      }
    : state.activeCandidateSet;
  const updatedGoal: Goal = {
    ...activeGoal,
    domain: fallback.mappedDomain,
    intentType: fallback.mappedIntentType,
    activeCandidateSet: consumedSet,
    updatedAt: now,
  };

  return updateState(state, {
    goals: {
      ...state.goals,
      [state.activeGoalId]: updatedGoal,
    },
    currentStep: "result_selecting",
    status: "running",
    activeCandidateSet: consumedSet,
    activeClarificationTarget: undefined,
    lastError: undefined,
    historyItem: {
      type: "update_goal",
      engine: "conversation_state",
      goalId: state.activeGoalId,
      reason: "unknown_fallback_choice_mapped",
      patch: {
        domain: fallback.mappedDomain,
        intentType: fallback.mappedIntentType,
      },
    },
    now,
  });
}

export function handleUserInputForGoalSwitch(state: ConversationState, rawInput: string): ConversationState {
  if (!state.activeGoalId) {
    return createGoal(state, rawInput);
  }

  if (state.switchPending) {
    const switchChoice = parseGoalSwitchChoice(rawInput);

    if (switchChoice) {
      return confirmGoalSwitch(state, switchChoice);
    }
  }

  if (isFreeTextPendingStep(state.currentStep) && rawInput.trim()) {
    return acceptFreeTextClarification(state, rawInput);
  }

  const newNormalizedGoal = normalizeGoal(rawInput);
  const newGoalIdentity = getGoalIdentity(newNormalizedGoal);

  if (state.switchPending) {
    const nextPending: SwitchPending = {
      oldGoalId: state.switchPending.oldGoalId,
      newRawInput: rawInput,
      newNormalizedGoal,
      newGoalIdentity,
      createdAt: Date.now(),
    };

    return updateState(state, {
      status: "waiting_user",
      currentStep: "goal_switch_pending",
      switchPending: nextPending,
      historyItem: {
        type: "switch_pending",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        reason: "switch_pending_updated",
        patch: nextPending,
      },
    });
  }

  const activeGoal = state.goals[state.activeGoalId];
  const similarity = compareGoalSimilarity(activeGoal.goalIdentity, newGoalIdentity);

  if (state.activeClarificationTarget && !isHighConfidenceGoalSwitch(activeGoal.goalIdentity, newGoalIdentity)) {
    return updateState(state, {
      status: "waiting_user",
      historyItem: {
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        reason: "clarification_target_locked",
        patch: { rawInput, normalizedGoal: newNormalizedGoal, goalIdentity: newGoalIdentity },
      },
    });
  }

  if (similarity === "same_goal") {
    return updateState(state, {
      historyItem: {
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        reason: "same_goal",
        patch: { rawInput, normalizedGoal: newNormalizedGoal, goalIdentity: newGoalIdentity },
      },
    });
  }

  if (similarity === "goal_update") {
    const now = Date.now();
    const updatedGoal: Goal = {
      ...activeGoal,
      rawInput,
      normalizedGoal: newNormalizedGoal,
      goalIdentity: newGoalIdentity,
      updatedAt: now,
    };

    return updateState(state, {
      goals: {
        ...state.goals,
        [state.activeGoalId]: updatedGoal,
      },
      historyItem: {
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        reason: "goal_update",
        patch: { rawInput, normalizedGoal: newNormalizedGoal, goalIdentity: newGoalIdentity },
      },
      now,
    });
  }

  const switchPending: SwitchPending = {
    oldGoalId: state.activeGoalId,
    newRawInput: rawInput,
    newNormalizedGoal,
    newGoalIdentity,
    createdAt: Date.now(),
  };

  return updateState(state, {
    status: "waiting_user",
    currentStep: "goal_switch_pending",
    switchPending,
    historyItem: {
      type: "switch_pending",
      engine: "conversation_state",
      goalId: state.activeGoalId,
      reason: "new_goal",
      patch: switchPending,
    },
  });
}

function isFreeTextPendingStep(currentStep: string): boolean {
  return currentStep === "free_text_pending" || currentStep === "direct_free_text_pending";
}

export function confirmGoalSwitch(state: ConversationState, action: GoalSwitchAction): ConversationState {
  if (!state.switchPending) {
    return withError(state, "NO_SWITCH_PENDING", "conversation_state", "confirm_switch_without_pending");
  }

  if (action === "continue_old") {
    return updateState(state, {
      status: "running",
      switchPending: undefined,
      historyItem: {
        type: "switch_cancelled",
        engine: "conversation_state",
        goalId: state.activeGoalId ?? undefined,
        reason: "continue_old",
      },
    });
  }

  return createGoalWithPreviousStatus(
    state,
    state.switchPending.newRawInput,
    action === "switch_to_new" ? "abandoned" : "paused",
    action,
  );
}

export function rollback(state: ConversationState, reason: string): ConversationState {
  const timestamp = Date.now();

  return updateState(state, {
    status: "blocked",
    lastError: {
      code: "ROLLBACK_NOT_AVAILABLE",
      message: ConversationErrorMessages.ROLLBACK_NOT_AVAILABLE,
      engine: "conversation_state",
      timestamp,
    },
    historyItem: {
      type: "rollback",
      engine: "conversation_state",
      goalId: state.activeGoalId ?? undefined,
      fromStep: state.currentStep,
      toStep: state.currentStep,
      reason,
      errorCode: "ROLLBACK_NOT_AVAILABLE",
    },
    now: timestamp,
  });
}

function createGoalWithPreviousStatus(
  state: ConversationState,
  rawInput: string,
  previousStatus: GoalStatus,
  reason: string,
): ConversationState {
  const now = Date.now();
  const normalizedGoal = normalizeGoal(rawInput);
  const goalIdentity = getGoalIdentity(normalizedGoal);
  const goalId = createId("goal");
  const goals: Record<string, Goal> = { ...state.goals };

  if (state.activeGoalId) {
    const activeGoal = goals[state.activeGoalId];
    goals[state.activeGoalId] = {
      ...activeGoal,
      status: previousStatus,
      updatedAt: now,
    };
  }

  goals[goalId] = {
    goalId,
    rawInput,
    normalizedGoal,
    goalIdentity,
    status: "active",
    createdAt: now,
    updatedAt: now,
  };

  return updateState(state, {
    goals,
    activeGoalId: goalId,
    currentStep: "intent",
    status: "running",
    lastError: undefined,
    switchPending: undefined,
    activeCandidateSet: undefined,
    activeClarificationTarget: undefined,
    lastQuestionId: undefined,
    lastCandidateSetId: undefined,
    lastAskedAt: undefined,
    historyItem: {
      type: reason === "switch_to_new" || reason === "create_new" ? "switch_confirmed" : "create_goal",
      engine: "conversation_state",
      goalId,
      reason,
      patch: {
        rawInput,
        normalizedGoal,
        goalIdentity,
        previousGoalId: state.activeGoalId,
        previousStatus,
      },
    },
    now,
  });
}

function updateState(
  state: ConversationState,
  changes: Partial<Omit<ConversationState, "version" | "createdAt" | "updatedAt" | "history">> & {
    historyItem: Omit<HistoryItem, "id" | "timestamp">;
    now?: number;
  },
): ConversationState {
  const now = changes.now ?? Date.now();
  const next: ConversationState = {
    ...state,
    version: state.version + 1,
    updatedAt: now,
    history: [...state.history, createHistoryItem(changes.historyItem)],
  };

  copyIfPresent(changes, next, "status");
  copyIfPresent(changes, next, "currentStep");
  copyIfPresent(changes, next, "activeGoalId");
  copyIfPresent(changes, next, "goals");
  copyIfPresent(changes, next, "switchPending");
  copyIfPresent(changes, next, "activeCandidateSet");
  copyIfPresent(changes, next, "activeClarificationTarget");
  copyIfPresent(changes, next, "lastQuestionId");
  copyIfPresent(changes, next, "lastCandidateSetId");
  copyIfPresent(changes, next, "lastAskedAt");
  copyIfPresent(changes, next, "lastError");

  return next;
}

function acceptFreeTextClarification(state: ConversationState, rawInput: string): ConversationState {
  if (!state.activeGoalId) {
    return withError(state, "NO_ACTIVE_GOAL", "conversation_state", "free_text_without_active_goal");
  }

  const trimmedInput = rawInput.trim();
  if (!trimmedInput) {
    return updateState(state, {
      status: "waiting_user",
      historyItem: {
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        reason: "free_text_empty",
      },
    });
  }

  const now = Date.now();
  const activeGoal = state.goals[state.activeGoalId];
  const updatedGoal: Goal = {
    ...activeGoal,
    rawInput: trimmedInput,
    result: trimmedInput,
    freeTextResult: trimmedInput,
    activeCandidateSet: undefined,
    updatedAt: now,
  };

  return updateState(state, {
    goals: {
      ...state.goals,
      [state.activeGoalId]: updatedGoal,
    },
    currentStep: "result_confirming",
    status: "running",
    switchPending: undefined,
    activeCandidateSet: undefined,
    activeClarificationTarget: undefined,
    lastQuestionId: undefined,
    lastCandidateSetId: undefined,
    lastAskedAt: undefined,
    lastError: undefined,
    historyItem: {
      type: "update_goal",
      engine: "conversation_state",
      goalId: state.activeGoalId,
      reason: "free_text_consumed",
      patch: { rawInput: trimmedInput, result: trimmedInput, freeTextResult: trimmedInput },
    },
    now,
  });
}

function parseGoalSwitchChoice(rawInput: string): GoalSwitchAction | null {
  const normalized = rawInput.trim().toLowerCase();

  if (["a", "选a", "选择a", "继续", "继续当前目标", "1", "第一个"].includes(normalized)) {
    return "continue_old";
  }

  if (["b", "选b", "选择b", "切换", "切换目标", "2", "第二个"].includes(normalized)) {
    return "switch_to_new";
  }

  if (["c", "选c", "选择c", "新建", "新建目标", "3", "第三个"].includes(normalized)) {
    return "create_new";
  }

  return null;
}

function parseFallbackChoice(rawInput: string): number | "free_text" | null {
  const normalized = rawInput.trim().toLowerCase();
  const letterChoice = /^(?:选|选择)?([a-e])$/.exec(normalized)?.[1];

  if (letterChoice) {
    if (letterChoice === "e") {
      return "free_text";
    }

    return letterChoice.charCodeAt(0) - "a".charCodeAt(0);
  }

  switch (normalized) {
    case "第一个":
    case "1":
      return 0;
    case "第二个":
    case "2":
      return 1;
    case "第三个":
    case "3":
      return 2;
    case "第四个":
    case "4":
      return 3;
    case "都不是":
    case "以上都不是":
    case "我自己说":
      return "free_text";
    default:
      return null;
  }
}

function getFallbackCandidateForState(state: ConversationState, index: number): FallbackCandidate | undefined {
  const candidate = state.activeCandidateSet?.status === "active" ? state.activeCandidateSet.candidates[index] : undefined;

  if (!candidate) {
    return undefined;
  }

  return {
    id: candidate.candidateId ?? candidate.label,
    label: candidate.label,
    mappedDomain: candidate.mappedDomain ?? candidate.domain,
    mappedIntentType: candidate.mappedIntentType ?? candidate.intentType,
  };
}

function isStructuredClarificationTarget(
  target: ConversationState["activeClarificationTarget"],
): target is ActiveClarificationTarget {
  return typeof target === "object" && target !== null;
}

function isHighConfidenceGoalSwitch(currentGoalIdentity: string, newGoalIdentity: string): boolean {
  if (newGoalIdentity === "unknown" || newGoalIdentity === currentGoalIdentity) {
    return false;
  }

  if (["life_direction", "execution"].includes(newGoalIdentity)) {
    return false;
  }

  return compareGoalSimilarity(currentGoalIdentity, newGoalIdentity) === "new_goal";
}

function copyIfPresent<Key extends keyof ConversationState>(
  source: Partial<ConversationState>,
  target: ConversationState,
  key: Key,
): void {
  if (Object.hasOwn(source, key)) {
    target[key] = source[key] as ConversationState[Key];
  }
}

function withError(
  state: ConversationState,
  errorCode: ConversationErrorCode,
  engine: EngineName,
  reason: string,
  patch?: unknown,
): ConversationState {
  const timestamp = Date.now();

  return updateState(state, {
    status: "error",
    lastError: {
      code: errorCode,
      message: ConversationErrorMessages[errorCode],
      engine,
      timestamp,
    },
    historyItem: {
      type: "error",
      engine,
      goalId: state.activeGoalId ?? undefined,
      reason,
      patch,
      errorCode,
    },
    now: timestamp,
  });
}

function createId(prefix: string): string {
  idCounter += 1;
  return `${prefix}_${Date.now()}_${idCounter}`;
}

function stripGoalDecorations(rawInput: string): string {
  return rawInput
    .trim()
    .replace(/[，。,.\s]/g, "")
    .replace(/^(我想要|我想|我希望|我打算|我准备|想要|想)/, "")
    .replace(/但是?不知道(怎么做|做什么|怎么办)?/g, "")
    .replace(/但不知道(怎么做|做什么|怎么办)?/g, "")
    .replace(/不知道(怎么做|做什么|怎么办)?/g, "")
    .replace(/^(考过|通过|拿到|获得)/, "")
    .trim();
}

function goalFamily(goalIdentity: string): string {
  return goalIdentity.split("_")[0] ?? goalIdentity;
}
