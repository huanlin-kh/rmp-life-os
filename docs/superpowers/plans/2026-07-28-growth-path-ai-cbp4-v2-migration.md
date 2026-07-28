# Growth Path AI (CBP4) v2 Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Selectively migrate the certified CBP4 Growth Path AI capability onto the current Technical Architecture v1.1 baseline and freshly freeze it without importing M7.

**Architecture:** Reuse the historical CBP4 artifacts as deterministic source material, but reintroduce them in the current MDS order: Library, Contract, pure Engine, integration, governed CBP3 cutover exception, Architecture Review, and Freeze. `PlanningCoordinator` remains the only orchestration entry, AI output remains an untrusted candidate, and the existing Planning command/state-machine/persistence path remains authoritative.

**Tech Stack:** TypeScript 5, JSON Schema/Ajv, Vitest, Swift, SwiftUI, SwiftData, shell-based Swift parity runners, milestone gate tooling, Xcode Simulator Debug builds.

---

## Source and target

- Target worktree: `/Volumes/SSD/MyProjects/my-life-os真身/.worktrees/growth-path-ai-cbp4-v2`
- Target branch: `codex/growth-path-ai-cbp4-v2`
- Current baseline: `5a1d7ae77630de23051a69e5cae2f968037dad35`
- Historical source branch: `codex/growth-path-ai-cbp4`
- Historical CBP4 core source: `54be38305`
- Historical CBP4 cutover source: `26b89376b`
- Historical CBP4 freeze boundary: `010299d01`
- Forbidden historical range: `311794cba..codex/growth-path-ai-cbp4` (M7 and later)

Do not merge or cherry-pick the historical branch as a whole. Use the exact
historical file paths named below as source material, then resolve every
governance file against the current baseline.

## File responsibility map

### Declarative knowledge

- `docs/GrowthPathAIKnowledgeLibrary.md`
- `src/core/growth-path-ai-knowledge-library/types.ts`
- `src/core/growth-path-ai-knowledge-library/library.ts`
- `src/core/growth-path-ai-knowledge-library/validate-library.ts`
- `src/core/growth-path-ai-knowledge-library/index.ts`
- `src/core/growth-path-ai-knowledge-library/growth-path-ai-knowledge-library.test.ts`

### Contract and schemas

- `docs/GrowthPathAIContract.md`
- `src/core/growth-path-ai-contract/types.ts`
- `src/core/growth-path-ai-contract/permissions.ts`
- `src/core/growth-path-ai-contract/schema-registry.ts`
- `src/core/growth-path-ai-contract/validate-schema.ts`
- `src/core/growth-path-ai-contract/validate-request.ts`
- `src/core/growth-path-ai-contract/validate-response.ts`
- `src/core/growth-path-ai-contract/validate-growth-path-ai-patch.ts`
- `src/core/growth-path-ai-contract/index.ts`
- `src/core/growth-path-ai-contract/schemas/*.schema.json`
- `src/core/growth-path-ai-contract/growth-path-ai-contract.test.ts`

### Pure Engine and non-production integration

- `src/core/growth-path-ai-engine/growth-path-ai-engine.ts`
- `src/core/growth-path-ai-engine/index.ts`
- `src/core/growth-path-ai-engine/growth-path-ai-engine.test.ts`
- `tests/kernel/growth-path-ai.integration.test.ts`

### Swift adapter and parity harness

- `mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift`
- `scripts/test-growth-path-ai-generator.swift`
- `scripts/run-growth-path-ai-generator-tests.sh`

### Governed cutover exception

- `docs/GrowthPathAICutoverExceptionArchitectureReview.md`
- `docs/GrowthPathAICutoverKnowledgeLibrary.md`
- `docs/GrowthPathAICutoverContract.md`
- `docs/GrowthPathAICutoverArchitectureReview.md`
- `docs/Milestones/CBP4-CUTOVER-EX1.md`
- `src/core/growth-path-ai-cutover-knowledge-library/**`
- `src/core/growth-path-ai-cutover-contract/**`
- `src/core/growth-path-ai-cutover-engine/**`
- `tests/kernel/growth-path-ai-cutover-contract.acceptance.test.ts`
- `tests/kernel/growth-path-ai-cutover.integration.test.ts`
- `tests/kernel/growth-path-ai-cutover-architecture.acceptance.test.ts`
- Five frozen Swift paths listed in the exception review
- `docs/RMP-Roadmap.md`, `docs/FreezePolicy.md`, `scripts/check-milestone-gate.ts`, and `scripts/check-milestone-gate.test.ts`

