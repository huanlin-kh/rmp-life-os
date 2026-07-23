# Planning SwiftData Adapter and Migration Contract

Status: MDS Step 2 Contract

This Contract defines inputs, outputs, permissions, validation, and internal migration/bootstrap ports for CBP2-EX1. It imports the frozen CBP1 `PlanningAggregate` type and does not redefine or change its fields, schemas, commands, events, transitions, or semantics.

## Sources and Selection

Every source descriptor is versioned and contains a stable source ID, SHA-256 source, candidate-set, and Event-history fingerprints, Goal ID/status, aggregate version, validity result, and semantic identity. Only validated File aggregates are eligible. Authority order remains completed fingerprint-matching SwiftData, FileRepository, then `.expedition` UserDefaults only without an eligible File Goal.

`selectionConflict` is blocking and carries all tied candidate source IDs plus the candidate-set fingerprint. It is reserved for unresolved File candidate ties. `legacyReconciliationWarning` is non-blocking: the selected File source continues while the retained UserDefaults source cannot overwrite or create another Goal. Candidate-set or source drift before completion discards owned prepared rows, records failed separately, discards that failed marker, and only then starts a fresh import; source drift after completion becomes the distinct `migrationSourceConflict` outcome.

## Import and Ledger

`PlanningImportRequest` carries a stable `migrationId`, validated source, the complete frozen CBP1 aggregate, expected destination fingerprint, and the literal row ownership field `migrationId`. Validation directly reuses frozen `validatePlanningAggregate`; it also requires source Goal ID, aggregate ID, nested Goal ID, and aggregate version to agree. The Event-history fingerprint is mandatory for later continuity verification. `PlanningImportPlan` preserves the File aggregate version and Event history and allows only validate, owned-row insertion, and started-ledger creation in Transaction A.

Ledger states are `started`, `completed`, `failed`, and `conflict`. A started ledger owns at least one inserted record by migration ID; a failed ledger may have no owned rows after successful cleanup. Verification uses a fresh context and fingerprint equality. Transaction B changes only the ledger to completed. Prepared, verified, completed, and discarded receipts are distinct; a completed receipt requires the verified and completed fingerprints to match.

The internal `PlanningMigrationImporting` port also exposes the single current migration ledger and owns the two post-import audit transitions. `currentMigrationLedger` returns null or the one globally stored, fully validated ledger; more than one ledger is store corruption. Ordinary saves permit no ledger because bootstrap guards repository exposure, while one ledger must be `completed` and select the saved Goal; any mismatch is rejected. `discardPreparedImport` removes only the twelve aggregate-owned record kinds for `started` while retaining the durable started marker, removes the marker for `failed` to permit an explicit retry, and rejects `completed` or `conflict`. `recordFailedImport` accepts only a redacted, Contract-valid `PlanningFailedImportRequest` after migration-owned rows have been removed, converts the matching durable started marker to failed in an independent transaction, remains idempotent for the same failed ledger, and supports insertion for legacy stores that have no marker. Any binding mismatch is rejected. `recordCompletedSourceConflict` accepts only `schemaVersion`, `migrationId`, and the newly observed 64-character source fingerprint. The repository, never the caller, derives the selected Goal, completion time, original source and candidate-set fingerprints, verification evidence, and owned record IDs from the stored completed ledger. It atomically changes only `completed` to `conflict`, preserves all aggregate rows, is idempotent for the same observation, and rejects a different observation or any non-completed state.

Crash/retry transitions are exhaustive: before A starts A; after A and during verification resume fresh verification; before B completes B; after B observes completed; interrupted cleanup resumes bounded cleanup idempotently. Partial preparation cleans only owned rows and records failed separately. Every failed retry first calls `discardPreparedImport` to remove the failed marker, then starts a fresh import. Immutable-ID collision rolls back atomically. A UserDefaults-only mapping failure remains read-only or unavailable. Legacy data remains retained and readable.

## Bootstrap States

States are `bootstrapping`, `swiftdata_ready`, `file_repository_fallback`, `user_defaults_read_only`, `read_only_recovery`, and `unavailable`. `swiftdata_ready` requires an observable completed ledger. File fallback remains writable only through the frozen Coordinator-facing repository. UserDefaults fallback is read-only. Selection or integrity conflicts enter read-only recovery.

## Internal Ports

