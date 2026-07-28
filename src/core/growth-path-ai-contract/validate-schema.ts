import Ajv2020, { type ErrorObject } from "ajv/dist/2020";
import { GROWTH_PATH_AI_SCHEMAS, GROWTH_PATH_AI_SCHEMA_IDS, type GrowthPathAISchemaName } from "./schema-registry";
import type { GrowthPathAIValidationResult } from "./types";

export function validateGrowthPathAISchema(name: GrowthPathAISchemaName, value: unknown): GrowthPathAIValidationResult {
  try {
    const ajv = new Ajv2020({ allErrors: true, strict: true });
    for (const schema of GROWTH_PATH_AI_SCHEMAS) if (!ajv.getSchema(schema.$id as string)) ajv.addSchema(schema);
    const validator = ajv.getSchema(GROWTH_PATH_AI_SCHEMA_IDS[name]);
    if (!validator) return { ok: false, errors: [`schema is not registered: ${name}`] };
    const valid = validator(value);
    return { ok: Boolean(valid), errors: valid ? [] : (validator.errors ?? []).map(formatError) };
  } catch {
    return { ok: false, errors: ["schema validation failed closed"] };
  }
}

function formatError(error: ErrorObject): string { return `${error.instancePath || "/"} ${error.message ?? "is invalid"}`; }
