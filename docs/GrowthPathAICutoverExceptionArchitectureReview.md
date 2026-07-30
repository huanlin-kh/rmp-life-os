# Growth Path AI Cutover Exception Architecture Review

Review ID: CBP4-CUTOVER-AR1

Status: FAILED

Date: 2026-07-27

## Evidence Only

This failed review is evidence for a governed exception; it is not authorization
to modify frozen files. Authorization exists only through the current
`CBP4-CUTOVER-EX1` machine record, canonical scope, restrictions, and gate.

## Failed Architecture Conditions

The production `PlanningCoordinator` composition cannot select the CBP4
`goal_analysis` adapter without changing frozen CBP3 entry files. Provider
diagnostics cannot reach the canonical commit boundary without a frozen internal
command/reducer change. Saving a candidate separately from its audit would break
the atomic lifecycle, while bypassing `PlanningCoordinator` would break the
unique-entry rule.

## Approved Failed-Review Scope

Only these frozen Swift files may change under the separately registered
exception:

- `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowContract.swift`
- `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockAdapter.swift`
- `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`
- `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockDomainReducer.swift`
- `mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift`

The exception may add only its governed cutover artifacts. It does not authorize
Views, routes, Repository changes, remote sync, or a second product entry.

## Mandatory Restrictions

- Replace only `goal_analysis`; later planning responsibilities remain frozen.
- Preserve `PlanningCoordinator` as the sole formal orchestration and write entry.
- Preserve public ViewState and DTO redaction.
- Commit an accepted candidate and its internal generation audit atomically, or
  commit neither.
- Reject stale, invalid, cancelled, and provider-failed generations without a
  canonical write.

## Exit Criteria

This review may become passed only after the exception independently passes all
seven MDS columns, its source-contract tests, integration and frozen regressions,
the applicable iOS build, and the final CBP4 architecture acceptance.
