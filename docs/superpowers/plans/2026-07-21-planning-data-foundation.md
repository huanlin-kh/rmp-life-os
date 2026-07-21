# Planning Data Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the Closed Beta `.expedition` Planning data loop from TypeScript authority through SwiftData persistence, idempotent legacy migration, `PlanningCoordinator`, recovery, and freeze evidence.

**Architecture:** TypeScript defines the Planning knowledge, contracts, JSON Schema, fixtures, and pure transition engine. Swift mirrors those contracts, stores normalized records through a single aggregate transaction repository, migrates only the accepted `.expedition` legacy snapshot, and exposes planning state exclusively through `PlanningCoordinator`. SwiftData is authoritative only after migration and read-back verification succeed.

**Tech Stack:** TypeScript 5, Vitest 4, Swift 5, SwiftData, SwiftUI, shell-based Swift tests, Xcode iOS Simulator Debug build.

---

## Scope and Execution Rules

- Execute in a dedicated worktree created from commit `d0181b06`; the current worktree contains unrelated user changes.
- Re-read `docs/MilestoneDashboard.md` and `docs/RMP-Module-Development-Standard.md` before Task 1.
- Do not modify M1-M6 frozen core modules. New Planning files live in new directories. If cutover requires a frozen file, stop and apply the repository Exception Rule before editing it.
- Follow TDD for every production behavior: add one failing test, run it and confirm the expected failure, add minimal code, rerun, then refactor.
- Do not migrate non-`.expedition` `UserDefaults`, implement M7, add remote sync, or add Learning Kernel entities.
- Commit only the files named in each task. Check `git diff --cached --name-only` before every commit.

## File Map

### TypeScript authority

- `docs/PlanningDataKnowledgeLibrary.md`: Planning data vocabulary, lifecycle rules, invariants, and migration knowledge.
- `src/core/planning-knowledge-library/types.ts`: knowledge metadata types.
- `src/core/planning-knowledge-library/library.ts`: canonical statuses, entity requirements, and relationship rules.
- `src/core/planning-knowledge-library/validate-library.ts`: library integrity validator.
- `src/core/planning-knowledge-library/index.ts`: public exports.
- `src/core/planning-knowledge-library/planning-knowledge-library.test.ts`: MDS Step 1 tests.
- `docs/PlanningDataContract.md`: command, patch, event, version, and error contract.
- `src/core/planning-contract/types.ts`: aggregate and protocol types.
- `src/core/planning-contract/schema.ts`: JSON Schema constants.
- `src/core/planning-contract/validate-planning-contract.ts`: runtime structural and invariant validation.
- `src/core/planning-contract/index.ts`: public exports.
- `src/core/planning-contract/planning-contract.test.ts`: MDS Step 2 tests.
- `tests/fixtures/planning/valid-aggregate.json`: shared valid aggregate.
- `tests/fixtures/planning/invalid-multiple-current-stage.json`: shared invalid aggregate.
- `tests/fixtures/planning/invalid-dangling-reference.json`: shared invalid aggregate.
- `src/core/planning-state-machine/planning-state-machine.ts`: pure Patch/Event engine.
- `src/core/planning-state-machine/index.ts`: public exports.
- `src/core/planning-state-machine/planning-state-machine.test.ts`: MDS Steps 3-4 tests.

### Swift delivery

- `mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift`: Swift mirror DTOs and fixture validation.
- `mylifeos/mylifeos/Models/Planning/PlanningStateTransition.swift`: pure Swift transition mirror governed by the shared fixtures.
- `mylifeos/mylifeos/Models/Planning/PlanningSwiftDataModels.swift`: SwiftData records and schema container list.
- `mylifeos/mylifeos/Models/Planning/PlanningRepository.swift`: repository port, SwiftData adapter, transaction and consistency checks.
- `mylifeos/mylifeos/Models/Planning/PlanningLegacyPayload.swift`: minimal decoder for `expedition_blueprint_v1`.
- `mylifeos/mylifeos/Models/Planning/PlanningMigration.swift`: deterministic mapper and idempotent migration.
- `mylifeos/mylifeos/Models/Planning/PlanningCoordinator.swift`: single application entry and ViewState projection.
- `mylifeos/mylifeos/Models/Planning/PlanningBootstrap.swift`: container/bootstrap/cutover selection.
- `mylifeos/mylifeos/Models/Planning/PlanningLegacyCommandAdapter.swift`: converts current `.expedition` Swift values into Planning commands without giving legacy storage write authority.
- `scripts/test-planning-contract-mirror.swift`: shared-fixture Swift test executable.
- `scripts/run-planning-contract-mirror-test.sh`: mirror test runner.
- `scripts/test-planning-swiftdata.swift`: in-memory repository and transaction tests.
- `scripts/run-planning-swiftdata-test.sh`: SwiftData test runner.
- `scripts/test-planning-migration.swift`: migration/recovery tests.
- `scripts/run-planning-migration-test.sh`: migration test runner.
- `tests/kernel/planning-data-foundation.integration.test.ts`: repository-level artifact and fixture integration guard.
- `tests/kernel/planning-data-foundation.architecture.test.ts`: single-entry/direct-storage architecture guard.
- `docs/Audit/PlanningDataFoundationArchitectureReview.md`: MDS Step 6 evidence.
- `docs/Milestones/PlanningDataFoundation.md`: milestone checklist and evidence.
- `docs/FreezePolicy.md`: append Planning Data Foundation freeze paths.
- `docs/CHANGELOG.md`: record the Closed Beta data foundation.

## Task 0: Create an Isolated Worktree

**Files:** None.

- [ ] **Step 1: Confirm the source commit and dirty state**

Run:

```bash
git rev-parse --short HEAD
git status --short
```

Expected: HEAD includes design commit `d0181b06`; status may show unrelated user work.

- [ ] **Step 2: Create the implementation worktree**

Run from the repository root:

```bash
git worktree add /Volumes/SSD/MyProjects/my-life-os-planning-data -b codex/planning-data-foundation d0181b06
```

Expected: a clean worktree on `codex/planning-data-foundation`.

- [ ] **Step 3: Re-read gates in the new worktree**

Run:

```bash
cd /Volumes/SSD/MyProjects/my-life-os-planning-data
sed -n '1,220p' docs/MilestoneDashboard.md
sed -n '1,320p' docs/RMP-Module-Development-Standard.md
git status --short
```

