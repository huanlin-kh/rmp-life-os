# MVP-T14 Formal Task Card

Task ID: **MVP-T14**

Name: **Production Flow Migration and End-to-End Experience Closure**

Chinese name: **生产流程迁移与端到端体验闭环**

Status: **AUTHORIZED / NOT STARTED / CONSTRUCTION NOT AUTHORIZED**

Phase contribution: **Phase 0.5 pre-construction only**

## Goal

Migrate every production-reachable user flow named by the Exact Manifest onto
the Human-accepted MVP-T11–T13 boundary without changing user-visible business
semantics:

```text
SwiftUI interaction
→ Start / Submit / Confirm / Retry / Cancel / Resume / Delete Intent
→ one Application Session / Handler / Router
→ existing business authority
→ safe Application ViewState
→ SwiftUI rendering and recovery Intent
```

The result must be a real end-to-end experience closure, not a source-only
facade. Each migrated flow must preserve its original outcome, persistence key,
recovery behavior and Human Decision while removing production View ownership
of writable business state, concrete Store/Service access and technical errors.

## Read-only admission findings

- Phase 0 is `COMPLETE / FROZEN / GREEN`.
- MVP-T01–T13 are `PASS / HUMAN ACCEPTED / EVIDENCE REACHABLE`.
- MVP-T13 Candidate `11ed99d82038917bea554b5dd4506234ce516037`
  and Tree `d648a7a43b0b704e23a38bd93a28265c5da573a4` are the accepted predecessor.
- M7 is `LOCKED`; Phase 0.5 and MVP-T14 are `NOT AUTHORIZED`.
- Static production reachability from `ContentView` identifies 24 remaining
  View surfaces in the Exact Manifest that still own business AppStorage,
  GameState/Cognition/Store access or Legacy service calls.
- `LegacyStarterGuidePage` remains separately isolated and is not a T14
  production migration target.

## Preconditions for construction

1. Human approves the MVP-T14 Governance Opening Authorization Request.
2. Registry and generated Dashboard explicitly show MVP-T14 as the only
   authorized next construction task.
3. Human separately approves the Exact 55-Path Construction Manifest and
   exact Frozen Exceptions.
4. The admitted parent, predecessor Candidate and mixed-workspace isolation
   method are fixed before any Runtime byte changes.
5. M7 remains LOCKED and Phase 0.5 remains NOT AUTHORIZED.

## Construction scope

- Reuse the seven T12 Intent operations and eight T13 ViewState statuses.
- Extend only the existing TypeScript-authoritative Intent target vocabulary
  where a production domain cannot be represented without ambiguity.
- Add only safe read projections and existing dependency injection through the
  sole Composition Root, Router, Session and Handler chain.
- Migrate the exact 24 production View surfaces listed in the Manifest.
- Verify real Start/Submit/Confirm/Retry/Cancel/Resume/Delete flows, business
  equivalence, error mapping, recovery, audit correlation and restart behavior.
- Complete tests first, full validation, six-part local acceptance, Phase 0.5
  four-dimension pre-review and one Candidate.

## Non-goals

- No new Application entry, Session, Coordinator, Repository or Store.
- No Repository, SwiftData, Schema, data-key or migration semantic change.
- No AI Provider, Prompt, raw result, PlanningCoordinator or Human Authority
  change.
- No UI redesign, feature expansion or migration of unreachable Legacy code.
- No Personal Model, Memory, Evolution Loop, MVP-T15, Phase 0.5 activation or
  M7 unlock.

## Completion standard

1. All 24 Manifest Views send only Application Intent for business operations
   and consume only safe Application ViewState/read projections.
2. Production source guards report zero direct View business writes, concrete
   writable Store ownership, direct Service/Repository/Storage calls, raw
   infrastructure errors or View-owned business fallback decisions.
3. Every migrated flow preserves its accepted business result, data keys,
   persistence/recovery behavior and Human Decision boundary.
4. The sole Composition Root, Session, Handler and Router remain unique; no
   second execution or state authority exists.
5. Exact 55 identity, Contract parity, focused tests, P0–P3, Golden,
   governance, Dashboard parity and iOS Debug Build satisfy the Validation Plan.
6. Phase 0 and all unexcepted T11–T13/Frozen assets remain byte- and
   semantics-stable.
7. Six-part local acceptance is 6/6 PASS and the Phase 0.5 four-dimension
   pre-review is PASS.

Any 56th path, production-flow omission, business-semantic drift, unapproved
Frozen change, test hiding or validation failure is fail-closed.
