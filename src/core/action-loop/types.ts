export type ActionLoopStatus =
  | "idle"
  | "ready"
  | "running"
  | "paused"
  | "completed"
  | "failed"
  | "cancelled";

export interface ActionSession {
  sessionId: string;
  actionId: string;
  goalId: string;
  status: ActionLoopStatus;
  startedAt?: number;
  endedAt?: number;
  durationMinutes: number;
  successCriteria: string;
  expectedEvidence: string;
  evidenceText?: string;
  failReason?: string;
  cancelReason?: string;
  result?: "success" | "failed" | "cancelled";
  createdAt: number;
  updatedAt: number;
}

export type ActionLoopErrorCode =
  | "NO_ACTIVE_GOAL"
  | "NO_CURRENT_ACTION"
  | "INVALID_ACTION_LOOP_TRANSITION"
  | "ACTION_EVIDENCE_REQUIRED";

export interface ActionLoopResult<T> {
  ok: boolean;
  data?: T;
  error?: {
    code: ActionLoopErrorCode;
    message: string;
  };
}
