# Planning Mock Flow (CBP3) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Deliver the existing Starter Guide product entry through a typed, locally persisted, network-free Goal-to-Mock-Today planning chain controlled only by `PlanningCoordinator`.

**Architecture:** TypeScript owns the CBP3 Knowledge Library, Contract, JSON Schema, and pure flow transition Engine. Swift mirrors the Contract and transition outcomes through shared fixtures; `PlanningCoordinator` executes injected mock, clock, repository, and Today-link effects and publishes screen-specific display DTOs. SwiftUI sends Commands and renders ViewState only, while CBP2 stores every confirmed aggregate version.

**Tech Stack:** TypeScript 5, Vitest 4, JSON Schema Draft 2020-12, Ajv, Swift 5/Foundation/SwiftUI, CBP1 Planning Contract and state machine, CBP2 `PlanningAggregateRepository`, shell-based Swift runners, Xcode 26 iOS Simulator Debug build.

---

## Scope and invariants

- Work only in `/Volumes/SSD/MyProjects/my-life-os-cbp3-worktree` on `codex/planning-mock-flow-cbp3`.
- Read `docs/MilestoneDashboard.md` and `docs/RMP-Module-Development-Standard.md` before every task.
- Follow MDS order: Library → Contract → Engine → Unit → Integration → Architecture → Freeze.
- Do not modify frozen CBP1 or CBP2 artifacts. Consume their exported Swift/TypeScript contracts.
- Do not modify M1–M6 frozen source.
- Do not call `PathStagePlanningAIService`, `StartingPointAIService`, Territory Planning AI services, `URLSession`, `fetch`, or a model provider.
- Do not create real M6 Action data. Create one Planning-side mock `TodayActionLink` only.
- Initial generation contains Goal, Roadmap, and 3–8 Stages only.
- Position resolution creates exactly one current Quest request; entering the Quest creates Milestones; opening one Milestone creates its Steps.
- Views contain no Repository, adapter, persistence, domain transition, or business fallback copy.
- Preserve the accepted baseline: 15 Vitest failures, 11 TypeScript diagnostics, 26 lint warnings, and 7 audit findings. CBP3 targeted gates must be green.

## Required commit sequence

1. `chore: register planning mock flow gate`
2. `feat: add planning mock flow knowledge library`
3. `feat: define planning mock flow contract`
4. `feat: add planning mock flow engine`
5. `test: verify planning mock flow engine`
6. `feat: add planning coordinator mock runtime`
7. `feat: connect planning mock SwiftUI flow`
8. `test: review planning mock flow architecture`
9. `docs: freeze planning mock flow`

---

### Task 0: Register CBP3 gate

**Files:**
- Modify: `scripts/check-milestone-gate.ts`
- Modify: `scripts/check-milestone-gate.test.ts`
- Modify: `package.json`
- Modify: `tsconfig.planning.json`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Verify the authorized entry**

```bash
npm run gate:planning:persistence
rg -n "Planning Mock Flow \(CBP3\)" docs/MilestoneDashboard.md docs/RMP-Roadmap.md
```

Expected: CBP2 is green and Dashboard allows only Planning Mock Flow (CBP3).

- [ ] **Step 2: Add RED gate tests**

```ts
test("routes frozen CBP2 to CBP3 and keeps CBP3 yellow", () => {
  expect(nextMilestone("CBP2")).toBe("CBP3");
  const dashboard = renderDashboard([
    milestoneResult("M6", "GREEN"), milestoneResult("CBP1", "GREEN"),
    milestoneResult("CBP2", "GREEN"), milestoneResult("CBP3", "YELLOW"),
  ]);
  expect(dashboard).toContain("- CBP3: Planning Mock Flow");
  expect(dashboard).not.toContain("- Growth Path AI (CBP4)");
});

test("opens CBP4 only after CBP3 is green", () => {
  expect(nextMilestone("CBP3")).toBe("Growth Path AI (CBP4)");
});
```

- [ ] **Step 3: Run RED**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: FAIL because CBP3 has no `MilestoneSpec` and no gate route.

- [ ] **Step 4: Add the minimal gate definition**

Add after CBP2:

