# MVP-T14 Exact 55-Path Construction Manifest

Status: **FIXED / GOVERNANCE OPEN / CONSTRUCTION NOT AUTHORIZED**

Exactly **55 unique paths** are proposed. There are no wildcards or duplicate
paths. A 56th path requires a new Human decision; it cannot be discovered into
scope during construction.

## TypeScript Intent authority and Swift mirror — 5 MODIFY

1. `src/core/swiftui-intent-contract/types.ts`
2. `src/core/swiftui-intent-contract/schema.json`
3. `src/core/swiftui-intent-contract/validate.ts`
4. `src/core/swiftui-intent-contract/fixtures/v1.json`
5. `mylifeos/mylifeos/Application/Intent/ApplicationIntentContract.swift`

Only missing production-domain targets may be added. The seven operation names,
strict unknown-field rejection, Human-confirmation rule and TypeScript semantic
authority remain unchanged.

## Existing Application authority — 3 MODIFY

6. `mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift`
7. `mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift`
8. `mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift`

These paths may only inject existing dependencies, route through the existing
Session/Handler and publish immutable safe projections. No Store, Session,
Handler, Router or Composition Root may be added.

## Production-reachable View surfaces — 24 MODIFY

9. `mylifeos/mylifeos/Views/ActionExpeditionHomeReplica.swift`
10. `mylifeos/mylifeos/Views/ActionFocusStepChecklistPage.swift`
11. `mylifeos/mylifeos/Views/ActionFocusStepPage.swift`
12. `mylifeos/mylifeos/Views/AlliancePageContent.swift`
13. `mylifeos/mylifeos/Views/BackpackPageLayout.swift`
14. `mylifeos/mylifeos/Views/BasePageLayout.swift`
15. `mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift`
16. `mylifeos/mylifeos/Views/CognitiveCardDetailView.swift`
17. `mylifeos/mylifeos/Views/CompanionReviewAdjustPickerOverlay.swift`
18. `mylifeos/mylifeos/Views/CompanionTodaySessionPickerOverlay.swift`
19. `mylifeos/mylifeos/Views/CottageDecorationModePageLayout.swift`
20. `mylifeos/mylifeos/Views/HonorHallPageLayout.swift`
21. `mylifeos/mylifeos/Views/HonorReviewPageLayout.swift`
22. `mylifeos/mylifeos/Views/InsightBeautyPlanSOPView.swift`
23. `mylifeos/mylifeos/Views/InsightBlockageWorkbenchView.swift`
24. `mylifeos/mylifeos/Views/InsightFeedbackAdjustPage.swift`
25. `mylifeos/mylifeos/Views/InsightGrowthRecordView.swift`
26. `mylifeos/mylifeos/Views/InsightThreeStepReframeView.swift`
27. `mylifeos/mylifeos/Views/InsightTodayExecutionPage.swift`
28. `mylifeos/mylifeos/Views/InsightTroubleDetailView.swift`
29. `mylifeos/mylifeos/Views/MyCottagePageLayout.swift`
30. `mylifeos/mylifeos/Views/MyPartnerPageLayout.swift`
31. `mylifeos/mylifeos/Views/RankPromotionPosterView.swift`
32. `mylifeos/mylifeos/Views/SeaBreezeShopPageLayout.swift`

Only business-call ownership may move. Rendering, navigation, animation,
haptics, local draft/sheet/selection state and user-visible outcomes remain
unchanged.

## Focused tests and Swift harness — 8 ADD

33. `tests/kernel/mvp-t14-production-flow-contract.acceptance.test.ts`
34. `tests/kernel/mvp-t14-production-flow-reachability.acceptance.test.ts`
35. `tests/kernel/mvp-t14-production-flow-source-guard.acceptance.test.ts`
36. `tests/kernel/mvp-t14-production-flow-equivalence.acceptance.test.ts`
37. `tests/kernel/mvp-t14-production-flow.integration.test.ts`
38. `tests/kernel/mvp-t14-production-flow-swift.test.ts`
39. `tests/kernel/mvp-t14-production-flow-swift-main.swift`
40. `scripts/run-mvp-t14-production-flow-swiftc.sh`

The six new `.test.ts` paths are the only proposed Canonical Universe additions.
Final count and SHA-256 must be calculated after their bytes are fixed; no hash
is pre-authorized.

## Validation authority — 2 MODIFY

41. `docs/EngineeringFoundation/FoundationValidationProfileRegistry.json`
42. `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts`

Only exact test identity may change. P0–P3 selectors, ordering, anti-hiding,
timeouts and expected authoritative outcomes remain unchanged unless a separate
Human reconciliation accepts a proven identity-only result change.

## Frozen and predecessor regression reconciliation — 8 MODIFY

43. `tests/kernel/mvp-t05-persistence-boundary.acceptance.test.ts`
44. `tests/kernel/mvp-t06-production-target-guard.acceptance.test.ts`
45. `tests/kernel/mvp-t07-audit-application-entry.integration.test.ts`
46. `tests/kernel/mvp-t11-application-composition-lifecycle.integration.test.ts`
47. `tests/kernel/mvp-t12-swiftui-intent-architecture.acceptance.test.ts`
48. `tests/kernel/mvp-t13-swiftui-view-state-architecture.acceptance.test.ts`
49. `tests/kernel/mvp-t13-application-view-state.integration.test.ts`
50. `tests/kernel/phase-0-closure-ai-boundary/ai-boundary-closure.acceptance.test.ts`

These tests may recognize only the exact T14 Exceptions while preserving every
other Frozen, authority, anti-bypass and negative assertion.

## Result evidence — 5 ADD

51. `docs/EngineeringFoundation/MVP-T14-Architecture-Review.md`
52. `docs/EngineeringFoundation/MVP-T14-Validation-Evidence.md`
53. `docs/EngineeringFoundation/MVP-T14-Local-Acceptance-Report.md`
54. `docs/EngineeringFoundation/MVP-T14-Completion-Report.md`
55. `docs/EngineeringFoundation/MVP-T14-Result-Human-Acceptance-Request.md`

The six governance-design files created before opening are not Candidate
Runtime content. Registry, Dashboard, generator, Repository, SwiftData,
business model, AI Provider/Prompt, PlanningCoordinator and Human Decision
assets are outside this proposed Construction Manifest.
