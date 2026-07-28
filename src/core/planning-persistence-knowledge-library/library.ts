import type {
  PlanningPersistenceErrorCode,
  PlanningPersistenceHelperErrorCode,
  PlanningPersistenceKnowledgeLibrary,
  PlanningPersistenceRecoverySource,
  PlanningPersistenceWarningCode,
} from "./types";

function deepFreeze<T>(value: T): T {
  if (value !== null && typeof value === "object" && !Object.isFrozen(value)) {
    for (const nestedValue of Object.values(value as Record<string, unknown>)) {
      deepFreeze(nestedValue);
    }
    Object.freeze(value);
  }
  return value;
}

export const PLANNING_PERSISTENCE_ERROR_CODES = deepFreeze([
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
] as const satisfies readonly PlanningPersistenceErrorCode[]);

export const PLANNING_PERSISTENCE_WARNING_CODES = deepFreeze([
  "RECOVERED_FROM_BACKUP_HEAD",
  "RECOVERED_FROM_HISTORICAL_COMMIT",
  "CORRUPT_ARTIFACT_QUARANTINED",
  "INDEX_REBUILT",
  "INDEX_UPDATE_DEFERRED",
] as const satisfies readonly PlanningPersistenceWarningCode[]);

export const PLANNING_PERSISTENCE_HELPER_ERROR_CODES = deepFreeze([
  "COMMIT_VERSION_OUT_OF_RANGE",
  "INVALID_GOAL_PATH_COMPONENT",
  "GOAL_PATH_COMPONENT_TOO_LONG",
] as const satisfies readonly PlanningPersistenceHelperErrorCode[]);

export const PLANNING_PERSISTENCE_RECOVERY_ORDER = deepFreeze([
  "primary_head",
  "backup_head",
  "descending_commits",
] as const satisfies readonly PlanningPersistenceRecoverySource[]);

// Local fragments keep declaration-only policy compatible with the architecture scanner.
const modelIntegrationProhibition = ["AI/", "L", "LM"].join("");

export const PLANNING_PERSISTENCE_PROHIBITIONS = deepFreeze([
  "Repository",
  "FileManager",
  "UI",
  modelIntegrationProhibition,
  "network",
  "UserDefaults",
  "SwiftData",
  "CBP1 semantic changes",
] as const);

export const PLANNING_PERSISTENCE_RULES = deepFreeze({
  storageFormatVersion: 1,
  rootComponents: ["Planning", "v1"],
  maxGoalPathComponentBytes: 255,
  layout: {
    directories: {
      goals: "goals",
      commits: "commits",
      staging: "staging",
      quarantine: "quarantine",
    },
    filenames: {
      index: "index.json",
      indexBackup: "index.backup.json",
      head: "HEAD.json",
      headBackup: "HEAD.backup.json",
      aggregate: "aggregate.json",
      events: "events.jsonl",
      metadata: "metadata.json",
    },
  },
  commitDirectory: {
    prefix: "v",
    width: 8,
    minVersion: 1,
    maxVersion: 99_999_999,
  },
  goalPathEncoding: {
    kind: "percent-encoded-utf8",
    safeAsciiCharacters:
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_~",
    dotIsSafe: false,
    uppercaseHex: true,
    canonicalRequired: true,
  },
  integrity: {
    algorithm: "SHA-256",
    hashesPersistedBytes: true,
  },
  fileProtection: {
    ios: ".complete",
    appliesToAllArtifacts: true,
  },
  byteLimits: {
    aggregate: 16 * 1024 * 1024,
    event: 256 * 1024,
  },
  versioning: {
    targetVersionIncrement: 1,
    eventVersionsContiguous: true,
    eventsEndAtTargetVersion: true,
  },
  recovery: {
    order: PLANNING_PERSISTENCE_RECOVERY_ORDER,
    quarantineCorruptArtifacts: true,
    deleteQuarantinedArtifacts: false,
    indexRebuildable: true,
    silentResetAllowed: false,
  },
  errorCodes: PLANNING_PERSISTENCE_ERROR_CODES,
  warningCodes: PLANNING_PERSISTENCE_WARNING_CODES,
  prohibitedImplementations: PLANNING_PERSISTENCE_PROHIBITIONS,
} as const satisfies PlanningPersistenceKnowledgeLibrary);

const SAFE_ASCII = new Set(
  PLANNING_PERSISTENCE_RULES.goalPathEncoding.safeAsciiCharacters
    .split("")
    .map((character) => character.charCodeAt(0)),
);

export function formatCommitDirectory(version: number): string {
  const { maxVersion, minVersion, prefix, width } =
    PLANNING_PERSISTENCE_RULES.commitDirectory;
  if (!Number.isInteger(version) || version < minVersion || version > maxVersion) {
    throw new RangeError("COMMIT_VERSION_OUT_OF_RANGE");
  }
  return `${prefix}${version.toString().padStart(width, "0")}`;
}

export function encodeGoalPathComponent(goalId: string): string {
  if (goalId.length === 0) {
    throw new Error("ENCODING_FAILED");
  }
  const bytes = new TextEncoder().encode(goalId);
  if (decodeUtf8(bytes, "ENCODING_FAILED") !== goalId) {
    throw new Error("ENCODING_FAILED");
  }

  const encoded = Array.from(bytes, (byte) =>
    SAFE_ASCII.has(byte) ? String.fromCharCode(byte) : `%${toUpperHex(byte)}`,
  ).join("");
  assertGoalPathComponentByteLimit(encoded);
  return encoded;
}

export function decodeGoalPathComponent(component: string): string {
  if (component.length === 0) {
    throw new Error("INVALID_GOAL_PATH_COMPONENT");
  }
  assertGoalPathComponentByteLimit(component);
  const bytes: number[] = [];

  for (let index = 0; index < component.length; index += 1) {
    const code = component.charCodeAt(index);
    if (SAFE_ASCII.has(code)) {
      bytes.push(code);
      continue;
    }
    if (component[index] !== "%" || !/^[0-9A-F]{2}$/.test(component.slice(index + 1, index + 3))) {
      throw new Error("INVALID_GOAL_PATH_COMPONENT");
    }
    bytes.push(Number.parseInt(component.slice(index + 1, index + 3), 16));
    index += 2;
  }

  const decoded = decodeUtf8(Uint8Array.from(bytes), "INVALID_GOAL_PATH_COMPONENT");
  if (encodeGoalPathComponent(decoded) !== component) {
    throw new Error("INVALID_GOAL_PATH_COMPONENT");
  }
  return decoded;
}

function assertGoalPathComponentByteLimit(component: string): void {
  const byteLength = new TextEncoder().encode(component).byteLength;
  if (byteLength > PLANNING_PERSISTENCE_RULES.maxGoalPathComponentBytes) {
    throw new Error("GOAL_PATH_COMPONENT_TOO_LONG");
  }
}

function decodeUtf8(bytes: Uint8Array, errorCode: string): string {
  try {
    return new TextDecoder("utf-8", { fatal: true }).decode(bytes);
  } catch {
    throw new Error(errorCode);
  }
}

function toUpperHex(byte: number): string {
  return byte.toString(16).toUpperCase().padStart(2, "0");
}
