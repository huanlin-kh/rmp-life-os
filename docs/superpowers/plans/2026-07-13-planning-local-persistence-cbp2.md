# Planning Local Persistence (CBP2) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Use superpowers:test-driven-development wherever the MDS step permits tests, superpowers:systematic-debugging for unexpected failures, and superpowers:verification-before-completion before every commit. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Persist frozen CBP1 Planning aggregates locally on iOS through a versioned JSON repository that atomically commits snapshots and Event deltas, rejects stale writers, recovers valid history, and never silently resets user data.

**Architecture:** TypeScript owns persistence rules, Contract schemas, and cross-language fixtures. Swift mirrors the Contract, a pure Persistence Engine produces validated Commit Plans, and one `PlanningFileRepository` actor is the only filesystem adapter. Each Goal uses immutable version directories and an atomically replaced `HEAD.json`; the global index is a rebuildable cache.

**Tech Stack:** TypeScript 5, Vitest 4, JSON Schema Draft 2020-12, Ajv, Swift 5, Foundation, CryptoKit SHA-256, Application Support JSON/JSONL files, shell-compiled Swift test runners, the MDS milestone gate, and Xcode iOS Simulator builds.

---

## Scope and baseline constraints

- Work only in `/Users/macmini/.config/superpowers/worktrees/my-life-os真身/planning-local-persistence-cbp2` on `codex/planning-local-persistence-cbp2`.
- Start from frozen CBP1 commit `0672f1f4`; do not modify frozen CBP1 source under `src/core/planning-*` or `mylifeos/mylifeos/Models/Planning`.
- Do not modify frozen M1-M6 source.
- Do not add Planning UI, ViewModels, Coordinator, real AI, network sync, UserDefaults, SwiftData, Core Data, SQLite, import/export, delete, migration, retention cleanup, or application-layer encryption.
- `FileManager` may appear only in `PlanningFileRepository.swift` inside CBP2 source.
- Accepted baseline: 15 full-suite Vitest failures, 11 repository-wide TypeScript diagnostics, 26 lint warnings, and 7 lockfile audit findings. CBP2 must not increase any count or add a Planning diagnostic.
- After Task 0, run the documented yellow-gate assertion before every task and stop if `docs/MilestoneDashboard.md` no longer names `CBP2: Planning Local Persistence` as the Allowed Next Step. The gate intentionally exits `1` until Freeze turns green.
- Do not run `npm audit fix` or upgrade unrelated dependencies.

## Required commit sequence

1. `chore: register planning persistence gate`
2. `feat: add planning persistence knowledge library`
3. `feat: define planning persistence contract`
4. `feat: add Swift planning persistence engine`
5. `test: verify planning persistence engine`
6. `feat: add planning file repository`
7. `test: integrate planning persistence recovery`
8. `test: review planning persistence architecture`
9. `docs: freeze planning local persistence`

---

### Task 0: Register CBP2 as the authorized MDS work unit

**Files:**
- Modify: `scripts/check-milestone-gate.ts`
- Modify: `scripts/check-milestone-gate.test.ts`
- Modify: `package.json`
- Modify: `tsconfig.planning.json`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Verify the frozen entry point**

```bash
npm run gate:planning
rg -n "Allowed Next Step|Planning Local Persistence" docs/MilestoneDashboard.md
git status --short --branch
```

Expected: CBP1 is green, the only allowed next step is `Planning Local Persistence (CBP2)`, and the worktree is clean.

- [ ] **Step 2: Write failing CBP2 gate tests**

```ts
test("routes CBP1 to CBP2 and CBP2 to the next phase", () => {
  expect(nextMilestone("CBP1")).toBe("CBP2");
  expect(nextMilestone("CBP2")).toBe("Planning Mock Flow (CBP3)");
});

test("keeps CBP2 as the only allowed step until green", () => {
  const dashboard = renderDashboard([
    milestoneResult("M6", "GREEN"),
    milestoneResult("CBP1", "GREEN"),
    milestoneResult("CBP2", "YELLOW"),
  ]);
  expect(dashboard).toContain("| CBP2 |");
  expect(dashboard).toContain("- CBP2: Planning Local Persistence");
  expect(dashboard).not.toContain("- Planning Mock Flow (CBP3)");
});
```

