# MVP-T12 Task Package

Status: **DESIGN COMPLETE / GOVERNANCE OPENING NOT AUTHORIZED**

## Read-only construction audit

The audit covered 97 SwiftUI-bearing files and all Application-layer assets.
The fixed T12 core surface is the active MVP planning/action/evidence boundary,
not every presentation-only control in the product.

| Finding | Count / paths | Classification | T12 disposition |
| --- | --- | --- | --- |
| Active Views using `@Environment(\.applicationAI)` | 12 Exact View files | UPGRADE / Gate 1 Frozen | replace execution with typed Intent dispatch |
| View-owned Repository construction | `ProblemArchiveWorkspacePage.swift` | UPGRADE / Gate 2 Frozen | inject only through Application Handler |
| Direct planning Engine and authoritative draft mutation | `BlueprintPageLayout.swift` | UPGRADE / Gate 1 + Planning Frozen | route operation through Handler |
| Action/Insight business-key and Domain mutations | `ActionPageLayout.swift`, `InsightPageLayout.swift`, `GamePageContainer.swift` | UPGRADE / Gate 2–3 Frozen | route seven operation classes without UI redesign |
| Existing Planning Intent/Session/Handler | existing EF0-A2/A3 assets | REUSE / FROZEN | remain downstream specialized boundary; byte unchanged |
| T11 Composition Root | `ApplicationCompositionRoot.swift` | UPGRADE / T11 Exception | own one general UI Intent Session/Handler |
| Gate 1 AI capability | `ApplicationAIComposition.swift` | REUSE + minimal composition Exception | same capability instance, no Provider/Prompt change |
| Persistence, Audit and Legacy boundaries | Phase 0 Gate 2–4 Runtime | REUSE / FROZEN | delegate only; no second authority |
| `LegacyStarterGuidePage` direct services | unreachable legacy body | LEGACY / ISOLATED | preserve byte/reachability guard; do not migrate |
| Personal Model, Memory, Evolution Loop | none authorized | BLOCKED | outside T12 |

## Chosen architecture

A new general SwiftUI Intent Contract is used instead of expanding the frozen
Planning Contract. It is the sole SwiftUI execution entry and delegates to the
existing specialized boundaries. This avoids making Planning semantics own
Action, Evidence or Archive operations and avoids creating a second AI,
Repository or Domain authority.

`ApplicationIntentSession` owns request identity, in-flight deduplication,
cancellation and result delivery. `ApplicationIntentHandler` validates policy,
records the required governance events and delegates to injected adapters.
`ApplicationCompositionRoot` owns the one production instance and exposes only
dispatch plus safe ViewState/result. SwiftUI never receives the concrete AI,
Repository, Audit Store, PlanningCoordinator or Domain Engine.

## Intent contract

Each Intent contains `schemaVersion`, `requestId`, `operation`, `target`,
`actorReference`, `correlationId`, optional `subjectId`, `expectedVersion` and a
closed operation-specific payload. Unknown fields and unsupported versions are
rejected.

| Operation | Required semantics |
| --- | --- |
| Start | begin a governed flow; never construct dependencies in View |
| Submit | submit validated user input/candidate request |
| Confirm | explicit Human confirmation; may authorize a protected transition |
| Retry | same correlation, new request ID, idempotent execution protection |
| Cancel | cancel in-flight work and suppress late result/state delivery |
| Resume | recover through the existing Application/Persistence boundary |
| Delete | require Human confirmation, audit proof and governed persistence deletion |

Targets are a closed enum for planning, goal research, diagnosis, position,
result clarification, SOP, expedition, action, evidence and problem archive.
The Handler rejects unsupported operation/target combinations.

## MDS sequence

1. Knowledge: preserve MVP-T10 scope and reuse the Phase 0 boundary catalog.
2. Contract: TypeScript types, closed Schema, validator and fixtures.
3. Runtime: Swift mirror, Session, Handler, Router and composition injection.
4. Unit tests: contract, validation, authority, cancellation and idempotency.
5. Integration tests: seven operations across the Exact core Views and existing boundaries.
6. Architecture Review: unique entry, no second authority, Frozen Exception audit.
7. Freeze preparation only: Candidate and Human Result Acceptance Request; no automatic freeze.

## Six-part local acceptance

1. Construction scope: Exact 55 only; no MVP-T13 or Phase activation.
2. Product goal: all Exact core Views send Intent only without user-semantic change.
3. Core capability: seven operations close through Session/Handler with safe result flow.
4. Engineering validation: focused, parity, profiles, regression and Build pass.
5. Frozen/architecture boundary: only exact Exceptions; no second authority.
6. Successor foundation: later tasks reuse one stable UI entry without reopening Phase 0.

All six must PASS for task-local PASS.