### Final review and freeze

- `docs/GrowthPathAIArchitectureReview.md`
- `tests/kernel/growth-path-ai-architecture.acceptance.test.ts`
- `docs/Milestones/CBP4.md`
- `docs/CHANGELOG.md`
- `docs/MilestoneDashboard.md` (generated only)

---

### Task 1: Migrate and certify the Knowledge Library

**Files:**
- Create: `docs/GrowthPathAIKnowledgeLibrary.md`
- Create: `src/core/growth-path-ai-knowledge-library/types.ts`
- Create: `src/core/growth-path-ai-knowledge-library/library.ts`
- Create: `src/core/growth-path-ai-knowledge-library/validate-library.ts`
- Create: `src/core/growth-path-ai-knowledge-library/index.ts`
- Test: `src/core/growth-path-ai-knowledge-library/growth-path-ai-knowledge-library.test.ts`

- [ ] **Step 1: Import only the historical Library test**

```bash
git restore --source=54be38305 -- \
  src/core/growth-path-ai-knowledge-library/growth-path-ai-knowledge-library.test.ts
```

- [ ] **Step 2: Run the Library test and verify the red state**

```bash
npx vitest run src/core/growth-path-ai-knowledge-library/growth-path-ai-knowledge-library.test.ts
```

Expected: FAIL because `./library`, `./types`, and `./validate-library` do not yet exist.

- [ ] **Step 3: Import the exact declarative Library implementation**

```bash
git restore --source=54be38305 -- \
  docs/GrowthPathAIKnowledgeLibrary.md \
  src/core/growth-path-ai-knowledge-library/types.ts \
  src/core/growth-path-ai-knowledge-library/library.ts \
  src/core/growth-path-ai-knowledge-library/validate-library.ts \
  src/core/growth-path-ai-knowledge-library/index.ts
```

- [ ] **Step 4: Audit the imported Library against the approved v2 design**

```bash
rg -n 'positioning|quest|milestone|step|today|replanning|M7|Evolution State|save|persist|provider|LLM' \
  docs/GrowthPathAIKnowledgeLibrary.md \
  src/core/growth-path-ai-knowledge-library
```

Expected: allowed terms appear only in prohibitions/failure boundaries; no provider, Engine, persistence, UI, M7, or Personal Evolution responsibility is authorized.

- [ ] **Step 5: Run Library and baseline contract checks**

```bash
npx vitest run src/core/growth-path-ai-knowledge-library/growth-path-ai-knowledge-library.test.ts
npx tsc --noEmit -p tsconfig.planning.json
npm run gate -- CBP4
```

Expected: Library test and type check PASS. CBP4 remains YELLOW because later MDS columns are intentionally absent, while Library becomes green.

- [ ] **Step 6: Commit the Library stage**

```bash
git add docs/GrowthPathAIKnowledgeLibrary.md src/core/growth-path-ai-knowledge-library
git commit -m "feat: migrate CBP4 growth path knowledge"
```

---

### Task 2: Migrate and certify the Contract

**Files:**
- Create: `docs/GrowthPathAIContract.md`
- Create: `src/core/growth-path-ai-contract/types.ts`
- Create: `src/core/growth-path-ai-contract/permissions.ts`
- Create: `src/core/growth-path-ai-contract/schema-registry.ts`
- Create: `src/core/growth-path-ai-contract/validate-schema.ts`
- Create: `src/core/growth-path-ai-contract/validate-request.ts`
- Create: `src/core/growth-path-ai-contract/validate-response.ts`
- Create: `src/core/growth-path-ai-contract/validate-growth-path-ai-patch.ts`
- Create: `src/core/growth-path-ai-contract/index.ts`
- Create: `src/core/growth-path-ai-contract/schemas/growth-path-ai-request.schema.json`
- Create: `src/core/growth-path-ai-contract/schemas/growth-path-ai-response.schema.json`
- Create: `src/core/growth-path-ai-contract/schemas/growth-path-ai-patch.schema.json`
- Test: `src/core/growth-path-ai-contract/growth-path-ai-contract.test.ts`