Expected: `Allowed Next Step` is `Closed Beta Preparation`; worktree status is empty.

## Task 1: MDS Step 1 — Planning Data Knowledge Library

**Files:**

- Create: `docs/PlanningDataKnowledgeLibrary.md`
- Create: `src/core/planning-knowledge-library/types.ts`
- Create: `src/core/planning-knowledge-library/library.ts`
- Create: `src/core/planning-knowledge-library/validate-library.ts`
- Create: `src/core/planning-knowledge-library/index.ts`
- Test: `src/core/planning-knowledge-library/planning-knowledge-library.test.ts`

- [ ] **Step 1: Write the failing library integrity test**

Create the test with these assertions:

```ts
import { describe, expect, test } from "vitest";
import {
  PLANNING_ENTITY_RULES,
  PLANNING_RELATIONSHIP_RULES,
  validatePlanningKnowledgeLibrary,
} from "./index";

describe("Planning Data Knowledge Library", () => {
  test("passes complete library validation", () => {
    expect(validatePlanningKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
  });

  test("defines every Closed Beta Planning entity", () => {
    expect(PLANNING_ENTITY_RULES.map((rule) => rule.entityType)).toEqual([
      "goal", "roadmap", "roadmap_version", "stage", "quest", "milestone", "step",
      "positioning_session", "ai_generation", "planning_event", "user_correction",
      "today_action_link", "migration",
    ]);
  });

  test("uses ids rather than display titles for relationships", () => {
    expect(PLANNING_RELATIONSHIP_RULES.every((rule) => rule.referenceField.endsWith("Id"))).toBe(true);
  });

  test("rejects duplicate entity rules", () => {
    const duplicate = [PLANNING_ENTITY_RULES[0], PLANNING_ENTITY_RULES[0]];
    expect(validatePlanningKnowledgeLibrary({ entityRules: duplicate }).errors)
      .toContain("Duplicate Planning entityType: goal");
  });
});
```

- [ ] **Step 2: Run the test and verify RED**

Run:

```bash
npx vitest run src/core/planning-knowledge-library/planning-knowledge-library.test.ts
```

Expected: FAIL because `./index` does not exist.

- [ ] **Step 3: Add the minimal knowledge types and canonical rules**

Define these exact public types in `types.ts`:

```ts
export type PlanningEntityType =
  | "goal" | "roadmap" | "roadmap_version" | "stage" | "quest" | "milestone" | "step"
  | "positioning_session" | "ai_generation" | "planning_event" | "user_correction"
  | "today_action_link" | "migration";

export interface PlanningEntityRule {
  entityType: PlanningEntityType;
  requiredFields: readonly string[];
  allowedStatuses: readonly string[];
  immutable: boolean;
}

export interface PlanningRelationshipRule {
  childType: PlanningEntityType;
  parentType: PlanningEntityType;
  referenceField: string;
  cardinality: "one" | "zero_or_one" | "many";
}

export interface PlanningKnowledgeValidation { ok: boolean; errors: string[] }
```

In `library.ts`, export 13 entity rules in the order asserted above. Every rule must require `id`, `schemaVersion`, `entityVersion`, `createdAt`, and `updatedAt`. Add entity-specific statuses from `docs/data-schema.md`, including Goal, Roadmap, Stage, Quest, Milestone, Step, PositioningSession, and AIGeneration. Set `roadmap_version` and `planning_event` to `immutable: true`. Export relationship rules for `roadmap.goalId`, `stage.roadmapId`, `quest.stageId`, `milestone.questId`, `step.milestoneId`, and `today_action_link.stepId`.

Implement `validatePlanningKnowledgeLibrary` so it rejects duplicate entity types, missing shared fields, empty status lists for stateful entities, non-ID relationship fields, and relationships that reference unknown entity types. Re-export everything from `index.ts`.

- [ ] **Step 4: Document the library without adding implementation policy**

`docs/PlanningDataKnowledgeLibrary.md` must state:

```text
Scope: one Closed Beta .expedition aggregate.
Canonical hierarchy: Goal -> RoadmapVersion -> Roadmap -> Stage -> Quest -> Milestone -> Step.
Shared fields: stable ID, schema version, entity version, created time, updated time.
History: RoadmapVersion and PlanningEvent are append-only.
Authority: the library owns rules; UI, AI, Engine, Repository, and SwiftData do not.
Migration: only accepted .expedition data may enter through validated import.
```

- [ ] **Step 5: Run the library test and verify GREEN**

Run:

```bash
npx vitest run src/core/planning-knowledge-library/planning-knowledge-library.test.ts
npx tsc --noEmit
```

Expected: the library test passes and TypeScript exits 0.

- [ ] **Step 6: Commit MDS Step 1 only**

```bash
git add docs/PlanningDataKnowledgeLibrary.md src/core/planning-knowledge-library
git diff --cached --name-only
git commit -m "feat: add planning data knowledge library"
```

Expected staged paths: only the six Task 1 files.

## Task 2: MDS Step 2 — Planning Contract, Schema, and Fixtures

**Files:**

- Create: `docs/PlanningDataContract.md`
- Create: `src/core/planning-contract/types.ts`
- Create: `src/core/planning-contract/schema.ts`
- Create: `src/core/planning-contract/validate-planning-contract.ts`
- Create: `src/core/planning-contract/index.ts`
- Create: `tests/fixtures/planning/valid-aggregate.json`
- Create: `tests/fixtures/planning/invalid-multiple-current-stage.json`
- Create: `tests/fixtures/planning/invalid-dangling-reference.json`
- Test: `src/core/planning-contract/planning-contract.test.ts`

- [ ] **Step 1: Write failing aggregate and command contract tests**

