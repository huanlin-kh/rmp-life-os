# Gate 1 AI Boundary — Exact 32-Path Candidate Construction Evidence Report

Evidence date: 2026-08-12 (Asia/Shanghai)  
Execution result: **PASS — ONE CANDIDATE CREATED AND INDEPENDENTLY REPRODUCED**

## 1. Authority and scope

Human Authority approved Option A of the Exact 32-Path Candidate Construction Authorization Request. The execution created one Candidate commit in Replay 1, independently reproduced its identity from unchanged Replay 2, created only the approved governance outputs, and stopped before Freeze Review.

No validation profile or build was rerun. Previously accepted focused, P1, TypeScript, Governance, iOS, P3, P0, and P2 evidence remains unchanged.

## 2. Construction identity

```text
Fixed parent SHA       3f2c39529933f3c3960fbfb0cf89fdc9ab49c037
Fixed parent tree      773a79514e83866dc3e73d6b173c1b2cc3713e5e
Target/Candidate tree  20e06b3bdb652bd1ba68b950186cc516b53f7de4
Candidate SHA          45f3d7da2ab1e3370cddfc73e4b695bcc264829e
Manifest               32 paths / 28 modified / 4 added / 0 deleted
```

## 3. Replay 1 preflight and construction

Replay 1 passed full identity preflight:

- HEAD exactly matched the fixed parent;
- HEAD tree exactly matched the fixed parent tree;
- staged tree exactly matched the fixed target tree;
- all 32 paths matched the accepted source blobs, SHA-256 authority, working bytes, and mode `100644`;
- zero unstaged paths, zero untracked paths, and zero commits ahead;
- cached diff matched Replay 2 and the accepted provenance source.

One non-merge Candidate commit was created with the fixed metadata and message. No Candidate byte was changed.

## 4. Candidate postflight

```text
Parent count       1
Sole parent        3f2c39529933f3c3960fbfb0cf89fdc9ab49c037
Tree               20e06b3bdb652bd1ba68b950186cc516b53f7de4
Diff               32 paths / 28 modified / 4 added / 0 deleted
Author/Committer   RMP Gate 1 Candidate Builder <rmp-gate1-candidate@local.invalid>
Timestamp          2026-08-12T18:00:00+08:00
Message            Gate 1 AI Boundary Exact 32-Path Candidate
Signature          NONE
Replay 1 status    CLEAN
```

## 5. Replay 2 independent result

Replay 2 remained at the fixed parent with staged tree `20e06b3...`, Exact 32 paths, zero unstaged/untracked drift, and no Candidate commit.

Using Replay 2's independently verified target tree plus the fixed sole parent and commit metadata produced:

`45f3d7da2ab1e3370cddfc73e4b695bcc264829e`

This exactly equals the Candidate SHA created in Replay 1.

## 6. Scope and stop proof

The Candidate contains no evidence file and no 33rd path. The formal mixed workspace was not reset, cleaned, stashed, restored, moved, broadly staged, or committed. Only the four approved governance outputs were created outside the Candidate tree.

No focused/P1/TypeScript/Governance/iOS/P3/P0/P2 rerun, second Candidate commit, retry, amend, merge, push, PR, tag, Dashboard repair, Gate 1 Freeze action, MVP-T02, Gate 2, or successor Phase work occurred.

## 7. Judgment

```text
Candidate Construction Task   PASS
Candidate identity            CREATED / REPRODUCIBLE
Candidate validation          PREVIOUSLY ACCEPTED / NOT RERUN
Gate 1                        PARTIAL / HUMAN RESULT DECISION REQUIRED
Phase 0                       BLOCKED
```
