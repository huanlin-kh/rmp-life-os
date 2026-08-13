# MVP-T05 Persistence Boundary Design

Status: Human pre-approved through the MVP-T05 Task Card.

## Goal

Close Gate 2 by making the existing local-first Planning persistence chain reproducibly verifiable without modifying its protected Runtime bytes.

## Chosen approach

REUSE AS-IS plus boundary restoration. Existing Repository, SwiftData adapter, migration, bootstrap, transaction, idempotency, history, and recovery implementations already meet the target. Restore the omitted TypeScript Contract, fixtures, and focused test harness from validated lineage `c92fe6e66`, applying only the approved `PlanningGoalSummary` to `PlanningStoredGoalSummary` compatibility rename.

Alternatives rejected:

1. Rewrite or wrap the Runtime: rejected because it duplicates proven authority and collides with EF0-A3 historical compatibility protection.
2. Build a second new persistence module: rejected because it creates duplicate write authority.
3. Documentation-only acceptance: rejected because Gate 2 requires executable engineering evidence.

## Data and error flow

Domain reduction completes before persistence. Repository validates expected version and command identity; SwiftData transaction either commits fully or rolls back. Migration verifies source and destination fingerprints before marking complete. Bootstrap exposes SwiftData, compatibility fallback, read-only recovery, or unavailable states explicitly.

## Testing

RED is the absence of restored validation assets and Gate 2 authority records. GREEN requires focused Contract, repository, transaction, migration, bootstrap, recovery, history, store-guard, boundary, governance, TypeScript, regression, P0/P2 identity, and iOS Debug Build validation.

## Scope

Exact 88-path manifest; all existing Runtime and product files remain byte-identical to parent. Dashboard remains at MVP-T05 until Human accepts the result.
