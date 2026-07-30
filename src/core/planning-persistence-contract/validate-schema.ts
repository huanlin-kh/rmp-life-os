import Ajv2020, { type ErrorObject } from "ajv/dist/2020";
import { PLANNING_PERSISTENCE_SCHEMAS, PLANNING_PERSISTENCE_SCHEMA_IDS, type PlanningPersistenceSchemaName } from "./schema-registry";

export function compilePlanningPersistenceSchemas(): Ajv2020 {
  const ajv = new Ajv2020({ allErrors: true, strict: true, strictRequired: false, validateFormats: true });
  ajv.addFormat("date-time", { type: "string", validate: isISODate });
  for (const schema of PLANNING_PERSISTENCE_SCHEMAS) ajv.addSchema(schema);
  return ajv;
}

export function validatePlanningPersistenceSchema(name: PlanningPersistenceSchemaName, value: unknown): { valid: boolean; errors: string[] } {
  const validator = compilePlanningPersistenceSchemas().getSchema(PLANNING_PERSISTENCE_SCHEMA_IDS[name]);
  if (!validator) return { valid: false, errors: [`schema is not registered: ${name}`] };
  const valid = validator(value);
  return { valid: Boolean(valid), errors: valid ? [] : (validator.errors ?? []).map(formatError) };
}

function formatError(error: ErrorObject): string {
  return `${error.instancePath || "/"} ${error.message ?? "is invalid"}`;
}

function isISODate(value: string): boolean {
  if (!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{3})?Z$/.test(value)) return false;
  const instant = Date.parse(value);
  if (!Number.isFinite(instant)) return false;
  const normalized = value.includes(".") ? value : value.replace(/Z$/, ".000Z");
  return new Date(instant).toISOString() === normalized;
}
