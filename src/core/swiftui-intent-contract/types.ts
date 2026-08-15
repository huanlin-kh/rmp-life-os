export const SWIFTUI_INTENT_SCHEMA_VERSION = "1.0.0" as const;

export const SWIFTUI_INTENT_OPERATIONS = [
  "start", "submit", "confirm", "retry", "cancel", "resume", "delete",
] as const;

export const SWIFTUI_INTENT_TARGETS = [
  "planning", "goal_research", "diagnosis", "position", "result_clarification",
  "sop", "expedition", "action", "evidence", "problem_archive",
  "membership", "ui_recovery", "base", "honor", "companion",
] as const;

export const SWIFTUI_INTENT_PAYLOAD_FIELDS = [
  "action", "source", "identifier", "value", "secondaryValue", "encodedValue",
] as const;

export type SwiftUIIntentOperation = (typeof SWIFTUI_INTENT_OPERATIONS)[number];
export type SwiftUIIntentTarget = (typeof SWIFTUI_INTENT_TARGETS)[number];
export type SwiftUIIntentPayloadValue = string | number | boolean | null;

export type SwiftUIIntent = {
  schemaVersion: typeof SWIFTUI_INTENT_SCHEMA_VERSION;
  requestId: string;
  operation: SwiftUIIntentOperation;
  target: SwiftUIIntentTarget;
  actorReference: string;
  correlationId: string;
  subjectId: string | null;
  expectedVersion: number | null;
  humanConfirmed: boolean;
  payload: Record<string, SwiftUIIntentPayloadValue>;
};

export type SwiftUIIntentValidationResult =
  | { ok: true; value: SwiftUIIntent }
  | { ok: false; error: string };
