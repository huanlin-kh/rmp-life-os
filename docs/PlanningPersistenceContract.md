# Planning Persistence Contract

Status: READY

Milestone: CBP2 — Planning Local Persistence

MDS position: Step 2 — Contract

## 1. Boundary

This Contract defines serializable persistence boundary values, shared fixture validation, and the Swift Repository protocol. It consumes the frozen CBP1 `PlanningAggregate` / `PlanningContractAggregate` and `GoalStatus` / `PlanningGoalStatus` without changing or duplicating their semantics. It contains no Engine, Repository implementation, encoding implementation, filesystem I/O, state transition, UI, AI, or network behavior.

All public artifact values are canonical relative identifiers. Public values never expose absolute paths, URLs, persisted raw contents, raw bytes, transaction or staging identifiers, or underlying system errors.

Public artifact identifiers are relative to the per-Goal root and every segment forbids `%`. Percent encoding belongs only to the Repository's internal Goal-directory component; quarantine and other public artifact identifiers never expose that component or accept percent-encoded traversal/separator spellings.

## 2. Stored descriptors

`PlanningPersistenceHead` fields:

- `storageFormatVersion`: exactly `1`.
- `goalId`: non-empty Goal identifier.
- `aggregateVersion`: integer at least `1`.
- `commitDirectory`: `v########`.
- `commitHash`: lowercase 64-character SHA-256.

`PlanningPersistenceMetadata` fields:

- `storageFormatVersion`: exactly `1`.
- `schemaVersion`: supported frozen Planning schema version.
- `goalId`, `aggregateVersion`: identity and committed version.
- `parentAggregateVersion`, `parentCommitHash`: both null for version 1; otherwise the immediately preceding version and its lowercase SHA-256.
- `aggregateHash`, `eventDeltaHash`, `commitHash`: lowercase SHA-256 values.
- `eventVersionStart`, `eventVersionEnd`: inclusive contiguous Event delta range ending at `aggregateVersion`.
- `normalizedText`, `goalStatus`, `updatedAt`: frozen Goal summary fields used to rebuild the index.
- `committedAt`: ISO-8601 commit timestamp.

`PlanningPersistenceIndexEntry` contains `goalId`, `aggregateVersion`, `commitDirectory`, `commitHash`, `normalizedText`, `goalStatus`, and `updatedAt`. `PlanningPersistenceIndex` contains `storageFormatVersion: 1` and `entries`. Entries have unique `goalId` values and are sorted by `updatedAt` descending, then `goalId` ascending.

## 3. Save and Commit values

`PlanningSaveRequest` contains the complete frozen `aggregate`, `expectedStoredVersion` (integer at least `0`), and ISO-8601 `savedAt`. Persistence does not reconstruct or edit the Aggregate.

`PlanningPersistenceArtifactIdentifiers` contains only these canonical relative identifiers:

- `commitDirectory`: `commits/v########`.
- `aggregate`, `events`, `metadata`: the three fixed files below that commit directory.
- `primaryHead`, `backupHead`: `HEAD.json`, `HEAD.backup.json`.
- `index`, `backupIndex`: `index.json`, `index.backup.json`.

`PlanningCommitPlan` is the future pure Engine output. It contains `storageFormatVersion`, `goalId`, `targetAggregateVersion`, `parentAggregateVersion`, `parentCommitHash`, `aggregateHash`, `eventDeltaHash`, `eventVersionStart`, `eventVersionEnd`, strongly typed `metadata`, strongly typed `head`, `artifacts`, and `indexEntry`. It contains no raw bytes, base64, JSON strings, transaction IDs, or absolute paths. The Engine and Repository will later share a deterministic encoder; Step 2 does not implement it.

Every identity, version, hash, range, directory, and summary field in a Commit Plan agrees across its nested values. The first commit has target version `1`, null parent fields, and Event range `1...1`. Every later target is parent version plus one.

`PlanningCommitReceipt` contains `goalId`, `storedVersion` (at least `1`), lowercase SHA-256 `commitHash`, ISO-8601 `committedAt`, and `warnings`.

## 4. Load, list, and recovery values

`PlanningLoadResult` contains the frozen `aggregate`, `source` (`primary` or `recovered`), `recoveredFromVersion`, and `warnings`. A primary result requires a null recovered version. A recovered result requires a positive recovered version and a recovery warning.

`PlanningStoredGoalSummary` contains `goalId`, positive `aggregateVersion`, `normalizedText`, frozen `goalStatus`, and ISO-8601 `updatedAt`.

`PlanningRecoveryResult` contains `goalId`, positive `restoredVersion`, canonical relative `quarantinedArtifactIds`, `indexRebuilt`, and `warnings`. Recovery never reports an empty replacement as success.

The Swift declaration-only boundary is:

```swift
protocol PlanningAggregateRepository: Sendable {
    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt
    func load(goalId: String) async throws -> PlanningLoadResult
    func list() async throws -> [PlanningStoredGoalSummary]
    func recover(goalId: String) async throws -> PlanningRecoveryResult
}
```

## 5. Stable errors, warnings, and safe context

`PlanningPersistenceError` contains only `code` and nullable `context`. Its exact codes are `GOAL_NOT_FOUND`, `VERSION_CONFLICT`, `AGGREGATE_INVALID`, `EVENT_SEQUENCE_INVALID`, `UNSUPPORTED_SCHEMA_VERSION`, `ENCODING_FAILED`, `INTEGRITY_MISMATCH`, `FILE_PROTECTION_FAILED`, `IO_OPERATION_FAILED`, and `STORE_CORRUPTED`.

`PlanningPersistenceWarning` has the same shape and exact codes `RECOVERED_FROM_BACKUP_HEAD`, `RECOVERED_FROM_HISTORICAL_COMMIT`, `CORRUPT_ARTIFACT_QUARANTINED`, `INDEX_REBUILT`, and `INDEX_UPDATE_DEFERRED`.

`PlanningPersistenceSafeContext` permits only optional `goalId`, canonical relative `artifactId`, non-negative `expectedVersion` and `actualVersion`, and positive `recoveredFromVersion`. Additional fields, messages, absolute paths, underlying errors, and raw contents are forbidden.

## 6. Shared validation

The five Draft 2020-12 JSON Schemas validate structure. The business validator separately enforces canonical relative artifacts and hashes, storage/schema support, version and parent consistency, Event ranges, Goal agreement, Index uniqueness and deterministic sort, public error redaction, and recovery/no-silent-reset semantics.

The shared dataset is exactly five valid fixtures (first commit, sequential commit, two-Goal sorted index, recovered load, and version-conflict error) and ten invalid fixtures (unsafe path, Goal mismatch, version gap, malformed hash, Event gap, unsupported format, absolute public path, duplicate Index Goal, unsorted Index, and silent-reset recovery). TypeScript and Swift must classify every invalid fixture with only its declared stable code.
