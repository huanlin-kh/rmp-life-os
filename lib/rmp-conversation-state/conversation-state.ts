export type RMPStep =
  | "idle"
  | "intent"
  | "result_selecting"
  | "result_confirming"
  | "verification"
  | "stage_generation"
  | "position"
  | "blueprint"
  | "action"
  | "feedback"
  | "complete";

export type EngineStatus =
  | "idle"
  | "running"
  | "waiting_user"
  | "confirmed"
  | "blocked"
  | "completed"
  | "error";

export type GoalStatus = "active" | "paused" | "completed" | "abandoned";

export interface Goal {
  goalId: string;
  rawInput: string;
  normalizedGoal: string;
  goalIdentity: string;
  domain?: string;
  result?: string;
  verificationGoal?: string;
  status: GoalStatus;
  createdAt: number;
  updatedAt: number;
}

export interface ConversationState {
  sessionId: string;
  version: number;
  createdAt: number;
  updatedAt: number;
  status: EngineStatus;
  currentStep: RMPStep;
  activeGoalId: string | null;
  goals: Record<string, Goal>;
  history: HistoryItem[];
  lastError?: string;
  switchPending?: {
    oldGoalId: string;
    newRawInput: string;
    newNormalizedGoal: string;
    newGoalIdentity: string;
  };
}

export interface HistoryItem {
  id: string;
  timestamp: number;
  type:
    | "create_session"
    | "create_goal"
    | "update_goal"
    | "transition_step"
    | "switch_pending"
    | "switch_confirmed"
    | "switch_cancelled"
    | "error"
    | "rollback";
  fromStep?: RMPStep;
  toStep?: RMPStep;
  goalId?: string;
  reason: string;
  patch?: unknown;
}

export type GoalSimilarity = "same_goal" | "goal_update" | "new_goal";

let idCounter = 0;

const GOAL_IDENTITY_ALIASES: Array<{ identity: string; terms: string[] }> = [
  { identity: "wealth_income", terms: ["赚钱", "搞钱", "财富自由", "暴富", "有钱", "收入", "月收入"] },
  { identity: "wealth_asset", terms: ["资产", "存款", "理财", "被动收入", "现金流"] },
  { identity: "appearance", terms: ["变美", "变漂亮", "漂亮", "颜值提升", "好看", "皮肤", "穿搭", "气质"] },
  { identity: "weight_loss", terms: ["减肥", "变瘦", "瘦", "减脂", "体重", "体脂"] },
  {
    identity: "exam_certificate",
    terms: ["教师资格证", "教资", "电工证", "英语六级", "六级", "证书", "考试", "考过", "上岸"],
  },
  { identity: "family_harmony", terms: ["家庭和睦", "改善家庭关系", "家庭关系", "婚姻", "亲子"] },
  { identity: "relationship", terms: ["脱单", "恋爱", "对象", "伴侣", "亲密关系"] },
  { identity: "execution", terms: ["自律", "拖延", "坚持不下来", "执行", "坚持"] },
  { identity: "life_direction", terms: ["人生迷茫", "找方向", "方向", "主线", "意义"] },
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

const CERTIFICATE_TERMS = ["教师资格证", "电工证", "英语六级", "六级"];

const LEGAL_TRANSITIONS: Record<RMPStep, RMPStep[]> = {
  idle: ["intent"],
  intent: ["result_selecting"],
  result_selecting: ["result_confirming"],
  result_confirming: ["verification", "result_selecting"],
  verification: ["stage_generation"],
  stage_generation: ["position"],
  position: ["blueprint", "stage_generation"],
  blueprint: ["action", "position"],
  action: ["feedback"],
  feedback: ["action", "complete"],
  complete: [],
};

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
  if (alias) {
    return alias.normalized;
  }

  return compact;
}

export function getGoalIdentity(normalizedGoal: string): string {
  const compact = normalizedGoal.trim();
  const alias = GOAL_IDENTITY_ALIASES.find(({ terms }) => terms.some((term) => compact.includes(term)));

  return alias?.identity ?? "unknown";
}

export function createGoal(state: ConversationState, rawInput: string): ConversationState {
  return createGoalWithPreviousStatus(state, rawInput, "paused", "create_goal");
}

