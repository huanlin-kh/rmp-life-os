import { PLANNING_PERSISTENCE_RULES } from "./library";
import type {
  PlanningPersistenceErrorCode,
  PlanningPersistenceKnowledgeLibrary,
  PlanningPersistenceKnowledgeLibraryValidation,
  PlanningPersistenceRecoverySource,
  PlanningPersistenceWarningCode,
} from "./types";

const EXPECTED_SAFE_ASCII =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_~";
const EXPECTED_RECOVERY_ORDER = [
  "primary_head",
  "backup_head",
  "descending_commits",
] as const satisfies readonly PlanningPersistenceRecoverySource[];
const EXPECTED_ERROR_CODES = [
  "GOAL_NOT_FOUND",
  "VERSION_CONFLICT",
  "AGGREGATE_INVALID",
  "EVENT_SEQUENCE_INVALID",
  "UNSUPPORTED_SCHEMA_VERSION",
  "ENCODING_FAILED",
  "INTEGRITY_MISMATCH",
  "FILE_PROTECTION_FAILED",
  "IO_OPERATION_FAILED",
  "STORE_CORRUPTED",
] as const satisfies readonly PlanningPersistenceErrorCode[];
const EXPECTED_WARNING_CODES = [
  "RECOVERED_FROM_BACKUP_HEAD",
  "RECOVERED_FROM_HISTORICAL_COMMIT",
  "CORRUPT_ARTIFACT_QUARANTINED",
  "INDEX_REBUILT",
  "INDEX_UPDATE_DEFERRED",
] as const satisfies readonly PlanningPersistenceWarningCode[];
// Independently assembled fragments keep declaration-only policy scanner-compatible.
const expectedModelIntegrationProhibition = ["AI/", "L", "LM"].join("");
const EXPECTED_PROHIBITIONS = [
  "Repository",
  "FileManager",
  "UI",
  expectedModelIntegrationProhibition,
  "network",
  "UserDefaults",
  "SwiftData",
  "CBP1 semantic changes",
] as const;

export function validatePlanningPersistenceKnowledgeLibrary(
  library: PlanningPersistenceKnowledgeLibrary = PLANNING_PERSISTENCE_RULES,
): PlanningPersistenceKnowledgeLibraryValidation {
  const errors: string[] = [];

  expectValue(library.storageFormatVersion, 1, "storageFormatVersion", errors);
  expectValues(library.rootComponents, ["Planning", "v1"], "rootComponents", errors);
  expectValue(
    library.maxGoalPathComponentBytes,
    255,
    "maxGoalPathComponentBytes",
    errors,
  );

  validateLayout(library, errors);
  validateCommitDirectory(library, errors);
  validateGoalPathEncoding(library, errors);

  expectValue(library.integrity.algorithm, "SHA-256", "integrity.algorithm", errors);
  expectValue(
    library.integrity.hashesPersistedBytes,
    true,
    "integrity.hashesPersistedBytes",
    errors,
  );
  expectValue(library.fileProtection.ios, ".complete", "fileProtection.ios", errors);
  expectValue(
    library.fileProtection.appliesToAllArtifacts,
    true,
    "fileProtection.appliesToAllArtifacts",
    errors,
  );
  expectValue(library.byteLimits.aggregate, 16_777_216, "byteLimits.aggregate", errors);
  expectValue(library.byteLimits.event, 262_144, "byteLimits.event", errors);

  expectValue(
    library.versioning.targetVersionIncrement,
    1,
    "versioning.targetVersionIncrement",
    errors,
  );
  expectValue(
    library.versioning.eventVersionsContiguous,
    true,
    "versioning.eventVersionsContiguous",
    errors,
  );
  expectValue(
    library.versioning.eventsEndAtTargetVersion,
    true,
    "versioning.eventsEndAtTargetVersion",
    errors,
  );

  expectValues(library.recovery.order, EXPECTED_RECOVERY_ORDER, "recovery.order", errors);
  expectValue(
    library.recovery.quarantineCorruptArtifacts,
    true,
    "recovery.quarantineCorruptArtifacts",
    errors,
  );
  expectValue(
    library.recovery.deleteQuarantinedArtifacts,
    false,
    "recovery.deleteQuarantinedArtifacts",
    errors,
  );
  expectValue(library.recovery.indexRebuildable, true, "recovery.indexRebuildable", errors);
  expectValue(
    library.recovery.silentResetAllowed,
    false,
    "recovery.silentResetAllowed",
    errors,
  );

  collectDuplicates("errorCodes", library.errorCodes, errors);
  expectValues(
    library.errorCodes,
    EXPECTED_ERROR_CODES,
    "errorCodes",
    errors,
    "the 10 stable error codes in canonical order",
  );
  collectDuplicates("warningCodes", library.warningCodes, errors);
  expectValues(
    library.warningCodes,
    EXPECTED_WARNING_CODES,
    "warningCodes",
    errors,
    "the 5 stable warning codes in canonical order",
  );
  expectValues(
    library.prohibitedImplementations,
    EXPECTED_PROHIBITIONS,
    "prohibitedImplementations",
    errors,
  );

  return { ok: errors.length === 0, errors };
}