- [ ] **Step 1: Import only the historical Contract test**

```bash
git restore --source=54be38305 -- \
  src/core/growth-path-ai-contract/growth-path-ai-contract.test.ts
```

- [ ] **Step 2: Run the Contract test and verify the red state**

```bash
npx vitest run src/core/growth-path-ai-contract/growth-path-ai-contract.test.ts
```

Expected: FAIL because the Contract exports and schemas do not yet exist.

- [ ] **Step 3: Import the Contract, permissions, validators, and exact schemas**

```bash
git restore --source=54be38305 -- \
  docs/GrowthPathAIContract.md \
  src/core/growth-path-ai-contract/types.ts \
  src/core/growth-path-ai-contract/permissions.ts \
  src/core/growth-path-ai-contract/schema-registry.ts \
  src/core/growth-path-ai-contract/validate-schema.ts \
  src/core/growth-path-ai-contract/validate-request.ts \
  src/core/growth-path-ai-contract/validate-response.ts \
  src/core/growth-path-ai-contract/validate-growth-path-ai-patch.ts \
  src/core/growth-path-ai-contract/index.ts \
  src/core/growth-path-ai-contract/schemas
```

- [ ] **Step 4: Verify exact permission and correlation boundaries**

```bash
rg -n 'requestId|generationId|requestFingerprint|knowledgeVersion|promptVersion|schemaVersion|allowedPatchKeys' \
  docs/GrowthPathAIContract.md src/core/growth-path-ai-contract
```

Expected: request identity, generation identity, fingerprint, versions, and minimal Patch permissions are all explicit; no Command, Event, route, or persistence permission exists.

- [ ] **Step 5: Run Contract, Library, schema, and type checks**

```bash
npx vitest run \
  src/core/growth-path-ai-knowledge-library \
  src/core/growth-path-ai-contract
npx tsc --noEmit -p tsconfig.planning.json
npm run gate -- CBP4
```

Expected: tests and type check PASS. CBP4 remains YELLOW; Library and Contract columns are green.

- [ ] **Step 6: Commit the Contract stage**

```bash
git add docs/GrowthPathAIContract.md src/core/growth-path-ai-contract
git commit -m "feat: migrate CBP4 growth path contract"
```

---

### Task 3: Migrate and certify the pure Engine

**Files:**
- Create: `src/core/growth-path-ai-engine/growth-path-ai-engine.ts`
- Create: `src/core/growth-path-ai-engine/index.ts`
- Test: `src/core/growth-path-ai-engine/growth-path-ai-engine.test.ts`

- [ ] **Step 1: Import only the Engine unit test**

```bash
git restore --source=54be38305 -- \
  src/core/growth-path-ai-engine/growth-path-ai-engine.test.ts
```

- [ ] **Step 2: Run the Engine test and verify the red state**

```bash
npx vitest run src/core/growth-path-ai-engine/growth-path-ai-engine.test.ts
```

Expected: FAIL because `runGrowthPathAIEngine` does not exist.

- [ ] **Step 3: Import the pure Engine implementation**

```bash
git restore --source=54be38305 -- \
  src/core/growth-path-ai-engine/growth-path-ai-engine.ts \
  src/core/growth-path-ai-engine/index.ts
```

- [ ] **Step 4: Verify the Engine has no I/O or authority dependency**

```bash
rg -n 'fetch\(|URLSession|Repository|SwiftData|writeFile|localStorage|dispatch|publish|ConversationState|PlanningCoordinator' \
  src/core/growth-path-ai-engine
```

Expected: no match outside test descriptions proving those capabilities are absent.

- [ ] **Step 5: Run the Engine and upstream CBP4 tests**

```bash
npx vitest run \
  src/core/growth-path-ai-knowledge-library \
  src/core/growth-path-ai-contract \
  src/core/growth-path-ai-engine
npx tsc --noEmit -p tsconfig.planning.json
npm run gate -- CBP4
```

