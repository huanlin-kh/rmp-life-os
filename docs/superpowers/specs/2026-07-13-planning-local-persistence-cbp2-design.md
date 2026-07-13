# Planning Local Persistence (CBP2) Design

Status: Approved

Date: 2026-07-13

## 1. Goal

CBP2 adds reliable, local-first persistence for the frozen CBP1 Planning aggregate on iOS. It stores versioned Aggregate snapshots and append-only Event deltas, survives interrupted writes, detects stale writers and corrupted data, and restores the newest valid commit without silently discarding user data.

The Dashboard-authorized module is `Planning Local Persistence (CBP2)`. This design follows the MDS sequence and does not begin with a file-writing adapter.

## 2. Confirmed Decisions

- Storage medium: versioned JSON files in Application Support.
- Runtime implementation: Swift/iOS only; TypeScript remains the authoritative fixture and rule source.
- Concurrency boundary: one Swift `actor` Repository is the only filesystem entry.
- Transaction model: immutable per-version commit directories plus an atomically replaced `HEAD.json` pointer.
- History model: a full Aggregate snapshot and the new Event delta are committed together.
- Multi-Goal layout: one directory per Goal plus a rebuildable global index.
- Recovery: validate primary data, recover from the newest valid commit, quarantine corrupt artifacts, and return an explicit recovery warning.
- Data protection: iOS file protection; application-level encryption and Keychain management are deferred.
- Repository API: `save`, `load`, `list`, and `recover` only.
- No deletion, import/export, cloud synchronization, UI, real AI, Coordinator, or dynamic replanning in CBP2.

## 3. Architecture

CBP2 separates policy, validation, planning, and I/O so the MDS Engine remains pure:

```text
PlanningPersistenceKnowledgeLibrary
                 ↓
PlanningPersistenceContract
                 ↓
PlanningPersistenceEngine (pure CommitPlan)
                 ↓
PlanningFileRepository actor (filesystem adapter)
                 ↓
Application Support / Planning / v1
```

The Persistence Engine never writes state. It validates a Save Request against the stored head descriptor and returns an immutable Commit Plan. The File Repository is a boundary adapter that executes only a valid plan. This preserves the MDS rule that Engine logic cannot save state while still delivering the CBP2 persistence capability.

CBP1 types, schemas, state transitions, commands, and fixtures remain frozen. CBP2 consumes the Swift Planning Contract mirrors without changing their semantics.

## 4. Components

### 4.1 Planning Persistence Knowledge Library

The TypeScript Knowledge Library is the single source for:

- root format version `1`;
- directory and filename rules;
- eight-digit zero-padded commit directory versions;
- SHA-256 integrity fields;
- `.complete` iOS file protection policy;
- optimistic version checks;
- Event delta continuity rules;
- recovery search order;
- quarantine behavior;
- maximum encoded Aggregate size of 16 MiB;
- maximum encoded Event size of 256 KiB;
- stable persistence error codes.

Swift declares a compact mirror of these constants. A source-boundary acceptance test prevents TypeScript/Swift rule drift.

### 4.2 Planning Persistence Contract

The Contract defines serializable boundary values and a Repository protocol. It contains no filesystem operations or business state transitions.

Core request and result shapes:

```swift
struct PlanningSaveRequest: Codable, Equatable {
    let aggregate: PlanningContractAggregate
    let expectedStoredVersion: Int
    let savedAt: String
}

struct PlanningLoadResult: Codable, Equatable {
    let aggregate: PlanningContractAggregate
    let source: PlanningLoadSource
    let recoveredFromVersion: Int?
    let warnings: [PlanningPersistenceWarning]
}

struct PlanningGoalSummary: Codable, Equatable {
    let goalId: String
    let aggregateVersion: Int
    let normalizedText: String
    let goalStatus: PlanningGoalStatus
    let updatedAt: String
}

struct PlanningRecoveryResult: Codable, Equatable {
    let goalId: String
    let restoredVersion: Int
    let quarantinedArtifactIds: [String]
    let indexRebuilt: Bool
}
```

The Repository protocol exposes:

```swift
protocol PlanningAggregateRepository: Sendable {
    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt
    func load(goalId: String) async throws -> PlanningLoadResult
    func list() async throws -> [PlanningGoalSummary]
    func recover(goalId: String) async throws -> PlanningRecoveryResult
}
```

`save` accepts a complete Aggregate because CBP1 owns state transitions. The persistence layer never reconstructs or edits domain fields.

### 4.3 Planning Persistence Engine

The pure Engine receives:

- the Save Request;
- the current stored head descriptor, or no head for version zero;
- deterministic encoded Aggregate bytes;
- deterministic encoded new Event lines.

It returns a `PlanningCommitPlan` containing the target version, parent version/hash, snapshot hash, Event delta hash, strongly typed metadata/head, final relative paths, and index summary. A deterministic encoder shared by the future Engine and Repository produces persisted bytes. It rejects stale versions, no-op versions, invalid Aggregate structure, missing or non-contiguous Events, mismatched Goal IDs, unsupported schemas, and size violations.

Decision clarification: 2026-07-13, option A confirmed.

The Engine does not know the absolute Application Support path and does not import `FileManager`.

### 4.4 Planning File Repository

`PlanningFileRepository` is a Swift `actor` and the only CBP2 type allowed to call `FileManager`. It:

- resolves the configured root directory;
- applies iOS file protection to root, staging, commit, backup, and quarantine artifacts;
- reads the current head and commit bytes;
- invokes the validator and Persistence Engine;
- executes staged writes and atomic replacements;
- updates or rebuilds the index;
- performs recovery and quarantine operations;
- converts underlying errors into stable Contract errors.

Tests inject a temporary root URL and a deterministic failure injector. Production resolves `Application Support/Planning/v1`.

### 4.5 Validator and Index Store

The Validator checks decoding, metadata, hashes, Goal ID agreement, Aggregate version agreement, parent linkage, and Event ranges. It does not repair data.

The Index Store deterministically encodes and validates index values but performs no I/O. The File Repository alone reads and writes `index.json`. The index is never authoritative: `list()` validates it against Goal head descriptors and rebuilds it from valid Goal metadata when missing, stale, or corrupt. If any Goal has no recoverable commit, `list()` returns `STORE_CORRUPTED` instead of silently omitting that Goal.

## 5. Filesystem Layout

```text
Application Support/Planning/v1/
├── index.json
├── index.backup.json
└── goals/
    └── <percent-encoded-goal-id>/
        ├── HEAD.json
        ├── HEAD.backup.json
        ├── commits/
        │   ├── v00000001/
        │   │   ├── aggregate.json
        │   │   ├── events.jsonl
        │   │   └── metadata.json
        │   └── v00000002/
        ├── staging/
        └── quarantine/
```

Goal IDs are encoded as safe path components and are also stored inside metadata; decoding and metadata agreement are mandatory. Callers cannot provide arbitrary paths.

Each `aggregate.json` is a full CBP1 Aggregate snapshot. Each `events.jsonl` contains only Events whose Aggregate versions are newer than the parent commit and at most the target Aggregate version. `metadata.json` records:

- storage format and schema versions;
- Goal ID;
- target and parent Aggregate versions;
- parent commit hash;
- Aggregate hash;
- Event delta hash and version range;
- normalized Goal text, Goal status, and update time for index reconstruction;
- commit creation timestamp.

Historical commit directories are retained in CBP2. Automatic pruning is not implemented.

## 6. Deterministic Encoding and Integrity

- JSON uses UTF-8 and sorted keys.
- Dates remain ISO-8601 strings already carried by the frozen Contract.
- JSON Lines contain one deterministic Event object per line and end with one newline.
- SHA-256 is used for integrity only; it is not application-layer encryption.
- Metadata hashes the exact persisted bytes, not re-encoded values.
- A commit hash covers metadata identity fields, Aggregate hash, Event delta hash, and parent commit hash.
- The head descriptor contains Goal ID, Aggregate version, commit directory name, and commit hash.

The same input bytes and head descriptor must produce the same Commit Plan. Temporary transaction IDs are created by the Repository after plan validation and are excluded from hashes.

## 7. Save Transaction