export function compareGoalSimilarity(
  currentGoalIdentity: string,
  newGoalIdentity: string,
): GoalSimilarity {
  if (currentGoalIdentity === newGoalIdentity) {
    return "same_goal";
  }

  if (goalFamily(currentGoalIdentity) === goalFamily(newGoalIdentity)) {
    return "goal_update";
  }

  return "new_goal";
}

export function handleUserInputForGoalSwitch(state: ConversationState, rawInput: string): ConversationState {
  if (!state.activeGoalId) {
    return createGoal(state, rawInput);
  }

  const newNormalizedGoal = normalizeGoal(rawInput);
  const newGoalIdentity = getGoalIdentity(newNormalizedGoal);

  if (state.switchPending) {
    const pendingSimilarity = compareGoalSimilarity(state.switchPending.newGoalIdentity, newGoalIdentity);
    const reason = pendingSimilarity === "same_goal" ? "switch_pending_same_goal_input" : "switch_pending_updated";
    const nextPending =
      pendingSimilarity === "same_goal"
        ? state.switchPending
        : {
            oldGoalId: state.activeGoalId,
            newRawInput: rawInput,
            newNormalizedGoal,
            newGoalIdentity,
          };

    return updateState(state, {
      status: "waiting_user",
      switchPending: nextPending,
      historyItem: {
        type: "switch_pending",
        goalId: state.activeGoalId,
        reason,
        patch: pendingSimilarity === "same_goal" ? undefined : nextPending,
      },
    });
  }

  const activeGoal = state.goals[state.activeGoalId];
  const similarity = compareGoalSimilarity(activeGoal.goalIdentity, newGoalIdentity);

  if (similarity === "same_goal") {
    return updateState(state, {
      historyItem: {
        type: "update_goal",
        goalId: state.activeGoalId,
        reason: "same_goal_input",
        patch: { rawInput, normalizedGoal: newNormalizedGoal, goalIdentity: newGoalIdentity },
      },
    });
  }

  if (similarity === "goal_update") {
    const now = Date.now();
    const activeGoalId = state.activeGoalId;
    const updatedGoal: Goal = {
      ...activeGoal,
      rawInput,
      normalizedGoal: newNormalizedGoal,
      goalIdentity: newGoalIdentity,
      updatedAt: now,
    };

    return updateState(state, {
      goals: { ...state.goals, [activeGoalId]: updatedGoal },
      historyItem: {
        type: "update_goal",
        goalId: activeGoalId,
        reason: "goal_update",
        patch: { rawInput, normalizedGoal: newNormalizedGoal, goalIdentity: newGoalIdentity },
      },
      now,
    });
  }

  const switchPending = {
    oldGoalId: state.activeGoalId,
    newRawInput: rawInput,
    newNormalizedGoal,
    newGoalIdentity,
  };

  return updateState(state, {
    status: "waiting_user",
    switchPending,
    historyItem: {
      type: "switch_pending",
      goalId: state.activeGoalId,
      reason: "new_goal",
      patch: switchPending,
    },
  });
}

export function confirmGoalSwitch(
  state: ConversationState,
  action: "continue_old" | "switch_to_new" | "create_new",
): ConversationState {
  if (!state.switchPending) {
    return withError(state, "NO_SWITCH_PENDING", "switch_confirm_without_pending");
  }

  if (action === "continue_old") {
    return updateState(state, {
      status: "running",
      switchPending: undefined,
      historyItem: {
        type: "switch_cancelled",
        goalId: state.activeGoalId ?? undefined,
        reason: "continue_old",
      },
    });
  }

  const previousStatus: GoalStatus = action === "switch_to_new" ? "abandoned" : "paused";
  return createGoalWithPreviousStatus(state, state.switchPending.newRawInput, previousStatus, action);
}

