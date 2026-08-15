# MVP-T15 Formal Task Card

Task ID: **MVP-T15**

Name: **Phase 0.5 Integration Acceptance and Final Freeze**

Chinese name: **Phase 0.5集成验收与最终冻结**

Status: **DESIGN COMPLETE / NOT AUTHORIZED / NOT STARTED**

Task type: **read-only integration acceptance, Human decision and conditional governance freeze**

## Goal

Formally determine whether the Human-accepted MVP-T11 through MVP-T14 assets
form one production-ready Phase 0.5 Application boundary:

```text
one Composition Root and Application Session
→ one SwiftUI Intent entry
→ Session / Handler / Router
→ existing governed business authority
→ safe Application ViewState and error mapping
→ production flow result
→ Retry / Cancel / Resume recovery
```

MVP-T15 adds no product capability. It accepts or rejects the integrated
behavior and prepares a conditional Final Freeze that only a later Human Option
A decision may execute.

## Fixed admission evidence

- Phase 0: `COMPLETE / FROZEN / GREEN`.
- Gate 1–4: `COMPLETE / FROZEN`.
- MVP-T01–T14: `PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE`.
- MVP-T11 Candidate: `558e00bc3e83ac35e9fd98e70d107165712fed74`.
- MVP-T12 Candidate: `9129e7a0ba9b9056101838131011152841b611d3`.
- MVP-T13 Candidate: `11ed99d82038917bea554b5dd4506234ce516037`.
- MVP-T14 Candidate: `dbe78144bc24a62584d651b9b4c72b02fca6cae2`;
  Tree: `023582e26b061b4089c66518fe0bcaca6f109092`.
- MVP-T14 governance synchronization:
  `6342715dc19ac52ecb832fb8e3cce5a635585ef9`.
- Phase 0.5, MVP-T16 and M7 remain unauthorized/locked.

## Preconditions for execution

1. Human approves the separate MVP-T15 Governance Opening Authorization Request.
2. Registry and generated Dashboard show MVP-T15 as the sole Allowed Next Step.
3. Human separately authorizes execution of the Exact 10-Path Manifest.
4. The execution parent, clean isolated worktree and immutable T11–T14 identities
   are fixed before validation begins.
5. Registry has zero dangling references and the formal Governance Audit file is
   byte-identical to its accepted identity.

## Acceptance scope

- Revalidate the integrated T11 Composition lifecycle.
- Revalidate the T12 TypeScript-authoritative Intent chain and Swift mirror.
- Revalidate the T13 safe ViewState/error mapping and recovery actions.
- Revalidate the T14 production-reachable end-to-end flows.
- Execute two independent, serial, clean full Replays and compare structured
  results, identities, Builds and protected bytes.
- Perform formal Phase 0.5 four-dimension acceptance and six-part local acceptance.
- Create one evidence-only Result Candidate and one Human Acceptance Request.
- Prepare, but do not execute, the Phase 0.5 Final Freeze draft.

## Non-goals

- No product Runtime, Contract, Schema, Repository, SwiftData, Store, AI,
  Prompt, UI flow or business-result modification.
- No test weakening, timeout increase, selector change or failure hiding.
- No Phase 0.75, MVP-T16, Personal Model, Memory or Evolution Loop work.
- No M7 unlock, release, push, PR or automatic Human decision.

## Completion standard

MVP-T15 may report PASS only when the Exact 10 scope, two clean Replays,
authoritative P0/P2 visibility, P1/P3, TypeScript, parity, boundaries, Golden,
governance, Dashboard idempotency, two independent iOS Builds, evidence
reachability, recovery validation and all four Phase 0.5 dimensions PASS.

Six-part local acceptance must be 6/6 PASS. Completion only creates a Result
Human Acceptance Request; it does not execute Final Freeze or authorize a
successor.
