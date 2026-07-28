import {
  applyEnginePatch,
  confirmActiveResult,
  createConversationState,
  createGoal,
  getActiveGoal,
  markCandidateQuestionAsked,
  transitionStep,
  type ConversationState,
} from "../conversation-state";
import {
  type ActionPatch,
  type BlueprintPatch,
  type EngineName,
  type EngineResult,
  type IntentPatch,
  type PositionPatch,
  type ResultConfirmPatch,
  type ResultRetrievalPatch,
  type StagePatch,
  type VerificationPatch,
  validateEngineResult,
} from "../engine-contract";
import { runIntentEngine as evaluateIntent } from "../intent-engine";
import { runResultConfirmEngine as runResultConfirmChoiceEngine } from "../result-confirm-engine";
import { runResultRetrievalEngine as retrieveResultCandidates } from "../result-retrieval-engine";
import { createHistoryItem } from "../conversation-state/history";
import {
  findFixedCandidateSetForInput,
  getFixedCandidateSet,
  routeInput,
  type FixedCandidate,
  type FixedCandidateSet,
} from "../input-router";
import {
  applyResultClarificationOrchestratorResult,
  runResultClarificationOrchestrator,
} from "../result-clarification-orchestrator";
import { runResultDepthGate } from "../result-depth-gate";

export type KernelPipelineInput = {
  rawInput: string;
  selectedResult?: string;
  confirmResult?: boolean;
};

export type ResultClarificationPipelineInput = {
  rawInput: string;
  userChoice: string;
};

export type KernelTurn = {
  engine: EngineName;
  result: EngineResult<unknown>;
  stateBefore: ConversationState;
  stateAfter: ConversationState;
};

export type KernelPipelineResult = {
  state: ConversationState;
  turns: KernelTurn[];
};

type Patch =
  | IntentPatch
  | ResultRetrievalPatch
  | ResultConfirmPatch
  | VerificationPatch
  | StagePatch
  | PositionPatch
  | BlueprintPatch
  | ActionPatch;

const ABSTRACT_STATE_QUESTION_ID = "abstract_state_grounding_split";
const ABSTRACT_STATE_CANDIDATE_SET_ID = "grounding-options-v1";
const AGENCY_QUESTION_ID = "life_agency_choice_split";
const AGENCY_CANDIDATE_SET_ID = "life-agency-options-v1";

const ABSTRACT_STATE_CANDIDATES = [
  {
    id: "grounding-money",
    domain: "abstract_state",
    category: "grounding",
    title: "经济上的底气",
    description: "通过收入、存款或现金流获得底气。",
    verificationTemplateId: "vt_emotional_stability",
  },
  {
    id: "grounding-ability",
    domain: "abstract_state",
    category: "grounding",
    title: "能力上的底气",
    description: "通过能力提升获得底气。",
    verificationTemplateId: "vt_emotional_stability",
  },
  {
    id: "grounding-social",
    domain: "abstract_state",
    category: "grounding",
    title: "社交上的底气",
    description: "通过关系和表达获得底气。",
    verificationTemplateId: "vt_emotional_stability",
  },
  {
    id: "grounding-emotion",
    domain: "abstract_state",
    category: "grounding",
    title: "情感上的底气",
    description: "通过内在安全感获得底气。",
    verificationTemplateId: "vt_emotional_stability",
  },
];

const AGENCY_RESULT_CANDIDATES = [
  {
    id: "agency-economic",
    domain: "life_agency",
    category: "agency",
    title: "经济选择权",
    description: "通过经济能力获得更多选择空间。",
    verificationTemplateId: "vt_emotional_stability",
  },
  {
    id: "agency-career",
    domain: "life_agency",
    category: "agency",
    title: "职业选择权",
    description: "通过职业机会获得更多选择空间。",
    verificationTemplateId: "vt_career_opportunity",
  },
  {
    id: "agency-location",
    domain: "life_agency",
    category: "agency",
    title: "生活地点选择权",
    description: "获得选择生活地点的空间。",
    verificationTemplateId: "vt_direction_clarity",
  },
  {
    id: "agency-time",
    domain: "life_agency",
    category: "agency",
    title: "时间自主权",
    description: "获得安排自己时间的空间。",
    verificationTemplateId: "vt_execution_habit",
  },
];

