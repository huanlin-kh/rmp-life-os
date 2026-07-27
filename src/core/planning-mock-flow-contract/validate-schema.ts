import Ajv2020, { type ErrorObject } from "ajv/dist/2020";

import {
  PLANNING_MOCK_FLOW_SCHEMAS,
  PLANNING_MOCK_FLOW_SCHEMA_IDS,
  type PlanningMockFlowSchemaName,
} from "./schema-registry";

export interface PlanningMockSchemaValidationResult {
  readonly valid: boolean;
  readonly errors: readonly string[];
}

export function compilePlanningMockFlowSchemas(): Ajv2020 {
  const ajv = new Ajv2020({ allErrors: true, strict: true });
  for (const schema of PLANNING_MOCK_FLOW_SCHEMAS) {
    ajv.addSchema(schema);
  }
  return ajv;
}

export function validatePlanningMockFlowSchema(
  name: PlanningMockFlowSchemaName,
  value: unknown,
): PlanningMockSchemaValidationResult {
  const validator = compilePlanningMockFlowSchemas().getSchema(
    PLANNING_MOCK_FLOW_SCHEMA_IDS[name],
  );
  if (!validator) {
    return { valid: false, errors: [`schema is not registered: ${name}`] };
  }

  const valid = validator(value);
  return {
    valid: Boolean(valid),
    errors: valid ? [] : formatErrors(validator.errors ?? []),
  };
}

function formatErrors(errors: ErrorObject[]): string[] {
  return errors.map((error) => `${error.instancePath || "/"} ${error.message ?? "is invalid"}`);
}
