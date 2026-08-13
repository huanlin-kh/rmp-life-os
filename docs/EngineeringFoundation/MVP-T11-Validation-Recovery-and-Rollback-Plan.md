# MVP-T11 Validation, Recovery and Rollback Plan

## Focused validation

- closed Contract: required/unknown fields, enum/version rejection,
  serialization and Swift fixture parity;
- one root and one context per lifecycle generation;
- idempotent/concurrent start, explicit unavailable/failure state;
- background/stop cancellation, destruction and clean restart;
- persisted-state resume exactly once through the existing bridge/repository;
- injected Session/Bridge test doubles without production singletons;
- source guard: no View constructs Session, Coordinator, Repository, AI or Audit;
- App root never performs Domain transitions or Human Decisions.

## Full engineering validation

Run focused T11 tests and Swift harness, TypeScript, Contract/Schema/Swift
parity, Application/AI/Persistence/Legacy/Audit boundaries, EF0-A2 through A4-B
and Gate 1–4 Frozen regressions, M1–M6, serial P1, accepted P0/P2 comparison,
P3, Golden Dataset, governance/Dashboard parity, iOS Debug Build from fresh
DerivedData, exact-path/mode/blob audit, anti-hiding and `git diff --check`.

P0/P2 historical non-zero classifications remain visible and are not forced
green. A parallel timeout requires read-only attribution and unchanged serial
reproduction; no timeout or assertion weakening is allowed.

## Recovery behavior

- Start/restart delegates recovery to the existing persistence/bridge path and
  never reconstructs state from View memory.
- Failed initialization exposes a safe unavailable state; retry is explicit and
  creates at most one new generation.
- Background/termination cancels root-owned startup work without deleting
  versions, migrations or Audit evidence.
- A test double must prove recovery success, failure and cancellation without
  production filesystem or network access.

## Rollback and workspace protection

Rollback requires separate Human authorization and reverts only the single T11
Candidate. It removes the new root/Contract/tests/evidence and restores the
three modified Runtime paths plus validation/regression paths to the admitted
parent blobs. It must not delete user data, history, migration ledgers or Audit
events. Construction must use an isolated worktree and never clean, reset, stash
or overwrite the formal mixed workspace.