- [ ] **Step 3: Run RED**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: FAIL because CBP2 is not registered.

- [ ] **Step 4: Register CBP2 without changing prior milestone specs**

Add this `MilestoneSpec` after CBP1:

```ts
{
  id: "CBP2",
  name: "Planning Local Persistence",
  docs: {
    library: ["docs/PlanningPersistenceKnowledgeLibrary.md"],
    contract: ["docs/PlanningPersistenceContract.md"],
    freeze: "docs/Milestones/CBP2.md",
  },
  paths: {
    library: ["src/core/planning-persistence-knowledge-library"],
    contract: ["src/core/planning-persistence-contract/validate-persistence-fixture.ts"],
    engine: ["mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceEngine.swift"],
  },
  tests: {
    library: ["src/core/planning-persistence-knowledge-library/planning-persistence-knowledge-library.test.ts"],
    contract: ["tests/kernel/planning-persistence-contract.acceptance.test.ts"],
    engine: ["tests/kernel/planning-persistence-engine.acceptance.test.ts"],
    unit: ["tests/kernel/planning-persistence-engine.acceptance.test.ts"],
    integration: ["tests/kernel/planning-persistence-repository.integration.test.ts"],
    architecture: ["tests/kernel/planning-persistence-architecture.acceptance.test.ts"],
  },
},
```

Route CBP1 green + CBP2 yellow to `CBP2: Planning Local Persistence`; route CBP2 green to `Planning Mock Flow (CBP3)`. Add scripts:

```json
"gate:planning:persistence": "tsx scripts/check-milestone-gate.ts CBP2",
"test:planning:persistence": "vitest run src/core/planning-persistence-knowledge-library src/core/planning-persistence-contract tests/kernel/planning-persistence-contract.acceptance.test.ts tests/kernel/planning-persistence-engine.acceptance.test.ts tests/kernel/planning-persistence-repository.integration.test.ts tests/kernel/planning-persistence-architecture.acceptance.test.ts"
```

Extend `tsconfig.planning.json` with both explicit roots:

```json
"src/core/planning-persistence-knowledge-library/**/*.ts",
"src/core/planning-persistence-contract/**/*.ts"
```

- [ ] **Step 5: Verify yellow working gate**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
set +e
npm run gate:planning:persistence
gate_status=$?
set -e
test "$gate_status" -eq 1
rg -n "CBP2: Planning Local Persistence" docs/MilestoneDashboard.md
```

Expected: gate tests pass; CBP2 is yellow only for missing later artifacts.

- [ ] **Step 6: Commit**

```bash
git add scripts/check-milestone-gate.ts scripts/check-milestone-gate.test.ts package.json tsconfig.planning.json docs/MilestoneDashboard.md
git commit -m "chore: register planning persistence gate"
```

---

### Task 1: Build the Persistence Knowledge Library (MDS Step 1)

**Files:**
- Create: `docs/PlanningPersistenceKnowledgeLibrary.md`
- Create: `src/core/planning-persistence-knowledge-library/types.ts`
- Create: `src/core/planning-persistence-knowledge-library/library.ts`
- Create: `src/core/planning-persistence-knowledge-library/validate-library.ts`
- Create: `src/core/planning-persistence-knowledge-library/index.ts`
- Create: `src/core/planning-persistence-knowledge-library/planning-persistence-knowledge-library.test.ts`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Document immutable rules**

Record root format `1`, `Planning/v1`, safe percent-encoded Goal components, `v########` commits, filenames, SHA-256, `.complete` protection, 16 MiB Aggregate limit, 256 KiB Event limit, version-plus-one saves, Event continuity, recovery order, quarantine without deletion, index rebuild, ten errors, and five warnings. Explicitly forbid Repository, FileManager, UI, AI, network, UserDefaults, SwiftData, and CBP1 semantic changes.

- [ ] **Step 2: Write failing Library tests**

