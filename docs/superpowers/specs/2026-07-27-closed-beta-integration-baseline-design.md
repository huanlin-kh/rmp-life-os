# Closed Beta Integration Baseline Design

**Status:** APPROVED FOR EXECUTION  
**Date:** 2026-07-27  
**Governance parent:** Closed Beta Preparation  
**Milestone effect:** None; M1-M6 remain Frozen and M7 remains Not Started

## 1. Purpose

Create a clean, reproducible integration baseline from the current committed formal repository, then integrate the already-developed Planning Data Foundation candidate without losing the newer product fixes that exist only in the formal working tree.

This work unit exists because the Planning candidate is based on an older product snapshot. Its planning-specific tests pass, but its full regression and iOS Debug build fail on unrelated missing or divergent SwiftUI sources. Those failures must be separated from `CBP2-EX1` before that exception can receive an Architecture Review or Freeze decision.

## 2. Authority and boundaries

The authority order is unchanged:

1. Frozen Product Architecture, Kernel Specification, Kernel Detailed Design, Technical Architecture and Database Design.
2. `docs/RMP-Module-Development-Standard.md`.
3. `docs/MilestoneDashboard.md` and its `Allowed Next Step`.
4. This Closed Beta integration work unit.

This work may restore the current product baseline and integrate the Planning candidate. It may not:

- change any M1-M6 frozen behavior;
- start or relabel M7;
- implement Personal Evolution engines or Personal Intelligence Runtime;
- introduce remote synchronization;
- change prompts to hide entry-point or state-lifecycle defects;
- make Next.js a second product entry;
- make UI write planning persistence directly.

## 3. Root cause and evidence

The Planning candidate has a coherent planning implementation: its 15 focused planning suites and 124 tests pass. The failures are baseline divergence:

- product source files referenced by current tests and the Xcode project are absent from the candidate;
- several SwiftUI files are older than the formal product state;
- the iOS compiler reports missing `GrowthWinRateSummary` and `ActionExpeditionHomeAssets` symbols;
- full Vitest failures cluster in action/growth, life-experience/world and starter-guide/focus product behavior;
- the remaining milestone-gate failures are expected because `CBP2-EX1` freeze artifacts do not yet exist.

Therefore, changing Planning semantics cannot correctly repair the baseline. The repair order is: unique entry point, state closure, then implementation detail; prompt changes are out of scope.

## 4. Isolation model

All work occurs in:

`/Volumes/SSD/MyProjects/my-life-os真身/.worktrees/closed-beta-integration-baseline-v2`

on branch:

`codex/closed-beta-integration-baseline-v2`

The dirty formal workspace is read-only source evidence. Files are transferred one-by-one from it into the clean worktree only when a failing test or build proves the dependency. No repository-wide copy, reset, checkout, clean or stash operation is allowed.

## 5. Transfer manifest

### 5.1 Action and growth

Add from the formal product state:

- `mylifeos/mylifeos/Models/GrowthValueRules.swift`
- `mylifeos/mylifeos/Models/GrowthWinRateSummary.swift`
- `mylifeos/mylifeos/Models/ActionExpeditionHomeAssets.swift`
- `mylifeos/mylifeos/Models/CommittedActionStore.swift`
- `mylifeos/mylifeos/Models/AppAppearanceStore.swift`
- `mylifeos/mylifeos/Models/ActionWinRateRules.swift`
- `mylifeos/mylifeos/DeepFocus/Models/FocusCrystalRewardRules.swift`

Synchronize only if the focused regression proves divergence:

- `mylifeos/mylifeos/DeepFocus/Views/DeepFocusFlowView.swift`
- `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
- `mylifeos/mylifeos/Views/ActionPageLayout.swift`
- `mylifeos/mylifeos/Models/FocusRoundStatsRules.swift`
- `mylifeos/mylifeos/Models/FocusRoundDayViewRules.swift`
- `mylifeos/mylifeos/Models/FocusEngine.swift`
- `mylifeos/mylifeos/Views/ActionFocusStepPage.swift`
- `mylifeos/mylifeos/Views/InsightExecutionFeedbackPage.swift`
- `mylifeos/mylifeos/DeepFocus/ViewModels/DeepFocusFlowViewModel.swift`
- `mylifeos/mylifeos/DeepFocus/Managers/DeepFocusRestrictionManager.swift`
- `mylifeos/mylifeos/DeepFocus/Services/DeepFocusSessionStore.swift`
- `mylifeos/mylifeos.xcodeproj/project.pbxproj`

### 5.2 Life experience and world

Add from the formal product state:

- `mylifeos/mylifeos/Models/LifeExperienceRecord.swift`
- `mylifeos/mylifeos/Models/LifeExperienceRepository.swift`
- `mylifeos/mylifeos/Models/LifeExperienceStore.swift`
- `mylifeos/mylifeos/Views/LifeExperienceDetailPage.swift`
- `mylifeos/mylifeos/Views/LifeExperienceStageReviewPage.swift`
- `mylifeos/mylifeos/Views/WorldMapReplicaPage.swift`
- `mylifeos/mylifeos/Views/ChinaMainlandReplicaPage.swift`
- `mylifeos/mylifeos/mylifeosApp.swift`

Synchronize:

- `mylifeos/mylifeos/Views/MyWorldOverviewPage.swift`

### 5.3 Starter guide and focus

Synchronize:

- `mylifeos/mylifeos/Views/HomeView.swift`
- `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- `mylifeos/mylifeos/Models/StartingPointAIService.swift` only when a focused failure proves material divergence
- `mylifeos/mylifeos/Views/BlueprintPageLayout.swift` only when a focused failure proves material divergence

