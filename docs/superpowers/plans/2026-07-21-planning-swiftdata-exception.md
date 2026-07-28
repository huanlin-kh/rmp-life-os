# CBP2-EX1 SwiftData Adapter and Legacy Migration Implementation Plan

> **Execution:** subagent-driven development. Every production task uses RED → GREEN → refactor, then independent specification and quality reviews.

**Goal:** Complete the Closed Beta Planning database with normalized SwiftData records, the frozen aggregate Repository semantics, idempotent FileRepository/UserDefaults migration, crash-safe cutover, and one Coordinator-owned formal write path.

**Work unit:** `CBP2-EX1: SwiftData Adapter + Idempotent Legacy Migration` — a CBP2 Freeze Exception, not CBP4.

**Architecture:** Frozen CBP1 owns Planning data and state semantics. Frozen CBP2 validation/version rules govern ordinary saves. A new single-writer `@ModelActor` implements the existing Coordinator-facing `PlanningAggregateRepository` plus separate internal migration/bootstrap ports. Migration is two-phase and verified. A scoped CBP3/legacy-entry exception removes or guards every reachable formal `.expedition` legacy write before authority changes.

## Immutable Boundaries

- Do not change CBP1 TypeScript/Swift Contract, schemas, fixtures, or state transitions.
- Do not change `PlanningFileRepository`, its Engine/codecs/validators, or physical history.
- Do not change CBP3 reducer, flow Engine, presenter, or mock generator.
- Do not change M1-M6 core modules.
- Do not delete or dual-write legacy data, add cloud sync, add accounts, or import a second mainline.
- A frozen UI/Coordinator file may change only after a separate pre-change failed Architecture Review and the generated Dashboard exception scope name the exact path and allowed replacement. Any newly discovered path stops execution and returns to Task 0 for Roadmap/FreezePolicy/gate update, Dashboard regeneration, and independent approval before code changes.
- Re-read Dashboard, MDS, and both exception reviews before every task.
- Stage only the task file list; inspect `git diff --cached --name-only` before commit.

## Required Internal Ports

The frozen `PlanningAggregateRepository` remains the only Coordinator-facing port. New migration code uses explicit internal ports, never concrete casts:

```text
PlanningMigrationImporting
  importValidatedAggregate(request) -> prepared receipt
  verifyPreparedImport(migrationId) -> verified fingerprint
  completePreparedImport(migrationId) -> completed receipt
  discardPreparedImport(migrationId) -> rollback receipt

PlanningBootstrapStateProviding
  bootstrapState() -> Bootstrapping | SwiftDataReady | FileRepositoryFallback
                    | UserDefaultsReadOnly | ReadOnlyRecovery | Unavailable
```

The SwiftData implementation has one `@ModelActor` instance and one writer `ModelContext`. Fetch, version check, immutable-ID checks, current-row changes, event/history append, and save occur inside the same context transaction. On error it rolls back and refetches before returning.

## Source and Single-Mainline Rule

1. A completed, fingerprint-matching SwiftData cutover is authoritative.
2. Otherwise enumerate FileRepository goals.
3. Rank File goals by status: `active` → `ready_for_positioning` → `analyzing` → `draft` → `paused`; `completed` is not auto-resumed.
4. A unique highest-ranked candidate is selected. Ties may be resolved only by a unique semantic match to UserDefaults using normalized Goal text, `goalFingerprint`, and architecture/stage identity. Otherwise enter read-only conflict; never choose by timestamp or array order.
5. Only when no non-completed File candidate exists may `.expedition` UserDefaults create a deterministic Goal. Completed File goals remain undeleted history.
6. When a File goal is selected, retain UserDefaults without importing it as another Goal. A semantic mismatch records a non-blocking `legacyReconciliationWarning`; File import continues and UserDefaults cannot overwrite the File goal. An unresolved File-candidate tie is the distinct blocking `selectionConflict`. Persist the selected Goal ID and candidate-set fingerprint so later selection drift becomes conflict.

Required selection tests include `active+draft`, `paused+draft`, `completed+active`, same-rank ties with one/no/multiple semantic matches, and candidate-set drift after selection.