```ts
expect(PLANNING_PERSISTENCE_RULES.storageFormatVersion).toBe(1);
expect(PLANNING_PERSISTENCE_RULES.rootComponents).toEqual(["Planning", "v1"]);
expect(formatCommitDirectory(1)).toBe("v00000001");
expect(formatCommitDirectory(99_999_999)).toBe("v99999999");
expect(() => formatCommitDirectory(100_000_000)).toThrow("COMMIT_VERSION_OUT_OF_RANGE");
expect(encodeGoalPathComponent("goal/../中文")).toBe("goal%2F%2E%2E%2F%E4%B8%AD%E6%96%87");
expect(decodeGoalPathComponent(encodeGoalPathComponent("goal/../中文"))).toBe("goal/../中文");
expect(PLANNING_PERSISTENCE_RULES.recoveryOrder).toEqual([
  "primary_head", "backup_head", "descending_commits",
]);
expect(validatePlanningPersistenceKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
```

Negative copies reject duplicate errors, missing warnings, non-SHA-256 hashing, weaker protection, unsafe encoding, invalid byte limits, version gaps, and silent reset.

- [ ] **Step 3: Run RED**

```bash
npx vitest run src/core/planning-persistence-knowledge-library/planning-persistence-knowledge-library.test.ts
```

Expected: FAIL because the Library does not exist.

- [ ] **Step 4: Implement readonly rules**

```ts
export type PlanningPersistenceErrorCode =
  | "GOAL_NOT_FOUND" | "VERSION_CONFLICT" | "AGGREGATE_INVALID"
  | "EVENT_SEQUENCE_INVALID" | "UNSUPPORTED_SCHEMA_VERSION"
  | "ENCODING_FAILED" | "INTEGRITY_MISMATCH"
  | "FILE_PROTECTION_FAILED" | "IO_OPERATION_FAILED" | "STORE_CORRUPTED";

export type PlanningPersistenceWarningCode =
  | "RECOVERED_FROM_BACKUP_HEAD" | "RECOVERED_FROM_HISTORICAL_COMMIT"
  | "CORRUPT_ARTIFACT_QUARANTINED" | "INDEX_REBUILT" | "INDEX_UPDATE_DEFERRED";
```

Path encoding operates on UTF-8 bytes, preserves only ASCII alphanumerics plus `- _ ~`, uses uppercase hex, and rejects malformed percent sequences.

- [ ] **Step 5: Verify and commit**

```bash
npx vitest run src/core/planning-persistence-knowledge-library/planning-persistence-knowledge-library.test.ts
npx tsc --noEmit -p tsconfig.planning.json
set +e
npm run gate:planning:persistence
gate_status=$?
set -e
test "$gate_status" -eq 1
rg -n "CBP2: Planning Local Persistence" docs/MilestoneDashboard.md
git add docs/PlanningPersistenceKnowledgeLibrary.md src/core/planning-persistence-knowledge-library docs/MilestoneDashboard.md
git commit -m "feat: add planning persistence knowledge library"
```

Expected: Library green; Contract remains yellow.

---

### Task 2: Define Contract, schemas, fixtures, and Swift mirrors (MDS Step 2)

