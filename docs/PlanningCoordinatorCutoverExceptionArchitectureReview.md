# Planning Coordinator Cutover Entry Architecture Review

**Date:** 2026-07-21

**Reviewed baseline:** `8a86e43b`

**Status:** FAILED — scoped CBP3 and legacy-entry exceptions required

## Review Question

Can a verified SwiftData Repository become the formal `.expedition` authority by changing only `PlanningCoordinator.makeDefaultMockFlow()`?

## Evidence

No. The frozen Coordinator is the correct aggregate write seam, but its default composition hard-codes `PlanningFileRepository`. In addition, reachable product paths still mutate `ExpeditionBlueprintStore` and persist the entire `expedition_blueprint_v1` root after the proposed cutover.

The active `StarterGuidePage` itself delegates to `PlanningMockFlowContainer`; writes inside `LegacyStarterGuidePage` are unreachable and are excluded. The completion callback is not legacy-only: `HomeView.completeStarterGuideRouteGeneration()` starts a second positioning flow, and `finishStartingPointPositioning(_:)` writes `.expedition` directly.

Other reachable writers include:

- Insight goal navigation through `InsightGoalBlueprintBridge`, which may create or overwrite `.expedition`;
- Blueprint map creation, rename, deletion, planning/chat extraction, generated-level editing, feedback, and automatic bootstrap in `BlueprintPageLayout`;
- level/step generation, edits, chat extraction, and `onDisappear` persistence in `DragonLairTerritoryDetailPage`;
- automatic Action-to-blueprint reverse synchronization in `BlueprintLevelRoutePage`;
- `.expedition` calls routed through `TerritoryPlanningBlueprintBridge`.

Every legacy mutator changes the published root before `persist()`. A guard only inside `persist()` is insufficient because a later non-expedition save would serialize the already-mutated `.expedition` snapshot.

## Verdict and Trigger

Architecture Review: **FAIL**.

This is the CBP3 failed Architecture Review trigger for the exact default-composition and Coordinator projection/command changes needed to preserve the unique entry. It also authorizes narrowly scoped legacy UI/store changes whose only purpose is to stop `.expedition` from remaining a second writer. It does not authorize changes to CBP3 state-machine semantics, mock generation, presenter logic, or unrelated territory behavior.

## Exact Allowed Scope

The implementation may modify only proven callsites/functions in:

- `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`
- `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift`
- `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- `mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift`
- `mylifeos/mylifeos/Models/TerritoryPlanningBlueprintBridge.swift`
- `mylifeos/mylifeos/Views/HomeView.swift`
- `mylifeos/mylifeos/Views/StarterGuidePage.swift` (active wrapper or callback signature only; the `LegacyStarterGuidePage` body remains unchanged)
- `mylifeos/mylifeos/Views/InsightPageLayout.swift`
- `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`
- `mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift`
- `mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift`

Permitted changes are limited to:

- composing the verified bootstrap Repository;
- sending supported formal edits as Coordinator Commands;
- publishing a non-persistent aggregate read projection after Coordinator load/save;
- removing the duplicate Home positioning path already owned by CBP3;
- making unsupported legacy `.expedition` editors visibly read-only or redirecting them to the Coordinator flow;
- rejecting every `.expedition` legacy mutation before it changes the in-memory root from process initialization in the new release;
- retaining unchanged behavior for all non-expedition sources.

## Required Guard

From process initialization in the new release, every `ExpeditionBlueprintStore` mutator must fail closed for `source == .expedition` before changing `root`. There is no startup interval in which legacy `.expedition` writes are enabled. `unknown`, `bootstrapping`, SwiftData-ready, FileRepository-fallback, UserDefaults-read-only, conflict, recovery, and unavailable states all keep this Store guard blocked; FileRepository fallback writes occur only through Coordinator and the frozen Repository port. Rejection must produce a testable diagnostic. Silent apparent success is forbidden; reachable user controls must be disabled, read-only, or redirected before the guard is reached. Delayed AI callbacks and `onAppear`/`onDisappear`/`onChange` writers remain covered by the guard as a final defense.

An independent restricted projection API may update the in-memory `.expedition` display snapshot only from a Coordinator-published aggregate. It never calls `persist()`, is not exposed as a general mutator, and cannot enable legacy writes.

## Exit Criteria

The exception passes only when a source audit proves no reachable formal `.expedition` write bypass, the Coordinator remains the only aggregate writer, legacy UI reads only a non-persistent projection after cutover, non-expedition behavior is unchanged, all CBP3 regressions pass, and both app targets build.
