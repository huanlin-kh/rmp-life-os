# Governance Reconciliation Exact Manifest

## Proposed authority

- Final Governance Parent: `891884b3443218ef8e1cbcbb631fbc8dddf3cbd6`
- Final Governance Parent Tree: `0ac56c38e5639c851de0cd81fafddc90cfc5ff5b`
- Parent Count: **1**
- Exact paths: **12**
- Actions: **6 ADD / 6 MODIFY / 0 DELETE**
- Ordered Path SHA-256: `e6b3dfafefc8328ebd371ffe4add51ee7e9e26f0c2096919edbbd24f46eab5c4`
- Path SHA algorithm: SHA-256 of lexicographically ordered UTF-8 normalized paths, one path plus LF per row.
- Manifest-outside paths: **0**

The selected parent is the latest known accepted single-parent product-integration Candidate in the supplied governance lineage and is a descendant of Product HEAD. Selecting it prevents a governance reconciliation from rolling back accepted product-integration bytes. This manifest is a proposal only; no path is modified in this audit.

| # | Action | Path | Unique purpose |
|---:|---|---|---|
| 1 | ADD | `docs/EngineeringFoundation/1587-Change-Attribution-Report.md` | Bind per-path dirty-worktree attribution without consuming its bytes |
| 2 | ADD | `docs/EngineeringFoundation/Dashboard-Gate-1-State-Lineage-Report.md` | Bind formal Gate 1 chronology and Dashboard projection identities |
| 3 | MODIFY | `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json` | Project accepted Product Integration baseline and next audit-only gate |
| 4 | ADD | `docs/EngineeringFoundation/Gate-1-Completion-Identity-Report.md` | Bind Exact 32 Candidate and terminal Human Freeze identity |
| 5 | ADD | `docs/EngineeringFoundation/Governance-Reconciliation-Exact-Manifest.md` | Freeze the governance-only reconciliation allowlist |
| 6 | ADD | `docs/EngineeringFoundation/Governance-Synchronization-Human-Authorization-Request.md` | Request a separate Human synchronization decision |
| 7 | ADD | `docs/EngineeringFoundation/Stale-Dashboard-Determination.md` | Bind the six-condition stale determination |
| 8 | MODIFY | `docs/MilestoneDashboard.md` | Regenerate deterministic Dashboard from reconciled Registry |
| 9 | MODIFY | `scripts/check-milestone-gate.test.ts` | Protect reconciled projection and reject Gate 1 regression |
| 10 | MODIFY | `scripts/check-milestone-gate.ts` | Render the reconciled registry state deterministically |
| 11 | MODIFY | `tests/kernel/ef0-a3-application-boundary/ef0-a3-freeze-closure.acceptance.test.ts` | Replace only the superseded Dashboard Allowed Next Step assertion |
| 12 | MODIFY | `tests/kernel/phase-0-closure-governance-state-migration/governance-state-migration.acceptance.test.ts` | Replace only the superseded Dashboard Allowed Next Step assertion |

## Exclusions

The manifest contains no Formal Audit, Runtime, Frozen, Relay, MVP-T16 or Exact-80 product path. It does not authorize product construction, deployment, Secret admission, Provider use or Production mutation.

## Target state

- Gate 1: **COMPLETE / FROZEN / NOT REEXECUTED**
- Registry: reconcile accepted lineage; zero dangling references
- Dashboard: deterministic Registry projection
- Generator/parity: reject stale Gate 1 projection and reproduce byte-identical Dashboard
- Allowed Next Step: `Phase 0–0.5 Exact 80、Client↔Relay E2E、Necessary UI/Accessibility and Release Operations Consolidated Read-Only Admission Audit only`