**Files:**
- Create: `docs/PlanningPersistenceContract.md`
- Create: `src/core/planning-persistence-contract/types.ts`
- Create: `src/core/planning-persistence-contract/schema-registry.ts`
- Create: `src/core/planning-persistence-contract/validate-schema.ts`
- Create: `src/core/planning-persistence-contract/validate-persistence-fixture.ts`
- Create: `src/core/planning-persistence-contract/index.ts`
- Create: `src/core/planning-persistence-contract/schemas/persistence-common.schema.json`
- Create: `src/core/planning-persistence-contract/schemas/persistence-head.schema.json`
- Create: `src/core/planning-persistence-contract/schemas/persistence-metadata.schema.json`
- Create: `src/core/planning-persistence-contract/schemas/persistence-index.schema.json`
- Create: `src/core/planning-persistence-contract/schemas/persistence-fixture.schema.json`
- Create: `tests/fixtures/planning-persistence/valid/*.json`
- Create: `tests/fixtures/planning-persistence/invalid/*.json`
- Create: `tests/kernel/planning-persistence-contract.acceptance.test.ts`
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceKnowledge.swift`
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceContract.swift`
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceFixtureValidator.swift`
- Create: `scripts/test-planning-persistence-contract-fixtures.swift`
- Create: `scripts/run-planning-persistence-contract-tests.sh`
- Modify: `package.json`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Document every Contract field**

Define Head, Metadata, Index, SaveRequest, CommitPlan, CommitReceipt, LoadResult, GoalSummary, RecoveryResult, Error, Warning, and Repository protocol. Public values contain relative artifact identifiers only and never absolute paths or underlying errors.

- [ ] **Step 2: Write 5 valid and 10 invalid fixtures before validators**

Valid fixtures: first commit, sequential commit, two-Goal sorted index, recovered load, and version-conflict error. Invalid fixtures: unsafe path, Goal mismatch, version gap, malformed hash, Event gap, unsupported format, absolute public path, duplicate index Goal, unsorted index, and silent-reset recovery. Each invalid envelope declares its exact expected code.

- [ ] **Step 3: Run RED**

```bash
npx vitest run tests/kernel/planning-persistence-contract.acceptance.test.ts
```

Expected: FAIL because schemas and validators are absent.

- [ ] **Step 4: Implement TypeScript Contract and AJV validation**

```ts
export interface PlanningPersistenceHead {
  storageFormatVersion: 1;
  goalId: string;
  aggregateVersion: number;
  commitDirectory: string;
  commitHash: string;
}

export interface PlanningPersistenceMetadata {
  storageFormatVersion: 1;
  schemaVersion: string;
  goalId: string;
  aggregateVersion: number;
  parentAggregateVersion: number | null;
  parentCommitHash: string | null;
  aggregateHash: string;
  eventDeltaHash: string;
  eventVersionStart: number;
  eventVersionEnd: number;
  normalizedText: string;
  goalStatus: string;
  updatedAt: string;
  committedAt: string;
  commitHash: string;
}
```

AJV performs structural checks. Business validation handles safe paths, hashes, versions, uniqueness, sort order, public-error redaction, and recovery semantics.

- [ ] **Step 5: Write RED Swift fixture runner, then mirrors**

```bash
chmod +x scripts/run-planning-persistence-contract-tests.sh
./scripts/run-planning-persistence-contract-tests.sh
```

Expected before Swift implementation: compile failure. Implement `Codable`, `Equatable`, `Sendable` mirrors and:

```swift
protocol PlanningAggregateRepository: Sendable {
    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt
    func load(goalId: String) async throws -> PlanningLoadResult
    func list() async throws -> [PlanningGoalSummary]
    func recover(goalId: String) async throws -> PlanningRecoveryResult
}
```

The runner prints `{"failures":[],"invalidRejected":10,"validPassed":5}`. Contract files cannot reference SwiftUI, SwiftData, CryptoKit, or FileManager.

- [ ] **Step 6: Verify and commit**

```bash
npx vitest run tests/kernel/planning-persistence-contract.acceptance.test.ts
./scripts/run-planning-persistence-contract-tests.sh
npx tsc --noEmit -p tsconfig.planning.json
set +e
npm run gate:planning:persistence
gate_status=$?
set -e
test "$gate_status" -eq 1
rg -n "CBP2: Planning Local Persistence" docs/MilestoneDashboard.md
git add docs/PlanningPersistenceContract.md src/core/planning-persistence-contract tests/fixtures/planning-persistence tests/kernel/planning-persistence-contract.acceptance.test.ts mylifeos/mylifeos/Models/PlanningPersistence scripts/test-planning-persistence-contract-fixtures.swift scripts/run-planning-persistence-contract-tests.sh package.json docs/MilestoneDashboard.md
git commit -m "feat: define planning persistence contract"
```

Expected: TypeScript and Swift agree on 15 fixtures; Contract green; Engine yellow.

---

### Task 3: Add deterministic encoding and pure Engine (MDS Step 3)

**Files:**
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceEncoding.swift`
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceValidator.swift`
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceIndexCodec.swift`
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceEngine.swift`
- Create: `scripts/compile-planning-persistence-engine.sh`

- [ ] **Step 1: Implement deterministic primitives**

Use sorted-key JSON, UTF-8 JSONL with one trailing newline per Event, lowercase CryptoKit SHA-256, safe Goal encoding, and `v%08d` versions in `1...99_999_999`. No filesystem access is permitted.

- [ ] **Step 2: Implement Validator and Index Codec**

Validator checks decoded values and exact bytes. Index Codec sorts by `updatedAt` descending then `goalId` ascending and rejects duplicates. Both are pure.

- [ ] **Step 3: Implement Engine**

```swift
enum PlanningPersistenceEngine {
    static func makeCommitPlan(
        request: PlanningSaveRequest,
        storedHead: PlanningPersistenceHead?,
        encodedAggregate: Data,
        encodedEventDelta: Data
    ) throws -> PlanningCommitPlan
}
```

Enforce expected version, target = stored + 1, Goal agreement, frozen Aggregate validation, exact delta Event versions, byte limits, supported schemas, deterministic metadata, and hash chain. Return relative components only and exclude transaction IDs.

- [ ] **Step 4: Compile and inspect boundaries**

```bash
chmod +x scripts/compile-planning-persistence-engine.sh
./scripts/compile-planning-persistence-engine.sh
if rg -n "FileManager|UserDefaults|SwiftData|SwiftUI|URLSession" mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceEngine.swift mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceValidator.swift mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceIndexCodec.swift; then
  exit 1
