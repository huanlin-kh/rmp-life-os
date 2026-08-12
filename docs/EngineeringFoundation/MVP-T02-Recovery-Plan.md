# MVP-T02 Recovery Plan

Repair date: 2026-08-12
Classification identity: **UNCHANGED — 1,674 asset instances**

## Recovery posture

Recovery is evidence-first and non-destructive. MVP-T02 authorizes no movement,
cleanup, restore, reset, stash, checkout, deletion, commit, or worktree removal.
Every later recovery operation requires explicit Human authorization and a
fresh preflight snapshot.

## Fixed accepted classification

| Decision | Count |
|---|---:|
| PRESERVE | 1,414 |
| DEFER | 157 |
| REVIEW | 103 |
| Total | 1,674 |

The accepted inventory covered 88 registered worktrees: 60 clean, 27 dirty,
and 1 prunable. The formal mixed checkout contained 1,047 asset instances and
37 Frozen-path collisions; all 37 remain REVIEW. This repair changes none of
those identities, decisions, ownership assignments, or risk classifications.

## Baseline anchors

- MVP-T02 authority: `408302cfd93509e8d8d83a096fa8f985a500abbf`
  / tree `f12b25d7c285544377195d39ffbd02e00c08e066`;
- protected mixed checkout: `1bd24cfc0c31526f4c95e38e2f3bfd94245fa0a2`
  / tree `f4c16216569cc03e46cc842293b93853b55d64dd`;
- Gate 1 Candidate: `45f3d7da2ab1e3370cddfc73e4b695bcc264829e`;
- Gate 1 integration: `d8c6ba7e809963f5a549f89c51864dabab1d98c9`;
- Gate 1 formal promotion: `40c68103aec060ba02e3aa1165789d853a071f91`.

## Recovery decision rules

1. **PRESERVE:** leave the asset and worktree in place; re-hash identity before
   any later authorized operation.
2. **DEFER:** preserve bytes and provenance; admit only when Dashboard opens the
   owning Phase/Task.
3. **REVIEW:** require a path-specific Human decision. Frozen collisions also
   require the applicable Exception Rule.
4. **Potential discard:** none of the 1,674 assets is approved for discard.
   Prunable registrations and reproducible caches remain REVIEW candidates.

## Safe recovery sequence

1. Reconfirm Dashboard and the exact target workspace/path manifest.
2. Capture branch, HEAD, tree, status, staged patch, unstaged patch, untracked
   hashes, and ignored-group summary.
3. Export or commit only explicitly approved assets in an isolated workspace;
   never use the mixed formal checkout as a cleanup target.
4. Validate Frozen exclusions, counts, byte hashes, and rollback material.
5. Perform the single approved operation and compare postflight to preflight.
6. On drift, stop and restore only the explicitly approved recovery artifact;
   never reset unrelated user work.

## Repair statement

The prior accepted Recovery Plan contained a failed table-generation transcript
instead of the intended queue presentation. This formal repair removes only
that failed transcript and replaces it with the decision rules above. It does
not change the accepted 1,674-row inventory or the 1,414 / 157 / 103 result.
