# MVP-T13 Exact 58-Path Construction Manifest

Status: **FIXED / GOVERNANCE OPEN / CONSTRUCTION NOT AUTHORIZED**

Admitted governance parent: `f84876bb79d070ec2a89fc91ceb523f2c0a12e17`

MVP-T12 immutable Candidate: `9129e7a0ba9b9056101838131011152841b611d3`

Exactly **58 unique paths** are proposed. No wildcard or 59th path is admitted.

## TypeScript semantic authority — 5 ADD

1. `src/core/application-view-state-contract/types.ts`
2. `src/core/application-view-state-contract/schema.json`
3. `src/core/application-view-state-contract/validate.ts`
4. `src/core/application-view-state-contract/state-machine.ts`
5. `src/core/application-view-state-contract/fixtures/v1.json`

## Swift Application mirror and Runtime — 2 ADD / 4 MODIFY

6. `mylifeos/mylifeos/Application/Intent/ApplicationViewStateContract.swift` — ADD; Swift mirror only.
7. `mylifeos/mylifeos/Application/Intent/ApplicationSafeErrorMapper.swift` — ADD; pure redaction and safe mapping.
8. `mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift` — MODIFY under T12 Exception.
9. `mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift` — MODIFY under T12 lifecycle Exception.
10. `mylifeos/mylifeos/Application/Intent/ApplicationIntentHandler.swift` — MODIFY under T12 error-mapping Exception.
11. `mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift` — MODIFY under T12 projection Exception.

## Production presentation surfaces — 24 MODIFY

12. `mylifeos/mylifeos/DeepFocus/ViewModels/DeepFocusAppSelectionViewModel.swift`
13. `mylifeos/mylifeos/DeepFocus/ViewModels/DeepFocusFlowViewModel.swift`
14. `mylifeos/mylifeos/DeepFocus/Views/DeepFocusAppSelectionView.swift`
15. `mylifeos/mylifeos/DeepFocus/Views/DeepFocusFlowView.swift`
16. `mylifeos/mylifeos/Views/ActionPageLayout.swift`
17. `mylifeos/mylifeos/Views/BlueprintGoalAIResearchPage.swift`
18. `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`
19. `mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift`
20. `mylifeos/mylifeos/Views/GamePageContainer.swift`
21. `mylifeos/mylifeos/Views/HomeView.swift`
22. `mylifeos/mylifeos/Views/InsightGoalSettingPage.swift`
23. `mylifeos/mylifeos/Views/InsightPageLayout.swift`
24. `mylifeos/mylifeos/Views/InsightSOPTacticsAdjustView.swift`
25. `mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift`
26. `mylifeos/mylifeos/Views/SOPDetailView.swift`
27. `mylifeos/mylifeos/Views/StarterGuidePage.swift`
28. `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`
29. `mylifeos/mylifeos/Views/TerritoryPlanningBlueprintGeneratedPage.swift`
30. `mylifeos/mylifeos/Views/TerritoryPlanningBlueprintGeneratingPage.swift`
31. `mylifeos/mylifeos/Views/TerritoryPlanningDeepDiagnosisPage.swift`
32. `mylifeos/mylifeos/Views/TerritoryPlanningPositionAnalysisChatPage.swift`
33. `mylifeos/mylifeos/Views/TerritoryPlanningQuickDirectionPage.swift`
34. `mylifeos/mylifeos/Views/TerritoryPlanningResultClarificationDeepPage.swift`
35. `mylifeos/mylifeos/Views/TerritoryPlanningSetSpecificGoalPage.swift`

These paths may only replace feature-local technical/loading/error ownership
with safe Application ViewState consumption and existing Retry/Cancel/Resume
Intent. Presentation-only state and user-visible business outcomes remain fixed.

## Focused tests and Swift harness — 8 ADD

36. `tests/kernel/mvp-t13-application-view-state-contract.acceptance.test.ts`
37. `tests/kernel/mvp-t13-application-view-state-state-machine.test.ts`
38. `tests/kernel/mvp-t13-safe-error-mapping.test.ts`
39. `tests/kernel/mvp-t13-swiftui-view-state-architecture.acceptance.test.ts`
40. `tests/kernel/mvp-t13-application-view-state.integration.test.ts`
41. `tests/kernel/mvp-t13-application-view-state-swift.test.ts`
42. `tests/kernel/mvp-t13-application-view-state-swift-main.swift`
43. `scripts/run-mvp-t13-application-view-state-swiftc.sh`

## Validation authority — 2 MODIFY

44. `docs/EngineeringFoundation/FoundationValidationProfileRegistry.json`
45. `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts`

The Canonical Universe may increase only by the six approved `.test.ts` files
in rows 36–41. Count and SHA-256 must be calculated after final test paths exist;
no hash is pre-authorized and no selector/filter semantics may change.

## Frozen and predecessor regression reconciliation — 8 MODIFY

46. `tests/kernel/mvp-t05-persistence-boundary.acceptance.test.ts`
47. `tests/kernel/mvp-t06-production-target-guard.acceptance.test.ts`
48. `tests/kernel/mvp-t07-audit-application-entry.integration.test.ts`
49. `tests/kernel/mvp-t11-application-composition-lifecycle.integration.test.ts`
50. `tests/kernel/mvp-t12-swiftui-intent-architecture.acceptance.test.ts`
51. `tests/kernel/mvp-t12-swiftui-intent-handler.test.ts`
52. `tests/kernel/mvp-t12-swiftui-intent.integration.test.ts`
53. `tests/kernel/phase-0-closure-ai-boundary/ai-boundary-closure.acceptance.test.ts`

These files may recognize only the exact T13 ViewState/error-mapping Exceptions
while retaining every other authority, anti-bypass and Frozen assertion.

## Result evidence — 5 ADD

54. `docs/EngineeringFoundation/MVP-T13-Architecture-Review.md`
55. `docs/EngineeringFoundation/MVP-T13-Validation-Evidence.md`
56. `docs/EngineeringFoundation/MVP-T13-Local-Acceptance-Report.md`
57. `docs/EngineeringFoundation/MVP-T13-Completion-Report.md`
58. `docs/EngineeringFoundation/MVP-T13-Result-Human-Acceptance-Request.md`

The six current governance-design files are the application package, not
construction authorization and not Candidate content. Registry, Dashboard,
generator, Repository, SwiftData, AI Provider/Prompt, PlanningCoordinator,
Human Decision and Version Commit assets are outside Exact 58.
