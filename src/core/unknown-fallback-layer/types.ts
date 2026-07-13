export interface UnknownFallbackInput {
  rawInput: string;
  currentDomain?: string;
  activeClarificationTarget?: string;
}

export type UnknownFallbackType =
  | "domain_disambiguation"
  | "goal_type_disambiguation"
  | "free_text_required";

export interface FallbackCandidate {
  id: string;
  label: string;
  mappedDomain?: string;
  mappedIntentType?: string;
}

export interface UnknownFallbackResult {
  ok: boolean;
  fallbackType: UnknownFallbackType;
  candidates: FallbackCandidate[];
  questionId: string;
}