```ts
import { describe, expect, test } from "vitest";
import valid from "../../../tests/fixtures/planning/valid-aggregate.json";
import multipleCurrent from "../../../tests/fixtures/planning/invalid-multiple-current-stage.json";
import dangling from "../../../tests/fixtures/planning/invalid-dangling-reference.json";
import {
  validatePlanningAggregate,
  validatePlanningCommand,
  validatePlanningPatch,
} from "./index";

describe("Planning Data Contract", () => {
  test("accepts the shared valid aggregate", () => {
    expect(validatePlanningAggregate(valid)).toEqual({ ok: true, errors: [] });
  });

  test("rejects two current stages", () => {
    expect(validatePlanningAggregate(multipleCurrent).errors)
      .toContain("Active roadmap must have exactly one current stage");
  });

  test("rejects dangling ids", () => {
    expect(validatePlanningAggregate(dangling).errors)
      .toContain("Stage stage-1 references missing roadmap roadmap-missing");
  });

  test("requires command id and expected version", () => {
    expect(validatePlanningCommand({ type: "linkTodayAction" }).ok).toBe(false);
  });

  test("rejects patches without one event candidate", () => {
    expect(validatePlanningPatch({ upserts: [], event: null }).ok).toBe(false);
  });
});
```

- [ ] **Step 2: Run the test and verify RED**

```bash
npx vitest run src/core/planning-contract/planning-contract.test.ts
```

Expected: FAIL because contract files and fixtures do not exist.

- [ ] **Step 3: Define the public contract types**

Create `types.ts` with concrete serializable DTOs. Use ISO-8601 strings for TypeScript timestamps and raw strings for statuses at the persistence boundary. The central shapes are:

```ts
export interface VersionedRecord {
  id: string;
  schemaVersion: number;
  entityVersion: number;
  createdAt: string;
  updatedAt: string;
}

export interface PlanningGoal extends VersionedRecord {
  originalText: string;
  normalizedText: string;
  successDefinition: string;
  deadline: string;
  optionalContext: string | null;
  status: "draft" | "analyzing" | "ready_for_positioning" | "active" | "paused" | "completed";
  activeRoadmapVersionId: string | null;
}

export interface PlanningRoadmap extends VersionedRecord {
  goalId: string;
  versionId: string;
  pathType: "linear" | "parallel" | "iterative" | "exploratory" | "maintenance" | "hybrid";
  status: "generating" | "ready" | "active" | "replanning" | "failed" | "archived";
  confidence: number;
  warnings: string[];
  activeStageId: string | null;
}

export interface PlanningStage extends VersionedRecord {
  roadmapId: string;
  title: string;
  summary: string;
  stateBefore: string;
  stateAfter: string;
  goalContribution: string;
  entryEvidence: string[];
  completionEvidence: string[];
  dependencyIds: string[];
  parallelStageIds: string[];
  status: "upcoming" | "current" | "completed" | "skipped";
  order: number;
}

export interface PlanningQuest extends VersionedRecord {
  goalId: string; roadmapVersionId: string; stageId: string; title: string; objective: string;
  whyNow: string; estimatedEffort: string; completionCriteria: string[];
  status: "generating" | "ready" | "active" | "blocked" | "completed" | "replaced";
  generationId: string | null;
}

export interface PlanningMilestone extends VersionedRecord {
  questId: string; title: string; objective: string; completionEvidence: string[];
  dependencyIds: string[]; status: "locked" | "ready" | "active" | "completed" | "skipped";
  order: number; generationId: string | null;
}

export interface PlanningStep extends VersionedRecord {
  milestoneId: string; title: string; instruction: string; completionCriterion: string;
  estimatedMinutes: number; order: number;
  status: "pending" | "today" | "in_progress" | "completed" | "blocked";
  isRecommended: boolean; generationId: string | null;
}

export interface PlanningAggregate {
  aggregateVersion: number;
  goal: PlanningGoal;
  roadmap: PlanningRoadmap;
  roadmapVersions: Array<VersionedRecord & { goalId: string; snapshotJSON: string; parentVersionId: string | null }>;
  stages: PlanningStage[];
  quests: PlanningQuest[];
  milestones: PlanningMilestone[];
  steps: PlanningStep[];
  positioningSessions: Array<VersionedRecord & { goalId: string; roadmapVersionId: string; currentStageId: string | null; status: string }>;
  aiGenerations: Array<VersionedRecord & { goalId: string; responsibility: string; requestFingerprint: string; promptVersion: string; model: string; status: string }>;
  events: PlanningEvent[];
  corrections: Array<VersionedRecord & { targetEntityId: string; status: string }>;
  todayActionLinks: Array<VersionedRecord & { stepId: string; taskItemId: string; unlinkedAt: string | null }>;
}

export type PlanningCommandType =
  | "importLegacyPlanning" | "commitAcceptedRoadmap" | "resolvePositioning"
  | "setCurrentQuest" | "setMilestones" | "setSteps" | "linkTodayAction" | "recordGeneration";

export interface PlanningCommand {
  commandId: string;
  aggregateId: string;
  expectedAggregateVersion: number;
  actor: "user" | "system_migration";
  occurredAt: string;
  type: PlanningCommandType;
  payload: Record<string, unknown>;
}

export interface PlanningEvent extends VersionedRecord {
  aggregateId: string; commandId: string; actor: string; eventType: string;
  fromStatus: string | null; toStatus: string | null; payload: Record<string, unknown>;
  resultingAggregateVersion: number;
}

export interface PlanningPatch {
  upserts: Array<{ entityType: string; record: Record<string, unknown> }>;
  event: PlanningEvent;
}

export interface PlanningCommitReceipt {
  commandId: string; aggregateId: string; resultingAggregateVersion: number; eventId: string;
}
```

- [ ] **Step 4: Add JSON Schema, fixtures, and validators**

Export `PLANNING_AGGREGATE_JSON_SCHEMA`, `PLANNING_COMMAND_JSON_SCHEMA`, and `PLANNING_PATCH_JSON_SCHEMA` from `schema.ts`. Set `additionalProperties: false` on command and top-level aggregate objects; require every field declared above.

Build the valid fixture with one active Goal, one active Roadmap, three Stages with exactly one `current`, no Quest yet, one RoadmapVersion, and one import event. Create the two invalid fixtures by changing only the tested invariant.

Implement validators that:

```ts
validatePlanningAggregate(value: unknown): { ok: boolean; errors: string[] }
validatePlanningCommand(value: unknown): { ok: boolean; errors: string[] }
validatePlanningPatch(value: unknown): { ok: boolean; errors: string[] }
```

Aggregate validation must check required fields, unique IDs per collection, positive versions, roadmap-to-goal and stage-to-roadmap references, dependency references, exactly one current Stage for an active Roadmap, no more than one open Quest, Step-to-Milestone references, and TodayActionLink-to-Step references.

- [ ] **Step 5: Document permissions and failure semantics**