## Legacy Store Startup Guard

The new release never enables `ExpeditionBlueprintStore` writes for `.expedition`. Its policy is fail-closed from singleton initialization, before bootstrap starts. `unknown`, `bootstrapping`, SwiftData-ready, FileRepository-fallback, UserDefaults-read-only, conflict, recovery, and unavailable states all reject every `.expedition` mutator before any in-memory `root` change. FileRepository fallback remains read/write only through Coordinator and `PlanningAggregateRepository`; it is not a UserDefaults fallback.

A separate restricted projection API may replace only the in-memory `.expedition` display snapshot from a Coordinator-published aggregate. It cannot call `persist()`, cannot be obtained by Views as a general writer, and is parameterized-tested separately from every legacy mutator. Startup-window, delayed AI callback, `onAppear`, `onDisappear`, and `onChange` races must all remain blocked.

## Two-Phase Import and Crash Rules

- Transaction A validates the full aggregate/event sequence, rejects immutable-ID collisions, inserts rows tagged with `migrationId`, and writes a `started` ledger with expected source/destination fingerprints.
- Read-back occurs through a fresh context/Repository load.
- Transaction B changes only the ledger to `completed` after fingerprint equality.
- A crash after A resumes verification. Matching rows complete; mismatching/incomplete rows belonging to that `migrationId` are removed in a bounded cleanup transaction, then a separate transaction records `failed` and allows retry.
- A source change after `completed` records `conflict`; it never overwrites automatically.
- Ordinary saves are rejected until the relevant cutover record is `completed`.

## Exact Baseline Commands

```sh
npm run test:planning:mock:full
npm run gate:planning:persistence
npm run gate:planning:mock
npx tsc --noEmit -p tsconfig.planning.json
```

Host SwiftData runners use Xcode's macOS SDK through checked-in shell scripts and an in-memory `ModelContainer`; production verification additionally builds both app schemes:

```sh
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /Volumes/SSD/Xcode_Build/planning-swiftdata-mylifeos \
  CODE_SIGNING_ALLOWED=NO build
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme 'mylifeos Personal' \
  -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /Volumes/SSD/Xcode_Build/planning-swiftdata-personal \
  CODE_SIGNING_ALLOWED=NO build
```

---

## Task 0 — Authorize the Exception and Repair Gate Governance

**Files:** `scripts/check-milestone-gate.ts`, `scripts/check-milestone-gate.test.ts`, `docs/RMP-Roadmap.md`, `docs/FreezePolicy.md`, generated `docs/MilestoneDashboard.md`, `package.json`.

- [ ] RED: add tests for a `Freeze Exception` Roadmap section requiring ID, parent, trigger, scope, and `Current` status; current exception must override CBP4 without entering normal milestone order.
- [ ] RED: prove an invalid/unapproved exception cannot override CBP4 and a Frozen exception restores CBP4.
- [ ] RED: prove generic `npm run gate` evaluates the Current exception instead of throwing on CBP4; register CBP4 governance so after exception Freeze it reports a normal yellow CBP4 gate rather than `Unknown milestone`.
- [ ] Implement a separate exception spec/result path with the seven MDS columns and a `gate:planning:swiftdata` command; retain `nextMilestone("CBP3")` unchanged.
- [ ] Register CBP2-EX1 Current and its exact allowed paths; generate Dashboard, never edit it by hand.
- [ ] Run `npx vitest run scripts/check-milestone-gate.test.ts`; expect all gate tests green and Dashboard's only Allowed Next Step to be CBP2-EX1.
- [ ] Commit `chore: authorize CBP2 SwiftData exception`.

## Task 1 — MDS Step 1: Knowledge Library

**Files:** `docs/PlanningSwiftDataKnowledgeLibrary.md`, `src/core/planning-swiftdata-knowledge-library/{types,library,validate-library,index}.ts`, colocated test.

