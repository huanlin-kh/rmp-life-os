# Starter Guide Route Generation Latency Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Publish a complete starter-guide route within three seconds while preserving the existing full AI route enrichment in the background.

**Architecture:** Start a one-call primary-route prefetch as soon as Goal Decomposer succeeds. On click, race that prefetch against a 2.2-second budget and publish either the validated AI result or a deterministic route compiled from the validated Milestones and Evidence; then run the existing full SOP generation in an unstructured background task and atomically replace the snapshot only when its request fingerprint is still current.

**Tech Stack:** Swift 6, SwiftUI, structured concurrency, `ExpeditionBlueprintStore`, Vitest source-contract regression tests, Xcode iOS Simulator build.

---

### Task 1: Fast-route policy and deterministic compiler

**Files:**
- Create: `mylifeos/mylifeos/Models/StarterGuideRouteGenerationPolicy.swift`
- Create: `app/starter-guide-route-generation-latency.test.ts`

- [ ] **Step 1: Write the failing source-contract test**

Add assertions that the policy declares `2_200_000_000` nanoseconds and maps every `GoalMilestone` to one `ExpeditionGeneratedLevel`, including `completionCriteria` and joined `evidence` in `detail`.

- [ ] **Step 2: Run the focused test and verify RED**

Run: `npx vitest run app/starter-guide-route-generation-latency.test.ts`

Expected: FAIL because `StarterGuideRouteGenerationPolicy.swift` does not exist.

- [ ] **Step 3: Implement the policy**

Create a pure namespace with this public surface:

```swift
enum StarterGuideRouteGenerationPolicy {
    static let aiWaitBudgetNanoseconds: UInt64 = 2_200_000_000

    static func fallbackLevels(
        from decomposition: GoalDecomposition
    ) -> [ExpeditionGeneratedLevel]
}
```

For each milestone, preserve array order, use its title, and construct detail as `完成标准：...｜完成证据：...`. Use a bounded 15-minute estimate without network or sleep.

- [ ] **Step 4: Run the focused test and verify GREEN**

Run: `npx vitest run app/starter-guide-route-generation-latency.test.ts`

Expected: PASS.

### Task 2: One-call primary route API

**Files:**
- Modify: `mylifeos/mylifeos/Models/SOPAIService.swift:1141-1305`
- Modify: `app/starter-guide-route-generation-latency.test.ts`

- [ ] **Step 1: Extend the test for a non-enriching primary API**

Require a new `expeditionGeneratePrimaryLevels(...)` method that performs one `postJSON`, validates with `validateStrategicSchema`, parses with `parseExpeditionLevels`, and returns before any call to `repairStrategicSchema`, `generateTodayFirstAction`, `qualityRefineRouteJSON`, or `generateRouteConfirmationCard`.

- [ ] **Step 2: Run the focused test and verify RED**

Run: `npx vitest run app/starter-guide-route-generation-latency.test.ts`

Expected: FAIL because the primary API is absent.

- [ ] **Step 3: Implement the primary API**

Reuse the existing readiness check, request context, Blueprint provider, system prompt, local schema validator, and parser. Return `[]` for missing configuration, invalid schema, empty parsed levels, cancellation, transport failure, or decoding failure. Do not change the existing full `expeditionGenerateLevels()` behavior used by other pages.

- [ ] **Step 4: Run the focused test and verify GREEN**

Run: `npx vitest run app/starter-guide-route-generation-latency.test.ts`

Expected: PASS.

### Task 3: Prefetch, hard deadline, single publish, and background enrichment

**Files:**
- Modify: `mylifeos/mylifeos/Views/StarterGuidePage.swift:31-430`
- Modify: `app/starter-guide-route-generation-latency.test.ts`

- [ ] **Step 1: Extend the failing flow test**

Assert that Goal Decomposer success calls `startPrimaryRoutePrefetch`, the click path races the task against `aiWaitBudgetNanoseconds`, falls back through `fallbackLevels(from:)`, persists before `onRouteGenerated()`, and starts background enrichment without awaiting it. Assert that the stored context contains a `routeRequestID` and background replacement compares the current stored context with the captured fingerprint.

- [ ] **Step 2: Run the focused test and verify RED**

Run: `npx vitest run app/starter-guide-route-generation-latency.test.ts`

Expected: FAIL because prefetch and bounded publication are absent.

- [ ] **Step 3: Add generation-session state**

Add state for the primary prefetch task and active publish request ID. Cancel an unpublished prefetch when the goal flow is reset or leaves the page. Start prefetch immediately after a validated decomposition is stored.

- [ ] **Step 4: Add the deadline race**

Use a throwing task group with two children: one awaits the existing unstructured prefetch task, the other sleeps for `StarterGuideRouteGenerationPolicy.aiWaitBudgetNanoseconds`. Accept only nonempty AI levels; otherwise compile fallback levels immediately. Cancelling the group must not cancel the underlying prefetch task needed by background work.

- [ ] **Step 5: Publish once and launch enrichment**

Persist the selected route, research context, and quick-direction JSON containing `routeRequestID`; call `onRouteGenerated()` once. Before that callback, launch an unstructured `Task` that calls existing `expeditionGenerateLevels()` and, on completion, replaces generated levels only if the store's quick-direction JSON still equals the captured fingerprint and the enriched result is nonempty.

- [ ] **Step 6: Run focused and existing starter-guide tests**

Run:

```bash
tests=($(rg --files app | rg '(^app/starter-guide-.*\.test\.ts$|^app/api-config-blueprint-provider-fallback\.test\.ts$)'))
npx vitest run $tests
```

Expected: all selected files PASS.

### Task 4: Build and verification

**Files:**
- Verify only; no production changes expected.

- [ ] **Step 1: Build iOS Debug**

Run:

```bash
xcodebuild -quiet -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

Expected: exit code 0.

- [ ] **Step 2: Inspect scope and requirements**

Confirm the diff is limited to the new policy, SOP AI primary API, starter-guide orchestration, latency regression test, and documentation. Confirm no Prompt or frozen Engine file changed.

- [ ] **Step 3: Re-run fresh verification**

Run the complete selected Vitest regression and iOS Debug build again in the same verification pass. Expected: zero test failures and build exit code 0.
