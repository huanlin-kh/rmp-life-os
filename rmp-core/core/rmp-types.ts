export type Domain = "wealth" | "career" | "startup" | "health" | "vision" | "unknown";

export type RMPStatus = "idle" | "clarify" | "action" | "complete";

export type BlueprintStage = {
  name: string;
  gates: string[];
  steps: string[];
};

export type RMPState = {
  version: number;
  input: string | null;
  domain: Domain | null;
  result: string | null;
  verificationGoal: string | null;
  stages: BlueprintStage[];
  currentStage: number | null;
  status: RMPStatus;
};

export type RMPStatePatch = Partial<Omit<RMPState, "version">>;

export type RMPErrorType = "cross_domain" | "premature_convergence" | "loop" | "unknown";

export type RMPError = {
  type: RMPErrorType | string;
};