- [ ] RED command: `npx vitest run src/core/planning-swiftdata-knowledge-library`; expected failure is missing module exports.
- [ ] Cover 13 record kinds, shared metadata, ID references, ordering, immutable kinds, one mainline, source-selection rules, migration states, crash states, fingerprints, and forbidden dependencies.
- [ ] Keep the library pure: no Repository/SwiftData/FileManager/UserDefaults/UI/AI/network/state saving.
- [ ] GREEN: focused Vitest plus `npx tsc --noEmit -p tsconfig.planning.json`.
- [ ] Commit `feat: define SwiftData persistence knowledge`.

## Task 2 — MDS Step 2: Contract, Internal Ports, and Fixtures

**Files:** `docs/PlanningSwiftDataAdapterContract.md`, `src/core/planning-swiftdata-contract/{types,schema,validate-contract,index}.ts`, colocated test, `tests/fixtures/planning-swiftdata/*.json`.

- [ ] RED command: `npx vitest run src/core/planning-swiftdata-contract`; expected failure is missing validators/schemas.
- [ ] Define versioned source descriptors, eligibility/conflict results, semantic identity, import request/plan, `started/completed/failed/conflict` ledger, prepared/verified/completed receipts, bootstrap states, non-blocking `legacyReconciliationWarning`, blocking `selectionConflict`, and redacted errors.
- [ ] Define `PlanningMigrationImporting` and `PlanningBootstrapStateProviding` semantics separately from ordinary saves.
- [ ] Define every crash point and retry transition; require `migrationId` row ownership and fresh-context fingerprint verification.
- [ ] Add valid/invalid fixtures for multi-file-goal conflict, changed source, partial prepared import, immutable-ID collision, and UserDefaults-only failure.
- [ ] GREEN: focused Vitest plus Planning TypeScript check.
- [ ] Commit `feat: define SwiftData migration contract`.

## Task 3 — MDS Steps 3-4: Pure Migration Engine and Unit Tests

**Files:** `src/core/planning-swiftdata-engine/{planning-swiftdata-engine,index}.ts`, colocated test, `tests/kernel/planning-swiftdata-engine.acceptance.test.ts`.

- [ ] RED command: `npx vitest run src/core/planning-swiftdata-engine tests/kernel/planning-swiftdata-engine.acceptance.test.ts`; expected failure is missing Engine.
- [ ] Implement pure selection and two-phase transition planning; no I/O, saving, model provider, UI, or free generation.
- [ ] Test zero/one/multiple File goals, `active+draft`, `paused+draft`, `completed+active`, same-rank semantic match/no-match/multiple-match, File/UserDefaults mismatch, no-op, resume prepared, cleanup failed, complete verified, and post-completion source conflict.
- [ ] GREEN: focused Vitest and Planning TypeScript check.
- [ ] Commit `feat: plan SwiftData migration transitions`.

## Task 4 — Swift Mirror of the New Contract

**MDS Step 5 begins.**

**Files:** `PlanningSwiftData/PlanningSwiftDataMigrationContract.swift`, `scripts/run-planning-swiftdata-swiftc.sh`, `scripts/test-planning-swiftdata-contract.swift`, runner shell script, `tests/kernel/planning-swiftdata-contract.acceptance.test.ts`.

- [ ] RED: run the new shell runner; expected compile failure is missing Swift mirror types.
- [ ] Decode the same valid fixtures and reject the same invalid fixtures as TypeScript. Reuse frozen aggregate types.
- [ ] Runner command is `./scripts/run-planning-swiftdata-contract-tests.sh`. The shared helper uses `xcrun --sdk macosx swiftc`, `-swift-version 5`, warnings-as-errors, the Xcode-effective actor-isolation/upcoming-feature fingerprint pinned by architecture tests, and a temporary build directory.
- [ ] GREEN: Swift runner, source-contract Vitest, Planning TypeScript check.
- [ ] Commit `feat: mirror SwiftData migration contract`.

## Task 5 — SwiftData Records, Versioned Schema, and Container

**Files:** `PlanningSwiftDataRecords.swift`, `PlanningSwiftDataSchema.swift`, `PlanningSwiftDataContainer.swift`, Swift record test and runner.