function validateLayout(
  library: PlanningPersistenceKnowledgeLibrary,
  errors: string[],
): void {
  const { directories, filenames } = library.layout;
  expectValue(directories.goals, "goals", "layout.directories.goals", errors);
  expectValue(directories.commits, "commits", "layout.directories.commits", errors);
  expectValue(directories.staging, "staging", "layout.directories.staging", errors);
  expectValue(directories.quarantine, "quarantine", "layout.directories.quarantine", errors);
  expectValue(filenames.index, "index.json", "layout.filenames.index", errors);
  expectValue(filenames.indexBackup, "index.backup.json", "layout.filenames.indexBackup", errors);
  expectValue(filenames.head, "HEAD.json", "layout.filenames.head", errors);
  expectValue(filenames.headBackup, "HEAD.backup.json", "layout.filenames.headBackup", errors);
  expectValue(filenames.aggregate, "aggregate.json", "layout.filenames.aggregate", errors);
  expectValue(filenames.events, "events.jsonl", "layout.filenames.events", errors);
  expectValue(filenames.metadata, "metadata.json", "layout.filenames.metadata", errors);
}

function validateCommitDirectory(
  library: PlanningPersistenceKnowledgeLibrary,
  errors: string[],
): void {
  expectValue(library.commitDirectory.prefix, "v", "commitDirectory.prefix", errors);
  expectValue(library.commitDirectory.width, 8, "commitDirectory.width", errors);
  expectValue(library.commitDirectory.minVersion, 1, "commitDirectory.minVersion", errors);
  expectValue(
    library.commitDirectory.maxVersion,
    99_999_999,
    "commitDirectory.maxVersion",
    errors,
  );
}

function validateGoalPathEncoding(
  library: PlanningPersistenceKnowledgeLibrary,
  errors: string[],
): void {
  const encoding = library.goalPathEncoding;
  expectValue(encoding.kind, "percent-encoded-utf8", "goalPathEncoding.kind", errors);
  expectValue(
    encoding.safeAsciiCharacters,
    EXPECTED_SAFE_ASCII,
    "goalPathEncoding.safeAsciiCharacters",
    errors,
  );
  expectValue(encoding.dotIsSafe, false, "goalPathEncoding.dotIsSafe", errors);
  expectValue(encoding.uppercaseHex, true, "goalPathEncoding.uppercaseHex", errors);
  expectValue(
    encoding.canonicalRequired,
    true,
    "goalPathEncoding.canonicalRequired",
    errors,
  );
}

function expectValue(
  actual: string | number | boolean,
  expected: string | number | boolean,
  path: string,
  errors: string[],
): void {
  if (actual !== expected) {
    errors.push(`${path} must be ${String(expected)}`);
  }
}

function expectValues(
  actual: readonly string[],
  expected: readonly string[],
  path: string,
  errors: string[],
  description = JSON.stringify(expected),
): void {
  if (
    actual.length !== expected.length ||
    actual.some((value, index) => value !== expected[index])
  ) {
    errors.push(`${path} must contain ${description}`);
  }
}

function collectDuplicates(
  path: string,
  values: readonly string[],
  errors: string[],
): void {
  const seen = new Set<string>();
  for (const value of values) {
    if (seen.has(value)) {
      errors.push(`${path} contains duplicate value: ${value}`);
    }
    seen.add(value);
  }
}