fi
set +e
npm run gate:planning:persistence
gate_status=$?
set -e
test "$gate_status" -eq 1
rg -n "CBP2: Planning Local Persistence" docs/MilestoneDashboard.md
```

Expected: compile passes, the search returns no matches, and Unit remains yellow because its acceptance test is absent.

- [ ] **Step 5: Commit**

```bash
git add mylifeos/mylifeos/Models/PlanningPersistence scripts/compile-planning-persistence-engine.sh
git commit -m "feat: add Swift planning persistence engine"
```

---

### Task 4: Verify the Persistence Engine (MDS Step 4)

**Files:**
- Create: `scripts/test-planning-persistence-engine.swift`
- Create: `scripts/run-planning-persistence-engine-tests.sh`
- Create: `tests/kernel/planning-persistence-engine.acceptance.test.ts`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Write Swift tests before correcting Engine behavior**

Use the frozen valid Aggregate fixture and cover exactly 14 cases: first commit; linked version two; deterministic plan; stale expected version; target version gap; missing Event; duplicate Event; wrong Aggregate ID; unsupported schema; oversized Aggregate; oversized Event; safe encoding of hostile Goal ID; changed hash after changed bytes; and redacted public errors.

The executable prints `{"failures":[],"passed":14}`.

- [ ] **Step 2: Run RED**

```bash
chmod +x scripts/run-planning-persistence-engine-tests.sh
./scripts/run-planning-persistence-engine-tests.sh
```

Expected: at least one assertion identifies a missing invariant in the first Engine implementation.

- [ ] **Step 3: Make minimal Engine corrections**

Change only Encoding, Validator, Index Codec, or Engine files needed by the concrete failure. Do not add Repository or filesystem logic.

- [ ] **Step 4: Add Vitest wrapper**

```ts
test("passes all Swift Persistence Engine cases", () => {
  const output = execFileSync("./scripts/run-planning-persistence-engine-tests.sh", { encoding: "utf8" });
  expect(JSON.parse(output)).toEqual({ failures: [], passed: 14 });
});