`docs/PlanningDataContract.md` must define each command's allowed actor, expected-version requirement, patch shape, event requirement, and these error codes:

```text
INVALID_COMMAND
INVALID_AGGREGATE
INVALID_PATCH
STALE_AGGREGATE_VERSION
DUPLICATE_COMMAND
ILLEGAL_TRANSITION
DANGLING_REFERENCE
PERSISTENCE_FAILURE
MIGRATION_FAILURE
READ_ONLY_RECOVERY
```

- [ ] **Step 6: Run contract verification and commit**

```bash
npx vitest run src/core/planning-contract/planning-contract.test.ts
npx tsc --noEmit
git add docs/PlanningDataContract.md src/core/planning-contract tests/fixtures/planning
git diff --cached --name-only
git commit -m "feat: define planning data contract"
```

Expected: tests and type check pass; commit contains only Task 2 files.

## Task 3: MDS Steps 3-4 — Pure Planning State Machine

**Files:**

- Create: `src/core/planning-state-machine/planning-state-machine.ts`
- Create: `src/core/planning-state-machine/index.ts`
- Test: `src/core/planning-state-machine/planning-state-machine.test.ts`

- [ ] **Step 1: Write failing transition tests**

```ts
import { describe, expect, test } from "vitest";
import valid from "../../../tests/fixtures/planning/valid-aggregate.json";
import { runPlanningStateTransition } from "./index";

describe("Planning state machine", () => {
  test("creates one versioned event for a legal today-action link", () => {
    const result = runPlanningStateTransition(valid, {
      commandId: "cmd-link-1", aggregateId: valid.goal.id,
      expectedAggregateVersion: valid.aggregateVersion, actor: "user",
      occurredAt: "2026-07-21T00:00:00.000Z", type: "linkTodayAction",
      payload: { stepId: "step-1", taskItemId: "远征-expedition-lv-1" },
    });
    expect(result.ok).toBe(true);
    if (result.ok) {
      expect(result.patch.event.commandId).toBe("cmd-link-1");
      expect(result.patch.event.resultingAggregateVersion).toBe(valid.aggregateVersion + 1);
      expect(result.patch.upserts).toHaveLength(1);
    }
  });

  test("rejects stale expected versions", () => {
    const result = runPlanningStateTransition(valid, {
      commandId: "cmd-stale", aggregateId: valid.goal.id,
      expectedAggregateVersion: 0, actor: "user",
      occurredAt: "2026-07-21T00:00:00.000Z", type: "linkTodayAction",
      payload: { stepId: "step-1", taskItemId: "task-1" },
    });
    expect(result).toMatchObject({ ok: false, error: { code: "STALE_AGGREGATE_VERSION" } });
  });
});
```

Extend the valid fixture in Task 2 with one Quest, one Milestone, and `step-1` before running this task.

- [ ] **Step 2: Run tests and verify RED**

```bash
npx vitest run src/core/planning-state-machine/planning-state-machine.test.ts
```

Expected: FAIL because the state-machine module does not exist.

- [ ] **Step 3: Implement the minimal pure engine**

Export this result boundary:

```ts
export type PlanningTransitionResult =
  | { ok: true; patch: PlanningPatch }
  | { ok: false; error: { code: string; message: string } };
```

`runPlanningStateTransition(current, command)` must:

1. validate current aggregate and command;
2. compare `expectedAggregateVersion` to `current.aggregateVersion`;
3. reject an already-present `commandId` with `DUPLICATE_COMMAND`;
4. dispatch the eight command types declared in Task 2;
5. create deterministic record IDs from `commandId` plus entity role;
6. increment modified entity versions and the aggregate version exactly once;
7. create exactly one event candidate;
8. validate the produced patch before returning success.

The engine may import only Planning library/contract modules. It must not import `fs`, database packages, AI services, Swift code, or UI code.

- [ ] **Step 4: Add one test per command and error branch**

Add focused tests for `importLegacyPlanning`, `commitAcceptedRoadmap`, `resolvePositioning`, `setCurrentQuest`, `setMilestones`, `setSteps`, `linkTodayAction`, `recordGeneration`, duplicate command, illegal status transition, missing reference, and invalid fingerprint. Each success test asserts one event and one aggregate-version increment.

- [ ] **Step 5: Verify and commit the pure engine**

```bash
npx vitest run src/core/planning-state-machine/planning-state-machine.test.ts
npx vitest run src/core/planning-knowledge-library src/core/planning-contract src/core/planning-state-machine
npx tsc --noEmit
git add src/core/planning-state-machine tests/fixtures/planning/valid-aggregate.json
git diff --cached --name-only
git commit -m "feat: add planning state machine"
```

Expected: all Planning core tests pass; no persistence file is present yet.

## Task 4: Shared Fixtures and Swift Contract Mirror

**Files:**

- Create: `mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift`
- Create: `mylifeos/mylifeos/Models/Planning/PlanningStateTransition.swift`
- Create: `scripts/test-planning-contract-mirror.swift`
- Create: `scripts/run-planning-contract-mirror-test.sh`

- [ ] **Step 1: Write a failing Swift fixture runner**

The executable must load all three JSON fixtures and assert:

```swift
let valid = try PlanningAggregateDTO.decodeAndValidate(data: validData)
require(valid.goal.id == "goal-1", "decodes valid shared aggregate")
requireThrows("rejects multiple current stages") {
    _ = try PlanningAggregateDTO.decodeAndValidate(data: multipleCurrentData)
}
requireThrows("rejects dangling roadmap reference") {
    _ = try PlanningAggregateDTO.decodeAndValidate(data: danglingData)
}
let transition = try PlanningStateTransition.run(
    current: valid,
    command: .fixtureLinkTodayAction(commandId: "cmd-swift-link", expectedVersion: valid.aggregateVersion)
)
require(transition.event.resultingAggregateVersion == valid.aggregateVersion + 1, "mirrors version increment")
require(transition.event.commandId == "cmd-swift-link", "mirrors command-event binding")
print("PASS PlanningContractMirror")
```

The shell runner must compile only Foundation-compatible Planning mirror code:

```bash
#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$(mktemp -t planning-contract-mirror)"
trap 'rm -f "$OUT"' EXIT
xcrun swiftc -parse-as-library \
  "$ROOT/scripts/test-planning-contract-mirror.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift" \
  "$ROOT/mylifeos/mylifeos/Models/Planning/PlanningStateTransition.swift" \
  -o "$OUT"
"$OUT" "$ROOT/tests/fixtures/planning"
```

