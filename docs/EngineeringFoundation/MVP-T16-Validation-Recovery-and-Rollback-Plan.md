# MVP-T16 Validation, Recovery and Rollback Plan

## Governance opening validation

1. Exact 22 opening scope, uniqueness and no wildcard.
2. Registry JSON validity and zero dangling references.
3. Generator focused tests, Dashboard parity and second-run idempotency.
4. TypeScript typecheck and applicable governance/Frozen regressions.
5. Phase 0 and Phase 0.5 Candidate/Runtime/Frozen zero drift.
6. Formal Governance Audit SHA-256, line count and byte count zero drift.
7. mixed-workspace protection, isolated-worktree scope and `git diff --check`.

## Later Exact 8 construction validation

Validate exact scope, evidence reachability, reuse classification, authority
ceiling, privacy/data boundaries, successor sequence, six-part local acceptance
and one Result Human Acceptance Request. Canonical Universe must not change.

## Recovery

No product or user data changes. A failed governance opening stops before a
successor can run. Recovery is a Human-authorized forward correction from the
fixed parent; accepted evidence and audit data are never deleted or rewritten.

## Rollback

Revert only the exact governance commit after separate Human authorization.
Do not reset, clean, stash or alter the formal mixed workspace. Candidate,
Runtime, Frozen assets, Registry history and Audit remain preserved.

## Governance-opening validation result

- Exact 22 / unique / no wildcard / no 23rd path: PASS.
- Registry references: 221 total / 161 unique / zero missing.
- TypeScript: PASS.
- Governance and authority regression: 7 files / 78 tests PASS.
- Phase 0/0.5 Frozen regression: PASS.
- Dashboard parity and two consecutive generation runs: PASS; SHA-256
  `533fef7dc97927a2fd2aafb1c6f7e10a0ab5ad98d28ed5812c33b754d9173f7c`.
- Phase 0 and Phase 0.5 Candidate Trees: unchanged.
- Product Runtime diff: zero paths.
- Formal Governance Audit: unchanged at SHA-256
  `fe9cce815bad7aab3c3f88dc0294c5ac3f9a23ef3cb3bf9e7063c3c77615ce3e`,
  2553 lines and 1,794,696 bytes.
- `git diff --check`: PASS.