test("keeps the Engine pure", () => {
  const source = readFileSync(enginePath, "utf8");
  expect(source).not.toMatch(/FileManager|UserDefaults|SwiftData|SwiftUI|URLSession/);
});
```

- [ ] **Step 5: Verify and commit**

```bash
npx vitest run tests/kernel/planning-persistence-engine.acceptance.test.ts
./scripts/run-planning-persistence-engine-tests.sh
set +e
npm run gate:planning:persistence
gate_status=$?
set -e
test "$gate_status" -eq 1
rg -n "CBP2: Planning Local Persistence" docs/MilestoneDashboard.md
git add scripts/test-planning-persistence-engine.swift scripts/run-planning-persistence-engine-tests.sh tests/kernel/planning-persistence-engine.acceptance.test.ts mylifeos/mylifeos/Models/PlanningPersistence docs/MilestoneDashboard.md
git commit -m "test: verify planning persistence engine"
```

Expected: 14/14 pass; Engine and Unit green; Integration yellow.

---

### Task 5: Implement the File Repository adapter

**Files:**
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceFailureInjection.swift`
- Create: `mylifeos/mylifeos/Models/PlanningPersistence/PlanningFileRepository.swift`

- [ ] **Step 1: Define deterministic adapter seams**

```swift
enum PlanningPersistenceFailurePoint: String, Codable, CaseIterable, Sendable {
    case afterStagingDirectory
    case afterAggregateWrite
    case afterEventWrite
    case afterMetadataWrite
    case afterStagedValidation
    case afterCommitMove
    case afterBackupHeadReplace
    case afterPrimaryHeadReplace
    case beforeIndexReplace
    case afterIndexReplace
}
```

The initializer accepts root URL, `@Sendable` failure hook, `@Sendable` protection hook, transaction-ID provider, and ISO-time provider. Production defaults use Application Support, no failure, `.complete`, UUID, and current time.

- [ ] **Step 2: Implement the only filesystem actor**

```swift
actor PlanningFileRepository: PlanningAggregateRepository {
    func save(_ request: PlanningSaveRequest) async throws -> PlanningCommitReceipt
    func load(goalId: String) async throws -> PlanningLoadResult
    func list() async throws -> [PlanningGoalSummary]
    func recover(goalId: String) async throws -> PlanningRecoveryResult
}
```

`save` stages Aggregate/Event/metadata, reads them back, moves the immutable commit, replaces backup head then primary head, and updates the rebuildable index. Build every URL from validated relative components; never append raw Goal ID.

`load` tries primary head, backup head, then descending commits. It repairs only after a full commit validates. `recover` runs the same algorithm explicitly. `list` validates or rebuilds index and returns `STORE_CORRUPTED` if any Goal lacks a valid commit. Move corrupt and orphan staging artifacts to quarantine without deletion; retain all commits.

- [ ] **Step 3: Compile full Swift slice**

```bash
swiftc -parse-as-library -emit-module mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift mylifeos/mylifeos/Models/PlanningPersistence/*.swift -module-name PlanningPersistence -o "${TMPDIR:-/tmp}/PlanningPersistence.swiftmodule"
```

Expected: exit 0 without UI or app-state dependencies.

- [ ] **Step 4: Verify I/O isolation and commit**

```bash
rg -l "FileManager" mylifeos/mylifeos/Models/PlanningPersistence
git add mylifeos/mylifeos/Models/PlanningPersistence/PlanningPersistenceFailureInjection.swift mylifeos/mylifeos/Models/PlanningPersistence/PlanningFileRepository.swift
git commit -m "feat: add planning file repository"
```

Expected: the search prints only `PlanningFileRepository.swift`.

---

### Task 6: Add real-filesystem integration and recovery tests (MDS Step 5)

**Files:**
- Create: `scripts/test-planning-persistence-repository.swift`
- Create: `scripts/run-planning-persistence-repository-tests.sh`
- Create: `tests/kernel/planning-persistence-repository.integration.test.ts`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Write real-filesystem integration runner**

Use one unique temporary root per test. Cover exactly 17 cases: first save/load; sequential save/history; two-Goal isolation; deterministic list; concurrent version conflict; corrupt primary head; corrupt current Aggregate; corrupt Event delta; broken parent hash; corrupt index rebuild; missing index rebuild; unrecoverable Goal; hostile Goal path; redacted public error; all protection requests; orphan staging quarantine; and the complete failure-point matrix.

For all ten failure points, the next load must return a complete old or new version. The runner prints:

```json
{"failures":[],"failurePointsPassed":10,"passed":17}
```

