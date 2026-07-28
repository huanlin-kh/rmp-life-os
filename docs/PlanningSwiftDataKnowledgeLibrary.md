# Planning SwiftData Persistence Knowledge Library

Status: MDS Step 1 Knowledge

This document is the declarative authority for the Closed Beta `.expedition` Planning persistence model. It defines normalized record knowledge and cutover invariants only. It does not implement storage, repositories, migration I/O, UI, AI, networking, or state saving.

## Record Model

The model has exactly 13 normalized record kinds:

1. `PlanningGoalRecord`
2. `PlanningRoadmapRecord`
3. `PlanningRoadmapVersionRecord`
4. `PlanningStageRecord`
5. `PlanningQuestRecord`
6. `PlanningMilestoneRecord`
7. `PlanningStepRecord`
8. `PlanningPositioningSessionRecord`
9. `PlanningAIGenerationRecord`
10. `PlanningEventRecord`
11. `PlanningUserCorrectionRecord`
12. `PlanningTodayActionLinkRecord`
13. `PlanningMigrationRecord`

Every record has a stable non-empty string `id`, a non-empty string `schemaVersion` (including frozen Contract values such as `1.0.0`), numeric `entityVersion >= 1`, `createdAt`, and `updatedAt`. Relationships use stable ID fields, never display titles. Stage, Milestone, and Step store an explicit one-based integer order that is contiguous within their parent; physical query order has no authority.

Relationship paths mirror the frozen CBP1 Contract. They include Goal `activeRoadmapVersionId`; Roadmap `goalId`, `versionId`, `tracks[].stageIds`, loop endpoint Stage IDs, and `activeStageId`; RoadmapVersion Goal/Roadmap/parent IDs; Stage Roadmap/dependency/parallel IDs; Quest Goal/RoadmapVersion/Stage/generation IDs; Milestone Quest/dependency/generation IDs; Step Milestone/generation IDs; Positioning Goal/RoadmapVersion/primary-selection Stage, nested answer question/option, and completed/current/upcoming Stage IDs; AI generation Goal/target IDs; Event aggregate/command/entity IDs; UserCorrection Goal/target/resulting-version IDs; and TodayActionLink Step/TaskItem IDs. The migration ledger references its selected Goal ID.

`PlanningRoadmapVersionRecord` and `PlanningEventRecord` are immutable history. Reusing either stable ID is rejected regardless of whether the incoming content is equal. Migration records are cutover ledgers whose status advances only through the declared migration protocol, so they are not classified as immutable history rows.

## Aggregate Invariants

The supported hierarchy is Goal → RoadmapVersion → Roadmap → Stage → Quest → Milestone → Step → TodayActionLink. Positioning, AI generation, events, corrections, and migration records reference the aggregate by IDs without owning this hierarchy.

Closed Beta allows at most one non-completed `.expedition` Goal mainline. Completed Goals remain undeleted history and are never selected for automatic resume. The domain invariants already owned by the frozen Planning authority remain in force, including one current Stage on an active Roadmap and at most one generating, ready, active, or blocked Quest for a Goal.

## Source Selection

Authority order is verified SwiftData, a valid eligible FileRepository aggregate, then `.expedition` UserDefaults only when no eligible non-completed File Goal exists. Invalid File aggregates are never candidates. File candidates rank `active` → `ready_for_positioning` → `analyzing` → `draft` → `paused`; `completed` is excluded from auto-resume.

A same-rank tie is resolved only by one unique semantic UserDefaults match using normalized Goal text, `goalFingerprint`, and architecture/stage identity. Timestamp and array order are forbidden tie breakers. Zero or multiple matches produce blocking `selectionConflict`. Once selected, `selectedGoalId` and `candidateSetFingerprint` are retained; any later candidate-set or selection drift produces `selectionConflict`.

When a File Goal exists, UserDefaults cannot create or overwrite another Goal. A semantic mismatch is the non-blocking `legacyReconciliationWarning`; File migration may continue and the legacy snapshot remains retained.

A UserDefaults-only Goal ID is deterministic from its legacy identity. Existing stable IDs are preserved. A legacy node without an ID receives a deterministic ID derived from the legacy aggregate identity plus its semantic position, never a launch-time UUID. The migration ID is stable and repeated launches are idempotent. A selected File aggregate preserves its `aggregateVersion` and complete Event-history continuity.

## Migration and Crash Knowledge