Expected: all tests PASS. CBP4 remains YELLOW because integration/review/freeze are absent.

- [ ] **Step 6: Commit the Engine stage**

```bash
git add src/core/growth-path-ai-engine
git commit -m "feat: migrate pure CBP4 growth path engine"
```

---

### Task 4: Migrate non-production integration and Swift parity

**Files:**
- Create: `tests/kernel/growth-path-ai.integration.test.ts`
- Create: `mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift`
- Create: `scripts/test-growth-path-ai-generator.swift`
- Create: `scripts/run-growth-path-ai-generator-tests.sh`

- [ ] **Step 1: Import only TypeScript integration and Swift runner tests**

```bash
git restore --source=54be38305 -- \
  tests/kernel/growth-path-ai.integration.test.ts \
  scripts/test-growth-path-ai-generator.swift \
  scripts/run-growth-path-ai-generator-tests.sh
chmod +x scripts/run-growth-path-ai-generator-tests.sh
```

- [ ] **Step 2: Verify Swift parity is red before the adapter exists**

```bash
./scripts/run-growth-path-ai-generator-tests.sh
```

Expected: FAIL because `PlanningGrowthPathAIGenerator.swift` is absent.

- [ ] **Step 3: Import the Swift adapter without activating production composition**

```bash
git restore --source=54be38305 -- \
  mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift
```

- [ ] **Step 4: Run integration and parity tests**

```bash
npx vitest run tests/kernel/growth-path-ai.integration.test.ts
./scripts/run-growth-path-ai-generator-tests.sh
npm run test:planning:phase1
npm run test:planning:mock
npx tsc --noEmit -p tsconfig.planning.json
```

Expected: all commands PASS. Production composition remains on the frozen CBP3 path, so no frozen file has changed.

- [ ] **Step 5: Commit the non-production integration stage**

```bash
git add \
  tests/kernel/growth-path-ai.integration.test.ts \
  mylifeos/mylifeos/Models/PlanningGrowthPathAI \
  scripts/test-growth-path-ai-generator.swift \
  scripts/run-growth-path-ai-generator-tests.sh
git commit -m "test: migrate CBP4 integration parity"
```

---

### Task 5: Re-establish the CBP4 cutover exception governance

**Files:**
- Create: `docs/GrowthPathAICutoverExceptionArchitectureReview.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `scripts/check-milestone-gate.ts`
- Test: `scripts/check-milestone-gate.test.ts`

- [ ] **Step 1: Import the failed Architecture Review as evidence, not authorization**

```bash
git restore --source=2cd782a50 -- \
  docs/GrowthPathAICutoverExceptionArchitectureReview.md