- [ ] **Step 2: Run RED**

```bash
chmod +x scripts/run-planning-persistence-repository-tests.sh
./scripts/run-planning-persistence-repository-tests.sh
```

Expected: a concrete transaction or recovery case fails before corrections.

- [ ] **Step 3: Correct only proven gaps**

Fix Repository sequencing. Change Engine/Contract only if the failing case cannot express an approved invariant; rerun all earlier Contract and Engine commands after such a change.

- [ ] **Step 4: Add Vitest wrapper and verify**

```ts
test("passes real-file transaction and recovery cases", () => {
  const output = execFileSync("./scripts/run-planning-persistence-repository-tests.sh", { encoding: "utf8" });
  expect(JSON.parse(output)).toEqual({ failures: [], failurePointsPassed: 10, passed: 17 });
});
```

```bash
npx vitest run tests/kernel/planning-persistence-repository.integration.test.ts
./scripts/run-planning-persistence-repository-tests.sh
npm run test:planning:persistence
set +e
npm run gate:planning:persistence
gate_status=$?
set -e
test "$gate_status" -eq 1
rg -n "CBP2: Planning Local Persistence" docs/MilestoneDashboard.md
```

Expected: Library through Integration green; Architecture and Freeze yellow.

- [ ] **Step 5: Commit**

```bash
git add scripts/test-planning-persistence-repository.swift scripts/run-planning-persistence-repository-tests.sh tests/kernel/planning-persistence-repository.integration.test.ts mylifeos/mylifeos/Models/PlanningPersistence docs/MilestoneDashboard.md
git commit -m "test: integrate planning persistence recovery"
```

---

### Task 7: Complete Architecture Review (MDS Step 6)

**Files:**
- Create: `tests/kernel/planning-persistence-architecture.acceptance.test.ts`
- Create: `docs/PlanningPersistenceArchitectureReview.md`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Write failing architecture tests**

```ts
expect(fileManagerMatches).toEqual([
  "mylifeos/mylifeos/Models/PlanningPersistence/PlanningFileRepository.swift",
]);
expect(allPersistenceSource).not.toMatch(/UserDefaults|SwiftData|SwiftUI|URLSession|OpenAI|Anthropic|Gemini/);
expect(allPersistenceSource).not.toMatch(/PlanningCoordinator|ExpeditionBlueprintStore/);
expect(engineSource).not.toMatch(/FileManager|write\(|moveItem|replaceItem/);
expect(repositorySource).toContain("actor PlanningFileRepository");
expect(repositorySource).toContain("PlanningPersistenceEngine.makeCommitPlan");
expect(changedFrozenCBP1Files).toEqual([]);
expect(changedFrozenM1M6Files).toEqual([]);
```

Also reject `absolutePath`, `underlyingError`, raw bytes, and UI fields in public Contract source; require deterministic runners and a complete review document.

- [ ] **Step 2: Run RED**

```bash
npx vitest run tests/kernel/planning-persistence-architecture.acceptance.test.ts
```

Expected: FAIL because `docs/PlanningPersistenceArchitectureReview.md` is missing.

- [ ] **Step 3: Write MDS review evidence**

Record PASS for Library authority, pure Engine, only Repository I/O, legal/redacted Contract, unpolluted ConversationState/CBP1, no LLM/network/UI/database, complete Aggregate/Event/hash history, and complete aggregate/commit/schema/storage versions. Record baseline exceptions and explicitly defer Coordinator, UI, AI, sync, delete, migration, and encryption.

- [ ] **Step 4: Verify targeted suite**

```bash
npx vitest run tests/kernel/planning-persistence-architecture.acceptance.test.ts
npm run test:planning:persistence
npx tsc --noEmit -p tsconfig.planning.json
./scripts/run-planning-persistence-contract-tests.sh
./scripts/run-planning-persistence-engine-tests.sh
./scripts/run-planning-persistence-repository-tests.sh
set +e
npm run gate:planning:persistence
gate_status=$?
set -e
test "$gate_status" -eq 1
rg -n "CBP2: Planning Local Persistence" docs/MilestoneDashboard.md
```

