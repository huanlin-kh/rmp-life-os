# MVP-T14 Frozen Impact and Exception Analysis

Status: **FIXED / GOVERNANCE OPEN / CONSTRUCTION NOT AUTHORIZED / NOT APPLIED**

## Invariants

- Phase 0 remains `COMPLETE / FROZEN / GREEN`.
- Gate 1–4, M1–M6 and their immutable Candidates are not rewritten.
- MVP-T11 Candidate `558e00bc3e83ac35e9fd98e70d107165712fed74`,
  MVP-T12 Candidate `9129e7a0ba9b9056101838131011152841b611d3`
  and MVP-T13 Candidate `11ed99d82038917bea554b5dd4506234ce516037`
  remain accepted historical identities.
- M7 remains LOCKED; Phase 0.5 remains NOT AUTHORIZED.
- TypeScript remains Contract/Schema semantics authority; Swift remains a
  mirror and product Runtime.

## Proposed exact Exceptions

### T11 Composition Exception

Only `ApplicationCompositionRoot.swift` may inject already-existing business
authorities into the already-existing Router. It may not add a second Root,
Session, Handler, Router, Coordinator or View-owned dependency container.

### T12 Intent Exception

The four Contract/mirror paths and `ApplicationIntentRouter.swift` may add only
missing production-domain targets and routes inside the same seven-operation
Intent system. Unknown fields remain rejected; Confirm/Delete remain Human
confirmed; Session and Handler authority remain unique.

### T13 ViewState Exception

`ApplicationIntentViewState.swift` may add immutable read projections for the
exact flow families. The eight status values, legal transitions, safe error
redaction and recovery operations remain unchanged. Writable Domain or concrete
Store authority cannot escape to a View.

### Production View Exception

The 24 Manifest Views may only replace direct business writes, concrete
authority ownership and direct Service/Repository/Storage calls with existing
Application Intent and safe ViewState consumption. UI presentation behavior,
navigation, animation, copy, data keys and accepted business results are frozen.

### Validation Authority Exception

The exact validation and predecessor-test paths may recognize only the approved
T14 paths and current governance state. They may not reduce negative coverage,
alter timeouts, selectors, report logic or hide failures.

## Explicitly unaffected Frozen scope

- Repository and SwiftData implementations, records, Schema and migrations;
- GameState, CognitionViewModel, Blueprint/Expedition Stores and their internal
  business behavior;
- AI Provider, Prompt, model-output validation and PlanningCoordinator;
- Governance Audit append-only semantics and formal user audit file;
- Human Decision, Proposal, Candidate and Version Commit rules;
- isolated Legacy and preview-only assets;
- Registry, Dashboard and generator during Runtime construction unless a
  separate governance synchronization is authorized after Human acceptance.

## Fail-closed boundary

Construction must stop if any flow requires a 56th path, a Repository/Schema or
data migration, a new Application entry, user-visible semantic change, formal
audit-file mutation, broader Frozen Exception or modification of an accepted
Candidate. Discovery is evidence, not automatic scope expansion.