function runCoreKernelPipeline(input: KernelPipelineInput): KernelPipelineResult {
  let state = createGoal(createConversationState(), input.rawInput);
  const turns: KernelTurn[] = [];

  state = runEngineTurn(state, turns, evaluateIntent({ state, userInput: input.rawInput }));

  state = transitionStep(state, "result_selecting", "domain_ready");

  state = runEngineTurn(
    state,
    turns,
    retrieveResultCandidates({
      state,
      domain: getActiveGoal(state)?.domain ?? "unknown",
    }),
  );
  state = runEngineTurn(state, turns, buildResultConfirmResult(state, input.selectedResult));
  state = transitionStep(state, "result_confirming", "result_selected");

  if (input.confirmResult !== false) {
    state = confirmActiveResult(state);
    state = transitionStep(state, "verification", "user_confirmed");
  }

  state = runEngineTurn(state, turns, runVerificationEngine(state));
  state = transitionStep(state, "stage_generation", "verification_ready");

  state = runEngineTurn(state, turns, runStageEngine(state));
  state = transitionStep(state, "position", "stages_ready");

  state = runEngineTurn(state, turns, runPositionEngine(state));
  state = transitionStep(state, "blueprint", "position_ready");

  state = runEngineTurn(state, turns, runBlueprintEngine(state));
  state = transitionStep(state, "action", "blueprint_ready");

  state = runEngineTurn(state, turns, runActionEngine(state));

  return { state, turns };
}

export const runKernelPipeline = runCoreKernelPipeline;

export function runResultClarificationPipeline(input: ResultClarificationPipelineInput): KernelPipelineResult {
  let state = createGoal(createConversationState(), input.rawInput);
  const turns: KernelTurn[] = [];

  state = applyResultClarificationOrchestratorResult(
    state,
    runResultClarificationOrchestrator({ state, userInput: input.rawInput }),
  );

  if (input.userChoice.trim()) {
    state = handleResultClarificationInput(state, input.userChoice);
    state = advanceFixedSelectionToVerification(state, turns);
  }

  return { state, turns };
}

export function handleResultClarificationInput(state: ConversationState, userInput: string): ConversationState {
  return applyResultClarificationOrchestratorResult(
    state,
    runResultClarificationOrchestrator({ state, userInput }),
  );
}

function runResultRetrievalTurn(state: ConversationState, turns: KernelTurn[]): ConversationState {
  const activeGoal = getActiveGoal(state);
  const result =
    activeGoal?.domain === "abstract_state"
      ? runAbstractStateCandidateQuestionEngine()
      : activeGoal?.domain === "life_agency"
        ? runAgencyCandidateQuestionEngine()
      : retrieveResultCandidates({
          state,
          domain: activeGoal?.domain ?? "unknown",
        });

  const nextState = runEngineTurn(state, turns, result);

  if (!result.ok) {
    return nextState;
  }

  return markCandidateQuestionAsked(nextState, {
    questionId:
      activeGoal?.domain === "abstract_state"
        ? ABSTRACT_STATE_QUESTION_ID
        : activeGoal?.domain === "life_agency"
          ? AGENCY_QUESTION_ID
          : `${activeGoal?.domain ?? "unknown"}_result_candidates`,
    candidateSetId:
      activeGoal?.domain === "abstract_state"
        ? ABSTRACT_STATE_CANDIDATE_SET_ID
        : activeGoal?.domain === "life_agency"
          ? AGENCY_CANDIDATE_SET_ID
          : `${activeGoal?.domain ?? "unknown"}-candidates-v1`,
    candidateSet:
      activeGoal?.domain === "life_agency"
        ? {
            candidateSetId: AGENCY_CANDIDATE_SET_ID,
            questionId: AGENCY_QUESTION_ID,
            status: "active",
            candidates: [
              { option: "A", label: "经济选择权", result: "获得经济选择权", domain: "wealth_income" },
              { option: "B", label: "职业选择权", result: "获得职业选择权", domain: "career_job" },
              { option: "C", label: "生活地点选择权", result: "获得生活地点选择权", domain: "life_direction" },
              { option: "D", label: "时间自主权", result: "获得时间自主权", domain: "execution" },
              { option: "E", label: "都不是，我自己说", result: "", domain: "free_text" },
            ],
          }
        : undefined,
    target: activeGoal
      ? {
          goalId: activeGoal.goalId,
          rawInput: activeGoal.rawInput,
          normalizedGoal: activeGoal.normalizedGoal,
          targetType: "result",
        }
      : undefined,
  });
}

