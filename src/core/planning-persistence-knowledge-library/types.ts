export type PlanningPersistenceErrorCode =
  | "GOAL_NOT_FOUND"
  | "VERSION_CONFLICT"
  | "AGGREGATE_INVALID"
  | "EVENT_SEQUENCE_INVALID"
  | "UNSUPPORTED_SCHEMA_VERSION"
  | "ENCODING_FAILED"
  | "INTEGRITY_MISMATCH"
  | "FILE_PROTECTION_FAILED"
  | "IO_OPERATION_FAILED"
  | "STORE_CORRUPTED";

export type PlanningPersistenceWarningCode =
  | "RECOVERED_FROM_BACKUP_HEAD"
  | "RECOVERED_FROM_HISTORICAL_COMMIT"
  | "CORRUPT_ARTIFACT_QUARANTINED"
  | "INDEX_REBUILT"
  | "INDEX_UPDATE_DEFERRED";

export type PlanningPersistenceHelperErrorCode =
  | "COMMIT_VERSION_OUT_OF_RANGE"
  | "INVALID_GOAL_PATH_COMPONENT"
  | "GOAL_PATH_COMPONENT_TOO_LONG";

export type PlanningPersistenceRecoverySource =
  | "primary_head"
  | "backup_head"
  | "descending_commits";

export interface PlanningPersistenceKnowledgeLibrary {
  readonly storageFormatVersion: number;
  readonly rootComponents: readonly string[];
  readonly maxGoalPathComponentBytes: number;
  readonly layout: {
    readonly directories: {
      readonly goals: string;
      readonly commits: string;
      readonly staging: string;
      readonly quarantine: string;
    };
    readonly filenames: {
      readonly index: string;
      readonly indexBackup: string;
      readonly head: string;
      readonly headBackup: string;
      readonly aggregate: string;
      readonly events: string;
      readonly metadata: string;
    };
  };
  readonly commitDirectory: {
    readonly prefix: string;
    readonly width: number;
    readonly minVersion: number;
    readonly maxVersion: number;
  };
  readonly goalPathEncoding: {
    readonly kind: string;
    readonly safeAsciiCharacters: string;
    readonly dotIsSafe: boolean;
    readonly uppercaseHex: boolean;
    readonly canonicalRequired: boolean;
  };
  readonly integrity: {
    readonly algorithm: string;
    readonly hashesPersistedBytes: boolean;
  };
  readonly fileProtection: {
    readonly ios: string;
    readonly appliesToAllArtifacts: boolean;
  };
  readonly byteLimits: {
    readonly aggregate: number;
    readonly event: number;
  };
  readonly versioning: {
    readonly targetVersionIncrement: number;
    readonly eventVersionsContiguous: boolean;
    readonly eventsEndAtTargetVersion: boolean;
  };
  readonly recovery: {
    readonly order: readonly PlanningPersistenceRecoverySource[];
    readonly quarantineCorruptArtifacts: boolean;
    readonly deleteQuarantinedArtifacts: boolean;
    readonly indexRebuildable: boolean;
    readonly silentResetAllowed: boolean;
  };
  readonly errorCodes: readonly PlanningPersistenceErrorCode[];
  readonly warningCodes: readonly PlanningPersistenceWarningCode[];
  readonly prohibitedImplementations: readonly string[];
}

export interface PlanningPersistenceKnowledgeLibraryValidation {
  readonly ok: boolean;
  readonly errors: readonly string[];
}