- [ ] RED: in-memory schema test fails because records/container do not exist.
- [ ] Add the 13 approved formal record types plus minimal aggregate-root metadata. Include stable ID, schema/entity versions, timestamps, goal/reference IDs, order, status, payload, and optional `migrationId` ownership.
- [ ] Use `VersionedSchema` and an explicit `SchemaMigrationPlan` even though V1 has no migration stage yet.
- [ ] Immutable record IDs are not allowed to rely on SwiftData unique upsert. Query and reject duplicates explicitly.
- [ ] Container task includes production URL, protection expectations for SQLite, WAL, and SHM artifacts, in-memory configuration, and injected store-creation failure.
- [ ] GREEN command: `./scripts/run-planning-swiftdata-record-tests.sh`.
- [ ] Commit `feat: add Planning SwiftData schema`.

## Task 6 — Aggregate Codec, Ordering, and Fingerprints

**Files:** `PlanningSwiftDataCodec.swift`, codec Swift test and runner, `tests/kernel/planning-swiftdata-codec.acceptance.test.ts`.

- [ ] RED: round-trip test fails because codec is absent.
- [ ] Map every frozen aggregate field without loss using normalized record rows; payload encoding is allowed only per entity, not as an authoritative whole-aggregate blob.
- [ ] Store a resulting aggregate checkpoint in append-only Event history for bounded recovery, while normalized rows remain current authority.
- [ ] Canonical fingerprints must be stable across record fetch ordering.
- [ ] Test duplicate/dangling IDs, stable order, all optional values, checkpoint mismatch, and valid fixture round-trip.
- [ ] GREEN: codec runner, acceptance Vitest, Planning TypeScript check.
- [ ] Commit `feat: map Planning aggregates to SwiftData`.

## Task 7 — Ordinary Single-Writer Repository

**Files:** `PlanningSwiftDataRepository.swift`, ordinary repository Swift test/runner, TS integration wrapper.

- [ ] RED: in-memory save/load/list tests fail because adapter is absent.
- [ ] Implement frozen `PlanningAggregateRepository` on one `@ModelActor`; one bootstrap instance owns the only writer context.
- [ ] In one transaction: fetch/version check, run frozen validation/commit planning, reject immutable collisions, replace current rows, append Event/history, save.
- [ ] Test first save, next-version save, stale writer, concurrent stale calls, list, load, rollback, save failure injection, and fresh refetch after rollback.
- [ ] GREEN: `./scripts/run-planning-swiftdata-repository-tests.sh`, frozen CBP2 full regression, Planning TypeScript check.
- [ ] Commit `feat: add Planning SwiftData repository`.

## Task 8 — History, Idempotency, Recovery, and Internal Import Port

**Files:** extend repository only within new module, recovery/import Swift test/runner.

- [ ] RED: duplicate immutable ID, repeated command, corrupted current rows, prepared import, and recovery checkpoint tests fail.
- [ ] Same immutable ID + same/different content must never update an existing history row; both repeat and concurrent insert cases are tested.
- [ ] Implement idempotent processed-command receipts, current/event consistency, checkpoint recovery, read-only recovery when no valid checkpoint exists, and `PlanningMigrationImporting`.
- [ ] Privileged import preserves a validated high aggregate version/event sequence; ordinary save rules remain unchanged.
- [ ] GREEN: recovery/import runner plus Tasks 7 and frozen CBP2 regressions.
- [ ] Commit `feat: preserve SwiftData Planning history`.

## Task 9 — Read-Only FileRepository Source and Goal Selection

**Files:** `PlanningLegacyFileSource.swift`, File source Swift test/runner.

- [ ] RED: tests for zero, `active+draft`, `paused+draft`, `completed+active`, same-rank ties with one/no/multiple semantic matches, candidate-set drift, corrupt goal, and load/list mismatch fail.
- [ ] Use only frozen `list/load`; do not inspect private commit directories or physical hashes.
- [ ] Produce validated source descriptors and explicit conflict, never latest-wins.
- [ ] Preserve the old physical store as an undeleted archive because the frozen port cannot enumerate every physical commit.
- [ ] GREEN: File source runner and frozen FileRepository regression.
- [ ] Commit `feat: read legacy Planning file source`.

