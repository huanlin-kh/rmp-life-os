# MVP-T15 Phase 0.5 Formal Four-Dimension Acceptance Plan

Status: **PROPOSED PLAN / EXECUTION NOT AUTHORIZED**

## Fixed acceptance object

- Integrated product Candidate:
  `dbe78144bc24a62584d651b9b4c72b02fca6cae2`.
- Candidate Tree: `023582e26b061b4089c66518fe0bcaca6f109092`.
- Accepted components: MVP-T11 through MVP-T14.
- Frozen foundation: Phase 0 and Gate 1–4.
- M7: LOCKED.

Pre-review scores from T11–T14 are evidence inputs, not automatic formal scores.
Each dimension must be re-evaluated against integrated Runtime and clean Replay
evidence.

## Product architecture

Verify SwiftUI remains the product delivery surface; exactly one Composition
Root, Application Session and Intent entry exist; TypeScript remains Contract
authority; ViewState is read-only and safe; Views have no direct AI,
Repository, Storage, Store-write or Domain-mutation authority; and no second
product or persistence entry exists.

Mandatory blocker: any production View bypass, duplicate Root/Session/Router,
Application-owned business state authority or Frozen architecture drift.

## Core system

Verify real production flows close across Start, Submit, Confirm, Retry, Cancel,
Resume and Delete where applicable:

`Intent → governed operation → result → safe ViewState → rendering/recovery`.

Success, empty, recoverable failure, blocking failure, retrying and cancelled
outcomes must be observable without raw technical or sensitive details. Human
Decision and Version Commit rules remain authoritative.

## Engineering domain

Verify immutable Candidate topology, Exact identities, evidence reachability,
Canonical Universe, two clean Replays, focused tests, parity, TypeScript,
P0–P3, Golden, governance, Dashboard idempotency, boundary/Frozen regression,
anti-hiding, two clean iOS Debug Builds, formal Audit identity, workspace scope
and recovery proof. Accepted non-zero P0/P2 results remain visible and exact.

## Lifecycle

Verify startup, suspension, restart, resume, retry, cancellation, failure,
recovery and deletion proof preserve one lifecycle owner and do not overwrite
history. Confirm safe extension points exist without enabling Phase 0.75,
MVP-T16, Personal Model, Memory or Evolution Loop.

## Scoring and decision rule

Each dimension receives 0–100 and PASS/PARTIAL/BLOCKED. A high score cannot
override a mandatory blocker. Phase 0.5 becomes eligible for Final Freeze only
when all four dimensions PASS, both Replays agree, local acceptance is 6/6 PASS
and Human accepts the Result. This plan itself does not activate or freeze the
Phase.
