import type { AnySchemaObject } from "ajv";

import commandSchema from "./schemas/planning-mock-flow-command.schema.json";
import scenarioSchema from "./schemas/planning-mock-scenario.schema.json";
import viewStateSchema from "./schemas/planning-mock-flow-view-state.schema.json";

export const PLANNING_MOCK_FLOW_SCHEMA_NAMES = [
  "command",
  "view-state",
  "scenario",
] as const;

export type PlanningMockFlowSchemaName = (typeof PLANNING_MOCK_FLOW_SCHEMA_NAMES)[number];

export const PLANNING_MOCK_FLOW_SCHEMAS = [
  commandSchema,
  viewStateSchema,
  scenarioSchema,
] as AnySchemaObject[];

export const PLANNING_MOCK_FLOW_SCHEMA_IDS: Record<PlanningMockFlowSchemaName, string> = {
  command: commandSchema.$id,
  "view-state": viewStateSchema.$id,
  scenario: scenarioSchema.$id,
};
