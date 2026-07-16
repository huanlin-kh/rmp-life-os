import type { AIGenerationResponsibility } from "./types";

export const PERSISTED_ENTITY_FIELDS = [
  "id",
  "schemaVersion",
  "entityVersion",
  "createdAt",
  "updatedAt",
] as const;

export const PLANNING_PATCH_PERMISSIONS: Record<
  AIGenerationResponsibility,
  readonly string[]
> = {
  goal_analysis: ["candidate", "generationId", "requestFingerprint"],
  positioning: ["candidate", "generationId", "requestFingerprint"],
  current_quest: ["candidate", "generationId", "requestFingerprint"],
  milestones: ["candidate", "generationId", "requestFingerprint"],
  steps: ["candidate", "generationId", "requestFingerprint"],
};
