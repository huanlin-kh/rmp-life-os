export const GROWTH_PATH_AI_REQUEST_ALLOWED_FIELDS = ["schemaVersion", "requestId", "generationId", "aggregateId", "expectedAggregateVersion", "requestFingerprint", "knowledgeVersion", "promptVersion", "outputSchemaVersion", "input"] as const;
export const GROWTH_PATH_AI_RESPONSE_ALLOWED_FIELDS = ["schemaVersion", "requestId", "generationId", "requestFingerprint", "responsibility", "candidate", "audit"] as const;
export const GROWTH_PATH_AI_PATCH_ALLOWED_FIELDS = ["candidate", "generationId", "requestFingerprint"] as const;
export const GROWTH_PATH_AI_FORBIDDEN_AUTHORITY_FIELDS = ["aggregateVersion", "events", "history", "route", "status", "activeStageId", "activeRoadmapVersionId", "command", "viewState", "quest", "milestone", "step", "todayAction", "m7"] as const;