## Task 10 — UserDefaults Mapper and Read-Only Fallback Repository

**Files:** `PlanningLegacyUserDefaultsSource.swift`, `PlanningLegacyReadOnlyRepository.swift`, mapper/fallback Swift test/runner.

- [ ] RED: first import, optional-old fields, corrupt root, deterministic Goal/entity IDs, ambiguous milestone title, stable Action IDs, and save rejection fail.
- [ ] Inject a data-source protocol; production reads only `expedition_blueprint_v1` and only `.expedition`.
- [ ] Map accepted GoalPathArchitecture, GoalReadinessProfile, StartingPointCurrentPosition, relevant generated levels, and Action links. Ambiguous titles are conflict, never guessed.
- [ ] The fallback repository supports `load/list` from a successfully mapped snapshot and rejects `save/recover` with a structured read-only error. Undecodable data yields `unavailable`, not the old writable UI path.
- [ ] GREEN: UserDefaults/fallback runner; source test proves no write/remove API.
- [ ] Commit `feat: map legacy expedition snapshot`.

## Task 11 — Two-Phase Migration Orchestrator and Crash Recovery

**Files:** `PlanningLegacyMigration.swift`, migration Swift test/runner, `tests/kernel/planning-legacy-migration.integration.test.ts`.

- [ ] RED: cover all source-selection cases and crashes before A, after A, during verify, before B, after B, cleanup failure, retry, and source changed after completion.
- [ ] Orchestrator depends only on source ports, pure plan, `PlanningMigrationImporting`, and clock/ID providers.
- [ ] Resume `started` by fresh-context verification; remove only rows tagged with that migration ID on mismatch; record failure in a second transaction.
- [ ] Verify File aggregate version/events unchanged. UserDefaults creation appends one migration Event.
- [ ] GREEN: migration runner, migration Vitest, Tasks 7-10 regressions.
- [ ] Commit `feat: migrate Planning data transactionally`.

## Task 12 — Bootstrap State Machine and Repository Selection

**Files:** `PlanningPersistenceBootstrap.swift`, bootstrap Swift test/runner.

- [ ] RED: verified SwiftData, File migration, UserDefaults migration, prepared-resume, File fallback, mapped read-only fallback, read-only conflict, and unavailable tests fail.
- [ ] Implement one lazy bootstrap Repository conforming to the frozen Coordinator port and `PlanningBootstrapStateProviding`.
- [ ] Backing behavior is explicit: ready→SwiftData read/write; File migration failure→FileRepository read/write through Coordinator until retry; mapped UserDefaults failure→legacy read-only; conflict→read-only; undecodable/bootstrap failure→unavailable. None of these states enables UserDefaults `.expedition` writes.
- [ ] If the selected File source changes before completion, discard its prepared rows and plan a fresh migration from the new validated fingerprint. A change after completion remains conflict.
- [ ] Never claim SwiftData authority or enable ordinary SwiftData writes before completed verification.
- [ ] GREEN: bootstrap runner plus migration/repository regressions.
- [ ] Commit `feat: bootstrap Planning persistence authority`.

## Task 13 — Pre-Change CBP3 and Legacy Entry Architecture Review

**Files:** validate/update `docs/PlanningCoordinatorCutoverExceptionArchitectureReview.md`, create source audit test.

- [ ] Enumerate every reachable `.expedition` mutation callsite; explicitly exclude the unreachable `LegacyStarterGuidePage` only with source evidence.
- [ ] Classify each mutation as formal Planning Command migration, non-authoritative legacy projection, or read-only-after-cutover UI.
- [ ] Revalidate the existing FAILED review evidence for hard-coded FileRepository composition, active HomeView legacy positioning callback, Insight bridge, Blueprint/Dragon editors and callbacks, BlueprintLevelRoute reverse sync, and bridge-mediated writers.
- [ ] Confirm the exact frozen-file/function allowlist matches the Task 0 Dashboard exception scope. If audit discovers another path, stop and return to Task 0 governance/reapproval before any code change.
- [ ] Commit `docs: authorize Planning cutover entry exception`.