```ts
{
  id: "CBP3",
  name: "Planning Mock Flow",
  contractValidatorSymbols: ["validatePlanningMockFlowCommand", "validatePlanningMockFlowViewState"],
  docs: {
    library: ["docs/PlanningMockFlowKnowledgeLibrary.md"],
    contract: ["docs/PlanningMockFlowContract.md"],
    freeze: "docs/Milestones/CBP3.md",
  },
  paths: {
    library: ["src/core/planning-mock-flow-knowledge-library"],
    contract: ["src/core/planning-mock-flow-contract/validate-contract.ts"],
    engine: ["src/core/planning-mock-flow-engine/planning-mock-flow-engine.ts"],
  },
  tests: {
    library: ["src/core/planning-mock-flow-knowledge-library/planning-mock-flow-knowledge-library.test.ts"],
    contract: ["tests/kernel/planning-mock-flow-contract.acceptance.test.ts"],
    engine: ["tests/kernel/planning-mock-flow-engine.acceptance.test.ts"],
    unit: ["src/core/planning-mock-flow-engine/planning-mock-flow-engine.test.ts"],
    integration: ["tests/kernel/planning-mock-flow.integration.test.ts"],
    architecture: ["tests/kernel/planning-mock-flow-architecture.acceptance.test.ts"],
  },
}
```

Change `nextMilestone("CBP2")` to `CBP3`, add `nextMilestone("CBP3")`, and make Dashboard keep yellow CBP3 as the only allowed work.

Add scripts:

```json
"gate:planning:mock": "tsx scripts/check-milestone-gate.ts CBP3",
"test:planning:mock": "vitest run src/core/planning-mock-flow-knowledge-library src/core/planning-mock-flow-contract src/core/planning-mock-flow-engine tests/kernel/planning-mock-flow-contract.acceptance.test.ts tests/kernel/planning-mock-flow-engine.acceptance.test.ts tests/kernel/planning-mock-flow.integration.test.ts tests/kernel/planning-mock-flow-architecture.acceptance.test.ts"
```

Extend `tsconfig.planning.json` with `src/core/planning-mock-flow-*/**/*.ts`.

