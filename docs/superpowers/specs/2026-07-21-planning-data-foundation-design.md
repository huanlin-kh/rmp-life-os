# Planning Data Foundation Design

**Date:** 2026-07-21

**Status:** APPROVED DESIGN

**Scope:** Closed Beta Preparation only

## 1. Goal

Build the complete local Planning data loop for the single Closed Beta `.expedition` mainline. The delivery starts with the TypeScript knowledge and contract authority, mirrors the accepted contract in Swift, persists the aggregate through SwiftData, migrates accepted legacy planning data idempotently, and makes `PlanningCoordinator` the only planning read/write entry.

This design does not authorize M7, Learning Kernel entities, long-term memory, remote storage, multi-device sync, or migration of non-`.expedition` sources.

## 2. Governing Constraints

The implementation must follow these authorities in order:

1. `docs/MilestoneDashboard.md`
2. `docs/RMP-Module-Development-Standard.md`
3. `docs/planning-system-spec.md`
4. `docs/data-schema.md`
5. `docs/RMP-Life-OS-Personal-Intelligence-Data-Model-and-Database-Specification-v1.1.md`

The MDS sequence is mandatory: Knowledge Library, Contract, Engine, Unit Test, Integration Test, Architecture Review, and Freeze. No production engine or persistence implementation may precede its governing library, contract, and failing test.

## 3. Architecture

```text
SwiftUI
  -> PlanningCommand
PlanningCoordinator (single entry)
  -> Contract and transition validation
PlanningRepository Transaction
  -> SwiftData Local Store
       - current planning records
       - immutable roadmap versions
       - PlanningEvent history
       - AI generation audit
       - migration and recovery records
```

TypeScript RMP Core owns:

- Planning data structures and rules;
- Command, Event, Patch, and structured error contracts;
- state transitions and JSON Schema;
- valid and invalid cross-language fixtures.

Swift owns:

- mirror contract types that consume the shared fixtures;
- SwiftData physical records;
- Repository adapters and transaction handling;
- legacy migration and recovery;
- `PlanningCoordinator` application orchestration.

`HomeView`, AI services, and `ExpeditionBlueprintStore` must not write SwiftData directly. After a successful migration and cutover, formal `.expedition` planning changes pass only through `PlanningCoordinator`. The legacy store remains a migration source and recovery fallback, not a second continuing authority.

## 4. Data Model

The aggregate hierarchy is:

```text
Goal
└── RoadmapVersion
    └── Roadmap
        └── Stage
            └── Quest
                └── Milestone
                    └── Step
                        └── TodayActionLink
```

The SwiftData persistence records are:

- `PlanningGoalRecord`
- `PlanningRoadmapRecord`
- `PlanningRoadmapVersionRecord`
- `PlanningStageRecord`
- `PlanningQuestRecord`
- `PlanningMilestoneRecord`
- `PlanningStepRecord`
- `PlanningPositioningSessionRecord`
- `PlanningAIGenerationRecord`
- `PlanningEventRecord`
- `PlanningUserCorrectionRecord`
- `PlanningTodayActionLinkRecord`
- `PlanningMigrationRecord`

Every formal record has a stable string ID, `schemaVersion`, `entityVersion`, `createdAt`, and `updatedAt`. References use IDs rather than display titles. Ordered entities store an explicit integer order.

The model enforces these invariants:

- Closed Beta has at most one non-completed `.expedition` mainline Goal. Completed Goals may remain as immutable history and are never auto-resumed.
- An active Roadmap has exactly one current Stage.
- A Goal has at most one Quest in `generating`, `ready`, `active`, or `blocked`.
- A Roadmap revision appends a new immutable `RoadmapVersion`; it does not overwrite history.
- A successful state change atomically persists the resulting entity version and one `PlanningEvent`.
- AI output remains an `AIGeneration` candidate until schema, request fingerprint, freshness, and current-state validation succeed.
- Closed Beta has no `users` table, remote store, long-term Memory entity, or Learning Kernel entity.

## 5. Repository and Transaction Boundaries

Domain-facing repository ports cover Goal, Roadmap, Positioning, Quest, Milestone, Step, AI Generation, and Planning History responsibilities. A single aggregate transaction service coordinates writes across those ports. The first physical adapter may use one SwiftData `ModelContext`; repository boundaries must not require separate database files or independent transactions.

The transaction service accepts only validated transition results. It must atomically:

1. verify `commandId` idempotency and `expectedAggregateVersion`;
2. append the new entity or roadmap version;
3. advance the current reference;
4. append the corresponding `PlanningEvent`;
5. append generation, correction, or migration audit data when applicable;
6. save and return the frozen `PlanningCommitReceipt` containing stored aggregate version and commit hash. The resulting Event ID remains traceable from the committed Event at that aggregate version; the integrated baseline does not expand the frozen public receipt.

Any failure rolls back the complete transaction. No repository decides business state or accepts raw AI output.

## 6. Migration and Cutover

Migration has two read-only legacy sources: valid aggregates exposed by the frozen `PlanningFileRepository`, followed by the `.expedition` value under `expedition_blueprint_v1` only when no eligible File aggregate exists. Other `TaskItemSource` values remain in their existing storage and are outside this delivery.

Startup performs this sequence:

```text
Create SwiftData container
-> query PlanningMigrationRecord
-> if not completed, enumerate and validate FileRepository goals
-> rank active, ready_for_positioning, analyzing, draft, then paused
-> resolve a tie only by one unique semantic match to .expedition legacy data
-> if no eligible File goal exists, read legacy .expedition data
-> map the accepted planning subset into a Planning aggregate
-> validate identity, references, statuses, versions, and single-mainline rules
-> Transaction A atomically writes records, RoadmapVersion, PlanningEvent, and a started migration ledger
-> a fresh Repository context reads the aggregate back and verifies its content fingerprint
-> Transaction B marks the migration completed only after fingerprint equality
-> PlanningCoordinator enables SwiftData writes only after the completed ledger is observable
```

The accepted legacy subset is:

- accepted Goal and its original user input;
- accepted `GoalPathArchitecture` mapped to Roadmap and Stage records;
- `GoalReadinessProfile` needed to preserve the accepted planning context;
- `StartingPointCurrentPosition` mapped to the PositioningSession and current Stage;
- existing links from migrated planning steps to Action task IDs.

Migration rules:

- A stable migration ID makes repeated launches idempotent.
- A selected File aggregate preserves its aggregate version and embedded Event/history continuity; no physical FileRepository commit is deleted.
- Multiple same-rank File candidates without one semantic match enter read-only conflict. Selection never uses latest timestamp or array order.
- Existing stable IDs are preserved.
- Legacy nodes without stable IDs receive deterministic IDs derived from their legacy aggregate identity and semantic position, never a launch-time UUID.
- Successful migration leaves `expedition_blueprint_v1` intact but disables further formal planning writes to it.
- Failed migration rolls back SwiftData changes, preserves legacy data, records a recoverable migration failure when the store is available, and retries on a later launch.
- When File migration fails, Coordinator may continue reading and writing the selected FileRepository while retry is pending; UserDefaults remains read-only and receives no writes. A changed File source fingerprint invalidates an uncompleted prepared import, which is cleaned before a fresh migration attempt.
- When UserDefaults mapping/migration fails, Coordinator may expose a mapped read-only repository or a structured unavailable/recovery state. It must not resume UserDefaults formal writes or claim that SwiftData is authoritative until migration and fingerprint verification succeed.
- Long-term dual-write is forbidden.
- Unparseable data is never silently discarded.

## 7. Formal Data Flow

```text
SwiftUI intent
-> PlanningCommand
-> PlanningCoordinator
-> contract, expected-version, permission, and fingerprint validation
-> pure state transition
-> aggregate transaction service
-> entity/version, event, and audit atomic save
-> PlanningViewState
```

The pure transition engine returns a legal Patch and Event candidate. It does not access SwiftData, `UserDefaults`, AI providers, or UI state. Persistence occurs only after validation through the transaction service.

## 8. Error and Recovery Model

Errors are structured into four categories:

- `bootstrapFailure`: the SwiftData container cannot be created. The app stays on the legacy-compatible path and performs no migration deletion or overwrite.
- `migrationFailure`: legacy decoding, mapping, invariant validation, or read-back fingerprint verification fails. The migration transaction rolls back and legacy data remains usable.
- `contractFailure`: a command, transition, reference, expected version, permission, or AI fingerprint is invalid. The write is rejected.
- `persistenceFailure`: saving the entity version, event, audit, or migration record fails. The complete transaction rolls back.

Every command carries a stable `commandId` and `expectedAggregateVersion`. Repeated commands return the prior receipt without duplicating state changes. Version conflicts return a stale-state error; last-write-wins is not allowed.

At startup, the repository verifies that the current reference, latest entity version, and last event agree. An inconsistent aggregate enters a read-only recovery state. The system does not invent a repair or overwrite history automatically.

