# Planning System Phase 1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Use superpowers:test-driven-development for every production slice and superpowers:verification-before-completion before each commit. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Establish the Closed Beta planning system's authoritative TypeScript knowledge library, contracts, JSON Schemas, pure state machine, shared fixtures, and Swift mirror validation without implementing persistence, UI, or AI.

**Architecture:** Add an isolated `planning-*` vertical slice beside frozen M1-M6. TypeScript owns the rules, contracts, schemas, and pure reducer; JSON fixtures are the cross-language boundary; Swift mirrors decode and validate the same fixtures. The reducer accepts versioned semantic commands and returns a new aggregate plus events, but never persists data, calls AI, or imports frozen engines. Register the slice as Closed Beta Preparation work unit `CBP1` so the generated Dashboard remains the only project entry.

**Tech Stack:** TypeScript 5, Vitest 4, JSON Schema Draft 2020-12, Ajv, Swift 5/Foundation, shell-based Swift fixture tests, existing MDS milestone gate, Xcode iOS Simulator build.

---

## Scope and baseline constraints

- Work only in the `codex/planning-system-phase1` worktree.
- Do not modify `src/core/conversation-state`, `stage-*`, `position-*`, `blueprint-*`, `action-*`, or other frozen M1-M6 modules.
- Do not create `PlanningCoordinator`, repositories, SwiftData models, screens, prompts, model clients, or AI adapters in this phase.
- Do not expose model diagnostics in public view-state DTOs.
- Do not permit a state transition that bypasses verified Evidence.
- The accepted repository baseline at `38e660f7` has 15 pre-existing Vitest failures and pre-existing TypeScript errors. `CBP1` targeted tests and targeted type-checking must be fully green, and full-suite failure names/counts must not increase.
- Run the repository Gate before every task and use Dashboard `Allowed Next Step`; stop if it no longer says `Closed Beta Preparation` or `CBP1`.

## Required commit sequence

Each MDS boundary is independently reviewable:

1. `chore: register planning phase 1 gate`
2. `feat: add planning knowledge library`
3. `feat: define planning contract and schemas`
4. `test: add planning contract fixtures`
5. `feat: add planning state machine`
6. `feat: add Swift planning contract mirrors`
7. `test: integrate planning phase 1 architecture`
8. `docs: freeze planning phase 1 foundation`

---

### Task 0: Register the authorized Closed Beta work unit

**Files:**
- Modify: `scripts/check-milestone-gate.ts`
- Create: `scripts/check-milestone-gate.test.ts`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `package.json`
- Modify: `package-lock.json`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Verify the current Dashboard allows Closed Beta Preparation**

Run:

```bash
npm run gate
rg -n "Allowed Next Step|Closed Beta Preparation|Forbidden" docs/MilestoneDashboard.md
```

Expected: M6 Gate is green and the allowed next step is `Closed Beta Preparation`.

- [ ] **Step 2: Write failing gate-parser tests**

Export only the small parser/next-step helpers needed by tests, then add cases proving:

```ts
expect(parseRoadmapSections(roadmap)).toContainEqual({ id: "CBP1", status: "Current" });
expect(nextMilestone("M6")).toBe("CBP1");
expect(nextMilestone("CBP1")).toBe("Closed Beta Phase 2");
```

Also assert the rendered Dashboard shows a `CBP1` row and does not claim Phase 2 is allowed while `CBP1` is yellow.

- [ ] **Step 3: Run the focused test and verify RED**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: FAIL because the parser accepts only `M\d+` headings and `CBP1` is not registered.

- [ ] **Step 4: Add the minimal `CBP1` gate definition**

Add a `CBP1` `MilestoneSpec` whose paths point only to the new planning directories and tests defined below. Extend roadmap parsing to accept `CBP\d+`. Keep every M1-M6 spec unchanged.

Add the roadmap section:

```md
## CBP1: Planning Data Foundation

Status: Current

Goal:
- Establish planning knowledge, contract, schemas, state transitions, and cross-language fixtures.
```

Add scripts:

