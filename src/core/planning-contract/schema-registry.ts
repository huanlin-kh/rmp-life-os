import type { AnySchemaObject } from "ajv";

import commonSchema from "./schemas/common.schema.json";
import goalAnalysisCandidateSchema from "./schemas/goal-analysis-candidate.schema.json";
import milestoneCandidateSchema from "./schemas/milestone-candidate.schema.json";
import planningAggregateSchema from "./schemas/planning-aggregate.schema.json";
import planningCommandSchema from "./schemas/planning-command.schema.json";
import planningEventSchema from "./schemas/planning-event.schema.json";
import planningViewStateSchema from "./schemas/planning-view-state.schema.json";
import positioningCandidateSchema from "./schemas/positioning-candidate.schema.json";
import questCandidateSchema from "./schemas/quest-candidate.schema.json";
import stepCandidateSchema from "./schemas/step-candidate.schema.json";

export const PLANNING_SCHEMA_NAMES = [
  "common",
  "planning-aggregate",
  "planning-command",
  "planning-event",
  "planning-view-state",
  "goal-analysis-candidate",
  "positioning-candidate",
  "quest-candidate",
  "milestone-candidate",
  "step-candidate",
] as const;

export type PlanningSchemaName = (typeof PLANNING_SCHEMA_NAMES)[number];

export const PLANNING_SCHEMAS = [
  commonSchema,
  planningAggregateSchema,
  planningCommandSchema,
  planningEventSchema,
  planningViewStateSchema,
  goalAnalysisCandidateSchema,
  positioningCandidateSchema,
  questCandidateSchema,
  milestoneCandidateSchema,
  stepCandidateSchema,
] as AnySchemaObject[];

export const PLANNING_SCHEMA_IDS: Record<PlanningSchemaName, string> = {
  common: commonSchema.$id,
  "planning-aggregate": planningAggregateSchema.$id,
  "planning-command": planningCommandSchema.$id,
  "planning-event": planningEventSchema.$id,
  "planning-view-state": planningViewStateSchema.$id,
  "goal-analysis-candidate": goalAnalysisCandidateSchema.$id,
  "positioning-candidate": positioningCandidateSchema.$id,
  "quest-candidate": questCandidateSchema.$id,
  "milestone-candidate": milestoneCandidateSchema.$id,
  "step-candidate": stepCandidateSchema.$id,
};