1. The Repository reads and validates `HEAD.json`, or establishes an empty store at expected version zero.
2. It deterministically encodes the requested Aggregate and extracts the Event delta after the stored version.
3. The Persistence Engine validates the request and creates a Commit Plan.
4. The Repository creates `staging/<transaction-id>/` with file protection enabled.
5. It writes Aggregate, Event delta, and metadata files.
6. It reads the staged files back and validates all hashes and invariants.
7. It atomically moves the staging directory to `commits/v########/` on the same volume.
8. It atomically replaces `HEAD.backup.json` with the prior valid head, then atomically replaces `HEAD.json` with the new head.
9. It updates `index.backup.json` and atomically replaces `index.json`.
10. It returns a Commit Receipt containing Goal ID, stored version, commit hash, and timestamp.

The Goal commit is successful once `HEAD.json` points to the validated immutable commit. An index update failure returns a warning and marks the index for rebuild; it does not invalidate the Goal commit.

## 8. Load and Recovery

Normal load:

1. Read the Goal head descriptor.
2. Resolve only its validated relative commit path.
3. Read metadata, Aggregate, and Event delta.
4. Validate hashes, versions, Goal IDs, parent linkage, and CBP1 Aggregate business invariants.
5. Return the Aggregate with `source = primary`.

Automatic recovery:

1. If the current head or commit is invalid, validate `HEAD.backup.json`.
2. If needed, scan commit directories by descending version.
3. Select the newest fully valid commit whose metadata and snapshot agree.
4. Move corrupt head/commit artifacts into a timestamped quarantine directory without deleting them.
5. Atomically repair `HEAD.json` and rebuild the index.
6. Return the Aggregate with `source = recovered`, `recoveredFromVersion`, and stable warnings.

If no valid commit exists, return `STORE_CORRUPTED`. The Repository never creates an empty replacement Goal.

The explicit `recover(goalId:)` method runs the same recovery algorithm and returns repair diagnostics without exposing absolute filesystem paths.

## 9. Concurrency

- A single Repository Actor is the only in-process entry.
- Every save compares `expectedStoredVersion` with the validated disk head immediately before plan execution.
- The target Aggregate version must equal stored version plus one.
- New Event versions must be contiguous and end at the target Aggregate version.
- A duplicate target commit with identical content is rejected as a no-op rather than silently treated as a new write.
- A stale writer receives `VERSION_CONFLICT` and cannot replace the head.

The app must inject one shared Repository instance. Supporting multiple processes or app extensions writing the same Planning store is outside CBP2.

## 10. Data Protection and Privacy

- Production files live under Application Support, not Documents or UserDefaults.
- Root and all descendants use `FileProtectionType.complete`.
- Failure to establish the required protection returns `FILE_PROTECTION_FAILED`.
- CBP2 does not synchronize files to a cloud service.
- Normal encrypted device-backup eligibility is unchanged.
- Public errors and results never contain absolute paths, raw file contents, or underlying system error descriptions.
- Application-layer encryption, Keychain keys, export, and account-to-device transfer require a separate security design.

## 11. Stable Errors and Warnings

Errors:

- `GOAL_NOT_FOUND`
- `VERSION_CONFLICT`
- `AGGREGATE_INVALID`
- `EVENT_SEQUENCE_INVALID`
- `UNSUPPORTED_SCHEMA_VERSION`
- `ENCODING_FAILED`
- `INTEGRITY_MISMATCH`
- `FILE_PROTECTION_FAILED`
- `IO_OPERATION_FAILED`
- `STORE_CORRUPTED`

Warnings:

- `RECOVERED_FROM_BACKUP_HEAD`
- `RECOVERED_FROM_HISTORICAL_COMMIT`
- `CORRUPT_ARTIFACT_QUARANTINED`
- `INDEX_REBUILT`
- `INDEX_UPDATE_DEFERRED`

Internal diagnostics may retain an operation identifier and redacted relative artifact identifier. Public DTOs expose only stable codes and safe context such as expected/actual Aggregate versions.

## 12. Failure Injection

Integration tests can stop execution at these deterministic boundaries:

