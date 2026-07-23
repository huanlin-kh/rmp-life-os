# Planning Coordinator Cutover Entry Architecture Review

**Date:** 2026-07-21

**Reviewed baseline:** `e5ec55df81fe0c32f0e6858f3e19d3e130420997` (Task 12 bootstrap complete; product entry cutover not started)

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

## Task 13 Pre-Change Source Audit

The source audit in `tests/kernel/planning-swiftdata-cutover-source-audit.test.ts` derives the full Store mutator vocabulary from the reviewed API, searches every Swift source, and freezes the current writer-file/count inventory. At this baseline it finds **54 reachable explicit legacy Store mutation expressions** capable of receiving `.expedition`. The count includes the two bridge-internal Store calls, not the allowlisted callers of those bridges, so bridge-mediated writes are not double-counted.

| Reachable source | Explicit Store calls | Reachability evidence | Required classification |
| --- | ---: | --- | --- |
| `HomeView.swift` | 1 | `StarterGuidePage` completion calls `completeStarterGuideRouteGeneration()`, which launches `startStarterGuideStartingPointAI()`; both success paths reach `finishStartingPointPositioning(_:)`. | **read-only-after-cutover UI** — remove the duplicate positioning launch/write because the Coordinator flow already owns positioning; retain completion/navigation only. |
| `InsightGoalBlueprintBridge.swift` | 3 | `InsightPageLayout.onOpenBlueprintMap` calls `openNavigationPayload`, which calls `ensureGoalTerritory`; `slotSources` contains `.expedition`, and its fallback can also return `.expedition`. | **formal Planning Command migration** — route an empty-mainline goal to the Coordinator entry. Existing-mainline replace remains unsupported and must show continue/read-only guidance; the legacy bridge must not mutate `.expedition`. |
| `BlueprintPageLayout.swift` | 32 | Reachable creation, rename, delete, draft commit, planning/chat extraction, automatic generation/bootstrap, feedback, and level create/edit/delete functions invoke Store mutators with the selected `TaskItemSource`, which can be `.expedition`; delayed generation callbacks are included. | **read-only-after-cutover UI** — `.expedition` displays the Coordinator projection; unsupported editors are disabled/read-only or redirected before invoking Store. |
| `DragonLairTerritoryDetailPage.swift` | 15 | The detail route accepts `.expedition`; level/step edits, generation/bootstrap, visual-blueprint callback, chat extraction, and staged/on-disappearance persistence invoke Store mutators. | **read-only-after-cutover UI** — block legacy `.expedition` editors and all lifecycle/delayed callbacks before Store invocation. |
| `BlueprintLevelRoutePage.swift` | 1 | `syncMilestoneStepsToBlueprintStore()` is called by editing paths and by `onAppear`/`onChange` for levels and Action tasks, producing automatic reverse synchronization. | **read-only-after-cutover UI** — stop automatic `.expedition` reverse sync. Any later supported explicit Step edit requires a formal Coordinator Command; this existing automatic call is not one. |
| `TerritoryPlanningBlueprintBridge.swift` | 2 | `applyPreview` invokes `updatePlan` and `setGeneratedLevels`; it is called from the allowlisted Blueprint and Dragon surfaces with a source that can be `.expedition`. | **read-only-after-cutover UI** — reject `.expedition` at the bridge boundary while preserving non-expedition preview writes. |

The third allowed destination, **non-authoritative legacy projection**, is reserved for the restricted Coordinator-published display snapshot introduced by Tasks 14–15. It is not a migration of any legacy UI mutator: the projection updates only in-memory `.expedition` display state, never calls `persist()`, and cannot be used as a general Store writer.

### Explicit LegacyStarterGuidePage Exclusion

`StarterGuidePage.swift` contains seven Store mutation expressions after the `struct LegacyStarterGuidePage: View` declaration. They are excluded from the reachable total because a lexical scan of every Swift source removes comments and non-executable ordinary/multiline/raw string contents while recursively retaining executable string-interpolation expressions, then finds the `LegacyStarterGuidePage` identifier exactly once: its declaration. This proves **zero constructor references**, typed `.init` uses, aliases, or other code references. The active `struct StarterGuidePage` body directly returns `PlanningMockFlowContainer(onTodayActionConfirmed: onRouteGenerated)` and ends before the legacy declaration. The Dashboard restriction therefore remains `StarterGuidePage.swift::struct-StarterGuidePage-only`; Task 13 does not authorize editing the legacy body.