```json
"gate:planning": "tsx scripts/check-milestone-gate.ts CBP1",
"test:planning:phase1": "vitest run src/core/planning-knowledge-library src/core/planning-contract src/core/planning-state-machine tests/kernel/planning-contract.acceptance.test.ts tests/kernel/planning-state-machine.integration.test.ts tests/kernel/planning-architecture.acceptance.test.ts"
```

- [ ] **Step 5: Verify GREEN, then generate the yellow working Dashboard**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
npm run gate:planning
```

Expected: parser tests pass; `gate:planning` exits non-zero with missing `CBP1` artifacts and writes a yellow `CBP1` row. This is the expected in-progress state, not a bypass.

- [ ] **Step 6: Commit the gate registration**

```bash
git add scripts/check-milestone-gate.ts scripts/check-milestone-gate.test.ts \
  docs/RMP-Roadmap.md docs/MilestoneDashboard.md package.json package-lock.json
git commit -m "chore: register planning phase 1 gate"
```

---

### Task 1: Build the Planning Knowledge Library (MDS Step 1)

**Files:**
- Create: `docs/PlanningSystemKnowledgeLibrary.md`
- Create: `src/core/planning-knowledge-library/types.ts`
- Create: `src/core/planning-knowledge-library/library.ts`
- Create: `src/core/planning-knowledge-library/validate-library.ts`
- Create: `src/core/planning-knowledge-library/index.ts`
- Create: `src/core/planning-knowledge-library/planning-knowledge-library.test.ts`

- [ ] **Step 1: Write the knowledge-library specification**

Document the canonical hierarchy, generation timing, all closed status sets, legal status edges, path types, cardinality rules, evidence rules, and forbidden knowledge. Explicitly state that the Library contains rules only and contains no Engine, LLM, persistence, UI copy assembly, or model prompt.

- [ ] **Step 2: Write failing integrity tests**

Cover at least:

```ts
expect(validatePlanningKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
expect(PLANNING_PATH_TYPES).toEqual([
  "linear", "parallel", "iterative", "exploratory", "maintenance", "hybrid",
]);
expect(PLANNING_HIERARCHY).toEqual(["goal", "roadmap", "stage", "quest", "milestone", "step"]);
expect(canTransition("goal", "draft", "analyzing")).toBe(true);
expect(canTransition("goal", "draft", "active")).toBe(false);
```

Add negative fixtures inside the test for duplicate statuses, unknown transition endpoints, missing initial states, duplicate transition edges, invalid 3-8 Stage bounds, invalid 3-6 Milestone bounds, and a rule that permits initial future-Quest generation.

- [ ] **Step 3: Run the focused test and verify RED**

```bash
npx vitest run src/core/planning-knowledge-library/planning-knowledge-library.test.ts
```

Expected: FAIL because the library does not exist.

- [ ] **Step 4: Implement the minimal typed rule library**

Use readonly data and literal types. The rule table must include these entity state sets:

```ts
goal: ["draft", "analyzing", "ready_for_positioning", "active", "paused", "completed"]
roadmap: ["generating", "ready", "active", "replanning", "failed", "archived"]
stage: ["upcoming", "current", "completed", "skipped"]
quest: ["generating", "ready", "active", "blocked", "completed", "replaced"]
milestone: ["locked", "ready", "active", "completed", "skipped"]
step: ["pending", "today", "in_progress", "completed", "blocked"]
positioning_session: ["collecting", "needs_follow_up", "resolved", "failed", "cancelled"]
ai_generation: ["queued", "running", "succeeded", "invalid", "retrying", "failed", "cancelled", "stale"]
```

Encode the exact transition edges from `docs/data-schema.md`; do not infer extra shortcuts.

- [ ] **Step 5: Verify the Library is 100% green**

```bash
npx vitest run src/core/planning-knowledge-library/planning-knowledge-library.test.ts
```

Expected: all Library tests pass.

- [ ] **Step 6: Commit the completed Library before starting Contract work**

```bash
git add docs/PlanningSystemKnowledgeLibrary.md src/core/planning-knowledge-library
git commit -m "feat: add planning knowledge library"
```

---

### Task 2: Define shared Contract types and patch permissions (MDS Step 2A)

**Files:**
- Create: `docs/PlanningSystemContract.md`
- Create: `src/core/planning-contract/types.ts`
- Create: `src/core/planning-contract/permissions.ts`
- Create: `src/core/planning-contract/validate-planning-patch.ts`
- Create: `src/core/planning-contract/index.ts`
- Create: `src/core/planning-contract/planning-contract.test.ts`
- Create: `tsconfig.planning.json`

- [ ] **Step 1: Write failing type and permission tests**

Use `satisfies` for valid examples and runtime tests for invalid patches. Cover `Goal`, `RoadmapVersion`, `Roadmap`, `Stage`, `Quest`, `Milestone`, `Step`, `PositioningSession`, `AIGeneration`, `UserCorrection`, `PlanningEvent`, `TodayActionLink`, `PlanningAggregate`, and public `PlanningViewState` DTOs.

Assert every persisted entity carries:

```ts
id: string;
schemaVersion: string;
entityVersion: number;
createdAt: string;
updatedAt: string;
```

Assert patch permission sets reject `currentStep`, `history`, persistence handles, SwiftData fields, raw model diagnostics in view state, and UI-only fields in domain patches.

- [ ] **Step 2: Verify RED**

```bash
npx vitest run src/core/planning-contract/planning-contract.test.ts
```

Expected: FAIL because Contract exports are missing.

- [ ] **Step 3: Implement the shared types**

Keep IDs as branded string aliases only where it prevents accidental cross-reference; keep JSON output as plain strings. Import status/path literals from the Knowledge Library so there is one knowledge source.

Define semantic command envelopes:

```ts
interface PlanningCommandEnvelope<TType extends string, TPayload> {
  commandId: string;
  aggregateId: string;
  expectedAggregateVersion: number;
  actor: "user" | "system";
  occurredAt: string;
  type: TType;
  payload: TPayload;
}
```

The command union must cover creation, analysis start, candidate acceptance, positioning, Quest/Milestone/Step activation, Today Action linking, verified completion, pause/resume, and generation lifecycle changes. Do not add dynamic replanning commands in Phase 1.

- [ ] **Step 4: Implement narrow patch validators**

Candidate acceptance patches may contain only their target candidate plus audit metadata. State machine output is `PlanningTransitionResult`, not an unrestricted patch. AI candidates cannot contain persisted statuses, aggregate versions, events, history, or active IDs.

- [ ] **Step 5: Add targeted type-check configuration**

`tsconfig.planning.json` must include only new planning source, planning tests, gate tests, and fixture acceptance tests while extending the repository compiler options. This produces a green type gate without hiding the separately recorded repository baseline errors.

- [ ] **Step 6: Verify Contract tests and targeted type-check**

```bash
npx vitest run src/core/planning-contract/planning-contract.test.ts
npx tsc --noEmit -p tsconfig.planning.json
```

Expected: both exit 0.

---

### Task 3: Add Draft 2020-12 JSON Schemas and runtime validation (MDS Step 2B)

**Files:**
- Modify: `package.json`
- Modify: `package-lock.json`
- Create: `src/core/planning-contract/schemas/common.schema.json`
- Create: `src/core/planning-contract/schemas/planning-aggregate.schema.json`
- Create: `src/core/planning-contract/schemas/planning-command.schema.json`
- Create: `src/core/planning-contract/schemas/planning-event.schema.json`
- Create: `src/core/planning-contract/schemas/planning-view-state.schema.json`
- Create: `src/core/planning-contract/schemas/goal-analysis-candidate.schema.json`
- Create: `src/core/planning-contract/schemas/positioning-candidate.schema.json`
- Create: `src/core/planning-contract/schemas/quest-candidate.schema.json`
- Create: `src/core/planning-contract/schemas/milestone-candidate.schema.json`
- Create: `src/core/planning-contract/schemas/step-candidate.schema.json`
- Create: `src/core/planning-contract/schema-registry.ts`
- Create: `src/core/planning-contract/validate-schema.ts`
- Create: `src/core/planning-contract/planning-schema.test.ts`

- [ ] **Step 1: Install the minimal validator dependency**

```bash
npm install --save-dev ajv
```

Do not add a second schema library.

- [ ] **Step 2: Write failing schema tests**

Assert schema IDs are unique, all `$ref` values resolve, valid examples pass, and these structural errors fail: missing ID, unknown status, missing version, invalid order type, extra properties, AI candidate with domain status, and public view state with `rawResponse`, `model`, or `promptVersion`.

- [ ] **Step 3: Verify RED**

```bash
npx vitest run src/core/planning-contract/planning-schema.test.ts
```

Expected: FAIL because schemas/registry do not exist.

- [ ] **Step 4: Implement strict schemas**

Use:

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "additionalProperties": false
}
```

for every object boundary. Use discriminated `oneOf` branches for Commands and AI candidates. Structural schemas must not attempt graph-cycle validation; leave cross-reference rules to the business validator.

- [ ] **Step 5: Verify schemas and Contract together**

```bash
npx vitest run src/core/planning-contract/planning-contract.test.ts src/core/planning-contract/planning-schema.test.ts
npx tsc --noEmit -p tsconfig.planning.json
```

Expected: all pass.

---

### Task 4: Implement business-rule validation and shared fixtures (MDS Step 2C)

**Files:**
- Create: `src/core/planning-contract/validate-aggregate.ts`
- Create: `src/core/planning-contract/validate-command.ts`
- Create: `src/core/planning-contract/validate-ai-candidate.ts`
- Create: `src/core/planning-contract/validate-view-state.ts`
- Modify: `src/core/planning-contract/index.ts`
- Create: `src/core/planning-contract/planning-business-rules.test.ts`
- Create: `tests/fixtures/planning/valid/full-aggregate.json`
- Create: `tests/fixtures/planning/valid/commands.json`
- Create: `tests/fixtures/planning/valid/events.json`
- Create: `tests/fixtures/planning/valid/view-states.json`
- Create: `tests/fixtures/planning/valid/ai-candidates.json`
- Create: `tests/fixtures/planning/invalid/missing-id.json`
- Create: `tests/fixtures/planning/invalid/unknown-status.json`
- Create: `tests/fixtures/planning/invalid/duplicate-id.json`
- Create: `tests/fixtures/planning/invalid/dangling-dependency.json`
- Create: `tests/fixtures/planning/invalid/dependency-cycle.json`
- Create: `tests/fixtures/planning/invalid/non-contiguous-order.json`
- Create: `tests/fixtures/planning/invalid/multiple-current-stages.json`
- Create: `tests/fixtures/planning/invalid/multiple-current-quests.json`
- Create: `tests/fixtures/planning/invalid/ui-field-in-patch.json`
- Create: `tests/fixtures/planning/invalid/diagnostic-field-in-view-state.json`
- Create: `tests/kernel/planning-contract.acceptance.test.ts`

- [ ] **Step 1: Write failing business-rule and fixture acceptance tests**

The acceptance test must enumerate every JSON file so adding an unclassified fixture fails. It must prove:

- unique stable IDs across each entity collection;
- all references resolve within the aggregate/version;
- ordered siblings are contiguous starting at 1;
- dependency graphs are acyclic;
- Stage count is 3-8;
- one active Roadmap has exactly one current Stage;
- one Goal has at most one nonterminal current Quest;
- summary nodes reference real Stage IDs;
- Milestones are 3-6 when a generated set is present;
- only one Step is recommended per generated set;
- low-confidence candidates carry warnings;
- generation ID/fingerprint match the accepted candidate;
- AI candidates do not contain persistence-owned fields.

- [ ] **Step 2: Verify RED against the invalid fixtures**

```bash
npx vitest run src/core/planning-contract/planning-business-rules.test.ts tests/kernel/planning-contract.acceptance.test.ts
```

Expected: FAIL because business validation is not implemented.

- [ ] **Step 3: Implement validation as pure functions**

Return structured errors:

```ts
interface PlanningValidationIssue {
  code: string;
  path: string;
  message: string;
}

interface PlanningValidationResult {
  ok: boolean;
  issues: PlanningValidationIssue[];
}
```

Never throw for user/model data. Do not mutate input and do not normalize invalid data silently.

- [ ] **Step 4: Verify the complete Contract gate**

```bash
npx vitest run src/core/planning-contract tests/kernel/planning-contract.acceptance.test.ts
npx tsc --noEmit -p tsconfig.planning.json
```

Expected: all pass.

- [ ] **Step 5: Commit Contract, schemas, dependency, and fixtures**

```bash
git add docs/PlanningSystemContract.md src/core/planning-contract tests/fixtures/planning \
  tests/kernel/planning-contract.acceptance.test.ts tsconfig.planning.json package.json package-lock.json
git commit -m "feat: define planning contract and schemas"
```

If review size is too large, make the fixtures an immediately following commit named `test: add planning contract fixtures`; do not begin the state machine between those commits.

---

### Task 5: Implement the pure Planning State Machine (MDS Steps 3 and 4)

**Files:**
- Create: `src/core/planning-state-machine/types.ts`
- Create: `src/core/planning-state-machine/planning-state-machine.ts`
- Create: `src/core/planning-state-machine/index.ts`
- Create: `src/core/planning-state-machine/planning-state-machine.test.ts`

- [ ] **Step 1: Write the first failing reducer test**

Start with optimistic concurrency and immutability:

```ts
const result = transitionPlanningAggregate(aggregate, staleCommand);
expect(result).toEqual(expect.objectContaining({ ok: false, code: "STALE_AGGREGATE_VERSION" }));
expect(aggregate).toEqual(before);
```

Run it and confirm RED before creating the reducer.

- [ ] **Step 2: Implement only the command envelope checks**

Reject duplicate command IDs and expected-version mismatches without changing domain state. A rejected command does not append a success event.

- [ ] **Step 3: Add RED/GREEN slices for upstream planning**

Implement one semantic command at a time:

1. `create_goal` creates only a draft Goal.
2. `start_goal_analysis` performs `draft -> analyzing` and queues one `AIGeneration`.
3. `accept_goal_analysis_candidate` validates the candidate, creates an immutable RoadmapVersion plus 3-8 Stage skeleton, performs `analyzing -> ready_for_positioning`, and leaves Roadmap `ready`.
4. `start_positioning` creates one collecting session.
5. `record_positioning_selection` and `record_positioning_answer` preserve prior answers and cap follow-ups at three.
6. `resolve_positioning` atomically marks completed/current/upcoming Stages, resolves the session, activates Roadmap, and moves Goal to active.

After each command, assert exactly one or a documented bounded set of Events, aggregate version `+1`, unchanged prior input, and legal status edges from the Knowledge Library.

- [ ] **Step 4: Add RED/GREEN slices for lazy downstream generation**

Implement:

1. `request_current_quest` only after resolved positioning and only when no current Quest exists.
2. `accept_current_quest_candidate` accepts exactly one Quest and rejects future-Quest arrays.
3. `activate_quest` transitions ready to active.
4. `accept_milestone_candidate` only for the active Quest and creates 3-6 Milestones.
5. `activate_milestone` activates one ready Milestone.
6. `accept_step_candidate` only for the opened/active Milestone and never creates Steps for siblings.
7. `link_today_action` changes the referenced Step to `today` and creates exactly one `TodayActionLink` without copying Step text.

- [ ] **Step 5: Add RED/GREEN slices for Evidence and audit protection**

There must be no direct `complete_step`, `complete_milestone`, or `complete_quest` command. A `record_verified_completion` command requires an external `evidenceId` and may advance only the referenced entity plus legal parents whose evidence criteria are satisfied.

Generation lifecycle tests must cover queued, running, invalid, one retry, failed, cancelled, and stale. Stale generation acceptance must fail without changing the active version.

- [ ] **Step 6: Add exhaustive transition-table tests**

For each entity status pair, assert documented edges pass and undocumented edges fail. Also cover pause/resume, blocked/unblocked, replace without overwrite, skipped states, and app-resume-safe serializability.

- [ ] **Step 7: Verify state-machine unit gate**

```bash
npx vitest run src/core/planning-state-machine/planning-state-machine.test.ts
npx tsc --noEmit -p tsconfig.planning.json
```

Expected: all state-machine tests pass and targeted TypeScript compilation exits 0.

- [ ] **Step 8: Commit the state machine**

```bash
git add src/core/planning-state-machine tsconfig.planning.json
git commit -m "feat: add planning state machine"
```

---

### Task 6: Add Swift mirror types and cross-language fixture validation

**Files:**
- Create: `mylifeos/mylifeos/Models/Planning/PlanningContractModels.swift`
- Create: `mylifeos/mylifeos/Models/Planning/PlanningContractValidator.swift`
- Create: `scripts/test-planning-contract-fixtures.swift`
- Create: `scripts/run-planning-contract-swift-tests.sh`
- Create: `tests/kernel/planning-swift-mirror.acceptance.test.ts`
- Modify: `package.json`
- Modify: `package-lock.json`

- [ ] **Step 1: Write a failing source-boundary test**

Assert the Swift mirror declares every status raw value exactly, uses `Codable`/`Equatable`, carries version/timestamp fields, and does not import SwiftData, call AI, reference `ExpeditionBlueprintStore`, or define UI types.

- [ ] **Step 2: Write the failing Swift fixture runner**

The runner receives the fixtures root as an argument, decodes every `valid` fixture, validates business invariants, and confirms every `invalid` fixture returns a validation failure. It must print a deterministic JSON summary:

```json
{"validPassed":5,"invalidRejected":10,"failures":[]}
```

Run:

```bash
./scripts/run-planning-contract-swift-tests.sh
```

Expected: FAIL because mirror types/validator are absent.

- [ ] **Step 3: Implement Swift mirror models**

Match JSON keys and enum raw values exactly. Use explicit `CodingKeys` only when necessary; do not introduce a separate Swift naming contract. Dates remain ISO-8601 strings at this boundary so fixture agreement does not depend on decoder date strategy.

- [ ] **Step 4: Implement the same business invariants in Swift**

Mirror only the Contract validator rules needed to accept/reject fixtures. Do not build a second state machine and do not add persistence.

- [ ] **Step 5: Verify Swift/TypeScript agreement**

```bash
npx vitest run tests/kernel/planning-contract.acceptance.test.ts tests/kernel/planning-swift-mirror.acceptance.test.ts
./scripts/run-planning-contract-swift-tests.sh
```

Expected: all commands exit 0 and the Swift summary has no failures.

- [ ] **Step 6: Verify the synced Xcode project compiles the new mirror files**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath .derivedData-planning-phase1 CODE_SIGNING_ALLOWED=NO build
```

Expected: `** BUILD SUCCEEDED **`. Existing asset-name/AppIntents warnings may remain; no new Swift warnings originate in `Models/Planning`.

- [ ] **Step 7: Commit Swift mirrors**

```bash
git add mylifeos/mylifeos/Models/Planning scripts/test-planning-contract-fixtures.swift \
  scripts/run-planning-contract-swift-tests.sh tests/kernel/planning-swift-mirror.acceptance.test.ts \
  package.json package-lock.json
git commit -m "feat: add Swift planning contract mirrors"
```

---

### Task 7: Add integration and architecture review (MDS Steps 5 and 6)

**Files:**
- Create: `tests/kernel/planning-state-machine.integration.test.ts`
- Create: `tests/kernel/planning-architecture.acceptance.test.ts`
- Create: `docs/PlanningPhase1ArchitectureReview.md`
- Modify: `package.json`
- Modify: `package-lock.json`

- [ ] **Step 1: Write the failing end-to-end state integration test**

Drive only Contract commands and fixed fixture candidates through:

```text
Goal draft
-> analysis accepted
-> Roadmap ready
-> positioning resolved
-> one current Quest ready/active
-> 3-6 Milestones
-> Steps for one Milestone
-> one TodayActionLink
```

Assert no future Quests, sibling Steps, copied Step text, AI call, or persistence side effect is produced.

- [ ] **Step 2: Write architecture boundary tests**

Read new source files and assert:

- the Knowledge Library is imported by Contract/state machine;
- the state machine imports Contract but no frozen Engine;
- no new source contains `fetch`, OpenAI/Anthropic/model clients, SwiftData, UserDefaults, repository writes, or `ExpeditionBlueprintStore`;
- no existing frozen M1-M6 source file changed relative to `38e660f7`;
- public DTOs exclude raw response/model/prompt fields;
- all accepted transitions emit versioned Events;
- no direct completion command exists;
- `PlanningCoordinator` is not prematurely implemented in Phase 1.

- [ ] **Step 3: Verify RED then GREEN**

```bash
npx vitest run tests/kernel/planning-state-machine.integration.test.ts tests/kernel/planning-architecture.acceptance.test.ts
```

First run must fail before the integration wiring/review artifact exists. After the minimal fixes and review document are added, both tests must pass.

- [ ] **Step 4: Complete the written architecture review**

`docs/PlanningPhase1ArchitectureReview.md` must record PASS/FAIL evidence for every MDS review item, list the baseline exception, confirm no frozen source changed, and explicitly defer Coordinator/persistence/UI/AI to later phases.

- [ ] **Step 5: Run the full targeted Phase 1 gate**

```bash
npm run test:planning:phase1
npx tsc --noEmit -p tsconfig.planning.json
./scripts/run-planning-contract-swift-tests.sh
```

Expected: all exit 0.

- [ ] **Step 6: Commit integration and review**

```bash
git add tests/kernel/planning-state-machine.integration.test.ts \
  tests/kernel/planning-architecture.acceptance.test.ts docs/PlanningPhase1ArchitectureReview.md \
  package.json package-lock.json
git commit -m "test: integrate planning phase 1 architecture"
```

---

### Task 8: Freeze CBP1 and run completion verification (MDS Step 7)

**Files:**
- Create: `docs/Milestones/CBP1.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/CHANGELOG.md`
- Modify: `docs/RMP-Roadmap.md`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Verify all required artifacts exist before freezing**

```bash
test -f docs/PlanningSystemKnowledgeLibrary.md
test -f docs/PlanningSystemContract.md
test -f docs/PlanningPhase1ArchitectureReview.md
test -d src/core/planning-knowledge-library
test -d src/core/planning-contract
test -d src/core/planning-state-machine
test -d tests/fixtures/planning
```

Expected: all checks exit 0.

- [ ] **Step 2: Create the freeze record**

`docs/Milestones/CBP1.md` must say `Status: Frozen`, enumerate frozen Phase 1 artifacts, record exact commands/results, and set `Allowed Next Module: Planning Local Persistence (CBP2)`.

Update FreezePolicy so future changes to planning Library, Contract, schemas, fixtures, or state machine require `npm run test:planning:phase1`. Update CHANGELOG and mark `CBP1` Frozen / `CBP2` Current in Roadmap. Do not unfreeze or edit M1-M6 records.

- [ ] **Step 3: Run fresh targeted verification**

```bash
npm run test:planning:phase1
npx tsc --noEmit -p tsconfig.planning.json
./scripts/run-planning-contract-swift-tests.sh
npm run test:m6
npm run test:golden-dataset
npm run gate:planning
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath .derivedData-planning-phase1 CODE_SIGNING_ALLOWED=NO build
```

Expected: all commands exit 0 and Dashboard shows `CBP1` green.

- [ ] **Step 4: Run and compare repository-wide baseline diagnostics**

```bash
npm test
npx tsc --noEmit
npm run lint
```

Record actual output. `npm test` may retain only the accepted 15 failures from `38e660f7`; TypeScript/lint may retain only previously recorded baseline diagnostics. Any new failure or diagnostic introduced by a planning file blocks freeze.

- [ ] **Step 5: Audit scope and secrets**

```bash
git diff --name-only 38e660f7...HEAD
git diff --check 38e660f7...HEAD
git grep -n -I -E '(sk-[A-Za-z0-9_-]{20,}|AIza[0-9A-Za-z_-]{30,}|gh[pousr]_[A-Za-z0-9]{30,}|BEGIN .*PRIVATE KEY)' HEAD -- . || true
```

Expected: changed source is confined to planning/gate/governance files; no frozen M1-M6 module source and no credential appears. Investigate regex false positives before proceeding.

- [ ] **Step 6: Commit the freeze**

```bash
git add docs/Milestones/CBP1.md docs/FreezePolicy.md docs/CHANGELOG.md \
  docs/RMP-Roadmap.md docs/MilestoneDashboard.md
git commit -m "docs: freeze planning phase 1 foundation"
```

- [ ] **Step 7: Perform final clean-tree verification**

```bash
git status --short --branch
git log --oneline --decorate -10
npm run gate:planning
```

Expected: clean branch, the required commit sequence is visible, and `CBP1` remains green. Stop here; do not start persistence or UI work without a new Dashboard-authorized task.