- after staging directory creation;
- after each staged file write;
- after staged read-back validation;
- after commit directory move;
- after backup-head replacement;
- after primary-head replacement;
- before and after index replacement.

On the next load, each injected interruption must produce either the complete previous version or the complete new version. It must never produce a mixed snapshot/Event state.

## 13. Testing Strategy

MDS order is mandatory:

1. Knowledge Library tests for layout, bounds, protection, recovery order, and errors.
2. Contract and JSON Schema tests for all requests, plans, results, metadata, heads, errors, and warnings.
3. Pure Persistence Engine implementation.
4. Engine unit tests for versioning, Event deltas, hashes, deterministic output, invalid input, and size bounds.
5. Repository integration tests using real temporary directories.
6. Architecture Review.
7. CBP2 freeze and regression registration.

Repository integration coverage includes:

- first save and load;
- sequential saves;
- multi-Goal isolation;
- deterministic listing;
- stale concurrent save rejection;
- corrupted head recovery;
- corrupted snapshot recovery;
- corrupted Event delta recovery;
- broken parent chain handling;
- stale/corrupt index rebuild;
- every failure-injection boundary;
- every created artifact requests the `.complete` protection policy through the Repository's injectable protection applier;
- safe Goal path encoding;
- public error redaction;
- no silent reset or deletion.

Cross-language fixtures contain valid heads, metadata, commit bundles, and invalid corruption/version cases. TypeScript and Swift must classify them identically.

The host Swift runner uses real temporary filesystem writes. Because macOS does not enforce iOS Data Protection semantics, it records and asserts every protection request through an injected protection applier; the iOS Simulator Debug build separately verifies that the production implementation compiles against `FileProtectionType.complete`.

Architecture tests enforce:

- only `PlanningFileRepository.swift` imports or references `FileManager` inside CBP2 source;
- the Persistence Engine does not write state;
- no CBP2 source uses UserDefaults, SwiftData, SwiftUI, network clients, AI providers, or frozen Engines;
- no frozen CBP1 or M1-M6 source changes relative to commit `0672f1f4`;
- Repository output never contains a UI DTO;
- all saved commits retain version and Event history.

Final verification runs the CBP2 targeted suite, CBP1 regression, M6 regression, Golden Dataset, Swift fixture runner, iOS Simulator Debug build, lint, and repository-wide baseline comparison.

## 14. Baseline and Dependency Policy

CBP2 starts at frozen commit `0672f1f4`. The accepted repository baseline remains:

- 15 full-suite Vitest failures outside Planning;
- 11 repository-wide TypeScript diagnostics outside Planning;
- 26 lint warnings outside Planning;
- 7 npm audit findings reported by the current lockfile.

CBP2 may not increase these counts or add a diagnostic in a Planning file. It does not run automatic dependency upgrades or `npm audit fix` because those changes are outside the authorized module.

## 15. Explicit Non-Goals

- Planning UI or ViewModels
- Planning Coordinator
- real AI calls, prompts, or generation adapters
- remote sync or server persistence
- SwiftData, SQLite, Core Data, or UserDefaults storage
- import, export, delete, or automatic retention cleanup
- application-layer encryption or Keychain management
- changes to CBP1 domain types or state-machine behavior
- migration from existing Territory Planning or legacy Action data
- multi-process or app-extension writers

## 16. Acceptance Criteria

CBP2 is complete only when:

- the Dashboard registers CBP2 and advances through every MDS gate in order;
- all Knowledge Library, Contract, Engine, unit, integration, and architecture checks pass;
- save/load/list/recover work through one Repository Actor;
- stale writes cannot overwrite current data;
- every successful save produces an immutable snapshot and Event delta with a valid hash chain;
- every injected interruption resolves to a complete old or new commit;
- corrupted primary data recovers from the newest valid commit and is quarantined;
- unrecoverable corruption returns `STORE_CORRUPTED` without creating empty data;
- the index is demonstrably rebuildable and never authoritative;
- production files carry `.complete` protection;
- frozen CBP1 and M1-M6 source remains unchanged;
- no UI, AI, network, alternate database, delete, or import/export capability is introduced;
- CBP2 is frozen with a documented regression command and a new Dashboard-authorized next step.
