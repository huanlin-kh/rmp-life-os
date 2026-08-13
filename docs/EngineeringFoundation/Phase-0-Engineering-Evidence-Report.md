# Phase 0 Engineering Evidence Report

Report date: 2026-08-13 (Asia/Shanghai)

## Immutable identity

| Field | Value |
| --- | --- |
| Candidate | `56b196977867f3da0e82676c1e3e96aa07e209ab` |
| Tree | `ed326ac53e66d289887237cf2c2d4a3e0c67a461` |
| Parent | `48a465c5e1fdbb274d4d0b2b26c54f31d0ceadb9` |
| Candidate paths | Exact 6 |
| Double Replay | PASS / identical |

## Accepted MVP-T08 evidence

- P1: 155 files / 1507 tests PASS in both Replays.
- P0: 45 failed / 1923 passed / 1968 total / 51 report blocks in both
  Replays; accepted historical failure set remains visible.
- P2: 43 failed / 137 passed / 180 total / 49 report blocks in both Replays;
  accepted historical failure set remains visible.
- P3: 8 files / 27 tests PASS in both Replays.
- Golden Dataset: PASS in both Replays.
- TypeScript: PASS in both Replays.
- Governance generator and Dashboard bytes: identical.
- iOS Debug Build: `BUILD SUCCEEDED` from two independent DerivedData roots.

These Build/Profile results are accepted MVP-T08 evidence, not falsely labeled
as new MVP-T09 reruns.

## Fresh MVP-T09 read-only validation

- Exact 3 governance reconciliation: 3 files / 16 tests PASS.
- Phase boundary/Frozen admission group: 26 files / 72 tests PASS.
- Governance generator suite: 1 file / 26 tests PASS.
- TypeScript `tsc --noEmit`: PASS.
- Registry evidence references: zero dangling.
- Dashboard generator parity: PASS.
- Candidate SHA/Tree/Parent and product bytes: unchanged.

## Anti-hiding and classification

No timeout, selector, Profile logic or authoritative P0/P2 classification was
modified. The Exact 3 change updates only stale Dashboard/Registry state
assertions and preserves Gate Candidate, Frozen evidence and business guards.

Engineering evidence is sufficient for Human result acceptance and conditional
Final Freeze review.
