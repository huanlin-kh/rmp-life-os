import Ajv2020, { type ErrorObject } from "ajv/dist/2020";

import {
  PLANNING_SCHEMAS,
  PLANNING_SCHEMA_IDS,
  type PlanningSchemaName,
} from "./schema-registry";

export interface PlanningSchemaValidationResult {
  valid: boolean;
  errors: string[];
}

export function compilePlanningSchemas(): Ajv2020 {
  const ajv = new Ajv2020({ allErrors: true, strict: true });
  for (const schema of PLANNING_SCHEMAS) {
    ajv.addSchema(schema);
  }
  return ajv;
}

export function validatePlanningSchema(
  name: PlanningSchemaName,
  value: unknown,
): PlanningSchemaValidationResult {
  const ajv = compilePlanningSchemas();
  const validator = ajv.getSchema(PLANNING_SCHEMA_IDS[name]);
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
