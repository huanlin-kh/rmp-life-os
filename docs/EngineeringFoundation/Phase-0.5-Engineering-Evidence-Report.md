# Phase 0.5 Engineering Evidence Report

Result: **PASS**

## Immutable validation object

- fixed validation Parent: `7d1fea9298ffc88b5cd0c7e20bedc34096ac1ace`;
- Parent Tree: `b02a7c73e6fe6b9bdeb2ca86caed0fa1b4780dba`;
- integrated product Candidate: `dbe78144bc24a62584d651b9b4c72b02fca6cae2`;
- integrated product Tree: `023582e26b061b4089c66518fe0bcaca6f109092`;
- Canonical Universe:
  `237 / 82cfde7c01ba14a7b3e3443c05e2973eb0da9cd124ed3f795a10123d3c16e605`.

## Independent Replay evidence

Replay 1 and Replay 2 were executed in independent clean worktrees with fresh
temporary build locations. Both produced the same structured results:

- focused T11–T14 integration: 21 files / 125 tests PASS;
- TypeScript: PASS;
- P1: 176 files / 1651 tests PASS;
- P0: 45 failed / 2070 passed / 2115 total / 51 report blocks;
- P2: 43 failed / 137 passed / 180 total / 49 report blocks;
- P3: 8 files / 27 tests PASS;
- Golden Dataset: 1 file / 5 tests PASS;
- Governance Gate: GREEN;
- Dashboard generation: parity and two-run idempotency PASS;
- independent fresh iOS Debug Build: BUILD SUCCEEDED in both Replays;
- anti-hiding: zero skip, todo or only markers in the authoritative selection.

The Dashboard SHA-256 remained
`5ff71c58b90fcfe4d76246e66a02e1c2dfb4f16a4380e2cab96c09440c436ef0`
before and after Replay 2 generation. Allowed Next Step remained
`MVP-T15 Phase 0.5 Integration Acceptance and Final Freeze only`.

## Integrity and recovery

Replay postflight preserved Parent, Tree, clean product bytes and formal Audit
identity. Registry evidence references were reachable with zero dangling
references. Recovery is evidence-only: before Human acceptance, abandon the
unpromoted Exact 10 evidence Candidate; accepted product history and user data
are never rewritten or deleted.