- [ ] **Step 5: Verify gate behavior**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
set +e
npm run gate:planning:mock
gate_status=$?
set -e
test "$gate_status" -eq 1
rg -n "CBP3|Planning Mock Flow" docs/MilestoneDashboard.md
```

Expected: tests pass; CBP3 is yellow with missing artifacts and remains the sole Allowed Next Step.

- [ ] **Step 6: Commit**

```bash
git add scripts/check-milestone-gate.ts scripts/check-milestone-gate.test.ts package.json tsconfig.planning.json docs/MilestoneDashboard.md
git commit -m "chore: register planning mock flow gate"
```

---

### Task 1: Build Planning Mock Flow Knowledge Library (MDS Step 1)

**Files:**
- Create: `docs/PlanningMockFlowKnowledgeLibrary.md`
- Create: `src/core/planning-mock-flow-knowledge-library/types.ts`
- Create: `src/core/planning-mock-flow-knowledge-library/library.ts`
- Create: `src/core/planning-mock-flow-knowledge-library/validate-library.ts`
- Create: `src/core/planning-mock-flow-knowledge-library/index.ts`
- Create: `src/core/planning-mock-flow-knowledge-library/planning-mock-flow-knowledge-library.test.ts`

- [ ] **Step 1: Write the Library specification**

Define the canonical routes:

```ts
export const PLANNING_MOCK_FLOW_ROUTES = [
  "goal_input", "goal_understanding", "stage_selection", "position_follow_up",
  "quest_generation", "current_quest", "milestones", "steps", "today_action",
] as const;
```

Document route questions, prerequisites, forward/back edges, common statuses, maximum three follow-ups, three-second transition minimum, resume rules, and forbidden eager-generation edges. State that the Library contains no Engine, UI layout, fixture copy, AI, clock, or persistence.

- [ ] **Step 2: Write RED integrity tests**

```ts
expect(validatePlanningMockFlowKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
expect(flowRule("current_quest").requires).toContain("exactly_one_current_quest");
expect(canNavigate("current_quest", "milestones")).toBe(true);
expect(canNavigate("goal_understanding", "milestones")).toBe(false);
expect(generationRule("initial").allowedEntities).toEqual(["goal", "roadmap", "stage"]);
expect(generationRule("steps").scope).toBe("opened_milestone_only");
```

Negative in-memory libraries reject duplicate routes, missing questions, follow-up limit above three, skipped positioning, eager future Quest generation, eager Milestone/Step generation, and back navigation that decrements aggregate version.

- [ ] **Step 3: Run RED**

```bash
npx vitest run src/core/planning-mock-flow-knowledge-library/planning-mock-flow-knowledge-library.test.ts
```

Expected: FAIL because the Library does not exist.

- [ ] **Step 4: Implement readonly knowledge**

```ts
export type PlanningMockFlowRoute = typeof PLANNING_MOCK_FLOW_ROUTES[number];
export function flowRule(route: PlanningMockFlowRoute): PlanningMockFlowRouteRule;
export function canNavigate(from: PlanningMockFlowRoute, to: PlanningMockFlowRoute): boolean;
export function generationRule(kind: PlanningMockGenerationKind): PlanningMockGenerationRule;
export function deriveResumeRoute(facts: PlanningMockFlowFacts): PlanningMockFlowRoute;
```

`deriveResumeRoute` returns the deepest legal confirmed route and never infers success from a running generation.

- [ ] **Step 5: Verify Library and upstream gates**

```bash
npx vitest run src/core/planning-mock-flow-knowledge-library/planning-mock-flow-knowledge-library.test.ts
npx tsc --noEmit -p tsconfig.planning.json
npm run test:planning:phase1
npm run test:planning:persistence:full
```

Expected: Library 100% green; frozen upstream remains green.

- [ ] **Step 6: Commit**

```bash
git add docs/PlanningMockFlowKnowledgeLibrary.md src/core/planning-mock-flow-knowledge-library
git commit -m "feat: add planning mock flow knowledge library"
```

---

### Task 2: Define CBP3 Contract and shared fixtures (MDS Step 2)

**Files:**
- Create: `docs/PlanningMockFlowContract.md`
- Create: `src/core/planning-mock-flow-contract/types.ts`
- Create: `src/core/planning-mock-flow-contract/permissions.ts`
- Create: `src/core/planning-mock-flow-contract/validate-command.ts`
- Create: `src/core/planning-mock-flow-contract/validate-view-state.ts`
- Create: `src/core/planning-mock-flow-contract/validate-contract.ts`
- Create: `src/core/planning-mock-flow-contract/schema-registry.ts`
- Create: `src/core/planning-mock-flow-contract/validate-schema.ts`
- Create: `src/core/planning-mock-flow-contract/index.ts`
- Create: `src/core/planning-mock-flow-contract/schemas/planning-mock-flow-command.schema.json`
- Create: `src/core/planning-mock-flow-contract/schemas/planning-mock-flow-view-state.schema.json`
- Create: `src/core/planning-mock-flow-contract/schemas/planning-mock-scenario.schema.json`
- Create: `src/core/planning-mock-flow-contract/planning-mock-flow-contract.test.ts`
- Create: `mylifeos/mylifeos/Resources/PlanningMockFlow/happy-path.json`
- Create: `mylifeos/mylifeos/Resources/PlanningMockFlow/follow-up-path.json`
- Create: `mylifeos/mylifeos/Resources/PlanningMockFlow/resume-path.json`
- Create: `tests/fixtures/planning-mock-flow/invalid/skipped-positioning.json`
- Create: `tests/fixtures/planning-mock-flow/invalid/eager-details.json`
- Create: `tests/fixtures/planning-mock-flow/invalid/stale-success.json`
- Create: `tests/fixtures/planning-mock-flow/invalid/route-presentation-mismatch.json`
- Create: `tests/fixtures/planning-mock-flow/invalid/public-diagnostics.json`
- Create: `tests/kernel/planning-mock-flow-contract.acceptance.test.ts`
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift`
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowFixtureValidator.swift`
- Create: `scripts/test-planning-mock-flow-fixtures.swift`
- Create: `scripts/run-planning-mock-flow-contract-tests.sh`

- [ ] **Step 1: Lock the core Contract**

```ts
export type PlanningMockFlowStatus = "idle" | "loading" | "content" | "empty" | "failed" | "retrying" | "stale";

export interface PlanningMockFlowError {
  code: "EMPTY_RESULT" | "INVALID_CANDIDATE" | "TIMED_OUT" | "STALE_RESPONSE" | "SAVE_FAILED" | "NOT_FOUND";
  message: string;
  retryable: boolean;
}

export type PlanningMockFlowCommand =
  | envelope<"submit_goal", { goal: string; deadline: string; optionalContext: string | null }>
  | envelope<"confirm_goal_understanding", Record<string, never>>
  | envelope<"reinterpret_goal", Record<string, never>>
  | envelope<"select_stage", { stageId: string | null }>
  | envelope<"answer_position_follow_up", { questionId: string; optionId: string }>
  | envelope<"retry_active_request", Record<string, never>>
  | envelope<"enter_current_quest", { questId: string }>
  | envelope<"open_milestone", { milestoneId: string }>
  | envelope<"add_step_to_today", { stepId: string }>
  | envelope<"navigate_back", Record<string, never>>
  | envelope<"resume", { goalId: string | null }>;
```

Define a discriminated presentation union for all nine routes and a closed effect union. Public DTOs contain no raw model/provider/storage diagnostics.

- [ ] **Step 2: Write RED Contract and schema tests**

Reject empty IDs, missing fingerprints, invalid route/status pairs, two current Quests, Stage count outside 3–8, Milestone count outside 3–6, Steps from multiple Milestones, raw/provider diagnostics, absolute paths, unknown properties, and non-idempotent Today envelopes.

```bash
npx vitest run src/core/planning-mock-flow-contract/planning-mock-flow-contract.test.ts tests/kernel/planning-mock-flow-contract.acceptance.test.ts
```

Expected: RED because validators and fixtures are missing.

- [ ] **Step 3: Implement TypeScript validation**

Use Ajv Draft 2020-12 plus business validation. Export:

```ts
validatePlanningMockFlowCommand(value: unknown): PlanningMockValidationResult;
validatePlanningMockFlowViewState(value: unknown): PlanningMockValidationResult;
validatePlanningMockScenario(value: unknown): PlanningMockValidationResult;
```

`validate-contract.ts` re-exports both gate symbols so the milestone checker verifies the complete public validation boundary from one configured contract file:

```ts
export { validatePlanningMockFlowCommand } from "./validate-command";
export { validatePlanningMockFlowViewState } from "./validate-view-state";
```

- [ ] **Step 4: Implement Swift mirrors and fixture runner**

Create Codable/Equatable/Sendable values matching JSON raw values. The three valid scenario files live under the synchronized app Resources root, so Bundle runtime and TypeScript/Swift tests consume the same bytes. Invalid envelopes remain test-only. The runner accepts both roots, compiles CBP1 Contract models plus CBP3 Contract/validator, and prints:

```json
{"failures":[],"invalidRejected":5,"validPassed":3}
```

Use `mktemp` and an EXIT cleanup trap.

- [ ] **Step 5: Verify Contract parity**

```bash
npx vitest run src/core/planning-mock-flow-contract/planning-mock-flow-contract.test.ts tests/kernel/planning-mock-flow-contract.acceptance.test.ts
npx tsc --noEmit -p tsconfig.planning.json
./scripts/run-planning-mock-flow-contract-tests.sh
```

Expected: TypeScript and Swift agree on 3 valid and 5 invalid fixtures.

- [ ] **Step 6: Commit**

```bash
git add docs/PlanningMockFlowContract.md src/core/planning-mock-flow-contract tests/fixtures/planning-mock-flow mylifeos/mylifeos/Resources/PlanningMockFlow tests/kernel/planning-mock-flow-contract.acceptance.test.ts mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowFixtureValidator.swift scripts/test-planning-mock-flow-fixtures.swift scripts/run-planning-mock-flow-contract-tests.sh
git commit -m "feat: define planning mock flow contract"
```

---

### Task 3: Implement pure flow Engine (MDS Step 3)

**Files:**
- Create: `src/core/planning-mock-flow-engine/types.ts`
- Create: `src/core/planning-mock-flow-engine/planning-mock-flow-engine.ts`
- Create: `src/core/planning-mock-flow-engine/index.ts`
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift`
- Create: `scripts/compile-planning-mock-flow-engine.sh`
- Create: `tests/kernel/planning-mock-flow-engine.acceptance.test.ts`

- [ ] **Step 1: Add the Engine boundary**

```ts
export function transitionPlanningMockFlow(
  state: PlanningMockFlowState,
  command: PlanningMockFlowCommand,
): PlanningMockFlowTransitionResult;
```

Success contains a new immutable state, at most one next route, and ordered typed effects. Failure returns original state, empty effects, and a stable code.

- [ ] **Step 2: Implement the transition table**

Required effects:

```ts
type PlanningMockFlowEffect =
  | { type: "create_goal"; requestId: string }
  | { type: "request_goal_analysis"; requestId: string; requestFingerprint: string }
  | { type: "start_positioning"; sessionId: string }
  | { type: "request_position_resolution"; requestId: string; sessionId: string }
  | { type: "request_current_quest"; requestId: string; requestFingerprint: string }
  | { type: "wait_for_minimum_transition"; milliseconds: 3000 }
  | { type: "request_milestones"; requestId: string; questId: string }
  | { type: "request_steps"; requestId: string; milestoneId: string }
  | { type: "link_mock_today_action"; requestId: string; stepId: string }
  | { type: "persist_confirmed_aggregate"; expectedStoredVersion: number };
```

Do not import filesystem, network, React, SwiftUI, persistence, CBP1 Engine, or CBP2 Repository.

- [ ] **Step 3: Add Swift Engine mirror**

Implement the same pure transition signature. It returns effects only and performs no `Task`, sleep, Repository call, or generation.

- [ ] **Step 4: Verify compilation and purity**

```bash
npx tsc --noEmit -p tsconfig.planning.json
./scripts/compile-planning-mock-flow-engine.sh
npx vitest run tests/kernel/planning-mock-flow-engine.acceptance.test.ts
```

Expected: TypeScript compiles, Swift compiles, and forbidden-symbol scans pass. Unit coverage is Task 4.

- [ ] **Step 5: Commit**

```bash
git add src/core/planning-mock-flow-engine mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowEngine.swift scripts/compile-planning-mock-flow-engine.sh tests/kernel/planning-mock-flow-engine.acceptance.test.ts
git commit -m "feat: add planning mock flow engine"
```

---

### Task 4: Add Engine unit and Swift parity tests (MDS Step 4)

**Files:**
- Create: `src/core/planning-mock-flow-engine/planning-mock-flow-engine.test.ts`
- Create: `tests/fixtures/planning-mock-flow-engine/valid/transitions.json`
- Create: `tests/fixtures/planning-mock-flow-engine/invalid/transitions.json`
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift`
- Create: `scripts/test-planning-mock-flow-engine.swift`
- Create: `scripts/run-planning-mock-flow-engine-tests.sh`
- Modify: `tests/kernel/planning-mock-flow-engine.acceptance.test.ts`

- [ ] **Step 1: Write RED TypeScript unit cases**

Cover at least 30 cases: legal routes, presentation-only back, skipped positioning, low confidence, duplicate command, request/failure/retry/stale closure, exactly one Quest, active-Quest Milestones, opened-Milestone Steps, Today idempotency, back version preservation, and absence of eager effects.

- [ ] **Step 2: Add authoritative sequence fixtures**

Each fixture contains initial state, command, expected result code, route/status/effects, and aggregate facts. Expected domain results come from frozen TypeScript `transitionPlanningAggregate` during fixture authoring; runtime CBP3 does not import that Engine.

- [ ] **Step 3: Implement pure Swift domain reducer**

```swift
struct PlanningMockDomainTransition: Equatable, Sendable {
    let aggregate: PlanningContractAggregate
    let newEvents: [PlanningJSONValue]
}
```

Support only the CBP3 command subset. Reject stale versions, duplicates, unknown IDs, invalid fingerprints, and illegal edges. Perform no save. Observable results must match shared fixtures.

- [ ] **Step 4: Add exact Swift runner**

Compile CBP1 models plus CBP3 Contract/Engine/reducer and print:

```json
{"failures":[],"passed":30}
```

Scan for `FileManager`, `UserDefaults`, SwiftData, SwiftUI, URLSession, existing AI services, and `@unchecked Sendable`.

- [ ] **Step 5: Verify unit gates**

```bash
npx vitest run src/core/planning-mock-flow-engine/planning-mock-flow-engine.test.ts tests/kernel/planning-mock-flow-engine.acceptance.test.ts
./scripts/run-planning-mock-flow-engine-tests.sh
npx tsc --noEmit -p tsconfig.planning.json
```

Expected: at least 30 TypeScript cases and exactly 30 Swift cases pass.

- [ ] **Step 6: Commit**

```bash
git add src/core/planning-mock-flow-engine/planning-mock-flow-engine.test.ts tests/fixtures/planning-mock-flow-engine mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift scripts/test-planning-mock-flow-engine.swift scripts/run-planning-mock-flow-engine-tests.sh tests/kernel/planning-mock-flow-engine.acceptance.test.ts
git commit -m "test: verify planning mock flow engine"
```

---

### Task 5: Add Coordinator mock runtime and real-filesystem integration (MDS Step 5A)

**Files:**
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift`
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockScenarioCatalog.swift`
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockAdapter.swift`
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowPresenter.swift`
- Create: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`
- Create: `scripts/test-planning-mock-flow-integration.swift`
- Create: `scripts/run-planning-mock-flow-integration-tests.sh`
- Create: `tests/kernel/planning-mock-flow.integration.test.ts`

- [ ] **Step 1: Write RED integration tests**

The Swift runner uses deterministic doubles and a temporary CBP2 Repository root. Require 16 scenarios:

1. complete happy path;
2. follow-up path;
3. None of These path;
4. duplicate goal submission;
5. empty analysis;
6. malformed candidate;
7. timeout;
8. retry gets a new request ID;
9. stale result discarded;
10. save failure preserves confirmed ViewState;
11. relaunch resumes stage selection;
12. relaunch resumes current Quest;
13. opening one Milestone creates only its Steps;
14. duplicate Add to Today creates one link;
15. three-second minimum uses the test clock;
16. no dependency records a network call.

Run the runner before implementation and require RED for missing runtime types.

- [ ] **Step 2: Define injected boundaries**

```swift
protocol PlanningMockGenerating: Sendable {
    func generate(_ request: PlanningMockRequest) async throws -> PlanningMockCandidateEnvelope
}

protocol PlanningClock: Sendable {
    func nowISO8601() -> String
    func wait(milliseconds: Int) async throws
}

protocol PlanningMockTodayActionLinking: Sendable {
    func createTaskItemID(stepId: String, requestId: String) async throws -> String
}
```

Reuse frozen `PlanningAggregateRepository`; do not add a competing persistence API.

- [ ] **Step 3: Implement fixture-backed adapter and catalog**

`PlanningMockScenarioCatalog` loads the versioned happy/follow-up/resume JSON through an injected data loader. Production uses `Bundle.main`; Swift runners use the repository resource URL. `PlanningMockAdapter` returns typed candidates and supports injected empty/malformed/timeout/stale outcomes for tests. It contains no View copy assembly and no fallback to an existing AI service.

- [ ] **Step 4: Implement Presenter**

Map aggregate plus flow state to the matching presentation DTO. Missing required content returns an internal validation error; Presenter never fabricates business data.

- [ ] **Step 5: Implement Coordinator**

```swift
@MainActor
final class PlanningCoordinator: ObservableObject {
    @Published private(set) var viewState: PlanningMockFlowViewState
    func send(_ command: PlanningMockFlowCommand) async
    func resume(goalId: String?) async
}
```

Serialize commands, execute Engine effects in order, validate fingerprints, call `PlanningMockDomainReducer`, save through CBP2, and publish only after save succeeds. Retry creates new request metadata. Stale output does not alter route or aggregate.

- [ ] **Step 6: Verify integration**

```bash
./scripts/run-planning-mock-flow-integration-tests.sh
npx vitest run tests/kernel/planning-mock-flow.integration.test.ts
npm run test:planning:persistence:full
npm run test:planning:phase1
```

Expected exact output:

```json
{"failures":[],"passed":16}
```

- [ ] **Step 7: Commit**

```bash
git add mylifeos/mylifeos/Models/PlanningMockFlow scripts/test-planning-mock-flow-integration.swift scripts/run-planning-mock-flow-integration-tests.sh tests/kernel/planning-mock-flow.integration.test.ts
git commit -m "feat: add planning coordinator mock runtime"
```

---

### Task 6: Connect the SwiftUI product flow (MDS Step 5B)

**Files:**
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowSharedViews.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockGoalInputPage.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockGoalUnderstandingPage.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockStageSelectionPage.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockPositionFollowUpPage.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockQuestGenerationPage.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockCurrentQuestPage.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockMilestonesPage.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockStepsPage.swift`
- Create: `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockTodayActionPage.swift`
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Create: `app/planning-mock-flow-swiftui-contract.test.ts`
- Create: `app/planning-mock-flow-entry.test.ts`

- [ ] **Step 1: Check framework guidance before UI code**

Inspect existing SwiftUI conventions and Xcode deprecation warnings. Read `node_modules/next/dist/docs/` only if a Next.js preview/test API is changed. CBP3 creates no web product route.

- [ ] **Step 2: Write RED source-contract tests**

```ts
expect(starterGuideSource).toContain("PlanningMockFlowContainer(");
expect(flowSources).toContain("coordinator.send(");
expect(flowSources).not.toMatch(/PlanningFileRepository|FileManager|UserDefaults|SwiftData|URLSession/);
expect(flowSources).not.toMatch(/PathStagePlanningAIService|StartingPointAIService|TerritoryPlanning\w*AIService/);
expect(flowSources).not.toMatch(/\.status\s*=|aggregateVersion\s*=/);
```

Assert each page accepts only its matching presentation DTO plus callbacks, and no fixture business copy appears in page source.

- [ ] **Step 3: Build the route container**

`PlanningMockFlowContainer` owns Coordinator as `@StateObject`, renders common loading/empty/error states, and switches only on the discriminated presentation. It starts `resume` once and sends CBP3 Commands through callbacks.

- [ ] **Step 4: Build focused pages**

Each page answers its design question and accepts display DTOs plus callbacks only. Reuse existing colors, typography, cards, and background primitives without legacy planning models. Quest transition renders Coordinator state and clock timing; no View-local `asyncAfter` fakes generation.

- [ ] **Step 5: Delegate the existing entry**

Keep the public `StarterGuidePage` signature used by `HomeView`, but delegate its active planning body to `PlanningMockFlowContainer`. Move the old implementation behind `LegacyStarterGuidePage` only if compilation requires retaining beginner-expedition behavior. The new path cannot call legacy goal/position AI functions. Fire `onRouteGenerated` only after Mock Today link confirmation.

- [ ] **Step 6: Verify UI and Xcode**

```bash
npx vitest run app/planning-mock-flow-swiftui-contract.test.ts app/planning-mock-flow-entry.test.ts
npx tsc --noEmit -p tsconfig.planning.json
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath /Volumes/SSD/Xcode/DerivedData/cbp3 CODE_SIGNING_ALLOWED=NO build
```

Expected: tests pass and Xcode reports `BUILD SUCCEEDED` with no warning from `Models/PlanningMockFlow` or `Views/PlanningMockFlow`.

- [ ] **Step 7: Run the manual path**

Use `上架 RMP Life OS`, 180 days, choose `正在进行核心开发`, then `核心流程已经跑通`, enter the single Quest, open one Milestone, select `收集20条跨领域失败案例`, Add to Today, and relaunch. Record visual discrepancies as CBP3 issues; do not add unplanned features.

- [ ] **Step 8: Commit**

```bash
git add mylifeos/mylifeos/Views/PlanningMockFlow mylifeos/mylifeos/Views/StarterGuidePage.swift app/planning-mock-flow-swiftui-contract.test.ts app/planning-mock-flow-entry.test.ts
git commit -m "feat: connect planning mock SwiftUI flow"
```

---

### Task 7: Architecture Review (MDS Step 6)

**Files:**
- Create: `tests/kernel/planning-mock-flow-architecture.acceptance.test.ts`
- Create: `docs/PlanningMockFlowArchitectureReview.md`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Write RED architecture assertions**

Verify the Library is the only route/generation source; both Engines are pure; only Coordinator references adapter plus Repository; Views reference neither; no network/provider or existing AI service enters the new flow; mock content appears only in fixtures/catalog; Starter Guide delegates; CBP1/CBP2 match `94345134`; M1–M6 match `38e660f7`; lazy generation and one current Quest are proven; public DTOs are redacted; synchronized Xcode membership includes new Swift files.

- [ ] **Step 2: Write the decision record**

Record ownership, single entry, transition parity, persistence, progressive generation, history/version closure, failure lifecycle, no-network evidence, mock Today limitation, legacy isolation, deferred scope, and exact verification commands.

- [ ] **Step 3: Run the complete review gate**

```bash
npx vitest run tests/kernel/planning-mock-flow-architecture.acceptance.test.ts
npm run test:planning:mock
npx tsc --noEmit -p tsconfig.planning.json
./scripts/run-planning-mock-flow-contract-tests.sh
./scripts/run-planning-mock-flow-engine-tests.sh
./scripts/run-planning-mock-flow-integration-tests.sh
npm run test:planning:phase1
npm run test:planning:persistence:full
npm run test:m6
npm run test:golden-dataset
```

Expected: all targeted and upstream commands pass.

- [ ] **Step 4: Verify clean iOS build**

```bash
rm -rf /Volumes/SSD/Xcode/DerivedData/cbp3-final
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath /Volumes/SSD/Xcode/DerivedData/cbp3-final CODE_SIGNING_ALLOWED=NO clean build
```

Expected: `BUILD SUCCEEDED`; zero CBP3 warning.

- [ ] **Step 5: Generate yellow pre-freeze Dashboard and commit**

```bash
set +e
npm run gate:planning:mock
gate_status=$?
set -e
test "$gate_status" -eq 1
git add tests/kernel/planning-mock-flow-architecture.acceptance.test.ts docs/PlanningMockFlowArchitectureReview.md docs/MilestoneDashboard.md
git commit -m "test: review planning mock flow architecture"
```

Expected: only Freeze remains yellow.

---

### Task 8: Freeze CBP3 (MDS Step 7)

**Files:**
- Create: `docs/Milestones/CBP3.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/CHANGELOG.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `package.json`
- Generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Add the frozen regression command**

```json
"test:planning:mock:full": "npm run test:planning:mock && ./scripts/run-planning-mock-flow-contract-tests.sh && ./scripts/run-planning-mock-flow-engine-tests.sh && ./scripts/run-planning-mock-flow-integration-tests.sh && npx tsc --noEmit -p tsconfig.planning.json && npm run test:planning:phase1 && npm run test:planning:persistence:full"
```

- [ ] **Step 2: Write freeze records**

`docs/Milestones/CBP3.md` records Frozen status, actual counts, manual path, clean build, frozen files, mock Today limitation, and `Allowed Next Module: Growth Path AI (CBP4)`. FreezePolicy requires the full command. Changelog adds 0.9.0. Roadmap marks CBP3 Frozen and CBP4 Current without starting CBP4.

- [ ] **Step 3: Run final targeted and upstream verification**

```bash
npm run test:planning:mock:full
npm run test:m6
npm run test:golden-dataset
npm run gate:planning:mock
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath /Volumes/SSD/Xcode/DerivedData/cbp3-final CODE_SIGNING_ALLOWED=NO build
```

Expected: CBP3 green and Dashboard allows only Growth Path AI (CBP4).

- [ ] **Step 4: Compare repository diagnostics**

```bash
npm test
npx tsc --noEmit
npm run lint
npm audit
```

Expected: no increase beyond 15 accepted Vitest failures, 11 TypeScript diagnostics, 26 lint warnings, and 7 audit findings; no CBP3 diagnostic.

- [ ] **Step 5: Audit scope and secrets**

```bash
git diff --check
git diff --name-only 94345134...HEAD
git diff --name-only 94345134...HEAD -- src/core/planning-knowledge-library src/core/planning-contract src/core/planning-state-machine src/core/planning-persistence-knowledge-library src/core/planning-persistence-contract mylifeos/mylifeos/Models/Planning mylifeos/mylifeos/Models/PlanningPersistence src/core/conversation-state src/core/stage-library src/core/position-knowledge-library src/core/blueprint-knowledge-library src/core/action-knowledge-library
git diff 94345134...HEAD | rg -n '(sk-[A-Za-z0-9_-]{20,}|AIza[0-9A-Za-z_-]{30,}|gh[pousr]_[A-Za-z0-9]{30,}|BEGIN .*PRIVATE KEY)' || true
```

Expected: frozen diffs empty; whitespace and credential checks clean.

- [ ] **Step 6: Commit Freeze**

```bash
git add docs/Milestones/CBP3.md docs/FreezePolicy.md docs/CHANGELOG.md docs/RMP-Roadmap.md docs/MilestoneDashboard.md package.json
git commit -m "docs: freeze planning mock flow"
```

- [ ] **Step 7: Final clean-tree verification**

```bash
git status --short --branch
git log --oneline --decorate -14
npm run test:planning:mock:full
npm run gate:planning:mock
```

Expected: clean branch, required commit order, CBP3 green, and no CBP4 implementation.
