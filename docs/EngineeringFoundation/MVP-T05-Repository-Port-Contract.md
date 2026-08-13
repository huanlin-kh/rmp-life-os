# MVP-T05 Repository Port Contract

## Existing authoritative port

`PlanningAggregateRepository` is accepted as the minimal Gate 2 Repository Port:

- `save(PlanningSaveRequest) → PlanningCommitReceipt`
- `load(goalId) → PlanningLoadResult`
- `list() → [PlanningStoredGoalSummary]`
- `recover(goalId) → PlanningRecoveryResult`

The port imports Foundation only and exposes Domain contract values, never SwiftData, ModelContext, ModelContainer, @Model, SwiftUI, or ViewState.

## Write contract

`PlanningSaveRequest` carries the aggregate, `expectedStoredVersion`, and stable save time. Domain commands supply stable command/request IDs through aggregate events and processed command IDs.

- matching expected version commits one new version;
- stale expected version returns `versionConflict`;
- same processed command and identical aggregate returns the existing receipt;
- same processed command with different aggregate fails integrity validation;
- invalid aggregate/schema/event order fails closed;
- success is returned only after transaction commit;
- adapter errors map to explicit persistence errors.

## Transaction and history

SwiftData save executes in `ModelContext.transaction`, validates before replacing current projection rows, preserves immutable roadmap/event checkpoint history, commits once, and rolls back on every error class. Repository is infrastructure; it does not create Domain commands or decide state.

## Migration and recovery

Legacy file/UserDefaults sources are read-only. Migration uses a ledger with started/completed/failed/conflict states, verifies the destination before completion, is idempotent, preserves source evidence on failure, and blocks unknown/conflicting input. Recovery restores a validated historical checkpoint and never accepts AI proposals or overwrites a newer confirmed version silently.

## Error mapping

The existing minimal set covers not found, version conflict, aggregate/event/schema validation, encoding, integrity, file protection, I/O, and corruption. Bootstrap separately distinguishes read-only, read-only recovery, and unavailable. These map to the Task Card’s semantic error families without expanding the stable Runtime contract.
