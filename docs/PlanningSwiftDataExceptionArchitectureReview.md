# Planning SwiftData Persistence Architecture Re-Review

**Date:** 2026-07-21

**Reviewed baseline:** `8a86e43b` (CBP1-CBP3 integrated)

**Status:** FAILED — Freeze Exception required

## 1. Review Question

Does the frozen CBP2 local-persistence implementation satisfy the current Planning architecture requirements for the Closed Beta database and data model?

## 2. Governing Requirements

The current Planning authorities require all of the following:

- `docs/planning-system-spec.md`: SwiftData is the native persistence implementation; repositories isolate storage details; accepted legacy `UserDefaults` Planning data is migrated idempotently and remains recoverable until verification succeeds.
- `docs/data-schema.md`: SwiftData stores normalized Planning entities and history records; repositories expose aggregate operations; cross-repository writes use one transaction boundary.
- `AGENTS.md`: Closed Beta is local-first; SwiftData is used through a Repository; remote synchronization is not implemented; `PlanningCoordinator` is the unique orchestration entry.

## 3. Evidence

The frozen CBP2 implementation does preserve aggregate versions, append-only event history, integrity hashes, atomic file commits, recovery, and redacted repository errors. Its `PlanningAggregateRepository` protocol is a valid reusable boundary.

However, the accepted CBP2 design and Architecture Review explicitly prohibit SwiftData and legacy migration. The production adapter is `PlanningFileRepository`, and `PlanningCoordinator.makeDefaultMockFlow()` constructs it directly. No SwiftData model schema, SwiftData repository adapter, idempotent migration record, FileRepository import, `expedition_blueprint_v1` import, or verified cutover state exists.

This is a correction of a governance omission, not a newly invented authority order. `docs/planning-system-spec.md` and `docs/data-schema.md` already required SwiftData and migration before CBP2 was frozen. The historical CBP2 review passed only its deliberately narrowed file-repository design and incorrectly treated SwiftData/migration as deferred without recording an approved change to those governing requirements. The integrated-baseline audit exposed that mismatch. This re-review preserves the useful CBP2 guarantees while correcting the incomplete architecture verdict.

The frozen CBP2 implementation therefore satisfies its historical file-persistence scope but conflicts with the governing Planning database requirements. A relaunch can restore CBP2 files, but the repository cannot truthfully claim that the specified SwiftData database and migration model are complete.

## 4. Verdict and Exception Trigger

Architecture Review: **FAIL**.

This is the `failed Architecture Review` trigger allowed by `docs/FreezePolicy.md` for a CBP2 Frozen Exception. It is not a persistence regression and does not invalidate the integrity guarantees already frozen in CBP2.

No SwiftData implementation may begin until the Dashboard registers a dedicated exception work unit as the only Allowed Next Step and the work unit restarts at MDS Step 1.

## 5. Approved Exception Boundary

The exception may:

- add a SwiftData adapter behind the existing `PlanningAggregateRepository` protocol;
- add narrow internal migration-import and bootstrap-state ports without changing the frozen Coordinator-facing repository protocol;
- add normalized SwiftData records, migration/cutover records, and transaction handling;
- import the uniquely selected eligible CBP2 FileRepository aggregate or the accepted `.expedition` subset from `expedition_blueprint_v1` idempotently;
- add a repository bootstrap/factory, migrate every currently reachable formal `.expedition` write entry to Coordinator Commands or a verified cutover guard, and make only the reviewed CBP3 composition/entry changes needed to enforce the single entry;
- add tests, shared fixtures, Architecture Review evidence, Dashboard/gate registration, freeze policy, changelog, and milestone records for the exception.

The exception must not:

- change CBP1 Contract fields, schemas, state transitions, command semantics, or fixtures;
- weaken CBP2 version continuity, immutable confirmed history, recovery, integrity, or redacted errors;
- let SwiftUI, AI adapters, or pure Engines access SwiftData directly;
- delete legacy files or `UserDefaults` data;
- dual-write after verified cutover;
- add remote sync, accounts, multiple active life mainlines, M7, or CBP4 AI behavior.

## 6. Required Compatibility Order

Bootstrap must use this precedence:

1. Load a verified SwiftData aggregate when migration/cutover is complete.
2. Otherwise enumerate valid FileRepository aggregates and rank candidates by `active` → `ready_for_positioning` → `analyzing` → `draft` → `paused`; `completed` is retained as history and is not auto-resumed.
3. Select a unique highest-ranked candidate. A tie may be resolved only by one unique semantic match to UserDefaults using normalized Goal text, `goalFingerprint`, and architecture/stage identity. Any unresolved tie is a conflict; no timestamp or array-order guess is allowed.
4. Only when no non-completed FileRepository candidate exists, map the accepted `.expedition` legacy snapshot from `expedition_blueprint_v1` to one deterministic Goal ID.
5. If bootstrap or migration fails, keep the prior source readable and do not claim SwiftData authority.

When one FileRepository mainline exists, a UserDefaults snapshot is retained but not imported as a second Goal. A deterministic semantic fingerprint may establish that it describes the same Goal. A mismatch is a non-blocking `legacyReconciliationWarning`: File import continues, while UserDefaults is retained and cannot overwrite or create a second active mainline. By contrast, an unresolved tie between File candidates is a blocking `selectionConflict` and enters read-only recovery. This order prevents existing CBP3 file-backed data from disappearing when the new adapter is introduced.

## 7. Exit Criteria

The failed review may be replaced by a passing exception Architecture Review only after the dedicated MDS work unit completes Knowledge Library, Contract, Engine, Unit, Integration, and Architecture Review in order; focused and upstream Planning regressions pass; an iOS Simulator Debug build passes; migration and failure recovery are proven; and the exception is frozen.
