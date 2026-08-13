export const APPLICATION_COMPOSITION_LIFECYCLE_SCHEMA_VERSION = "1.0.0" as const;

export const APPLICATION_COMPOSITION_LIFECYCLE_STATES = [
  "idle",
  "starting",
  "active",
  "suspended",
  "unavailable",
  "destroyed",
] as const;

export const APPLICATION_COMPOSITION_RECOVERY_STATUSES = [
  "not_started",
  "in_progress",
  "succeeded",
  "failed",
  "cancelled",
] as const;

export type ApplicationCompositionLifecycleState =
  (typeof APPLICATION_COMPOSITION_LIFECYCLE_STATES)[number];
export type ApplicationCompositionRecoveryStatus =
  (typeof APPLICATION_COMPOSITION_RECOVERY_STATUSES)[number];

export type ApplicationCompositionLifecycleSnapshot = {
  schemaVersion: typeof APPLICATION_COMPOSITION_LIFECYCLE_SCHEMA_VERSION;
  lifecycleId: string;
  generation: number;
  state: ApplicationCompositionLifecycleState;
  recoveryStatus: ApplicationCompositionRecoveryStatus;
  contextAvailable: boolean;
  failureReason: string | null;
};

export type ApplicationCompositionLifecycleValidationResult =
  | { ok: true; value: ApplicationCompositionLifecycleSnapshot }
  | { ok: false; error: string };