```

- [ ] **Step 2: Add current-baseline gate tests before governance implementation**

Port only the `CBP4-CUTOVER-EX1` test cases from historical commits
`2cd782a50`, `159a0a7f8`, and `d31dfa3a3` into the current
`scripts/check-milestone-gate.test.ts`. Preserve every existing CBP2-EX1,
Technical Architecture v1.1, and Personal Evolution v3 regression.

Use this source diff to identify the exact historical cases:

```bash
git diff 13ff1779b..d31dfa3a3 -- scripts/check-milestone-gate.test.ts
```

- [ ] **Step 3: Run the new governance tests and verify the red state**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: FAIL because the current gate does not yet parse or evaluate `CBP4-CUTOVER-EX1`.

- [ ] **Step 4: Port the cutover exception model into the current gate**

Port only the `CBP4-CUTOVER-EX1` parser, scope, restriction, lifecycle, and
Dashboard behavior from historical commits `2cd782a50`, `26b89376b`,
`159a0a7f8`, and `d31dfa3a3`. Do not replace the current gate file wholesale.
Retain the current fixes that keep frozen CBP2-EX1 stable and bind its source
audit to the frozen Roadmap.

Use these exact comparisons while applying the current-compatible patch:

```bash
git diff 13ff1779b..d31dfa3a3 -- scripts/check-milestone-gate.ts
git diff 13ff1779b..d31dfa3a3 -- docs/FreezePolicy.md
```

- [ ] **Step 5: Register a Current exception with current hashes**

The machine record must be the exact second line of `docs/RMP-Roadmap.md`, after
the preserved byte-0 CBP2-EX1 record. Generate, do not copy, these fields:

```text
id = CBP4-CUTOVER-EX1
parent = CBP4
status = Current
trigger = Failed Architecture Review
baseline = output of `git rev-parse HEAD` before the authorization commit
scopeHash = SHA-256 of the current gate's canonical cutover scope array
restrictionsHash = SHA-256 of the current gate's canonical restriction array
```

Use the gate test helpers to serialize the exact compact JSON record, then add a
human-readable `Freeze Exception: CBP4-CUTOVER-EX1` section to the Roadmap. The
scope is limited to the five frozen Swift files from the approved failed review,
the cutover-specific artifacts, gate governance files, Dashboard, CHANGELOG, and
milestone evidence.

- [ ] **Step 6: Run governance tests and the explicit exception gate**

```bash
npx vitest run scripts/check-milestone-gate.test.ts
npm run gate -- CBP4-CUTOVER-EX1
```

Expected: gate tests PASS. The explicit exception gate is YELLOW with missing cutover artifacts; CBP4 implementation remains blocked behind the Current exception.

- [ ] **Step 7: Commit exception authorization**

```bash
git add \
  docs/GrowthPathAICutoverExceptionArchitectureReview.md \
  docs/RMP-Roadmap.md \
  docs/FreezePolicy.md \
  scripts/check-milestone-gate.ts \
  scripts/check-milestone-gate.test.ts \
  docs/MilestoneDashboard.md