`PlanningMigrationImporting` declares exactly seven methods: `importValidatedAggregate`, `verifyPreparedImport`, `completePreparedImport`, `discardPreparedImport`, `currentMigrationLedger`, `recordFailedImport`, and `recordCompletedSourceConflict`. The final two methods are narrow, validated lifecycle transitions rather than a general migration-ledger writer. `PlanningBootstrapStateProviding` declares only `bootstrapState`. These ports are separate from ordinary aggregate saves and do not expand or replace frozen `PlanningAggregateRepository`.

## Exact Validation Rules

All discriminated payload variants use exact key allowlists; missing or unknown keys fail. Contract schema version `1.0.0` is the only supported version until an explicit version addition. IDs and text are trimmed and nonblank, ID arrays are unique, fingerprints are lowercase 64-character hexadecimal SHA-256 values, and timestamps are canonical millisecond ISO-8601 UTC values.

Source Goal status is the frozen CBP1 `GoalStatus`; completed Goals and invalid statuses are ineligible. Source descriptors include Event count and last Event aggregate version. Zero Events requires a null last Event version; a non-zero count requires a positive last Event version no greater than the aggregate version. Import validation directly reuses frozen `validatePlanningAggregate` and binds source Goal ID, aggregate ID, nested Goal ID, Goal status, normalized Goal text, aggregate version, Event count, and last Event aggregate version. It does not recreate CBP1 business rules.

`deriveArchitectureAndStageIdentity` is the exported canonical semantic derivation. Its JSON contains only the active Roadmap path type, Stages sorted by explicit order with `order`, `title`, `stateBefore`, `stateAfter`, and `status`, plus the current Stage order. It excludes stable IDs, timestamps, and physical collection order. A Goal without an active Roadmap version uses `{"pathType":null,"stages":[],"currentStageOrder":null}`. Import validation requires the descriptor identity to equal this derivation; SHA-256 fingerprint generation remains an Engine responsibility.

Eligible and warning selection results carry the complete selected descriptor. Selection conflict requires at least two unique tied candidate IDs. Reconciliation warning is non-blocking and its selected and legacy sources must differ.

Import plans use exactly `reject` and `atomic_rollback` for immutable-ID collisions; overwrite is illegal. `PlanningMigrationSourceConflict` is separate from selection conflict and binds migration/Goal IDs, completion time, completed and observed source fingerprints, candidate-set fingerprint, blocking read-only behavior, and overwrite prohibition.

`PlanningMigrationLedger` is a four-variant discriminated union over a common base. Started requires a statically non-empty owned-row tuple and null verified/completed/failure/conflict fields. Completed requires a statically non-empty owned-row tuple and ordered `preparedAt <= verifiedAt <= completedAt`, with null failure/conflict. Failed requires a recursively valid redacted failure and null verified/completed/conflict; its owned-row array may be empty after cleanup. Conflict requires a statically non-empty owned-row tuple, completed/verified history, null failure, and a source-conflict object bound to the ledger. Runtime validation enforces the same cross-field shapes.

Every bootstrap and receipt variant has exact fields. Recovery reasons are selection conflict, integrity conflict, or migration source conflict only. Unavailable recursively validates its redacted error. UserDefaults fallback has no writable field. Discard receipts may report an empty owned-ID list after an idempotent cleanup, while any reported IDs remain unique and nonblank.

Cross-language fixtures use the exported stable wrapper type `{ fixtureVersion, caseId, expected: { valid, reasonCode }, payload }`. `validatePlanningSwiftDataContractFixture` enforces exact wrapper and expectation keys, then requires `expected.valid` and `expected.reasonCode` to match actual payload validation. Named cases cover multi-File selection conflict, completed source drift, partial preparation, immutable collision overwrite rejection, and UserDefaults-only read-only/unavailable versus forbidden writable fallback.

## Errors and Purity

Errors expose only category, stable code, retryability, and message key. Raw errors, paths, payloads, and stacks are forbidden. This layer contains no Engine, persistence implementation, storage API, UI, AI/model call, network, or state-saving side effect.

The colocated tests recursively enumerate production TypeScript without following symbolic links, enforce local/import-authority allowlists, and scan purity. The acceptance test imports both Contract and Knowledge and verifies that the official `tsconfig.planning.json` file list includes them; the frozen tsconfig itself is not modified.
