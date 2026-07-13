import type { EngineName, HistoryItem, HistoryType, RMPStep } from "./types";

export function createHistoryItem(params: {
  type: HistoryType;
  engine: EngineName;
  fromStep?: RMPStep;
  toStep?: RMPStep;
  goalId?: string;
  reason: string;
  patch?: unknown;
  errorCode?: string;
  questionId?: string;
  candidateSetId?: string;
}): HistoryItem {
  return {
    id: createHistoryId(),
    timestamp: Date.now(),
    ...params,
  };
}

function createHistoryId(): string {
  if (typeof crypto !== "undefined" && typeof crypto.randomUUID === "function") {
    return crypto.randomUUID();
  }

  return `history-${Date.now()}-${Math.random().toString(36).slice(2)}`;
}