### Composition, Projection, and Scope Findings

- `PlanningCoordinator.makeDefaultMockFlow()` still directly constructs `PlanningFileRepository()`. Task 15 must replace only this composition seam with the verified bootstrap Repository and publish the non-persistent legacy display projection after successful load/save.
- All files containing reachable Store mutator calls are already present in the Dashboard exception allowlist. Task 17 entry verification additionally found that `PlanningMockFlowContainer` unconditionally resumes on appearance: mounting it after the Insight entry has already preloaded and classified the Coordinator would issue a second resume whose result is not owned by the entry decision. The exact container file therefore requires a narrow preloaded-composition seam; no additional writer file or broader view-directory scope was discovered.
- `ActionPageLayout.swift`, `CompanionTodaySessionPickerOverlay.swift`, `CompanionReviewAdjustPickerOverlay.swift`, `GamePageContainer.swift`, and `HonorReviewPageLayout.swift` observe the Store but call only `displayName(for:)` and/or `snapshot(for:)`; they are read-only consumers and require no exception expansion.
- `InsightPageLayout.swift` is the reachable Insight UI entry; `BlueprintPageLayout.swift` and `DragonLairTerritoryDetailPage.swift` are the only callers of the bridge-mediated preview writer. These entry/caller files are already allowlisted.

There is no newly discovered product writer path. The exact `PlanningMockFlowContainer.swift` entry-composition path is required only to suppress its default automatic resume when a caller supplies a Coordinator that it has already preloaded; the default behavior for all existing callers remains unchanged. This product-file scope expansion is blocked until Roadmap, FreezePolicy, gate scope, and the generated Dashboard are updated and independently approved. The Task 13 executable pre-change inventory remains GREEN only when its exact unsafe path groups, writer counts, Store mutator vocabulary, Dashboard scope, and legacy exclusion evidence remain unchanged. The Architecture Review itself remains **FAILED** until Tasks 14–20 close the paths and replace this pre-change inventory with the final no-bypass audit.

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
- `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift` (preloaded Coordinator automatic-resume seam only; default behavior remains unchanged)
- `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`
- `mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift`
- `mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift`

Permitted changes are limited to:

- composing the verified bootstrap Repository;
- sending supported formal edits as Coordinator Commands;
- publishing a non-persistent aggregate read projection after Coordinator load/save;
- removing the duplicate Home positioning path already owned by CBP3;
- making unsupported legacy `.expedition` editors visibly read-only or redirecting them to the Coordinator flow;
- suppressing the container's automatic resume only when the caller has already completed the authoritative resume/classification;
- rejecting every `.expedition` legacy mutation before it changes the in-memory root from process initialization in the new release;
- retaining unchanged behavior for all non-expedition sources.

## Required Guard

From process initialization in the new release, every `ExpeditionBlueprintStore` mutator must fail closed for `source == .expedition` before changing `root`. There is no startup interval in which legacy `.expedition` writes are enabled. `unknown`, `bootstrapping`, SwiftData-ready, FileRepository-fallback, UserDefaults-read-only, conflict, recovery, and unavailable states all keep this Store guard blocked; FileRepository fallback writes occur only through Coordinator and the frozen Repository port. Rejection must produce a testable diagnostic. Silent apparent success is forbidden; reachable user controls must be disabled, read-only, or redirected before the guard is reached. Delayed AI callbacks and `onAppear`/`onDisappear`/`onChange` writers remain covered by the guard as a final defense.

An independent restricted projection API may update the in-memory `.expedition` display snapshot only from a Coordinator-published aggregate. It never calls `persist()`, is not exposed as a general mutator, and cannot enable legacy writes.

The Container exception is independently machine-restricted to a deterministic baseline transformation: one private automatic-resume flag, `true` for the default initializer and injected default, the injected assignment, and a guard around the existing `.task` resume. Any other Container byte change fails governance.

## Exit Criteria

The exception passes only when a source audit proves no reachable formal `.expedition` write bypass, the Coordinator remains the only aggregate writer, legacy UI reads only a non-persistent projection after cutover, non-expedition behavior is unchanged, all CBP3 regressions pass, and both app targets build.
