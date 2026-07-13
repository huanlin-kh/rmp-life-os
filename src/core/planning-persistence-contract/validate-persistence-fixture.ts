import type { PlanningPersistenceErrorCode } from "../planning-persistence-knowledge-library";
import { validatePlanningPersistenceSchema } from "./validate-schema";
import type {
  PlanningCommitPlan,
  PlanningPersistenceFixture,
  PlanningPersistenceFixtureValidationResult,
  PlanningPersistenceIndex,
  PlanningPersistenceMetadata,
  PlanningPersistenceSafeContext,
  PlanningPersistenceWarning,
} from "./types";

const SHA256 = /^[0-9a-f]{64}$/;
const COMMIT_DIRECTORY = /^v\d{8}$/;
const ISO_DATE = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d{3})?Z$/;

export function validatePersistenceFixture(value: unknown): PlanningPersistenceFixtureValidationResult {
  const schema = validatePlanningPersistenceSchema("fixture", value);
  if (!schema.valid) return failure(classifySchemaFailure(value));

  const fixture = value as PlanningPersistenceFixture;
  const code = validateBusinessRules(fixture);
  return code ? failure(code) : { ok: true, codes: [] };
}

function failure(code: PlanningPersistenceErrorCode): PlanningPersistenceFixtureValidationResult {
  return { ok: false, codes: [code] };
}

function classifySchemaFailure(value: unknown): PlanningPersistenceErrorCode {
  if (containsUnsupportedFormat(value)) return "UNSUPPORTED_SCHEMA_VERSION";
  if (containsMalformedHash(value)) return "INTEGRITY_MISMATCH";
  if (containsUnsafePublicArtifact(value)) return "ENCODING_FAILED";
  return "AGGREGATE_INVALID";
}

function validateBusinessRules(fixture: PlanningPersistenceFixture): PlanningPersistenceErrorCode | null {
  const { documents, evidence } = fixture;
  if (containsUnsafePublicArtifact(documents)) return "ENCODING_FAILED";

  const goalIds = collectGoalIds(documents);
  if (goalIds.size > 1) return "AGGREGATE_INVALID";

  const metadataCandidates = [documents.metadata, documents.commitPlan?.metadata].filter(
    (metadata): metadata is PlanningPersistenceMetadata => metadata !== undefined,
  );
  for (const metadata of metadataCandidates) {
    const eventCode = validateEventRange(metadata, evidence.eventVersions);
    if (eventCode) return eventCode;
    if (!validVersionChain(metadata, evidence.storedVersion)) return "VERSION_CONFLICT";
  }

  if (documents.commitPlan) {
    const code = validateCommitPlan(documents.commitPlan);
    if (code) return code;
  }

  if (documents.index && !validIndex(documents.index)) return "AGGREGATE_INVALID";
  if (documents.loadResult) {
    const { loadResult } = documents;
    if (loadResult.source === "primary" && loadResult.recoveredFromVersion !== null) return "STORE_CORRUPTED";
    if (loadResult.source === "recovered") {
      if (loadResult.recoveredFromVersion === null || !hasRecoveryWarning(loadResult.warnings)) return "STORE_CORRUPTED";
      if (evidence.recoverySelectedVersion !== loadResult.recoveredFromVersion) return "STORE_CORRUPTED";
    }
  }
  if (evidence.createdEmptyReplacement) return "STORE_CORRUPTED";
  if (documents.recoveryResult) {
    if (evidence.recoverySelectedVersion !== documents.recoveryResult.restoredVersion) return "STORE_CORRUPTED";
    if (!documents.recoveryResult.quarantinedArtifactIds.every(isCanonicalRelativeIdentifier)) return "ENCODING_FAILED";
  }
  return null;
}

function validateEventRange(metadata: PlanningPersistenceMetadata, versions: number[]): PlanningPersistenceErrorCode | null {
  if (metadata.eventVersionStart < 1 || metadata.eventVersionEnd < 1 || metadata.eventVersionStart > metadata.eventVersionEnd || versions.length === 0) return "EVENT_SEQUENCE_INVALID";
  if (versions[0] !== metadata.eventVersionStart || versions.at(-1) !== metadata.eventVersionEnd) return "EVENT_SEQUENCE_INVALID";
  for (let index = 1; index < versions.length; index += 1) {
    if (versions[index] !== versions[index - 1] + 1) return "EVENT_SEQUENCE_INVALID";
  }
  if (metadata.eventVersionEnd !== metadata.aggregateVersion) return "EVENT_SEQUENCE_INVALID";
  return null;
}

function validVersionChain(metadata: PlanningPersistenceMetadata, storedVersion: number | null): boolean {
  if ((metadata.parentAggregateVersion === null) !== (metadata.parentCommitHash === null)) return false;
  if (storedVersion === null) return metadata.aggregateVersion === 1 && metadata.parentAggregateVersion === null;
  return metadata.parentAggregateVersion === storedVersion && metadata.aggregateVersion === storedVersion + 1;
}

