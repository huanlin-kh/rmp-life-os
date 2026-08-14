# MVP-T12 Frozen Impact and Exception Analysis

Status: **EXCEPTION PROPOSED / NOT AUTHORIZED / NOT APPLIED**

## Required exact Exceptions

| Frozen authority | Exact paths | Permitted change only |
| --- | --- | --- |
| T11 Composition | `ApplicationCompositionRoot.swift`, `mylifeosApp.swift` | own/inject the sole UI Intent Session and same AI capability instance |
| Gate 1 AI Boundary | `ApplicationAIComposition.swift` plus the 12 active AI View paths in Manifest rows 17–28 | replace direct capability calls with typed Intent dispatch; Provider/Prompt/result semantics unchanged |
| Gate 2 Persistence | `ProblemArchiveWorkspacePage.swift`, `ActionPageLayout.swift`, `InsightPageLayout.swift`, `GamePageContainer.swift` | remove View-owned business persistence/mutation for the seven operations; Repository/schema/data unchanged |
| Gate 3 Legacy containment | no product Runtime path | keep `LegacyStarterGuidePage` unreachable and preserve existing guards |
| Gate 4 Governance Audit | no Audit Runtime path | Handler uses existing injected recorder; append-only/redaction/fail-closed semantics unchanged |

The nine Frozen regression files in Manifest rows 42–50 may only recognize
these precise Exceptions. They remain tests, not Runtime authority.

## Explicitly unchanged Frozen assets

- `src/core/planning-application-contract/**` and
  `src/core/planning-application-boundary/**`;
- `PlanningApplicationContract.swift`, `PlanningApplicationSession.swift`,
  `PlanningEntryHandler.swift` and `PlanningExistingFlowBridge.swift`;
- PlanningCoordinator, Domain state machine and Human Decision rules;
- AI Service/Provider/Prompt implementations and Application AI result semantics;
- Repository, SwiftData schema, migration, recovery and audit stores;
- Gate 1–4 Candidate/Freeze evidence and Phase 0 Candidate identity;
- MVP-T11 Candidate `558e00bc3e83ac35e9fd98e70d107165712fed74`.

## Fail-closed conditions

Stop if construction requires changing an unchanged Frozen asset, adding a
56th path, introducing a second UI/AI/persistence authority, permitting a View
to decide Human confirmation or Version Commit, weakening deletion recovery,
or changing current user-visible product semantics.

Rollback restores all modified Exception paths to the admitted parent blobs;
new Contract/Boundary/tests/evidence files are removed only under separate
Human rollback authorization. User data and audit history are never deleted.