Migration states are `started`, `completed`, `failed`, and `conflict`. Transaction A validates the full aggregate/event sequence, rejects immutable-ID collisions, inserts rows owned by `migrationId`, and writes the `started` ledger with expected fingerprints. A fresh context reads the prepared aggregate and compares its canonical content fingerprint. Transaction B changes only the ledger to `completed` after equality. Ordinary SwiftData writes remain available when no migration ledger exists because bootstrap controls Repository exposure. When a global migration ledger exists, it must be the single ledger, select the Goal being saved, and have `completed` status; multiple ledgers are store corruption.

Crash checkpoints are before Transaction A, after Transaction A, during fresh-context verification, before Transaction B, after Transaction B, and during cleanup. A matching prepared import resumes fresh-context verification and then Transaction B completion. Mismatching or partial rows owned by that `migrationId` are removed in a bounded cleanup transaction; a separate transaction records `failed`. Retrying a failed import first discards the failed marker and then starts a fresh import. Interrupted cleanup resumes idempotently. A source change before completion executes `discard_prepared_import` → `record_failed_in_separate_transaction` → `discard_failed_import` → `start_fresh_import`. A source change after completion records `conflict` and never overwrites automatically.

Migration transition precedence is exact: validate `migrationId` and selected Goal binding, then check candidate-set drift, then apply status-specific source and destination rules. For `completed`, source drift becomes `migrationSourceConflict` even when the observed destination also differs; without source drift, destination mismatch is a Contract rejection. For `started`, source drift discards and retries even when destination also differs; without source drift, destination mismatch is rejected. Existing `conflict` remains a no-op after candidate binding. A `failed` ledger with owned IDs, or an interrupted cleanup, resumes cleanup before considering destination; a failed ledger with empty ownership discards its marker and starts fresh without binding to the stale destination.

A failed ledger may retain owned IDs when cleanup was interrupted. Its bounded cleanup must find exactly the recorded set across the twelve aggregate record kinds, delete only those rows, and rewrite the same failed ledger with empty ownership in the same transaction while preserving its failure and all source/Goal/fingerprint/time bindings. Missing rows or any actual-versus-ledger ID mismatch is integrity corruption and must not delete the marker. A failed ledger with empty ownership and no owned rows may be deleted only as the explicit fresh-retry step. Save failure rolls back both row deletion and ledger rewrite and must be retryable on the same repository actor.

Every failed import rolls back atomically. Legacy files and UserDefaults remain intact and the prior source remains readable. Unparseable input produces a structured failure and is never silently discarded. SwiftData authority cannot be claimed before a completed ledger is observable. Deletion and dual-write are forbidden.

## Fingerprints

Canonical SHA-256 fingerprints cover source, destination, content, normalized Goal identity, the File candidate set, and AI requests. Record ordering is canonical before hashing, so physical fetch order cannot change a fingerprint. Cutover verification requires fresh-context content fingerprint equality.

## Purity Boundary

This library contains data structures, knowledge, rules, and validation only. Repository behavior, SwiftData, FileManager, UserDefaults access, UI, AI/LLM calls, networking, state saving, remote sync, and any persistence side effect are forbidden. Those concerns belong to later MDS steps and cannot be inferred as authorized by this document.

The colocated library test recursively enumerates every non-test production `.ts` file, including `.d.ts`, anywhere below this directory. Entries are stably sorted. Any symbolic link—file or directory—fails closed with its logical path before typecheck or purity scanning, so a relative import cannot escape through a linked subtree; other non-file entries are ignored. It runs the local TypeScript compiler over that complete set with the Planning project's strict, no-emit, ES module, bundler-resolution, and isolated-module boundary, so this Task 1 module remains typechecked even though the frozen upstream Planning tsconfig cannot be changed by this exception. Later Contract and Engine directories receive their own colocated type gates.

The same recursive file set is parsed with the TypeScript AST. Production imports and exports may reference only `./` modules that stay inside this directory. External/runtime modules, dynamic imports, `require` identifiers or aliases, global-object access, and I/O, networking, process, native-storage identifiers, properties, or string literals fail the purity test. The only string-literal exception is the exact canonical prohibition list when it is the direct `forbiddenDependencies` array of `PLANNING_SWIFTDATA_KNOWLEDGE` in `library.ts` or `canonicalPurityRules` in `validate-library.ts`; arbitrary variables, nested carrier objects, partial lists, and other paths receive no exception. Regular expressions provide only supplemental detection; they are not the module-boundary authority.
