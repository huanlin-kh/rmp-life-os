# Goal Path Architect Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make Goal Path Architect the single authoritative generator for full non-linear goal paths and their compact frontend summaries.

**Architecture:** Add a strict full-path model and parser, a deterministic legacy adapter, and a premium Architect service. Integrate them through one atomic store method and replace the starter guide's former Decomposer-plus-Strategist calls without rewriting downstream legacy consumers.

**Tech Stack:** Swift 5, Foundation, Codable, SwiftUI, URLSession, shell-compiled Swift tests, Vitest, Xcode.

---

### Task 1: Knowledge Library and Contract

**Files:**
- Create: `docs/GoalPathArchitectureKnowledgeLibrary.md`
- Create: `docs/GoalPathArchitectureContract.md`

- [ ] Document the six path structures, stage/evidence rules, graph invariants, summary limits, low-confidence behavior, write permissions, and legacy projection boundary.
- [ ] Verify the documents contain `linear`, `parallel`, `iterative`, `exploratory`, `maintenance`, `hybrid`, `3–8`, and `3–6`.

### Task 2: Failing Model and Parser Tests

**Files:**
- Create: `scripts/test-goal-path-architecture.swift`
- Create: `scripts/run-goal-path-architecture-tests.sh`

- [ ] Add valid fixtures for all six path types and 3/8 stage boundaries.
- [ ] Add invalid fixtures for duplicate/dangling/cyclic stage graphs, parallel tracks, loop rules, summary sources, positioning seeds, confidence, and warnings.
- [ ] Run `./scripts/run-goal-path-architecture-tests.sh` and verify RED because the model does not exist.

### Task 3: Models, Parser, and Adapter

**Files:**
- Create: `mylifeos/mylifeos/Models/GoalPathArchitectureModels.swift`
- Create: `mylifeos/mylifeos/Models/LegacyGoalDecompositionAdapter.swift`
- Modify: `mylifeos/mylifeos/Models/SummaryGrowthPathModels.swift`

- [ ] Implement the complete Codable model and graph validator.
- [ ] Implement the deterministic adapter and summary projection.
- [ ] Update summary validation to 3–6, title 2–6 Han characters, and description 4–18 characters.
- [ ] Run the focused Swift test and verify GREEN.

### Task 4: Architect Service

**Files:**
- Create: `mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift`
- Test: `scripts/test-goal-path-architecture.swift`

- [ ] Encode the supplied Architect system prompt and exact JSON schema.
- [ ] Send goal, deadline, and known context through `.growthPath` / `claude-opus-4-8`.
- [ ] Parse and validate; retry once with corrective context; never persist.
- [ ] Assert Prompt structure and input fields in the focused test.

### Task 5: Atomic Persistence and Starter Integration

**Files:**
- Modify: `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Create: `app/starter-guide-goal-path-architect.test.ts`
- Modify: relevant starter guide tests that intentionally referenced the removed services.

- [ ] Add optional `goalPathArchitecture` to the snapshot.
- [ ] Add one atomic update method that persists architecture plus derived legacy and summary values.
- [ ] Write an integration RED test requiring Architect and forbidding old AI calls in `StarterGuidePage`.
- [ ] Replace the former service chain with one Architect call and deterministic projections.
- [ ] Run focused integration tests and verify GREEN.

### Task 6: Regression, Architecture Review, and Build

**Files:**
- Verify all files above.

- [ ] Run the new Swift architecture tests and existing Goal Decomposition / Growth Path tests.
- [ ] Run all starter-guide integration tests.
- [ ] Confirm only the store writes architecture state and no Position Engine files changed.
- [ ] Build the iOS Debug simulator target with isolated DerivedData and require exit code 0.