function validateCommitPlan(plan: PlanningCommitPlan): PlanningPersistenceErrorCode | null {
  const { metadata, head, indexEntry, artifacts } = plan;
  if (plan.goalId !== metadata.goalId || plan.goalId !== head.goalId || plan.goalId !== indexEntry.goalId) return "AGGREGATE_INVALID";
  if (metadata.normalizedText !== indexEntry.normalizedText || metadata.goalStatus !== indexEntry.goalStatus || metadata.updatedAt !== indexEntry.updatedAt) return "AGGREGATE_INVALID";
  if (plan.targetAggregateVersion !== metadata.aggregateVersion || plan.targetAggregateVersion !== head.aggregateVersion || plan.targetAggregateVersion !== indexEntry.aggregateVersion) return "VERSION_CONFLICT";
  if (plan.parentAggregateVersion !== metadata.parentAggregateVersion || plan.parentCommitHash !== metadata.parentCommitHash) return "VERSION_CONFLICT";
  if (plan.aggregateHash !== metadata.aggregateHash || plan.eventDeltaHash !== metadata.eventDeltaHash || plan.eventVersionStart !== metadata.eventVersionStart || plan.eventVersionEnd !== metadata.eventVersionEnd) return "INTEGRITY_MISMATCH";
  if (head.commitHash !== metadata.commitHash || indexEntry.commitHash !== metadata.commitHash) return "INTEGRITY_MISMATCH";
  const directory = `v${plan.targetAggregateVersion.toString().padStart(8, "0")}`;
  if (head.commitDirectory !== directory || indexEntry.commitDirectory !== directory) return "VERSION_CONFLICT";
  const prefix = `commits/${directory}`;
  const expected = {
    commitDirectory: prefix, aggregate: `${prefix}/aggregate.json`, events: `${prefix}/events.jsonl`, metadata: `${prefix}/metadata.json`,
    primaryHead: "HEAD.json", backupHead: "HEAD.backup.json", index: "index.json", backupIndex: "index.backup.json",
  };
  for (const key of Object.keys(expected) as Array<keyof typeof expected>) if (artifacts[key] !== expected[key]) return "ENCODING_FAILED";
  return null;
}

function validIndex(index: PlanningPersistenceIndex): boolean {
  const seen = new Set<string>();
  for (let position = 0; position < index.entries.length; position += 1) {
    const entry = index.entries[position];
    if (seen.has(entry.goalId)) return false;
    seen.add(entry.goalId);
    if (position > 0) {
      const previous = index.entries[position - 1];
      const previousTime = parseISOInstant(previous.updatedAt);
      const entryTime = parseISOInstant(entry.updatedAt);
      if (previousTime === null || entryTime === null) return false;
      if (previousTime < entryTime || (previousTime === entryTime && previous.goalId > entry.goalId)) return false;
    }
  }
  return true;
}

function hasRecoveryWarning(warnings: PlanningPersistenceWarning[]): boolean {
  return warnings.some(({ code }) => code === "RECOVERED_FROM_BACKUP_HEAD" || code === "RECOVERED_FROM_HISTORICAL_COMMIT");
}

function collectGoalIds(documents: PlanningPersistenceFixture["documents"]): Set<string> {
  const ids = new Set<string>();
  const add = (value: unknown) => { if (typeof value === "string" && value.length > 0) ids.add(value); };
  add(documents.head?.goalId); add(documents.metadata?.goalId); add(documents.commitPlan?.goalId); add(documents.receipt?.goalId);
  add(documents.saveRequest?.aggregate.id); add(documents.saveRequest?.aggregate.goal.id);
  add(documents.loadResult?.aggregate.id); add(documents.loadResult?.aggregate.goal.id);
  add(documents.recoveryResult?.goalId); add(documents.error?.context?.goalId);
  return ids;
}

function containsUnsupportedFormat(value: unknown): boolean {
  if (Array.isArray(value)) return value.some(containsUnsupportedFormat);
  if (!isObject(value)) return false;
  if ("storageFormatVersion" in value && value.storageFormatVersion !== 1) return true;
  if ("schemaVersion" in value && typeof value.schemaVersion === "string" && value.schemaVersion !== "1.0.0") return true;
  return Object.values(value).some(containsUnsupportedFormat);
}

function containsMalformedHash(value: unknown): boolean {
  if (Array.isArray(value)) return value.some(containsMalformedHash);
  if (!isObject(value)) return false;
  for (const [key, nested] of Object.entries(value)) {
    if (key.toLowerCase().endsWith("hash") && nested !== null && (typeof nested !== "string" || !SHA256.test(nested))) return true;
    if (containsMalformedHash(nested)) return true;
  }
  return false;
}

function containsUnsafePublicArtifact(value: unknown): boolean {
  if (Array.isArray(value)) return value.some(containsUnsafePublicArtifact);
  if (!isObject(value)) return false;
  for (const [key, nested] of Object.entries(value)) {
    if ((key === "artifactId" || key === "commitDirectory" || key === "aggregate" || key === "events" || key === "metadata" || key === "primaryHead" || key === "backupHead" || key === "index" || key === "backupIndex") && typeof nested === "string" && !isCanonicalRelativeIdentifier(nested)) return true;
    if (["absolutePath", "underlyingError", "rawContents", "rawBytes", "message"].includes(key)) return true;
    if (containsUnsafePublicArtifact(nested)) return true;
  }
  return false;
}

function isCanonicalRelativeIdentifier(value: string): boolean {
  if (value.startsWith("/") || value.includes("\\") || value.includes("%") || value.split("/").some((part) => part === "" || part === "." || part === "..")) return false;
  if (value === "HEAD.json" || value === "HEAD.backup.json" || value === "index.json" || value === "index.backup.json") return true;
  if (COMMIT_DIRECTORY.test(value)) return true;
  return /^commits\/v\d{8}(?:\/(?:aggregate\.json|events\.jsonl|metadata\.json))?$/.test(value) || /^quarantine\/[A-Za-z0-9_~.-]+(?:\/[A-Za-z0-9_~.-]+)*$/.test(value);
}

function isObject(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === "object";
}

export function isPlanningPersistenceISODate(value: string): boolean {
  return parseISOInstant(value) !== null;
}

function parseISOInstant(value: string): number | null {
  if (!ISO_DATE.test(value)) return null;
  const instant = Date.parse(value);
  if (!Number.isFinite(instant)) return null;
  const normalized = value.includes(".") ? value : value.replace(/Z$/, ".000Z");
  return new Date(instant).toISOString() === normalized ? instant : null;
}