- [ ] **Step 2: Run and verify RED**

```bash
chmod +x scripts/run-planning-contract-mirror-test.sh
./scripts/run-planning-contract-mirror-test.sh
```

Expected: FAIL because `PlanningContractModels.swift` does not exist.

- [ ] **Step 3: Implement Codable mirror DTOs and validation**

Create Codable/Equatable DTOs matching every Task 2 public field. Implement:

```swift
enum PlanningContractValidationError: Error, Equatable {
    case missingReference(String)
    case invalidCurrentStageCount(Int)
    case duplicateID(String)
    case invalidVersion(String)
}

extension PlanningAggregateDTO {
    static func decodeAndValidate(data: Data) throws -> Self {
        let value = try JSONDecoder.planning.decode(Self.self, from: data)
        try value.validate()
        return value
    }

    func validate() throws {
        guard aggregateVersion > 0 else { throw PlanningContractValidationError.invalidVersion("aggregate") }
        let roadmapIDs = Set([roadmap.id])
        for stage in stages where !roadmapIDs.contains(stage.roadmapId) {
            throw PlanningContractValidationError.missingReference("Stage \(stage.id) references missing roadmap \(stage.roadmapId)")
        }
        if roadmap.status == "active" {
            let count = stages.filter { $0.roadmapId == roadmap.id && $0.status == "current" }.count
            guard count == 1 else { throw PlanningContractValidationError.invalidCurrentStageCount(count) }
        }
    }
}
```

Add the `JSONDecoder.planning` date strategy required by the ISO strings, without importing SwiftData.

Implement `PlanningStateTransition.run(current:command:)` as a pure Swift mirror of the eight TypeScript commands. It must validate the current aggregate and command, enforce `expectedAggregateVersion`, reject duplicate command IDs, produce one `PlanningPatchDTO` with one `PlanningEventDTO`, and import only Foundation. Add the same command fixtures and expected error codes used by the TypeScript state-machine tests; the Swift runner must assert matching event type, resulting version, and rejection code for every fixture.

- [ ] **Step 4: Verify mirror parity and commit**

```bash
./scripts/run-planning-contract-mirror-test.sh
npx vitest run src/core/planning-contract/planning-contract.test.ts
git add mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift mylifeos/mylifeos/Models/Planning/PlanningStateTransition.swift scripts/test-planning-contract-mirror.swift scripts/run-planning-contract-mirror-test.sh
git diff --cached --name-only
git commit -m "feat: add Swift planning contract mirror"
```

Expected: Swift prints `PASS PlanningContractMirror`; TypeScript contract test passes.

## Task 5: SwiftData Records and Atomic Repository

**Files:**

- Create: `mylifeos/mylifeos/Models/Planning/PlanningSwiftDataModels.swift`
- Create: `mylifeos/mylifeos/Models/Planning/PlanningRepository.swift`
- Create: `scripts/test-planning-swiftdata.swift`
- Create: `scripts/run-planning-swiftdata-test.sh`

- [ ] **Step 1: Write failing in-memory repository tests**

The test executable must create an in-memory container and verify:

```swift
let container = try PlanningModelContainerFactory.make(inMemory: true)
let repository = SwiftDataPlanningRepository(container: container)
let aggregate = try PlanningAggregateDTO.decodeAndValidate(data: validFixture)
let receipt = try repository.commitImportedAggregate(
    aggregate,
    commandId: "cmd-import-1",
    migrationId: "planning.expedition.v1"
)
require(receipt.resultingAggregateVersion == aggregate.aggregateVersion, "commits imported version")
require(try repository.loadCurrentAggregate()?.goal.id == aggregate.goal.id, "reloads aggregate")
let duplicate = try repository.commitImportedAggregate(
    aggregate,
    commandId: "cmd-import-1",
    migrationId: "planning.expedition.v1"
)
require(duplicate == receipt, "idempotent receipt")
require(try repository.events().count == 1, "does not duplicate event")
print("PASS PlanningSwiftData")
```

Add a failure injection that throws before `context.save()` and assert no entity, event, or receipt survives.

- [ ] **Step 2: Run and verify RED**

```bash
chmod +x scripts/run-planning-swiftdata-test.sh
./scripts/run-planning-swiftdata-test.sh
```

Expected: FAIL because the SwiftData models and repository do not exist.

- [ ] **Step 3: Add normalized SwiftData records**

Import `Foundation` and `SwiftData`. Create one `@Model final class` for each of the 13 records approved in the design. Store shared fields as scalar properties. Store parent/reference IDs as scalar strings, status as a raw string, ordering as `Int`, and structured value objects as sorted JSON `Data`. Apply `@Attribute(.unique)` to stable record IDs and command/migration IDs where uniqueness is required.

Use these required physical fields beyond the shared envelope:

```text
Goal: originalText, normalizedText, successDefinition, deadline, optionalContext, status, activeRoadmapVersionId
Roadmap: goalId, versionId, pathType, status, confidence, warningsJSON, activeStageId
RoadmapVersion: goalId, parentVersionId, snapshotJSON, changeReason, creationSource
Stage: roadmapId, title, summary, stateBefore, stateAfter, goalContribution, evidenceJSON, dependencyJSON, status, order
Quest: goalId, roadmapVersionId, stageId, title, objective, whyNow, estimatedEffort, completionCriteriaJSON, status, generationId
Milestone: questId, title, objective, completionEvidenceJSON, dependencyIdsJSON, status, order, generationId
Step: milestoneId, title, instruction, completionCriterion, estimatedMinutes, order, status, isRecommended, generationId
PositioningSession: goalId, roadmapVersionId, currentStageId, payloadJSON, status
AIGeneration: goalId, responsibility, requestFingerprint, promptVersion, model, rawResponse, validationJSON, status
PlanningEvent: aggregateId, commandId, actor, eventType, payloadJSON, resultingAggregateVersion
UserCorrection: targetEntityId, originalJSON, proposedJSON, resultingVersionId, status
TodayActionLink: stepId, taskItemId, unlinkedAt
Migration: migrationId, sourceFingerprint, attemptCount, status, errorCode, errorMessage, completedAt
```

