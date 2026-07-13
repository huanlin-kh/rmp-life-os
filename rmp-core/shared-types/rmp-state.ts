/**
 * RMP 统一状态层 — 所有模块只读 state，只返回 patch，禁止跨模块直接修改。
 */

export type RMPDomain =
  | "wealth_income"
  | "job_hunting"
  | "startup_career"
  | "health_management"
  | "appearance"
  | "exam_certificate"
  | "relationship"
  | "discipline"
  | "life_direction";

export type RMPStage =
  | "goal_identity"
  | "result_clarification"
  | "verification_goal"
  | "position"
  | "blueprint"
  | "action"
  | "complete";

export type RMPPosition = {
  stageIndex: number;
  label: string;
  reason?: string;
};

export type BlueprintGate = {
  title: string;
  keySteps: string[];
  completionEvidence: string;
};

export type BlueprintStage = {
  title: string;
  gates: BlueprintGate[];
};

/** 与 Swift BlueprintPresentationDTO 对齐的引擎全量输出 */
export type BlueprintSnapshot = {
  goalResult: string;
  verificationGoal: string;
  stages: BlueprintStage[];
  currentPosition: string;
  positionReason: string;
  currentGap: string;
  evidenceStages: string[];
  currentEvidenceGate: string;
  keySteps: string[];
  firstFlag: string;
  causalReason: string;
  newEvidenceAfterDone: string;
  riskPrediction: string;
  routeAdjustment: string;
  gateStateChange: string;
};

export type ActionSnapshot = {
  title: string;
  target: string;
  completionStandard: string;
  estimatedMinutes: number;
  causalReason: string;
  evidenceGained: string;
  feedbackPrompt: string;
};

export type RMPState = {
  goalId: string | null;
  domain: RMPDomain | null;
  rawInput: string | null;
  normalizedGoal: string | null;
  resultCandidates?: { id: string; title: string }[];
  result: string | null;
  resultId: string | null;
  verificationGoal: string | null;
  currentStage: RMPStage;
  currentPosition: RMPPosition | null;
  blueprint: BlueprintSnapshot | null;
  action: ActionSnapshot | null;
};

export const EMPTY_RMP_STATE: RMPState = {
  goalId: null,
  domain: null,
  rawInput: null,
  normalizedGoal: null,
  result: null,
  resultId: null,
  verificationGoal: null,
  currentStage: "goal_identity",
  currentPosition: null,
  blueprint: null,
  action: null,
};

/** 模块只允许返回 patch，由 orchestrator 合并 */
export type RMPStatePatch = Partial<RMPState>;

export function applyPatch(state: RMPState, patch: RMPStatePatch): RMPState {
  return { ...state, ...patch };
}
