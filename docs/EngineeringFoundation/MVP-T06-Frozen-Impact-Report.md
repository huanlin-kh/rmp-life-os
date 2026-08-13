# MVP-T06 Frozen Impact Report

## Result

Two Human-approved Exception groups are required. The Runtime Exception is the
Gate 1 path
`mylifeos/mylifeos/Views/HomeView.swift`. The exception is limited to replacing
direct writes of `action_tasks_v2` and `action_preferred_main_task_id_v1` with a
call into `LegacyRuntimeBoundary`. AI calls, ApplicationAI injection, UI flow,
navigation, identity, meaning and all other bytes are outside the exception.

The Validation Authority Exception is limited to
`FoundationValidationProfileRegistry.json` and
`validation-profiles.acceptance.test.ts`. It admits exactly eight MVP-T06 test
files and updates only the canonical identity to `207 / e1c95419...`; selectors,
execution, filtering and product semantics are unchanged.

## Frozen sets

| Set | Treatment |
|---|---|
| Gate 1 Exact 32 Candidate | `HomeView.swift` minimal Exception only; every other path byte-frozen |
| Gate 2 Candidate | all product paths byte-frozen; especially `ExpeditionBlueprintModels.swift` and Planning persistence |
| M1–M6 | byte-frozen; only the approved two-path test-identity Exception applies |
| EF0-A2/A3/A4-A/A4-B | semantics preserved; existing entry/composition tests remain authoritative |
| Dashboard/generator | unchanged during Stage B Candidate construction |
| Validation Registry | approved canonical identity-only Exception |

## Why a non-Frozen adapter alone is insufficient

The active Home call site itself writes the business keys. Adding an adapter
without changing that call leaves the forbidden path reachable. The minimal
exception changes only the caller; storage bytes remain in place and are read
through the new boundary, so rollback restores the parent blob without data
conversion or deletion.