`PlanningModelContainerFactory.make(inMemory:)` must register exactly those 13 models and set `ModelConfiguration(isStoredInMemoryOnly: inMemory)`.

- [ ] **Step 4: Implement the repository port and transaction adapter**

Define:

```swift
protocol PlanningRepositoryProtocol {
    func loadCurrentAggregate() throws -> PlanningAggregateDTO?
    func commitImportedAggregate(_ aggregate: PlanningAggregateDTO, commandId: String, migrationId: String) throws -> PlanningCommitReceiptDTO
    func commit(patch: PlanningPatchDTO, expectedAggregateVersion: Int) throws -> PlanningCommitReceiptDTO
    func events() throws -> [PlanningEventDTO]
    func consistencyStatus() throws -> PlanningConsistencyStatus
}

enum PlanningConsistencyStatus: Equatable { case empty, consistent, inconsistent(String) }
```

The adapter must use one `ModelContext` per transaction. Before writing, query for a prior receipt/event by `commandId`; return the original receipt when found. Validate the expected version, insert all records and the event, save once, then read back the current aggregate. On error call `context.rollback()` and rethrow a mapped `PlanningRepositoryError`.

- [ ] **Step 5: Verify repository behavior and commit**

```bash
./scripts/run-planning-swiftdata-test.sh
./scripts/run-planning-contract-mirror-test.sh
git add mylifeos/mylifeos/Models/Planning/PlanningSwiftDataModels.swift mylifeos/mylifeos/Models/Planning/PlanningRepository.swift scripts/test-planning-swiftdata.swift scripts/run-planning-swiftdata-test.sh
git diff --cached --name-only
git commit -m "feat: add SwiftData planning repository"
```

Expected: both Swift runners pass; the repository test proves idempotency and rollback.

## Task 6: Idempotent `.expedition` Legacy Migration

**Files:**

- Create: `mylifeos/mylifeos/Models/Planning/PlanningLegacyPayload.swift`
- Create: `mylifeos/mylifeos/Models/Planning/PlanningMigration.swift`
- Create: `scripts/test-planning-migration.swift`
- Create: `scripts/run-planning-migration-test.sh`

- [ ] **Step 1: Write failing migration tests**

Build a legacy JSON root containing `.expedition` under the raw key `远征`, plus a second non-expedition territory. Assert:

```swift
let result = try migrator.migrateIfNeeded(legacyData: legacyData)
require(result == .migrated(goalId: "planning-goal-expedition"), "migrates expedition")
require(try repository.loadCurrentAggregate()?.stages.count == 3, "maps accepted stages")
require(try repository.migrationCount(id: PlanningLegacyMigrator.migrationId) == 1, "records one migration")
let repeated = try migrator.migrateIfNeeded(legacyData: legacyData)
require(repeated == .alreadyMigrated(goalId: "planning-goal-expedition"), "repeated launch is idempotent")
require(try repository.loadCurrentAggregate()?.goal.originalText == "建立稳定收入", "preserves user goal")
require(try repository.containsLegacySource("认知拆解") == false, "does not migrate other sources")
```

Also assert corrupted JSON returns/throws `migrationFailure`, leaves the aggregate empty, and leaves the input `Data` byte-identical.

- [ ] **Step 2: Run and verify RED**

```bash
chmod +x scripts/run-planning-migration-test.sh
./scripts/run-planning-migration-test.sh
```

Expected: FAIL because legacy decoder and migrator do not exist.

- [ ] **Step 3: Implement the minimal legacy decoder**

Decode only the fields required for the authorized migration:

```swift
struct LegacyPlanningRoot: Decodable { let territories: [String: LegacyPlanningSnapshot] }
struct LegacyPlanningSnapshot: Decodable {
    let ultimateGoal: String
    let goalPathArchitecture: LegacyGoalPathArchitecture?
    let goalReadinessProfile: LegacyGoalReadinessProfile?
    let goalFingerprint: String?
    let startingPointPosition: LegacyStartingPosition?
    let generatedLevels: [LegacyGeneratedLevel]
}
struct LegacyGeneratedLevel: Decodable {
    let order: Int; let title: String; let detail: String; let estimatedMinutes: Int; let milestoneSteps: [String]?
}
```

Mirror the nested Goal Path, readiness, and starting-position fields shown in the current legacy Swift models. Do not import or instantiate `ExpeditionBlueprintStore`; migration consumes its encoded bytes through this isolated DTO.

- [ ] **Step 4: Implement deterministic mapping and migration transaction**

Use these stable IDs:

```text
Goal: planning-goal-expedition
Roadmap: planning-roadmap-expedition-v1
RoadmapVersion: planning-roadmap-version-expedition-v1
Stage: preserve legacy GoalPathStage.id
PositioningSession: planning-positioning-expedition-v1
Quest: planning-quest-expedition-level-<lowest generated level order>
Milestone: planning-milestone-expedition-level-<order>-1
Step: planning-step-expedition-level-<order>-<1-based step order>
Migration command: planning-migration-expedition-v1
```

Map Goal Path stages in source order. If starting position resolves a stage title, mark preceding matched stages `completed`, the matched stage `current`, and following stages `upcoming`; otherwise leave the Roadmap `ready` and all stages `upcoming`. Import at most the lowest-order generated level as the single current Quest. Map it to one Milestone and map its non-empty `milestoneSteps` to Steps. Do not import future generated levels. Preserve them only in the untouched legacy payload.

Compute `sourceFingerprint` with CryptoKit SHA-256 over the original legacy bytes. Call the repository once with the complete aggregate and migration command. Re-read and validate the aggregate before returning `.migrated`.

- [ ] **Step 5: Verify migration and commit**

```bash
./scripts/run-planning-migration-test.sh
./scripts/run-planning-swiftdata-test.sh
git add mylifeos/mylifeos/Models/Planning/PlanningLegacyPayload.swift mylifeos/mylifeos/Models/Planning/PlanningMigration.swift scripts/test-planning-migration.swift scripts/run-planning-migration-test.sh
git diff --cached --name-only
git commit -m "feat: migrate expedition planning data"
```

Expected: migration, idempotency, corruption, isolation, and repository tests pass.

## Task 7: PlanningCoordinator, Bootstrap, and Safe Cutover

**Files:**