Expected: all exit 0; only Freeze remains yellow.

- [ ] **Step 5: Verify Xcode**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath .derivedData-planning-persistence CODE_SIGNING_ALLOWED=NO build
```

Expected: `BUILD SUCCEEDED`; no warning originates in `Models/PlanningPersistence`.

- [ ] **Step 6: Commit**

```bash
git add tests/kernel/planning-persistence-architecture.acceptance.test.ts docs/PlanningPersistenceArchitectureReview.md docs/MilestoneDashboard.md
git commit -m "test: review planning persistence architecture"
```

---

### Task 8: Freeze CBP2 and verify completion (MDS Step 7)

**Files:**
- Create: `docs/Milestones/CBP2.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/CHANGELOG.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `package.json`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Verify all pre-freeze artifacts**

```bash
test -f docs/PlanningPersistenceKnowledgeLibrary.md
test -f docs/PlanningPersistenceContract.md
test -f docs/PlanningPersistenceArchitectureReview.md
test -d src/core/planning-persistence-knowledge-library
test -d src/core/planning-persistence-contract
test -d mylifeos/mylifeos/Models/PlanningPersistence
test -d tests/fixtures/planning-persistence
npm run test:planning:persistence
```

Expected: every check exits 0.

- [ ] **Step 2: Add freeze and regression records**

Create `docs/Milestones/CBP2.md` with `Status: Frozen`, actual evidence, frozen artifacts, and `Allowed Next Module: Planning Mock Flow (CBP3)`. Add a Freeze Policy requiring `npm run test:planning:persistence`. Add changelog entry. Mark CBP2 Frozen and CBP3 Current without changing earlier records.

Add:

```json
"test:planning:persistence:full": "npm run test:planning:persistence && npm run test:planning:swift && ./scripts/run-planning-persistence-contract-tests.sh && ./scripts/run-planning-persistence-engine-tests.sh && ./scripts/run-planning-persistence-repository-tests.sh"
```

- [ ] **Step 3: Run fresh targeted/upstream verification**

```bash
npm run test:planning:persistence:full
npx tsc --noEmit -p tsconfig.planning.json
npm run test:m6
npm run test:golden-dataset
npm run gate:planning:persistence
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath .derivedData-planning-persistence CODE_SIGNING_ALLOWED=NO build
```

Expected: all exit 0; Dashboard shows CBP2 green and only `Planning Mock Flow (CBP3)` next.

- [ ] **Step 4: Compare repository-wide diagnostics**

```bash
npm test
npx tsc --noEmit
npm run lint
npm audit
```

Expected: only 15 accepted Vitest failures, 11 TypeScript diagnostics, 26 lint warnings, and 7 audit findings. `npm audit` is diagnostic only.

- [ ] **Step 5: Audit scope, whitespace, and secrets**

```bash
git diff --name-only 0672f1f4...HEAD
git diff --check 0672f1f4...HEAD
git diff --name-only 0672f1f4...HEAD -- src/core/planning-knowledge-library src/core/planning-contract src/core/planning-state-machine mylifeos/mylifeos/Models/Planning
git grep -n -I -E '(sk-[A-Za-z0-9_-]{20,}|AIza[0-9A-Za-z_-]{30,}|gh[pousr]_[A-Za-z0-9]{30,}|BEGIN .*PRIVATE KEY)' HEAD -- . || true
```

Expected: only CBP2/gate/governance files changed; frozen CBP1 diff is empty; formatting and credential audits are clean.

- [ ] **Step 6: Commit freeze**

```bash
git add docs/Milestones/CBP2.md docs/FreezePolicy.md docs/CHANGELOG.md docs/RMP-Roadmap.md docs/MilestoneDashboard.md package.json
git commit -m "docs: freeze planning local persistence"
```

- [ ] **Step 7: Final clean-tree verification**

```bash
git status --short --branch
git log --oneline --decorate -12
npm run test:planning:persistence:full
npm run gate:planning:persistence
```

Expected: clean branch, required commit order visible, CBP2 green, and no CBP3 implementation started.