## Task 14 — Fail-Closed Store Guard and Restricted Projection

**Files:** `ExpeditionBlueprintModels.swift`, new guard/projection tests and runner.

- [ ] RED: parameterize every Store mutator and prove `.expedition` changes `root` and UserDefaults today; add startup-window and delayed-callback cases.
- [ ] Install a fail-closed `.expedition` policy in Store initialization. Every mutator checks before any `root` mutation; a guard only in `persist()` is forbidden.
- [ ] Keep all non-expedition mutations byte-for-byte equivalent and writable.
- [ ] Add a restricted authoritative projection API that updates only the in-memory `.expedition` display snapshot, never persists, and cannot enable a mutator.
- [ ] Test unknown/bootstrapping/ready/File fallback/read-only/conflict/unavailable states, `onAppear`/`onDisappear`/`onChange`, and stale AI completion; all remain blocked.
- [ ] Commit `feat: fail closed legacy expedition writes`.

## Task 15 — Bootstrap Composition and Coordinator Projection

**Files:** `PlanningCoordinator.swift`, `PlanningMockFlowDependencies.swift`, new production projection adapter, focused Coordinator tests.

- [ ] RED: default Coordinator still constructs FileRepository and no projection is published after load/save.
- [ ] Compose the lazy bootstrap Repository at the existing unique seam.
- [ ] Inject a narrow projection-publishing protocol; after successful load/save, publish aggregate display data through the restricted non-persistent API.
- [ ] Do not change Commands, flow state, reducer, presenter, or generator semantics.
- [ ] Run focused Coordinator integration, bootstrap regression, and CBP3 full regression.
- [ ] Commit `feat: compose verified Planning persistence`.

## Task 16 — Home and Active Starter Completion Entry

**Files:** `HomeView.swift` and focused source/integration tests; `StarterGuidePage.swift` only if the pre-change allowlist proves a necessary callback signature change.

- [ ] RED: prove active `PlanningMockFlowContainer` completion calls `startStarterGuideStartingPointAI()` and can reach `updateStartingPointPosition`.
- [ ] Remove the duplicate legacy positioning launch because CBP3 already completed positioning through Coordinator.
- [ ] Preserve the completion/navigation outcome without any `.expedition` Store write.
- [ ] Prove `LegacyStarterGuidePage` remains unreachable and unchanged.
- [ ] Run focused test and CBP3 full regression.
- [ ] Commit `fix: close duplicate Planning positioning entry`.

## Task 17 — Insight Goal Entry

**Files:** `InsightPageLayout.swift`, `InsightGoalBlueprintBridge.swift`, focused source/integration tests.

- [ ] RED: prove `onOpenBlueprintMap` can resolve `.expedition` and overwrite it through bridge mutations.
- [ ] With no mainline, redirect to Coordinator goal input. With an existing mainline, expose continue-current or explicit read-only guidance; do not invent an unsupported replace-goal Command.
- [ ] Keep navigation-payload behavior and non-expedition legacy slots unchanged.
- [ ] Prove the bridge rejects/does not issue `.expedition` Store mutations.
- [ ] Commit `fix: route Insight goals through Planning entry`.

## Task 18 — Blueprint Legacy Planning Surfaces

**Files:** `BlueprintPageLayout.swift`, focused source/UI-state tests.

- [ ] RED: enumerate `.expedition` creation, rename, delete, draft commit, chat/extract, generation, feedback, and level-edit actions that currently mutate Store.
- [ ] For `.expedition`, redirect supported navigation to Coordinator and make unsupported legacy editors visibly read-only/disabled. No control may report success and rely on the guard to discard it.
- [ ] Continue displaying the Coordinator-published projection. Non-expedition territories retain existing behavior.
- [ ] Guard automatic bootstrap and delayed AI callbacks before they invoke a mutator.
- [ ] Commit `fix: make legacy expedition blueprint read only`.

## Task 19 — Dragon Detail, Reverse Sync, and Bridge Writers

**Files:** `DragonLairTerritoryDetailPage.swift`, `BlueprintLevelRoutePage.swift`, `TerritoryPlanningBlueprintBridge.swift`, focused source/integration tests.