### 5.4 Regression contract synchronization

The formal workspace also contains newer regression contracts paired with the product changes above. A source transfer is incomplete if it is evaluated against an older, contradictory source-inspection test. Synchronize these tests with their corresponding product slice, then require them to pass unchanged:

- `app/action-expedition-route-animation.test.ts`
- `app/action-growth-detail-sheets.test.ts`
- `tests/ios/action-focus-step-settlement.test.ts`
- `app/archive-sediment-single-screen.test.ts`
- `app/my-world-life-track-route.test.ts`
- `app/my-world-overview-safe-area.test.ts`
- `app/sediment-hero-banner.test.ts`

This is a mechanical baseline transfer, not test weakening. Each transferred test must be byte-identical to the currently passing formal-workspace version, and each source/test slice must pass before commit.

### 5.5 Character appearance baseline discovered by full regression

The first full-suite run proved a fourth product slice that was not visible in the original Planning-candidate failures. Synchronize:

- `mylifeos/mylifeos/Views/CharacterAppearanceCatalog.swift`
- `mylifeos/mylifeos/Views/CharacterWardrobeRig.swift`
- `mylifeos/mylifeos/Views/CharacterAppearanceModalReplica.swift`
- `mylifeos/mylifeos/Views/CharacterInfoModalReplica.swift`
- `mylifeos/mylifeos/Views/AdventureModalReplica.swift`
- `mylifeos/mylifeos/Models/CharacterHairSelectionStore.swift` only if compilation proves the catalog/store dependency
- `mylifeos/mylifeos/Models/GameState.swift` only if compilation proves the saved-character state dependency
- the 33 wearable image sets enumerated by `character-appearance-layer-alignment.test.ts` plus `character_wardrobe_base_4391.imageset`; no unrelated asset-catalog additions

Paired current regression contracts:

- `app/action-character-appearance-modal.test.ts`
- `app/action-character-appearance-switching.test.ts`
- `app/action-character-hair-live-preview.test.ts`
- `app/character-appearance-layer-alignment.test.ts`
- `app/character-modal-avatar-position.test.ts`
- `app/action-focus-step-settlement-entry.test.ts`
- `app/action-character-info-modal.test.ts`
- `app/action-character-pants-live-switching.test.ts`
- `app/character-appearance-equipment-sidecard.test.ts`

Planning-aware conflict resolution happens only after the baseline is green. In overlapping files, the merged result must preserve both the current product behavior and these invariants:

- `PlanningCoordinator` is the sole planning orchestration and mutation entry;
- SwiftUI does not directly depend on SwiftData, an AI service or persistence implementation;
- state changes use legal Command/Event transitions;
- AI output passes schema, business-rule and request-fingerprint validation;
- confirmed user data is versioned rather than overwritten.

## 6. Verification model

Each group follows a red/green loop:

1. Run the smallest existing failing suite.
2. Record the failure as baseline evidence.
3. Transfer only the source files directly required by that failure.
4. Rerun the focused suite.
5. Run the iOS Debug build after Swift source or Xcode project changes.

The baseline is eligible for a commit only when all applicable checks pass:

- focused product regressions;
- `npm test`;
- `npm run lint`;
- `npx tsc --noEmit`;
- `npm run gate`;
- `npm run test:m6`;
- `npm run test:golden-dataset`;
- iOS Debug simulator build with a work-unit-specific DerivedData path.

The Planning integration is evaluated separately with its focused planning suites, architecture acceptance test, full checks above, and a new iOS Debug build.

## 7. Commit and governance strategy

Baseline restoration is committed in reviewable themes:

1. action and growth baseline;
2. life-experience and world baseline;
3. starter-guide and focus baseline;
4. baseline verification record.

After the green baseline, merge `codex/planning-data-foundation`. Resolve source conflicts with tests before documentation conflicts. `CBP2-EX1` can be frozen only after:

- its architecture acceptance test passes;
- `docs/PlanningSwiftDataArchitectureReview.md` records PASS with evidence;
- `docs/Milestones/CBP2-EX1.md` is complete;
- FreezePolicy and CHANGELOG are updated;
- the Roadmap reauthorization/freeze change is isolated as the required Roadmap-only commit;
- the Dashboard is regenerated after that commit;
- the entire final verification matrix passes.

## 8. Completion criteria

This design is complete when a clean branch can reproduce the formal product baseline, integrate Planning Data Foundation, pass all verification, and provide auditable CBP2-EX1 freeze evidence without modifying M1-M6, starting M7, or relying on uncommitted files in another working tree.

## 9. Frozen-core exception discovered during certification

The first complete certification found a P0 TypeScript compilation failure in already-diverged M1/M6 type consumers. It is governed separately by `docs/Exceptions/CBP-BASELINE-EX1-Type-Coherence.md`. Only its nine exact files may be synchronized, and the exception is rejected unless TypeScript, full tests, M1, M6, gate and Golden Dataset all pass without changing frozen milestone status.