Database errors are mapped to a purpose-specific Planning error state before reaching UI. UI does not receive SwiftData records or raw storage exceptions.

## 9. Testing Strategy

Implementation follows test-driven development. Every production behavior begins with a focused failing test that fails for the expected missing behavior.

### 9.1 Knowledge Library

Tests cover entity fields, legal statuses, hierarchy relationships, version requirements, ordering, stable references, and single-mainline invariants.

### 9.2 Contract

Tests cover valid and invalid Commands, Events, Patches, commit receipts, structured errors, and JSON fixtures. Schemas cover the aggregate and all public cross-language payloads introduced by this delivery.

### 9.3 Pure Engine

Unit tests prove that the transition engine produces only legal Patch/Event candidates, rejects stale or illegal commands, and never performs persistence.

### 9.4 Swift Mirror

Swift tests consume the same valid and invalid fixtures as TypeScript and must make the same accept/reject decisions.

### 9.5 SwiftData Repository

Tests use an in-memory `ModelContainer` and cover create/read/update-through-versioning, hierarchy queries, immutable history, event append, idempotent command receipts, and transaction rollback. Tests do not touch a user's persistent store.

### 9.6 Migration and Recovery

Tests cover:

- first migration;
- repeated migration;
- corrupted legacy payload;
- missing optional legacy fields;
- deterministic IDs;
- preservation of accepted user content;
- transaction rollback;
- retention of legacy data;
- current-reference/event consistency;
- app termination followed by restored planning state.

### 9.7 Integration and Architecture

Integration tests cover the complete Command-to-ViewState flow. Architecture tests reject direct Planning SwiftData access from UI, AI, or pure engines; reject new formal Planning writes to legacy `UserDefaults` after cutover; and verify `PlanningCoordinator` remains the single entry.

## 10. Verification Gates

The delivery is complete only when:

- Knowledge Library, Contract, Engine unit, Swift mirror, SwiftData, migration, integration, and architecture tests pass;
- the TypeScript type check, lint, and complete Vitest suite pass;
- M1-M6 freeze regressions remain green;
- the iOS Debug build passes;
- the dedicated SwiftData exception gate is green; while the exception is the current work unit, generic `npm run gate` is also green before Freeze advances the Dashboard to CBP4;
- Architecture Review explicitly passes history, version, single-entry, no-LLM-engine, and no-direct-storage checks;
- the module is frozen only after all prior MDS stages pass.

## 11. Explicit Non-Goals

This delivery does not:

- implement M7 or modify M1-M6 frozen modules without an approved exception;
- migrate cognition, task-breakdown, focus, rewards, appearance, or other non-Planning `UserDefaults` data;
- support more than one active life mainline;
- implement accounts, remote storage, cloud dual-write, sync, or conflict merge;
- implement Personal Intelligence Learning Kernel entities, long-term Memory, Vector, Graph, or Digital Twin storage;
- delete legacy data after migration;
- allow UI, AI services, or state engines to write persistence directly.

## 12. Success Outcome

After cutover, a Closed Beta user can terminate and relaunch the app without losing the accepted `.expedition` Goal, Roadmap, current Stage, current Quest/Milestone/Step state, generation audit, version history, or Action link. Every formal change is attributable to one validated Command, one resulting version, and one PlanningEvent, and the app can recover safely when migration or persistence fails.

## 13. Integrated-Baseline Reconciliation

The approved design predates discovery of the integrated CBP1-CBP3 baseline. That baseline already supplies the TypeScript Planning authority, Swift Contract mirror, pure state transitions, `PlanningAggregateRepository`, immutable file-backed history, recovery, and `PlanningCoordinator`. The implementation must reuse those artifacts and must not recreate the earlier phases under new names.

The remaining database work is a dedicated frozen exception: add a SwiftData adapter and normalized records behind the existing repository port, migrate the only eligible CBP2 file aggregate or the accepted `.expedition` `UserDefaults` snapshot, and migrate every currently reachable formal legacy write entry needed for a verified single-entry cutover. `docs/PlanningSwiftDataExceptionArchitectureReview.md` records the failed Architecture Review that authorizes this scope. Any frozen CBP3 entry/composition change requires its own pre-change failed review and an exact allowlist.

The existing FileRepository remains a migration source and recovery fallback until SwiftData read-back verification succeeds. It is not a long-term second writer. CBP4 remains a separate Growth Path AI module and must not be used as the label or implementation vehicle for this persistence exception.
