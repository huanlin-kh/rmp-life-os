# Legacy

## pipeline.ts inline result confirm engine

Status: Legacy

Priority: P2

Location:
- `src/core/kernel/pipeline.ts`

Description:

The full kernel pipeline currently contains a legacy inline `runResultConfirmEngine`.

This does not affect M1 because the Result Clarification integration path uses the dedicated Result Confirm Engine and stops at `result_confirming`.

Current rule:
- Do not modify this legacy path during the M1 freeze.
- Do not clean it up as part of Verification Engine work.
- Clean it up later in a dedicated legacy cleanup pass.

## pipeline.ts inline stage engine

Status: Legacy

Priority: P2

Location:
- `src/core/kernel/pipeline.ts`

Description:

The full kernel pipeline currently contains a legacy inline `runStageEngine`.

This does not affect M3 because the Stage System freeze uses the dedicated Stage Library, Stage Contract, and Stage Retrieval Engine path.

Current rule:
- Do not connect this legacy stage path to the new Kernel.
- Do not extend it for Position, Blueprint, or Action work.
- Do not delete it during the M3 freeze.

## rmp-core legacy Position Engine

Status: Legacy

Priority: P2

Location:
- `rmp-core/position-engine`

Description:

The old `rmp-core/position-engine` module is a pre-M4 local position predictor. It returns legacy fields such as `currentStage` and action hints and is not the frozen M4 Position Evaluation Engine.

Current rule:
- Do not connect this legacy position path to the new Kernel.
- Do not extend it for Blueprint or Action work.
- Do not delete it during the M4 freeze.

## src/core/kernel/pipeline.ts inline position engine

Status: Legacy

Priority: P2

Location:
- `src/core/kernel/pipeline.ts`

Description:

The full kernel pipeline currently contains a legacy inline `runPositionEngine` along with inline Blueprint and Action paths. The M4 freeze uses the dedicated Position Knowledge Library, Position Contract, and Position Evaluation Engine path.

Current rule:
- Do not connect this legacy position path to the new Kernel.
- Do not extend it for Blueprint or Action work.
- Do not delete it during the M4 freeze.

## rmp-core legacy Blueprint Engine

Status: Legacy

Priority: P2

Location:
- `rmp-core/blueprint-engine`
- `rmp-core/modules/blueprint-engine`

Description:

The old `rmp-core` Blueprint engines generate full legacy Blueprint snapshots and predate the frozen M5 Blueprint Knowledge Library, Blueprint Contract, and Blueprint Retrieval Engine path.

Current rule:
- Do not connect this legacy blueprint path to the new Kernel.
- Do not extend it for Action work.
- Do not delete it during the M5 freeze.

## Pre-EF0-A2 direct planning UI-to-AI paths

Status: Existing / Non-authoritative for EF0-A2

Priority: P1 boundary record

Representative locations:

- `mylifeos/mylifeos/Views/TerritoryPlanningResultClarificationDeepPage.swift`;
- `mylifeos/mylifeos/Views/TerritoryPlanningSetSpecificGoalPage.swift`;
- `mylifeos/mylifeos/Views/TerritoryPlanningDeepDiagnosisPage.swift`;
- `mylifeos/mylifeos/Views/TerritoryPlanningPositionAnalysisChatPage.swift`.

Description:

These existing product paths may call AI services or hold local flow state directly. They predate the frozen EF0-A2 Application Contract Foundation and are not proof of an EF0-A2 Application Session, Handler, PlanningCoordinator, Repository, or AI Gateway.

Current rule:

- Do not claim these paths as EF0-A2 Runtime compliance.
- Do not migrate or delete them during EF0-A2 Freeze Closure.
- Any future connection to the frozen contract requires a separately authorized successor Gate.

## src/core/kernel/pipeline.ts inline blueprint engine

Status: Legacy

Priority: P2

Location:
- `src/core/kernel/pipeline.ts`

Description:

The full kernel pipeline contains a legacy inline `runBlueprintEngine`. The M5 freeze uses the dedicated Blueprint Knowledge Library, Blueprint Contract, and Blueprint Retrieval Engine path.

Current rule:
- Do not connect this legacy blueprint path to the new Kernel.
- Do not extend it for Action work.
- Do not delete it during the M5 freeze.