- [ ] RED: prove Dragon edits/chat/extract/onDisappear and BlueprintLevelRoute onAppear/onChange reverse sync reach `.expedition` Store mutations.
- [ ] Make unsupported `.expedition` Dragon editors explicitly read-only and keep non-expedition behavior.
- [ ] Stop `.expedition` automatic reverse sync; supported explicit Step edits must use a legal Coordinator Command or remain read-only.
- [ ] Prevent bridge `.expedition` mutation while preserving non-expedition previews.
- [ ] Test stale async callbacks and Action changes cannot mutate the Store root.
- [ ] Commit `fix: remove remaining expedition write bypasses`.

## Task 20 — Final Source Audit and Cutover Integration

**Files:** source audit and end-to-end integration tests only. No allowlist correction is permitted in this task; newly required scope returns to Task 0 and independent approval.

- [ ] Source audit proves every reachable `.expedition` mutation is Coordinator Command, restricted projection, or visibly read-only; UI/AI/Engine imports no SwiftData/concrete Repository.
- [ ] End-to-end test covers fresh UserDefaults migration, File fallback during retry, verified SwiftData cutover, relaunch before bootstrap resolution, delayed callbacks, projection refresh, and no UserDefaults write.
- [ ] Run every Task 14-19 focused suite and `npm run test:planning:mock:full`.
- [ ] Obtain specification and quality reviews for the complete entry diff before Architecture Review.
- [ ] Commit `test: verify Planning single-entry cutover`.

## Task 21 — MDS Step 6: Architecture Review and Builds

**Files:** `docs/PlanningSwiftDataArchitectureReview.md`, `tests/kernel/planning-swiftdata-architecture.acceptance.test.ts`, `package.json`.

- [ ] Add `test:planning:swiftdata:full` covering Tasks 1-20.
- [ ] Prove 13 normalized records, single `@ModelActor`, one transaction boundary, immutable history, verified cutover, no dual-write/delete, one mainline, redacted errors, Coordinator-only formal writes, and no remote sync.
- [ ] Prove CBP1 semantics and CBP2 FileRepository artifacts match frozen baselines; retain the separately reviewed timeout-test fix.
- [ ] Run `npm run test:planning:swiftdata:full`, `npm run test:planning:mock:full`, both targeted Planning gates, TypeScript check, `git diff --check`.
- [ ] Run both exact `xcodebuild` commands above. Record Xcode/Swift versions and actual test counts.
- [ ] Architecture Review must be PASS before Freeze.
- [ ] Commit `docs: pass Planning SwiftData architecture review`.

## Task 22 — MDS Step 7: Freeze

**Files:** `docs/Milestones/CBP2-EX1.md`, `docs/FreezePolicy.md`, `docs/RMP-Roadmap.md`, `docs/CHANGELOG.md`, gate tests/script, generated Dashboard.

- [ ] Record every MDS stage and exact evidence; freeze new modules and the exact entry allowlist.
- [ ] While CBP2-EX1 is still Current and complete, run generic `npm run gate`; it must be green.
- [ ] Mark CBP2-EX1 Frozen and regenerate Dashboard to restore CBP4.
- [ ] Run `npm run gate:planning:swiftdata`, CBP2 gate, CBP3 gate, full SwiftData/Mock regressions, M1-M6 required regressions, Golden Dataset, complete Vitest, lint, credential/scope audit, and both app builds.
- [ ] After advancement, generic `npm run gate` must report the registered unimplemented CBP4 as a normal yellow gate, never throw `Unknown milestone`; this is next-work status, not a database failure.
- [ ] Obtain final independent spec and quality reviews.
- [ ] Commit `chore: freeze CBP2 SwiftData exception`.

## Completion Claim

Only after Task 22 may the agreed Closed Beta Planning database/data-model scope be reported as 100%: 13 normalized record kinds, frozen version/event semantics, verified two-source migration, crash recovery, one active mainline, one Coordinator formal write path, no dual-write/delete, full regressions, and both Debug builds are proven.
