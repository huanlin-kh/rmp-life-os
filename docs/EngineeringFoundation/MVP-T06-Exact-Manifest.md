# MVP-T06 Exact 36-Path Manifest

Fixed Stage B parent: `ad9546c1910be99ed53d32e16c07d5445ba7b716`.
No path outside the four lists below is authorized.

## Runtime Manifest — exactly 12 paths

| # | Op | Path | New responsibility / necessity | Frozen / rollback |
|---:|:--:|---|---|---|
| 1 | A | `mylifeos/mylifeos/Application/Legacy/LegacyRuntimeBoundary.swift` | sole Action/focus compatibility command and read-only legacy value boundary | Non-Frozen; remove file |
| 2 | M | `mylifeos/mylifeos/Views/HomeView.swift` | replace business-key write with boundary intent; keep onboarding preferences | Gate 1 Exception required; restore blob |
| 3 | M | `mylifeos/mylifeos/Views/ActionPageLayout.swift` | replace direct task/reward/focus writes | Non-Frozen; restore blob |
| 4 | M | `mylifeos/mylifeos/Views/GamePageContainer.swift` | separate UI preference from business commands | Non-Frozen; restore blob |
| 5 | M | `mylifeos/mylifeos/ViewModels/TaskViewModel.swift` | become boundary-backed compatibility adapter | Non-Frozen; restore blob |
| 6 | M | `mylifeos/mylifeos/Views/CompanionTodaySessionPickerOverlay.swift` | use read DTO/commands, not raw business storage | Non-Frozen; restore blob |
| 7 | M | `mylifeos/mylifeos/Views/CompanionReviewAdjustPickerOverlay.swift` | use read DTO/commands, not raw business storage | Non-Frozen; restore blob |
| 8 | M | `mylifeos/mylifeos/Views/ActionFocusStepPage.swift` | reward mutation through boundary | Non-Frozen; restore blob |
| 9 | M | `mylifeos/mylifeos/Views/ActionFocusStepChecklistPage.swift` | reward mutation through boundary | Non-Frozen; restore blob |
| 10 | M | `mylifeos/mylifeos/Models/ActionSOPAssistDraftStore.swift` | expose read/migration and boundary-owned write capability | Non-Frozen; restore blob |
| 11 | M | `mylifeos/mylifeos/Models/ExpeditionLevelFocusTargetStore.swift` | make writes boundary-internal; retain reads | Non-Frozen; restore blob |
| 12 | M | `mylifeos/mylifeos/Models/ExpeditionStepFocusBridge.swift` | make writes boundary-internal; retain migration data | Non-Frozen; restore blob |

Gate 2 Candidate files, including `ExpeditionBlueprintModels.swift`, are not in
this list and must remain byte-identical.

## Test Manifest — exactly 8 paths

| # | Op | Path | Coverage |
|---:|:--:|---|---|
| 1 | A | `tests/kernel/mvp-t06-legacy-inventory.acceptance.test.ts` | inventory completeness and one-class rule |
| 2 | A | `tests/kernel/mvp-t06-ai-boundary-guard.acceptance.test.ts` | active View AI and dead legacy reachability |
| 3 | A | `tests/kernel/mvp-t06-userdefaults-key-guard.acceptance.test.ts` | preference allowlist/business denylist |
| 4 | A | `tests/kernel/mvp-t06-store-write-guard.acceptance.test.ts` | Store writers and View negative checks |
| 5 | A | `tests/kernel/mvp-t06-migration-source-guard.acceptance.test.ts` | immutable source/idempotent migration/recovery |
| 6 | A | `tests/kernel/mvp-t06-production-target-guard.acceptance.test.ts` | Test/Preview/Next.js exclusion |
| 7 | A | `tests/kernel/mvp-t06-application-entry.integration.test.ts` | intent → boundary → store and rejection |
| 8 | A | `tests/kernel/mvp-t06-frozen-regression.acceptance.test.ts` | Gate 1 exception ceiling, Gate 2 zero drift, M1–M6 |

## Governance/Evidence Manifest — exactly 14 paths

The nine Stage A files in the Task Package may be modified to final evidence.
Stage B may additionally add exactly:

10. `docs/EngineeringFoundation/MVP-T06-Architecture-Review.md`
11. `docs/EngineeringFoundation/MVP-T06-Validation-Evidence-Report.md`
12. `docs/EngineeringFoundation/MVP-T06-Local-Acceptance-Report.md`
13. `docs/EngineeringFoundation/Gate-3-Four-Dimension-Pre-Review.md`
14. `docs/EngineeringFoundation/MVP-T06-Completion-Report.md`

`MVP-T06-Construction-Authorization-Request.md` becomes the single Result Human
Acceptance Request only by adding an appended result section; no 15th governance
path is permitted. Registry, generator and Dashboard are excluded until Human
accepts the Candidate.

## Validation Authority Exception — exactly 2 paths

Human approved these two Gate 1 Frozen validation-authority paths solely to
admit the eight Exact MVP-T06 tests into the canonical universe:

1. `docs/EngineeringFoundation/FoundationValidationProfileRegistry.json`
2. `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts`

The resulting identity is exactly **207 files /**
`e1c954196fd214cc09457766683dd057b76076010e141d0b4bb69c578f1cc014`.
The exception changes no P0–P3 selector, execution logic, filter rule, Runtime,
or Frozen business semantic. The Candidate ceiling is exactly **36 paths**;
any 37th path fails closed.
