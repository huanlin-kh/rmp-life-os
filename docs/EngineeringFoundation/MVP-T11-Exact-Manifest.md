# MVP-T11 Exact 27-Path Construction Manifest

Status: **FIXED / GOVERNANCE OPEN / CONSTRUCTION NOT AUTHORIZED**

## Contract authority — 4 ADD

1. `src/core/application-composition-lifecycle/types.ts`
2. `src/core/application-composition-lifecycle/schema.json`
3. `src/core/application-composition-lifecycle/validate.ts`
4. `src/core/application-composition-lifecycle/fixtures/v1.json`

## Product Runtime — 1 ADD / 3 MODIFY

5. `mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift` — ADD.
6. `mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift` — MODIFY under EF0-A3/EF0-A4-A activation Exception.
7. `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift` — MODIFY under EF0-A3 activation Exception.
8. `mylifeos/mylifeos/mylifeosApp.swift` — MODIFY under Gate 1 product-root Exception.

## Focused tests and harness — 6 ADD

9. `tests/kernel/mvp-t11-application-composition-contract.acceptance.test.ts`
10. `tests/kernel/mvp-t11-application-composition-lifecycle.integration.test.ts`
11. `tests/kernel/mvp-t11-application-composition-architecture.acceptance.test.ts`
12. `tests/kernel/mvp-t11-application-composition-swift-main.swift`
13. `tests/kernel/mvp-t11-application-composition-swift.test.ts`
14. `scripts/run-mvp-t11-application-composition-swiftc.sh`

## Validation authority — 2 MODIFY

15. `docs/EngineeringFoundation/FoundationValidationProfileRegistry.json`
16. `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts`

The canonical universe may increase only by the four approved `.test.ts` files.
Its count and SHA-256 must be calculated after the final test paths exist; no
hash is pre-authorized and no Profile selector/filter semantics may change.

## Frozen regression reconciliation — 5 MODIFY

17. `tests/kernel/ef0-a4-a-application-composition/composition-boundary.test.ts`
18. `tests/kernel/ef0-a3-b-boundary-integration/integration-boundary.test.ts`
19. `tests/kernel/ef0-a4-b-runtime-coordination/boundary-validation.test.ts`
20. `tests/kernel/mvp-t06-production-target-guard.acceptance.test.ts`
21. `tests/kernel/phase-0-closure-ai-boundary/ai-boundary-closure.acceptance.test.ts`

These tests may recognize only the exact three Runtime Exceptions while
continuing to byte-freeze every other protected path and authority invariant.

## Validation authority Exception — 1 MODIFY

22. `tests/kernel/mvp-t05-persistence-boundary.acceptance.test.ts`

This test may add only
`mylifeos/mylifeos/Application/Planning/PlanningApplicationComposition.swift`
to the existing approved Runtime Exception set. Every other Frozen path and
assertion remains unchanged.

## Result evidence — 5 ADD

23. `docs/EngineeringFoundation/MVP-T11-Architecture-Review.md`
24. `docs/EngineeringFoundation/MVP-T11-Validation-Evidence.md`
25. `docs/EngineeringFoundation/MVP-T11-Local-Acceptance-Report.md`
26. `docs/EngineeringFoundation/MVP-T11-Completion-Report.md`
27. `docs/EngineeringFoundation/MVP-T11-Result-Human-Acceptance-Request.md`

No 28th path is authorized. The EF0-A4-A three-file Assembly seam,
`PlanningApplicationSession`, `PlanningExistingFlowBridge`,
`PlanningCoordinator`, persistence/audit Runtime, Registry, Dashboard and all
other Phase 0 Frozen assets remain byte-identical.
