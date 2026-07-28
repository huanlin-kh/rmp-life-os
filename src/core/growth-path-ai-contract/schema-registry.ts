import type { AnySchemaObject } from "ajv";
import { PLANNING_SCHEMAS } from "../planning-contract/schema-registry";
import patchSchema from "./schemas/growth-path-ai-patch.schema.json";
import requestSchema from "./schemas/growth-path-ai-request.schema.json";
import responseSchema from "./schemas/growth-path-ai-response.schema.json";

export const GROWTH_PATH_AI_SCHEMA_NAMES = ["request", "response", "patch"] as const;
export type GrowthPathAISchemaName = (typeof GROWTH_PATH_AI_SCHEMA_NAMES)[number];
export const GROWTH_PATH_AI_SCHEMAS = deepFreeze(
  JSON.parse(JSON.stringify([...PLANNING_SCHEMAS, requestSchema, responseSchema, patchSchema])),
) as AnySchemaObject[];
export const GROWTH_PATH_AI_SCHEMA_IDS = deepFreeze({ request: requestSchema.$id, response: responseSchema.$id, patch: patchSchema.$id }) as Record<GrowthPathAISchemaName, string>;

function deepFreeze<T>(value: T): T {
  if (value && typeof value === "object" && !Object.isFrozen(value)) {
    for (const key of Reflect.ownKeys(value)) deepFreeze((value as Record<PropertyKey, unknown>)[key]);
    Object.freeze(value);
  }
  return value;
}