git commit -m "docs: authorize CBP4 cutover exception"
```

---

### Task 6: Migrate the governed production cutover

**Files:**
- Create: `docs/GrowthPathAICutoverKnowledgeLibrary.md`
- Create: `docs/GrowthPathAICutoverContract.md`
- Create: `src/core/growth-path-ai-cutover-knowledge-library/**`
- Create: `src/core/growth-path-ai-cutover-contract/**`
- Create: `src/core/growth-path-ai-cutover-engine/**`
- Modify: `mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift`
- Modify: `mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift`
- Modify: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift`
- Modify: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`
- Modify: `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift`
- Test: `tests/kernel/growth-path-ai-cutover-contract.acceptance.test.ts`
- Test: `tests/kernel/growth-path-ai-cutover.integration.test.ts`

- [ ] **Step 1: Import cutover Library tests only, run red, then implementation**

```bash
git restore --source=26b89376b -- \
  src/core/growth-path-ai-cutover-knowledge-library/growth-path-ai-cutover-knowledge-library.test.ts
npx vitest run src/core/growth-path-ai-cutover-knowledge-library/growth-path-ai-cutover-knowledge-library.test.ts
```

Expected: FAIL because the cutover Library implementation is absent.

```bash
git restore --source=26b89376b -- \
  docs/GrowthPathAICutoverKnowledgeLibrary.md \
  src/core/growth-path-ai-cutover-knowledge-library/types.ts \
  src/core/growth-path-ai-cutover-knowledge-library/library.ts \
  src/core/growth-path-ai-cutover-knowledge-library/validate-library.ts \
  src/core/growth-path-ai-cutover-knowledge-library/index.ts
npx vitest run src/core/growth-path-ai-cutover-knowledge-library
```

Expected: PASS.

- [ ] **Step 2: Import cutover Contract tests only, run red, then implementation**

```bash
git restore --source=26b89376b -- \
  src/core/growth-path-ai-cutover-contract/growth-path-ai-cutover-contract.test.ts \
  tests/kernel/growth-path-ai-cutover-contract.acceptance.test.ts
npx vitest run \
  src/core/growth-path-ai-cutover-contract/growth-path-ai-cutover-contract.test.ts \
  tests/kernel/growth-path-ai-cutover-contract.acceptance.test.ts
```

Expected: FAIL because cutover Contract exports are absent.

```bash
git restore --source=26b89376b -- \
  docs/GrowthPathAICutoverContract.md \
  src/core/growth-path-ai-cutover-contract/growth-path-ai-cutover-commit.schema.json \
  src/core/growth-path-ai-cutover-contract/types.ts \
  src/core/growth-path-ai-cutover-contract/permissions.ts \
  src/core/growth-path-ai-cutover-contract/validate-cutover-commit.ts \
  src/core/growth-path-ai-cutover-contract/index.ts
npx vitest run src/core/growth-path-ai-cutover-contract tests/kernel/growth-path-ai-cutover-contract.acceptance.test.ts
```

Expected: PASS.

- [ ] **Step 3: Import cutover Engine test only, run red, then pure implementation**

```bash
git restore --source=26b89376b -- \
  src/core/growth-path-ai-cutover-engine/growth-path-ai-cutover-engine.test.ts
npx vitest run src/core/growth-path-ai-cutover-engine/growth-path-ai-cutover-engine.test.ts
```

Expected: FAIL because the cutover Engine is absent.

```bash
git restore --source=26b89376b -- \
  src/core/growth-path-ai-cutover-engine/growth-path-ai-cutover-engine.ts \
  src/core/growth-path-ai-cutover-engine/index.ts
npx vitest run src/core/growth-path-ai-cutover-engine
```

Expected: PASS.

- [ ] **Step 4: Import production integration test before frozen-file changes**

```bash
git restore --source=26b89376b -- \
  tests/kernel/growth-path-ai-cutover.integration.test.ts
npx vitest run tests/kernel/growth-path-ai-cutover.integration.test.ts
```

Expected: FAIL because production composition and atomic audit forwarding are not active.

- [ ] **Step 5: Apply only the approved replacement changes to frozen Swift files**

Use the exact historical diff as source:

```bash
git diff 26b89376b^..26b89376b -- \
  mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift \
  mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift \
  mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift \
  mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift \
  mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift
```

Apply those hunks against current files while preserving current CBP2-EX1
composition and Technical Architecture v1.1 behavior. The resulting code must:

```text
replace only goal_analysis generation
carry validated internal audit data
commit accepted Roadmap + audit atomically
delegate every later CBP3 responsibility unchanged
expose no raw provider data through ViewState
perform no Repository write outside PlanningCoordinator's legal path
```

- [ ] **Step 6: Run cutover and frozen Planning regressions**

```bash
npx vitest run \
  src/core/growth-path-ai-cutover-knowledge-library \
  src/core/growth-path-ai-cutover-contract \
  src/core/growth-path-ai-cutover-engine \
  tests/kernel/growth-path-ai-cutover-contract.acceptance.test.ts \
  tests/kernel/growth-path-ai-cutover.integration.test.ts
./scripts/run-growth-path-ai-generator-tests.sh
npm run test:planning:mock:full
npm run test:planning:swiftdata:full
npx tsc --noEmit -p tsconfig.planning.json
```

Expected: every command PASS.

- [ ] **Step 7: Commit the cutover implementation**

```bash
git add \
  docs/GrowthPathAICutoverKnowledgeLibrary.md \
  docs/GrowthPathAICutoverContract.md \
  src/core/growth-path-ai-cutover-knowledge-library \
  src/core/growth-path-ai-cutover-contract \
  src/core/growth-path-ai-cutover-engine \
  tests/kernel/growth-path-ai-cutover-contract.acceptance.test.ts \
  tests/kernel/growth-path-ai-cutover.integration.test.ts \
  mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift \
  mylifeos/mylifeos/Models/PlanningGrowthPathAI/PlanningGrowthPathAIGenerator.swift \
  mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift \
  mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift \
  mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift
git commit -m "feat: migrate governed CBP4 production cutover"
```

---

### Task 7: Re-certify and freeze the cutover exception

**Files:**
- Create: `docs/GrowthPathAICutoverArchitectureReview.md`
- Create: `tests/kernel/growth-path-ai-cutover-architecture.acceptance.test.ts`
- Create: `docs/Milestones/CBP4-CUTOVER-EX1.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/CHANGELOG.md`
- Modify: `scripts/check-milestone-gate.ts`
- Modify: `scripts/check-milestone-gate.test.ts`
- Generate: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Import architecture acceptance first and verify review evidence is absent**

```bash
git restore --source=f249e477f -- \
  tests/kernel/growth-path-ai-cutover-architecture.acceptance.test.ts
npx vitest run tests/kernel/growth-path-ai-cutover-architecture.acceptance.test.ts
```

Expected: FAIL because the PASSED Architecture Review does not exist.

- [ ] **Step 2: Import and update the Architecture Review**

```bash
git restore --source=f249e477f -- docs/GrowthPathAICutoverArchitectureReview.md
```

Update its verification section with current test counts and current-baseline
authority wording. It must retain the exact five-file frozen replacement scope
and must not authorize M7.

- [ ] **Step 3: Run architecture acceptance and exception gate**

```bash
npx vitest run tests/kernel/growth-path-ai-cutover-architecture.acceptance.test.ts
npm run gate -- CBP4-CUTOVER-EX1
```

Expected: architecture acceptance PASS; exception gate remains YELLOW only because freeze evidence is absent.

- [ ] **Step 4: Add current freeze evidence and change machine status to Frozen**

Use historical `de7fa5a53` only as the structure source for
`docs/Milestones/CBP4-CUTOVER-EX1.md`. Record current commands/results, update
CHANGELOG and FreezePolicy, and change only the cutover machine record status
from `Current` to `Frozen`. Preserve its current-baseline, scopeHash, and
restrictionsHash exactly.

- [ ] **Step 5: Regenerate and verify the Dashboard**

```bash
npm run gate -- CBP4-CUTOVER-EX1
npm run gate
```

Expected: `CBP4-CUTOVER-EX1` is GREEN/Frozen; generic gate returns CBP4 as the legal next milestone. M7 remains locked.

- [ ] **Step 6: Commit the cutover freeze**

```bash
git add \
  docs/GrowthPathAICutoverArchitectureReview.md \
  tests/kernel/growth-path-ai-cutover-architecture.acceptance.test.ts \
  docs/Milestones/CBP4-CUTOVER-EX1.md \
  docs/RMP-Roadmap.md docs/FreezePolicy.md docs/CHANGELOG.md \
  scripts/check-milestone-gate.ts scripts/check-milestone-gate.test.ts \
  docs/MilestoneDashboard.md
git commit -m "docs: freeze CBP4 cutover exception"
```

---

### Task 8: Re-certify CBP4 Architecture Review and freeze

**Files:**
- Create: `docs/GrowthPathAIArchitectureReview.md`
- Create: `tests/kernel/growth-path-ai-architecture.acceptance.test.ts`
- Create: `docs/Milestones/CBP4.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/CHANGELOG.md`
- Modify: `scripts/check-milestone-gate.ts`
- Modify: `scripts/check-milestone-gate.test.ts`
- Generate: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Import final architecture acceptance before review evidence**

```bash
git restore --source=010299d01 -- \
  tests/kernel/growth-path-ai-architecture.acceptance.test.ts
npx vitest run tests/kernel/growth-path-ai-architecture.acceptance.test.ts
```

Expected: FAIL because `docs/GrowthPathAIArchitectureReview.md` is absent.

- [ ] **Step 2: Import and update the CBP4 Architecture Review**

```bash
git restore --source=9591bce68 -- docs/GrowthPathAIArchitectureReview.md
```

Update the review so its evidence names the current Technical Architecture v1.1
baseline, current cutover exception record, current test counts, and current
Dashboard. The findings section must explicitly state that M7 remains locked.

- [ ] **Step 3: Run architecture acceptance and pre-freeze gate**

```bash
npx vitest run tests/kernel/growth-path-ai-architecture.acceptance.test.ts
npm run gate -- CBP4
```

Expected: architecture acceptance PASS; CBP4 remains YELLOW only because its milestone freeze record is absent.

- [ ] **Step 4: Add the current CBP4 freeze record**

Use historical `d31dfa3a3:docs/Milestones/CBP4.md` as the structure source. Record
fresh verification evidence, update Roadmap, FreezePolicy, CHANGELOG, and gate
tests without importing the historical M7 authorization.

- [ ] **Step 5: Regenerate the Dashboard and verify M7 is locked**

```bash
npm run gate -- CBP4
npm run gate
rg -n '^\| CBP4 .*\ud83d\udfe2|^\| M7 .*\ud83d\udd12|Allowed Next Step' docs/MilestoneDashboard.md
```

Expected: CBP4 has seven green MDS columns and a green gate; M7 is still locked. The generic gate must not authorize an M7 implementation during this plan.

- [ ] **Step 6: Commit the CBP4 freeze**

```bash
git add \
  docs/GrowthPathAIArchitectureReview.md \
  tests/kernel/growth-path-ai-architecture.acceptance.test.ts \
  docs/Milestones/CBP4.md \
  docs/RMP-Roadmap.md docs/FreezePolicy.md docs/CHANGELOG.md \
  scripts/check-milestone-gate.ts scripts/check-milestone-gate.test.ts \
  docs/MilestoneDashboard.md
git commit -m "docs: freeze migrated CBP4 growth path AI"
```

---

### Task 9: Full regression, native builds, and delivery audit

**Files:**
- Modify only if a verified compatibility failure requires an in-scope correction.
- Verify: all CBP4, Planning, frozen-core, architecture, and native build evidence.

- [ ] **Step 1: Run dedicated gates and Planning regressions**

```bash
npm run gate -- CBP4-CUTOVER-EX1
npm run gate -- CBP4
npm run test:planning:mock:full
npm run test:planning:swiftdata:full
```

Expected: every command PASS.

- [ ] **Step 2: Run frozen core and Golden Dataset regressions**

```bash
npm run test:m6
npm run test:golden-dataset
```

Expected: M1–M6 regression chain PASS; Golden Dataset remains PASS at or above the frozen threshold.

- [ ] **Step 3: Run static checks and the complete repository suite**

```bash
npx tsc --noEmit
npm run lint
npm test
git diff --check
```

Expected: type check PASS; lint has zero errors; all test files/tests PASS; diff check emits no output.

- [ ] **Step 4: Build both iOS Simulator Debug schemes sequentially**

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -sdk iphonesimulator \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build

xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme "mylifeos Personal" \
  -sdk iphonesimulator \
  -configuration Debug \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: both commands end with `** BUILD SUCCEEDED **`.

- [ ] **Step 5: Audit that no M7 asset entered the branch**

```bash
git diff --name-only 5a1d7ae77..HEAD | \
  rg -i 'feedback-foundation|reality-feedback|personal-evolution-runtime|human-governance|second-self|M7' || true
git log --oneline 5a1d7ae77..HEAD
git status --short --branch
```

Expected: no M7 implementation path appears; commit history contains only design, CBP4 migration, cutover governance, tests, and freeze; worktree is clean.

- [ ] **Step 6: If verification evidence changed, update only evidence records and re-run affected checks**

Update current counts in `docs/GrowthPathAIArchitectureReview.md`,
`docs/GrowthPathAICutoverArchitectureReview.md`, and milestone records only when
the fresh outputs differ. Re-run architecture acceptance and both gates after
any evidence-only change.

- [ ] **Step 7: Commit final evidence if required**

```bash
git add \
  docs/GrowthPathAIArchitectureReview.md \
  docs/GrowthPathAICutoverArchitectureReview.md \
  docs/Milestones/CBP4.md \
  docs/Milestones/CBP4-CUTOVER-EX1.md \
  docs/MilestoneDashboard.md
git diff --cached --quiet || git commit -m "test: certify CBP4 v2 migration"
```

Expected: either no evidence diff exists or one evidence-only certification commit is created.

---

## Completion definition

This plan is complete only when:

- CBP4 and CBP4-CUTOVER-EX1 are freshly green under the current gate;
- Library, Contract, Engine, integration, review, and freeze stages are separately evidenced;
- current Technical Architecture v1.1 and CBP2-EX1 governance remain intact;
- all AI results remain non-authoritative candidates until the legal Planning Command is accepted;
- Roadmap plus generation audit persistence is atomic;
- full tests and both iOS builds pass;
- M7 remains locked and no M7 source, contract, Engine, test, or freeze record is imported.