function runAgencyCandidateQuestionEngine(): EngineResult<ResultRetrievalPatch> {
  return {
    ok: true,
    engine: "result_retrieval",
    patch: {
      resultCandidates: AGENCY_RESULT_CANDIDATES.map((candidate) => ({ ...candidate })),
    },
    meta: {
      confidence: 1,
      reason: "life_agency_candidate_question",
    },
  };
}

function runFixedCandidateRetrievalEngine(candidateSet: FixedCandidateSet): EngineResult<ResultRetrievalPatch> {
  return {
    ok: true,
    engine: "result_retrieval",
    patch: {
      resultCandidates: candidateSet.candidates
        .filter((candidate) => candidate.option !== "E")
        .map((candidate) => ({
          id: candidate.candidateId,
          domain: candidate.mappedDomain ?? "unknown",
          category: candidateSet.targetType,
          title: candidate.result ?? candidate.label,
          description: candidate.label,
          verificationTemplateId: verificationTemplateFor(candidate.mappedDomain),
        })),
    },
    meta: {
      confidence: 1,
      reason: `fixed_candidate_table:${candidateSet.candidateSetId}`,
    },
  };
}

function runAbstractStateCandidateQuestionEngine(): EngineResult<ResultRetrievalPatch> {
  return {
    ok: true,
    engine: "result_retrieval",
    patch: {
      resultCandidates: ABSTRACT_STATE_CANDIDATES.map((candidate) => ({ ...candidate })),
    },
    meta: {
      confidence: 1,
      reason: "abstract_state_candidate_question",
    },
  };
}

function runEngineTurn<TPatch extends Patch>(
  state: ConversationState,
  turns: KernelTurn[],
  result: EngineResult<TPatch>,
): ConversationState {
  if (!validateEngineResult(result)) {
    throw new Error(`Invalid engine result from ${result.engine}`);
  }

  const stateAfter = result.ok
    ? applyEnginePatch(state, result.engine, result.patch, `${result.engine}_patch`)
    : state;

  turns.push({
    engine: result.engine,
    result,
    stateBefore: state,
    stateAfter,
  });

  return stateAfter;
}

function buildResultConfirmResult(
  state: ConversationState,
  selectedResult?: string,
): EngineResult<ResultConfirmPatch> {
  const activeGoal = getActiveGoal(state);
  const result = selectedResult ?? activeGoal?.resultCandidates?.[0]?.title ?? "明确一个可验证结果";

  return {
    ok: true,
    engine: "result_confirm",
    patch: { result },
  };
}

function runVerificationEngine(state: ConversationState): EngineResult<VerificationPatch> {
  const result = getActiveGoal(state)?.result ?? "可验证结果";

  return {
    ok: true,
    engine: "verification",
    patch: {
      verificationGoal:
        result === "获得副业收入"
          ? "30天内获得 >= 1000元副业收入并可核对"
          : `30天内完成：${result}`,
    },
  };
}