export function applyEnginePatch(
  state: ConversationState,
  engineName: string,
  patch: Partial<Goal>,
  reason: string,
): ConversationState {
  if (!state.activeGoalId) {
    return withError(state, "NO_ACTIVE_GOAL", reason);
  }

  if (Object.prototype.hasOwnProperty.call(patch, "goalId")) {
    return withError(state, "PATCH_GOAL_ID_FORBIDDEN", reason);
  }

  const now = Date.now();
  const activeGoal = state.goals[state.activeGoalId];
  const allowedPatch = { ...patch };
  delete allowedPatch.goalId;
  delete allowedPatch.createdAt;
  const updatedGoal: Goal = {
    ...activeGoal,
    ...allowedPatch,
    goalId: activeGoal.goalId,
    createdAt: activeGoal.createdAt,
    updatedAt: now,
  };

  return updateState(state, {
    goals: { ...state.goals, [state.activeGoalId]: updatedGoal },
    historyItem: {
      type: "update_goal",
      goalId: state.activeGoalId,
      reason,
      patch: { engineName, ...allowedPatch },
    },
    now,
  });
}

export function transitionStep(state: ConversationState, nextStep: RMPStep, reason: string): ConversationState {
  const fromStep = state.currentStep;
  const isLegal = LEGAL_TRANSITIONS[fromStep].includes(nextStep);

  if (!isLegal) {
    return updateState(state, {
      status: "blocked",
      lastError: "INVALID_STEP_TRANSITION",
      historyItem: {
        type: "transition_step",
        fromStep,
        toStep: nextStep,
        goalId: state.activeGoalId ?? undefined,
        reason,
      },
    });
  }

  return updateState(state, {
    currentStep: nextStep,
    status: nextStep === "complete" ? "completed" : state.status,
    lastError: undefined,
    historyItem: {
      type: "transition_step",
      fromStep,
      toStep: nextStep,
      goalId: state.activeGoalId ?? undefined,
      reason,
    },
  });
}

export function canProceed(state: ConversationState): boolean {
  const activeGoal = state.activeGoalId ? state.goals[state.activeGoalId] : undefined;

  switch (state.currentStep) {
    case "idle":
      return Boolean(state.activeGoalId);
    case "intent":
      return Boolean(activeGoal?.domain);
    case "result_selecting":
      return Boolean(activeGoal?.result);
    case "result_confirming":
      return state.status === "confirmed";
    case "verification":
      return Boolean(activeGoal?.verificationGoal);
    default:
      return true;
  }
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
    historyItem: {
      type: reason === "switch_to_new" || reason === "create_new" ? "switch_confirmed" : "create_goal",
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
    goals?: Record<string, Goal>;
    now?: number;
  },
): ConversationState {
  const now = changes.now ?? Date.now();
  const historyItem = createHistoryItem(changes.historyItem, now);
  const stateChanges = toConversationStateChanges(changes);

  return {
    ...state,
    ...stateChanges,
    version: state.version + 1,
    updatedAt: now,
    history: [...state.history, historyItem],
  };
}

function toConversationStateChanges(
  changes: Partial<Omit<ConversationState, "version" | "createdAt" | "updatedAt" | "history">> & {
    historyItem: Omit<HistoryItem, "id" | "timestamp">;
    goals?: Record<string, Goal>;
    now?: number;
  },
): Partial<Omit<ConversationState, "version" | "createdAt" | "updatedAt" | "history">> {
  const stateChanges: Partial<Omit<ConversationState, "version" | "createdAt" | "updatedAt" | "history">> = {};

  copyIfPresent(changes, stateChanges, "sessionId");
  copyIfPresent(changes, stateChanges, "status");
  copyIfPresent(changes, stateChanges, "currentStep");
  copyIfPresent(changes, stateChanges, "activeGoalId");
  copyIfPresent(changes, stateChanges, "goals");
  copyIfPresent(changes, stateChanges, "lastError");
  copyIfPresent(changes, stateChanges, "switchPending");

  return stateChanges;
}

function copyIfPresent<Key extends keyof ConversationState>(
  source: Partial<ConversationState>,
  target: Partial<ConversationState>,
  key: Key,
): void {
  if (Object.prototype.hasOwnProperty.call(source, key)) {
    target[key] = source[key];
  }
}

function withError(state: ConversationState, error: string, reason: string): ConversationState {
  return updateState(state, {
    status: "error",
    lastError: error,
    historyItem: {
      type: "error",
      goalId: state.activeGoalId ?? undefined,
      reason,
      patch: { error },
    },
  });
}

function createHistoryItem(item: Omit<HistoryItem, "id" | "timestamp">, timestamp: number): HistoryItem {
  return {
    id: createId("history"),
    timestamp,
    ...item,
  };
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
