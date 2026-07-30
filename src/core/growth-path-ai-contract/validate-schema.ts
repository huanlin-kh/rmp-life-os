import Ajv2020, { type ErrorObject } from "ajv/dist/2020";
import { GROWTH_PATH_AI_PATCH_ALLOWED_FIELDS, GROWTH_PATH_AI_REQUEST_ALLOWED_FIELDS, GROWTH_PATH_AI_RESPONSE_ALLOWED_FIELDS } from "./permissions";
import { GROWTH_PATH_AI_SCHEMAS, GROWTH_PATH_AI_SCHEMA_IDS, type GrowthPathAISchemaName } from "./schema-registry";
import type { GrowthPathAIValidationResult } from "./types";

export function validateGrowthPathAISchema(name: GrowthPathAISchemaName, value: unknown): GrowthPathAIValidationResult {
  return validateGrowthPathAISchemaSnapshot(name, value).result;
}

export function validateGrowthPathAISchemaSnapshot(
  name: GrowthPathAISchemaName,
  value: unknown,
): { readonly result: GrowthPathAIValidationResult; readonly snapshot?: unknown } {
  try {
    const snapshot = canonicalSnapshot(value);
    if (snapshot === undefined) return { result: { ok: false, errors: ["schema validation requires canonical JSON data"] } };
    const ajv = new Ajv2020({ allErrors: true, strict: true, ownProperties: true });
    for (const schema of GROWTH_PATH_AI_SCHEMAS) if (!ajv.getSchema(schema.$id as string)) ajv.addSchema(schema);
    const validator = ajv.getSchema(GROWTH_PATH_AI_SCHEMA_IDS[name]);
    if (!validator) return { result: { ok: false, errors: [`schema is not registered: ${name}`] }, snapshot };
    const valid = validator(snapshot);
    const textErrors = collectBlankText(snapshot);
    const errors = [...(valid ? [] : (validator.errors ?? []).map(formatError)), ...textErrors, ...exactEnvelopeErrors(name, snapshot)];
    return { result: validationResult(errors), snapshot };
  } catch {
    return { result: { ok: false, errors: ["schema validation failed closed"] } };
  }
}

function formatError(error: ErrorObject): string { return `${error.instancePath || "/"} ${error.message ?? "is invalid"}`; }

export function freezeCanonicalSnapshot<T>(value: T): T {
  if (value && typeof value === "object" && !Object.isFrozen(value)) {
    for (const key of Reflect.ownKeys(value)) freezeCanonicalSnapshot((value as Record<PropertyKey, unknown>)[key]);
    Object.freeze(value);
  }
  return value;
}

function canonicalSnapshot(value: unknown): unknown | undefined {
  if (value === null || typeof value === "string" || typeof value === "boolean") return value;
  if (typeof value === "number") return Number.isFinite(value) ? value : undefined;
  if (typeof value !== "object") return undefined;
  if (Array.isArray(value)) {
    if (Object.getPrototypeOf(value) !== Array.prototype) return undefined;
    const keys = Reflect.ownKeys(value);
    if (keys.length !== value.length + 1 || !keys.includes("length")) return undefined;
    const copy: unknown[] = [];
    for (let index = 0; index < value.length; index += 1) {
      const key = String(index);
      if (!keys.includes(key)) return undefined;
      const descriptor = Object.getOwnPropertyDescriptor(value, key);
      if (!descriptor || !descriptor.enumerable || !("value" in descriptor)) return undefined;
      const child = canonicalSnapshot(descriptor.value);
      if (child === undefined) return undefined;
      copy.push(child);
    }
    return copy;
  }
  if (Object.getPrototypeOf(value) !== Object.prototype) return undefined;
  const copy = Object.create(null) as Record<string, unknown>;
  for (const key of Reflect.ownKeys(value)) {
    if (typeof key !== "string") return undefined;
    const descriptor = Object.getOwnPropertyDescriptor(value, key);
    if (!descriptor || !descriptor.enumerable || !("value" in descriptor)) return undefined;
    const child = canonicalSnapshot(descriptor.value);
    if (child === undefined) return undefined;
    Object.defineProperty(copy, key, { value: child, enumerable: true, writable: true, configurable: true });
  }
  return copy;
}

function collectBlankText(value: unknown, path = ""): string[] {
  if (typeof value === "string") {
    if (path === "/input/optionalContext" || path === "/audit/rawResponse") return [];
    return /[^\s\p{Default_Ignorable_Code_Point}\u3164\uFFA0]/u.test(value) ? [] : [`${path || "/"} must contain non-blank text`];
  }
  if (Array.isArray(value)) return value.flatMap((item, index) => collectBlankText(item, `${path}/${index}`));
  if (value && typeof value === "object") return Object.entries(value).flatMap(([key, item]) => collectBlankText(item, `${path}/${key}`));
  return [];
}

function exactEnvelopeErrors(name: GrowthPathAISchemaName, snapshot: unknown): string[] {
  if (!snapshot || typeof snapshot !== "object" || Array.isArray(snapshot)) return [];
  const allowed: readonly string[] = name === "request" ? GROWTH_PATH_AI_REQUEST_ALLOWED_FIELDS : name === "response" ? GROWTH_PATH_AI_RESPONSE_ALLOWED_FIELDS : GROWTH_PATH_AI_PATCH_ALLOWED_FIELDS;
  return Object.keys(snapshot).filter((key) => !allowed.includes(key)).map((key) => `${name} contains forbidden field: ${key}`);
}

function validationResult(errors: readonly string[]): GrowthPathAIValidationResult {
  return errors.length === 0 ? { ok: true, errors: [] } : failure(errors);
}

function failure(errors: readonly string[]): GrowthPathAIValidationResult { return { ok: false, errors: errors.length > 0 ? [errors[0], ...errors.slice(1)] : ["validation failed closed"] }; }
