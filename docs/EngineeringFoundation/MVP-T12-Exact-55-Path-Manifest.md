# MVP-T12 Exact 55-Path Construction Manifest

Status: **PROPOSED / NOT AUTHORIZED / NOT EXECUTED**

## TypeScript Contract and boundary authority — 8 ADD

1. `src/core/swiftui-intent-contract/types.ts`
2. `src/core/swiftui-intent-contract/schema.json`
3. `src/core/swiftui-intent-contract/validate.ts`
4. `src/core/swiftui-intent-contract/fixtures/v1.json`
5. `src/core/swiftui-intent-boundary/types.ts`
6. `src/core/swiftui-intent-boundary/validate.ts`
7. `src/core/swiftui-intent-boundary/handler.ts`
8. `src/core/swiftui-intent-boundary/session.ts`

## Swift Application boundary — 5 ADD

9. `mylifeos/mylifeos/Application/Intent/ApplicationIntentContract.swift`
10. `mylifeos/mylifeos/Application/Intent/ApplicationIntentSession.swift`
11. `mylifeos/mylifeos/Application/Intent/ApplicationIntentHandler.swift`
12. `mylifeos/mylifeos/Application/Intent/ApplicationIntentRouter.swift`
13. `mylifeos/mylifeos/Application/Intent/ApplicationIntentViewState.swift`

## Composition — 3 MODIFY

14. `mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift`
15. `mylifeos/mylifeos/Application/AI/ApplicationAIComposition.swift`
16. `mylifeos/mylifeos/mylifeosApp.swift`

## Exact core SwiftUI surfaces — 16 MODIFY

17. `mylifeos/mylifeos/Views/BlueprintGoalAIResearchPage.swift`
18. `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`
19. `mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift`
20. `mylifeos/mylifeos/Views/HomeView.swift`
21. `mylifeos/mylifeos/Views/InsightGoalSettingPage.swift`
22. `mylifeos/mylifeos/Views/SOPDetailView.swift`
23. `mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`
24. `mylifeos/mylifeos/Views/TerritoryPlanningDeepDiagnosisPage.swift`
25. `mylifeos/mylifeos/Views/TerritoryPlanningPositionAnalysisChatPage.swift`
26. `mylifeos/mylifeos/Views/TerritoryPlanningQuickDirectionPage.swift`
27. `mylifeos/mylifeos/Views/TerritoryPlanningResultClarificationDeepPage.swift`
28. `mylifeos/mylifeos/Views/TerritoryPlanningSetSpecificGoalPage.swift`
29. `mylifeos/mylifeos/Views/ProblemArchiveWorkspacePage.swift`
30. `mylifeos/mylifeos/Views/ActionPageLayout.swift`
31. `mylifeos/mylifeos/Views/InsightPageLayout.swift`
32. `mylifeos/mylifeos/Views/GamePageContainer.swift`

## Focused tests and Swift harness — 7 ADD

33. `tests/kernel/mvp-t12-swiftui-intent-contract.acceptance.test.ts`
34. `tests/kernel/mvp-t12-swiftui-intent-handler.test.ts`
35. `tests/kernel/mvp-t12-swiftui-intent.integration.test.ts`
36. `tests/kernel/mvp-t12-swiftui-intent-architecture.acceptance.test.ts`
37. `tests/kernel/mvp-t12-swiftui-intent-swift-main.swift`
38. `tests/kernel/mvp-t12-swiftui-intent-swift.test.ts`
39. `scripts/run-mvp-t12-swiftui-intent-swiftc.sh`

## Validation authority — 2 MODIFY

40. `docs/EngineeringFoundation/FoundationValidationProfileRegistry.json`
41. `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts`

The Canonical Universe may increase only by the five approved new `.test.ts`
files. Count and SHA-256 must be calculated after their paths are final; Profile
selection, filters, timeouts and execution semantics remain unchanged.

## Frozen regression reconciliation — 9 MODIFY

42. `tests/kernel/phase-0-closure-ai-boundary/ai-boundary-closure.acceptance.test.ts`
43. `tests/kernel/mvp-t05-persistence-boundary.acceptance.test.ts`
44. `tests/kernel/mvp-t06-userdefaults-key-guard.acceptance.test.ts`
45. `tests/kernel/mvp-t06-ai-boundary-guard.acceptance.test.ts`
46. `tests/kernel/mvp-t07-audit-ai-boundary.integration.test.ts`
47. `tests/kernel/mvp-t07-audit-application-entry.integration.test.ts`
48. `tests/kernel/mvp-t11-application-composition-architecture.acceptance.test.ts`
49. `tests/kernel/ef0-a4-a-application-composition/composition-boundary.test.ts`
50. `tests/kernel/planning-swiftdata-cutover-source-audit.test.ts`

These files may recognize only the Exact T12 Exceptions. They must continue to
freeze every other path and may not weaken business, authority or anti-hiding assertions.

## Result evidence — 5 ADD

51. `docs/EngineeringFoundation/MVP-T12-Architecture-Review.md`
52. `docs/EngineeringFoundation/MVP-T12-Validation-Evidence.md`
53. `docs/EngineeringFoundation/MVP-T12-Local-Acceptance-Report.md`
54. `docs/EngineeringFoundation/MVP-T12-Completion-Report.md`
55. `docs/EngineeringFoundation/MVP-T12-Result-Human-Acceptance-Request.md`

No 56th path is authorized. Existing Planning Contract/Session/Handler/Bridge,
AI Providers and Prompts, Repository/SwiftData/Audit Runtime, Domain models,
`LegacyStarterGuidePage`, Dashboard, Registry and all other Frozen assets remain
byte-identical during construction.