- Create: `mylifeos/mylifeos/Models/Planning/PlanningCoordinator.swift`
- Create: `mylifeos/mylifeos/Models/Planning/PlanningBootstrap.swift`
- Create: `mylifeos/mylifeos/Models/Planning/PlanningLegacyCommandAdapter.swift`
- Modify: `mylifeos/mylifeos/mylifeosApp.swift`
- Modify: `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- Test: `scripts/test-planning-coordinator.swift`
- Create: `scripts/run-planning-coordinator-test.sh`

- [ ] **Step 1: Write failing coordinator tests with a fake repository**

Test these observable states:

```swift
let coordinator = PlanningCoordinator(repository: fake, transition: fakeTransition)
try coordinator.load()
require(coordinator.viewState.goalTitle == "建立稳定收入", "projects repository data")
let receipt = try coordinator.send(.linkTodayAction(stepId: "step-1", taskItemId: "task-1"))
require(receipt.resultingAggregateVersion == 2, "returns commit receipt")
require(fake.commitCount == 1, "writes through repository once")
fake.consistency = .inconsistent("event mismatch")
try coordinator.load()
require(coordinator.viewState.mode == .readOnlyRecovery, "blocks inconsistent writes")

let originalLegacyData = defaults.data(forKey: "expedition_blueprint_v1")!
ExpeditionBlueprintStore.shared.configurePlanningWriter(coordinator)
let accepted = ExpeditionBlueprintStore.shared.updateStartingPointPosition(position, for: .expedition)
require(accepted, "routes expedition planning write through coordinator")
require(defaults.data(forKey: "expedition_blueprint_v1") == originalLegacyData, "keeps migrated legacy bytes frozen")
```

- [ ] **Step 2: Run and verify RED**

```bash
chmod +x scripts/run-planning-coordinator-test.sh
./scripts/run-planning-coordinator-test.sh
```

Expected: FAIL because coordinator and bootstrap do not exist.

- [ ] **Step 3: Implement the single entry and purpose-specific ViewState**

Define `@MainActor final class PlanningCoordinator: ObservableObject` with `@Published private(set) var viewState`. Its public API is limited to:

```swift
func load() throws
func send(_ command: PlanningUICommand) throws -> PlanningCommitReceiptDTO
func retryBootstrap()
```

`PlanningUICommand` is a closed enum for the eight contract commands. The coordinator resolves the current aggregate version, creates the contract command, invokes `PlanningStateTransition`, commits the patch through the repository, reloads the aggregate, and publishes `PlanningViewState`. It rejects all writes while consistency is `.inconsistent`.

`PlanningViewState` contains only display-safe IDs, titles, statuses, ordered Stage/Quest/Milestone/Step summaries, loading state, and a mapped `PlanningUserFacingError`. It does not expose SwiftData records, `ModelContext`, raw AI output, or database errors.

- [ ] **Step 4: Implement bootstrap selection**

`PlanningBootstrap.make(defaults:)` must:

1. attempt to create the production SwiftData container;
2. run `PlanningLegacyMigrator` using `defaults.data(forKey: "expedition_blueprint_v1")`;
3. return `.swiftData(coordinator)` only after migration/read-back consistency succeeds;
4. return `.legacy(reason)` on bootstrap or migration failure;
5. never remove or rewrite the legacy key;
6. configure `ExpeditionBlueprintStore` with the coordinator only after successful migration and consistency validation.

In `PlanningLegacyCommandAdapter.swift`, map `GoalPathArchitecture`, `GoalReadinessProfile`, `StartingPointCurrentPosition`, and the lowest-order `ExpeditionGeneratedLevel` into the corresponding Planning commands. The adapter may understand legacy DTOs but cannot read or write `UserDefaults`.

In `ExpeditionBlueprintStore`, add an injected `PlanningLegacyWriteGateway` and a frozen copy of the migrated `.expedition` snapshot. For `.expedition` only, `updateAcceptedGoalPathArchitecture`, `updateStartingPointPosition`, and `setGeneratedLevels` must synchronously submit through the gateway, update the in-memory projection only after a successful commit, and return `false` on failure. Existing callers may ignore the return value. When any territory is persisted after cutover, encode the frozen pre-migration `.expedition` snapshot into `expedition_blueprint_v1`; this allows other territories to keep their legacy behavior without rewriting the migrated planning payload. Before cutover, all existing legacy behavior remains unchanged.

In `mylifeosApp.swift`, add a single `@StateObject private var planningCoordinator` initialized from bootstrap and inject it with `.environmentObject(planningCoordinator)`. This central Store interception covers existing formal `.expedition` call sites without separately teaching Views about SwiftData.

- [ ] **Step 5: Verify coordinator and iOS compilation**

```bash
./scripts/run-planning-coordinator-test.sh
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Expected: coordinator test passes and Xcode reports `BUILD SUCCEEDED`.

- [ ] **Step 6: Commit the coordinator bootstrap**

```bash
git add mylifeos/mylifeos/Models/Planning/PlanningCoordinator.swift mylifeos/mylifeos/Models/Planning/PlanningBootstrap.swift mylifeos/mylifeos/Models/Planning/PlanningLegacyCommandAdapter.swift mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift mylifeos/mylifeos/mylifeosApp.swift scripts/test-planning-coordinator.swift scripts/run-planning-coordinator-test.sh
git diff --cached --name-only
git commit -m "feat: bootstrap planning coordinator"
```

Expected: only Task 7 files are committed.

## Task 8: Integration and Architecture Enforcement

**Files:**

- Create: `tests/kernel/planning-data-foundation.integration.test.ts`
- Create: `tests/kernel/planning-data-foundation.architecture.test.ts`
- Modify: `package.json`

- [ ] **Step 1: Write failing integration and architecture guards**

The integration test must run the shared fixture through contract validation and state transition, then assert the resulting event/aggregate version pair.

The architecture test must inspect source text and enforce:

```ts
const forbiddenSwiftDataRoots = [
  "mylifeos/mylifeos/Views",
  "mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift",
  "mylifeos/mylifeos/Models/StartingPointAIService.swift",
];

test("only Planning infrastructure imports SwiftData", () => {
  for (const root of forbiddenSwiftDataRoots) {
    expect(readSourceTree(root)).not.toMatch(/import SwiftData|ModelContext|ModelContainer/);
  }
});

test("planning engine remains pure", () => {
  const source = readFileSync("src/core/planning-state-machine/planning-state-machine.ts", "utf8");
  expect(source).not.toMatch(/UserDefaults|SwiftData|fetch\(|save\(|OpenAI|AIService/);
});

test("bootstrap preserves legacy data", () => {
  const source = readFileSync("mylifeos/mylifeos/Models/Planning/PlanningBootstrap.swift", "utf8");
  expect(source).not.toMatch(/removeObject\(forKey:\s*"expedition_blueprint_v1"/);
});

test("expedition formal writes use the configured planning gateway", () => {
  const source = readFileSync("mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift", "utf8");
  expect(source).toMatch(/source == \.expedition[\s\S]*planningWriter/);
  expect(source).toMatch(/frozenExpeditionSnapshot/);
});
```

- [ ] **Step 2: Run and verify RED**

```bash
npx vitest run tests/kernel/planning-data-foundation.integration.test.ts tests/kernel/planning-data-foundation.architecture.test.ts
```

Expected: FAIL until helper paths/exports and the new package script exist.

- [ ] **Step 3: Complete the integration exports and test script**

Add this package script:

```json
"test:planning-data": "vitest run src/core/planning-knowledge-library src/core/planning-contract src/core/planning-state-machine tests/kernel/planning-data-foundation.integration.test.ts tests/kernel/planning-data-foundation.architecture.test.ts && ./scripts/run-planning-contract-mirror-test.sh && ./scripts/run-planning-swiftdata-test.sh && ./scripts/run-planning-migration-test.sh && ./scripts/run-planning-coordinator-test.sh"
```

Add only the missing public exports or test helpers required for the tests. Do not change frozen M1-M6 behavior.

- [ ] **Step 4: Run the integration gate and commit**

```bash
npm run test:planning-data
npm run gate
git add tests/kernel/planning-data-foundation.integration.test.ts tests/kernel/planning-data-foundation.architecture.test.ts package.json
git diff --cached --name-only
git commit -m "test: enforce planning data architecture"
```

Expected: Planning data gate and Dashboard gate pass.

## Task 9: Architecture Review and Freeze

**Files:**

- Create: `docs/Audit/PlanningDataFoundationArchitectureReview.md`
- Create: `docs/Milestones/PlanningDataFoundation.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/CHANGELOG.md`
- Modify: `scripts/check-milestone-gate.ts`
- Modify: `scripts/check-milestone-gate.test.ts`
- Modify: `docs/MilestoneDashboard.md` only through the gate generator, never manually

- [ ] **Step 1: Write the failing gate test**

Add a test asserting that the new Closed Beta Planning Data Foundation row cannot be green unless all seven MDS evidence fields are present and passing:

```ts
expect(evaluatePlanningDataFoundation(incompleteEvidence)).toMatchObject({ gate: "LOCKED" });
expect(evaluatePlanningDataFoundation(completeEvidence)).toMatchObject({
  library: "PASS", contract: "PASS", engine: "PASS", unit: "PASS",
  integration: "PASS", architecture: "PASS", freeze: "PASS", gate: "GREEN",
});
```

- [ ] **Step 2: Run and verify RED**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: FAIL because the Planning Data Foundation evidence is not recognized.

- [ ] **Step 3: Write the architecture review with concrete evidence**

The review must record PASS/FAIL and commands for:

```text
Knowledge Library is the rule source.
TypeScript Contract and JSON Schema own the boundary.
The state engine is pure and does not save.
PlanningCoordinator is the only application entry.
UI and AI do not access SwiftData.
Entity/version/event writes are atomic.
History and idempotency are complete.
Migration is .expedition-only, deterministic, retryable, and non-destructive.
SwiftData is authoritative only after read-back verification.
M1-M6 frozen tests remain unchanged.
```

`docs/Milestones/PlanningDataFoundation.md` must link the exact library, contract, engine, unit, integration, architecture, and freeze evidence paths. Extend `FreezePolicy.md` with the new Planning directories and tests. Add a dated changelog entry.

- [ ] **Step 4: Extend the gate generator and regenerate the dashboard**

Add a distinct `Planning Data Foundation` Closed Beta gate to `scripts/check-milestone-gate.ts`; do not relabel it M7. Its allowed next step after green remains Closed Beta validation, not Learning MVP. Run the repository's dashboard generation path so the auto-generated comment remains valid.

- [ ] **Step 5: Run complete fresh verification**

```bash
npm run test:planning-data
npm test
npm run lint
npx tsc --noEmit
npm run test:m6
npm run test:golden-dataset
npm run gate
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Expected:

```text
All commands exit 0.
Planning Data Foundation tests report zero failures.
M1-M6 remains GREEN.
Golden Dataset remains PASS.
iOS build reports BUILD SUCCEEDED.
```

- [ ] **Step 6: Inspect the final scope before freezing**

```bash
git status --short
git diff --check
git diff --stat d0181b06...HEAD
git diff --name-only d0181b06...HEAD
```

Expected: only files named by this plan changed; no non-Planning user work appears.

- [ ] **Step 7: Commit review and freeze evidence**

```bash
git add docs/Audit/PlanningDataFoundationArchitectureReview.md docs/Milestones/PlanningDataFoundation.md docs/FreezePolicy.md docs/CHANGELOG.md docs/MilestoneDashboard.md scripts/check-milestone-gate.ts scripts/check-milestone-gate.test.ts
git diff --cached --name-only
git commit -m "docs: freeze planning data foundation"
```

Expected: the final commit contains only review, gate, dashboard, changelog, milestone, and freeze-policy artifacts.

## Plan Self-Review Checklist

- [ ] Every design requirement maps to a task: TypeScript authority (Tasks 1-3), Swift mirror (Task 4), SwiftData and atomic history (Task 5), migration/recovery (Task 6), single entry/bootstrap (Task 7), integration/architecture (Task 8), review/freeze (Task 9).
- [ ] The plan does not implement M7, Learning Kernel, remote sync, accounts, Vector, Graph, or non-Planning persistence.
- [ ] The migration imports only `.expedition`, preserves the legacy bytes, and never dual-writes after cutover.
- [ ] Every production task begins with a failing test and includes a fresh passing command.
- [ ] TypeScript and Swift type names remain consistent across tasks.
- [ ] No step modifies an existing frozen module without an explicit Exception Rule checkpoint.
- [ ] Final completion requires full tests, lint, type check, M6 regression, Golden Dataset, Dashboard gate, and iOS Debug build.