function markFixedCandidateQuestionAsked(state: ConversationState, fixedSet: FixedCandidateSet): ConversationState {
  if (state.lastQuestionId === fixedSet.questionId) {
    const now = Date.now();

    return {
      ...state,
      status: "blocked",
      version: state.version + 1,
      updatedAt: now,
      lastError: {
        code: "REPEATED_QUESTION",
        message: "The same candidate question cannot be asked twice in a row.",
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

  const activeGoal = getActiveGoal(state);
  const now = Date.now();
  const candidateSet = toConversationCandidateSet(fixedSet, now, false);
  const nextGoals =
    activeGoal && state.activeGoalId
      ? {
          ...state.goals,
          [state.activeGoalId]: {
            ...activeGoal,
            domain: domainForFixedSet(fixedSet.candidateSetId, activeGoal.domain),
            intentType: intentForFixedSet(fixedSet.candidateSetId, activeGoal.intentType),
            activeCandidateSet: candidateSet,
            updatedAt: now,
          },
        }
      : state.goals;
  const nextStep = fixedSet.targetType === "domain_unknown" ? "unknown_disambiguation" : "result_selecting";

  return {
    ...state,
    version: state.version + 1,
    updatedAt: now,
    status: "waiting_user",
    currentStep: nextStep,
    goals: nextGoals,
    activeCandidateSet: candidateSet,
    activeClarificationTarget: activeGoal
      ? {
          goalId: activeGoal.goalId,
          rawInput: activeGoal.rawInput,
          normalizedGoal: activeGoal.normalizedGoal,
          targetType: fixedSet.targetType === "domain_unknown" ? "fallback" : "result",
        }
      : undefined,
    lastQuestionId: fixedSet.questionId,
    lastCandidateSetId: fixedSet.candidateSetId,
    lastAskedAt: now,
    lastError: undefined,
    history: [
      ...state.history,
      createHistoryItem({
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId ?? undefined,
        reason: "candidate_question_asked",
        questionId: fixedSet.questionId,
        candidateSetId: fixedSet.candidateSetId,
      }),
    ],
  };
}

function consumeOptionChoice(state: ConversationState, optionChoice: "A" | "B" | "C" | "D" | "E"): ConversationState {
  const activeGoal = getActiveGoal(state);
  const candidateSet = state.activeCandidateSet ?? activeGoal?.activeCandidateSet;

  if (!activeGoal || !state.activeGoalId || !candidateSet || candidateSet.consumed || candidateSet.status === "consumed") {
    return state;
  }

  const now = Date.now();
  const consumedSet = {
    ...candidateSet,
    status: "consumed" as const,
    consumed: true,
    createdAt: candidateSet.createdAt ?? now,
  };

  if (optionChoice === "E") {
    return {
      ...state,
      version: state.version + 1,
      updatedAt: now,
      status: "waiting_user",
      currentStep: "free_text_pending",
      activeCandidateSet: consumedSet,
      goals: {
        ...state.goals,
        [state.activeGoalId]: {
          ...activeGoal,
          activeCandidateSet: consumedSet,
          updatedAt: now,
        },
      },
      history: [
        ...state.history,
        createHistoryItem({
          type: "transition_step",
          engine: "conversation_state",
          goalId: state.activeGoalId,
          fromStep: state.currentStep,
          toStep: "free_text_pending",
          reason: "fixed_candidate_free_text",
        }),
      ],
    };
  }

  const candidate = candidateSet.candidates.find((item) => item.option === optionChoice);

  if (candidate?.nextCandidateSetId) {
    const nextCandidateSet = getFixedCandidateSet(candidate.nextCandidateSetId);

    if (!nextCandidateSet) {
      return state;
    }

    const consumedState = consumeCandidateSetOnly(state, consumedSet, activeGoal, now, {
      domain: candidate.mappedDomain ?? candidate.domain ?? activeGoal.domain,
      intentType: candidate.mappedIntentType ?? candidate.intentType ?? activeGoal.intentType,
      reason: "fixed_candidate_choice_next_set",
      patch: {
        candidateSetId: candidateSet.candidateSetId,
        option: optionChoice,
        nextCandidateSetId: candidate.nextCandidateSetId,
      },
    });

    return markFixedCandidateQuestionAsked(consumedState, nextCandidateSet);
  }

  if (!candidate?.result) {
    return state;
  }

  return {
    ...state,
    version: state.version + 1,
    updatedAt: now,
    status: "running",
    currentStep: "result_confirming",
    activeCandidateSet: consumedSet,
    activeClarificationTarget: undefined,
    goals: {
      ...state.goals,
      [state.activeGoalId]: {
        ...activeGoal,
        result: candidate.result,
        resultCandidateId: candidate.candidateId,
        domain: candidate.mappedDomain ?? candidate.domain ?? activeGoal.domain,
        intentType: candidate.mappedIntentType ?? candidate.intentType ?? activeGoal.intentType,
        activeCandidateSet: consumedSet,
        updatedAt: now,
      },
    },
    history: [
      ...state.history,
      createHistoryItem({
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        fromStep: state.currentStep,
        toStep: "result_confirming",
        reason: "fixed_candidate_choice_consumed",
        patch: {
          result: candidate.result,
          resultCandidateId: candidate.candidateId,
        },
      }),
    ],
  };
}

function consumeCandidateSetOnly(
  state: ConversationState,
  consumedSet: NonNullable<ConversationState["activeCandidateSet"]>,
  activeGoal: NonNullable<ReturnType<typeof getActiveGoal>>,
  now: number,
  meta: {
    domain?: string;
    intentType?: string;
    reason: string;
    patch?: unknown;
  },
): ConversationState {
  if (!state.activeGoalId) {
    return state;
  }

  return {
    ...state,
    version: state.version + 1,
    updatedAt: now,
    status: "running",
    activeCandidateSet: consumedSet,
    goals: {
      ...state.goals,
      [state.activeGoalId]: {
        ...activeGoal,
        domain: meta.domain,
        intentType: meta.intentType,
        activeCandidateSet: consumedSet,
        updatedAt: now,
      },
    },
    history: [
      ...state.history,
      createHistoryItem({
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        reason: meta.reason,
        patch: meta.patch,
      }),
    ],
  };
}

function consumeFreeTextAnswer(state: ConversationState, userInput: string): ConversationState {
  const activeGoal = getActiveGoal(state);

  if (!activeGoal || !state.activeGoalId || !userInput.trim()) {
    return state;
  }

  const now = Date.now();
  const trimmedInput = userInput.trim();

  return {
    ...state,
    version: state.version + 1,
    updatedAt: now,
    status: "running",
    currentStep: "result_confirming",
    activeClarificationTarget: trimmedInput,
    lastQuestionId: undefined,
    lastCandidateSetId: undefined,
    lastAskedAt: undefined,
    goals: {
      ...state.goals,
      [state.activeGoalId]: {
        ...activeGoal,
        result: trimmedInput,
        freeTextResult: trimmedInput,
        updatedAt: now,
      },
    },
    history: [
      ...state.history,
      createHistoryItem({
        type: "update_goal",
        engine: "conversation_state",
        goalId: state.activeGoalId,
        fromStep: state.currentStep,
        toStep: "result_confirming",
        reason: "free_text_consumed_by_input_router",
        patch: { result: trimmedInput, freeTextResult: trimmedInput },
      }),
    ],
  };
}

function advanceFixedSelectionToVerification(state: ConversationState, turns: KernelTurn[]): ConversationState {
  const activeGoal = getActiveGoal(state);

  if (state.currentStep !== "result_confirming" || !activeGoal?.result) {
    return state;
  }

  const depth = runResultDepthGate({
    rawInput: activeGoal.rawInput,
    candidateResult: activeGoal.result,
    activeGoal,
  });

  if (depth.depth !== "actionable_result") {
    return state;
  }

  let nextState = confirmActiveResult(state);
  nextState = transitionStep(nextState, "verification", "user_confirmed");
  nextState = runEngineTurn(nextState, turns, runVerificationEngine(nextState));

  return nextState;
}

function toConversationCandidateSet(fixedSet: FixedCandidateSet, createdAt: number, consumed: boolean) {
  return {
    ...fixedSet,
    status: consumed ? "consumed" as const : "active" as const,
    consumed,
    createdAt,
    candidates: fixedSet.candidates.map((candidate) => ({
      ...candidate,
      result: candidate.result ?? candidate.label,
      domain: candidate.mappedDomain ?? (candidate.option === "E" ? "free_text" : domainForFixedSet(fixedSet.candidateSetId)),
      intentType: candidate.mappedIntentType ?? intentForFixedSet(fixedSet.candidateSetId),
    })),
  };
}

function shouldRecordFixedRetrieval(candidateSetId: string): boolean {
  return candidateSetId === "abstract_confidence" || candidateSetId === "abstract_agency";
}

function domainForFixedSet(candidateSetId: string, fallback?: string): string | undefined {
  switch (candidateSetId) {
    case "abstract_confidence":
    case "abstract_success":
      return "abstract_state";
    case "abstract_agency":
      return "life_agency";
    case "wealth_unclear":
      return "wealth_income";
    case "property_goal_candidates":
      return "asset_purchase";
    case "wealth_income_candidates":
      return "wealth_income";
    case "study_abroad":
      return "study_abroad";
    case "content_creator":
      return "startup_business";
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
      return fallback;
  }
}

function intentForFixedSet(candidateSetId: string, fallback?: string): string | undefined {
  switch (candidateSetId) {
    case "abstract_confidence":
    case "abstract_success":
      return "emotional_need";
    case "abstract_agency":
      return "agency_need";
    case "property_goal_candidates":
      return "property_goal";
    default:
      return fallback;
  }
}

function verificationTemplateFor(domain: FixedCandidate["mappedDomain"]): string {
  switch (domain) {
    case "career_job":
      return "vt_career_opportunity";
    case "exam_certificate":
      return "vt_exam_pass";
    case "execution":
      return "vt_execution_habit";
    default:
      return "vt_direction_clarity";
  }
}

function runStageEngine(state: ConversationState): EngineResult<StagePatch> {
  const verificationGoal = getActiveGoal(state)?.verificationGoal ?? "完成验证目标";

  return {
    ok: true,
    engine: "stage",
    patch: {
      stages: [
        {
          stageId: "stage-1",
          name: "找到变现方向",
          evidenceGoal: verificationGoal,
          status: "current",
          gates: [
            {
              gateId: "gate-1",
              name: "第一证据门",
              evidence: "完成一次真实行动并留下证据",
              status: "current",
            },
          ],
        },
        {
          stageId: "stage-2",
          name: "扩大反馈",
          evidenceGoal: "获得至少 3 条真实反馈",
          status: "locked",
          gates: [
            {
              gateId: "gate-2",
              name: "反馈证据门",
              evidence: "记录反馈来源、内容与下一步调整",
              status: "locked",
            },
          ],
        },
      ],
    },
  };
}

function runPositionEngine(state: ConversationState): EngineResult<PositionPatch> {
  const stageId = getActiveGoal(state)?.stages?.[0]?.stageId ?? "stage-1";
  const gateId = getActiveGoal(state)?.stages?.[0]?.gates[0]?.gateId ?? "gate-1";

  return {
    ok: true,
    engine: "position",
    patch: {
      currentStageId: stageId,
      currentGateId: gateId,
      currentPosition: {
        currentStageId: stageId,
        currentGateId: gateId,
        confidence: 0.5,
        reason: "当前尚未积累后续证据，位于第一阶段起点",
        missingEvidence: ["一次真实行动证据", "用户或市场反馈"],
      },
    },
  };
}

function runBlueprintEngine(state: ConversationState): EngineResult<BlueprintPatch> {
  const stageId = getActiveGoal(state)?.currentStageId ?? getActiveGoal(state)?.stages?.[0]?.stageId ?? "stage-1";
  const gateId = getActiveGoal(state)?.stages?.[0]?.gates[0]?.gateId ?? "gate-1";

  return {
    ok: true,
    engine: "blueprint",
    patch: {
      blueprint: {
        currentStageId: stageId,
        currentGateId: gateId,
        currentPositionId: `${stageId}_${gateId}_legacy`,
        keySteps: [
          {
            stepId: "step-1",
            title: "联系3个潜在用户",
            description: "向潜在用户发起最小验证联系。",
            order: 1,
            successCriteria: "至少获得 1 个回应，并记录拒绝原因",
            expectedEvidence: "联系记录、回应数、拒绝数",
            suggestedActionType: "contact",
          },
          {
            stepId: "step-2",
            title: "写出1个明确痛点",
            description: "基于回应提炼一个可验证痛点。",
            order: 2,
            successCriteria: "能用一句话描述目标用户痛点",
            expectedEvidence: "痛点描述文本",
            suggestedActionType: "record",
          },
          {
            stepId: "step-3",
            title: "记录回应或拒绝原因",
            description: "整理真实反馈，为后续 Action 提供证据。",
            order: 3,
            successCriteria: "记录至少 3 条真实回应",
            expectedEvidence: "回应或拒绝原因清单",
            suggestedActionType: "review",
          },
        ],
      },
    },
  };
}

function runActionEngine(state: ConversationState): EngineResult<ActionPatch> {
  const firstStep = getActiveGoal(state)?.blueprint?.keySteps[0];

  return {
    ok: true,
    engine: "action",
    patch: {
      currentAction: {
        actionId: "action-1",
        title: firstStep?.title === "联系3个潜在用户" ? "给3个潜在用户发消息" : firstStep?.title ?? "完成一个最小行动",
        description: firstStep?.description ?? "完成当前最小行动。",
        durationMinutes: 15,
        successCriteria: firstStep?.successCriteria ?? "留下行动证据",
        expectedEvidence: firstStep?.expectedEvidence ?? "留下可验证的行动证据",
        fallbackStrategy: "如果无法完成，记录当前阻塞并缩小行动范围。",
        nextActionHint: "完成后进入反馈。",
      },
    },
  };
}
