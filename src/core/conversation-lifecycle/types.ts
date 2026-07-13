export type SessionStatus = "created" | "running" | "completed" | "closed" | "archived";

export interface ConversationSession {
  sessionId: string;
  goalId: string;
  status: SessionStatus;
  createdAt: number;
  updatedAt: number;
  completedAt?: number;
  closedAt?: number;
  archivedAt?: number;
}

export type ConversationLifecycleErrorCode =
  | "SESSION_NOT_FOUND"
  | "MULTIPLE_RUNNING_SESSION"
  | "SESSION_ALREADY_CLOSED"
  | "INVALID_SESSION_STATE";

export interface ConversationLifecycleError {
  code: ConversationLifecycleErrorCode;
  message: string;
}

export type ConversationLifecycleResult<T> =
  | {
      ok: true;
      data: T;
    }
  | {
      ok: false;
      error: ConversationLifecycleError;
    };

export interface CreateSessionInput {
  sessionId: string;
  goalId: string;
}

export interface SessionMutationResult {
  session: ConversationSession;
  sessions: ConversationSession[];
}

export interface RunningSessionValidation {
  runningCount: number;
}
