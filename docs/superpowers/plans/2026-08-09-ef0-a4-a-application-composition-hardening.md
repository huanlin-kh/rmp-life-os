# EF0-A4-A Application Composition Hardening Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use executing-plans to implement this plan task-by-task.

**Goal:** Add an independently testable Application composition root that creates the EF0-A3 session and existing-flow bridge without changing execution ownership.

**Architecture:** New Swift types live only in `Application/Planning/Composition`. Factories are injected into `PlanningApplicationAssembly`; `makeContext()` is the single dependency creation point. The assembly returns references but performs no planning action and is not wired into the frozen UI flow.

**Tech Stack:** Swift, TypeScript, Vitest, Xcode build, RMP governance gate.

---

### Task 1: Lock composition acceptance in RED

**Files:**
- Create: `tests/kernel/ef0-a4-a-application-composition/composition-boundary.test.ts`
- Create: `tests/kernel/ef0-a4-a-application-composition/swift-composition.test.ts`
- Create: `tests/kernel/ef0-a4-a-application-composition/swift-composition-main.swift`

1. Assert a unique assembly creation point, explicit lifetime, no execution calls, no forbidden dependencies, and no frozen-path drift.
2. Compile and exercise the proposed Swift seam.
3. Run the focused suite and record the expected RED result before production files exist.

### Task 2: Implement the minimal composition seam

**Files:**
- Create: `mylifeos/mylifeos/Application/Planning/Composition/PlanningCompositionDependencies.swift`
- Create: `mylifeos/mylifeos/Application/Planning/Composition/PlanningCompositionContext.swift`
- Create: `mylifeos/mylifeos/Application/Planning/Composition/PlanningApplicationAssembly.swift`

1. Define non-optional factories for the frozen EF0-A3 session and existing-flow bridge.
2. Create both dependencies exactly once in `PlanningApplicationAssembly.makeContext()`.
3. Return a context only; do not invoke the session, bridge, handler, container, or coordinator.
4. Run the focused suite to GREEN.

### Task 3: Record architecture and contract knowledge

**Files:**
- Create: `docs/EngineeringFoundation/EF0-A4-A-Application-Composition-Knowledge-Record.md`
- Create: `docs/EngineeringFoundation/EF0-A4-A-Application-Composition-Contract.md`

1. Name `PlanningApplicationAssembly.makeContext()` as the dependency creation authority.
2. Declare dependency lifetime and missing/failure behavior.
3. Declare execution ownership unchanged: the existing authorized flow remains the executor.
4. Declare all forbidden scopes and the absence of runtime side effects.

### Task 4: Verify implementation and frozen boundaries

1. Run the EF0-A4-A focused suite.
2. Run EF0-A2, EF0-A3, and EF0-A3-B regression suites.
3. Run TypeScript typecheck, full regression, iOS Debug build, and Governance Gate.
4. Confirm EF0-A2, EF0-A3, M7, UI, coordinator, repository, storage, and AI paths are unchanged by this construction unit.

### Task 5: Prepare freeze review and stop

**Files:**
- Create: `docs/EngineeringFoundation/EF0-A4-A-Implementation-Report.md`
- Create: `docs/EngineeringFoundation/EF0-A4-A-Freeze-Evidence-Report.md`
- Modify: `docs/MilestoneDashboard.md`
- Modify: `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- Modify: `scripts/check-milestone-gate.ts`

1. Record exact files, architecture proof, ownership proof, and fresh verification results.
2. Move governance state to `EF0-A4-A Implementation COMPLETE / Human Freeze Decision PENDING`.
3. Set the only allowed next step to `EF0-A4-A Human Freeze Decision`.
4. Do not freeze EF0-A4-A and do not authorize or begin EF0-A4-B.
