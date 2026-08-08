# RMP Technical Architecture 92% Engineering Foundation Design

- **Status:** APPROVED — EF0-A2 DESIGN CONFIRMED
- **Date:** 2026-08-08
- **Target:** Raise technical-architecture engineering completion from 82% to 92% through real boundaries and evidence
- **Current authorized step:** `EF0-A2 Application Contract only`
- **Implementation authority:** EF0-A2 Contract only; every successor remains separately gated

## 1. Decision

The 92% target means real engineering completion, not a documentation score. RMP must implement and verify the Application, Coordinator, Repository, and AI Gateway boundaries described by Technical Architecture v1.1.

The work cannot be executed as one ungated refactor. It is decomposed into governed stages:

```text
EF0-A2 Application Contract acceptance
→ EF0-A3 Application Session + Boundary Enforcement
→ EF0-A4 Runtime Verification
→ EF0-A5 Application Boundary Freeze
→ EF0-B Repository Boundary
→ EF0-C AI Gateway Boundary
→ Technical Architecture 92% acceptance
```

Each stage requires its own activated Dashboard entry, exact baseline, file allowlist, tests, acceptance evidence, and explicit stop before its successor.

## 2. Target dependency direction

The completed foundation must enforce:

```text
SwiftUI
→ Application Contract
→ Application Session
→ PlanningCoordinator
→ Kernel / CSE
→ Repository Port
→ Repository Adapter
```

AI work must follow:

```text
Application Session
→ AI Capability Port
→ AI Gateway
→ Provider Adapter
→ Schema / Fingerprint / Audit Validation
→ Candidate / Proposal
→ Application Session
→ User Confirmation or Authorized Command
```

The following remain invariant:

- SwiftUI cannot directly access Repository, storage, AI Service, Provider, Prompt, Kernel Engine, or CSE internals.
- `PlanningCoordinator` remains the only Planning workflow orchestrator.
- Application Session owns process lifecycle and request identity, not canonical Planning facts.
- Repository decides storage mechanics, not business truth or transition legality.
- AI Gateway returns untrusted Candidate or Proposal data and never commits state.
- Kernel/CSE remains the only semantic fact and commit authority.
- TypeScript RMP Core remains the protocol, JSON Schema, and state-machine authority; Swift is a verified mirror or Adapter.

## 3. Completion score and evidence gates

The score may progress only when the corresponding evidence is accepted:

| Evidence increment | Required proof | Cumulative ceiling |
| --- | --- | ---: |
| Current verified baseline | Technical Architecture v1.1 frozen; M1–M6 green | 82% |
| EF0-A2 | Complete versioned Application Contract, fail-closed validation, Swift parity | 84% |
| EF0-A3 | Reachable Application Session and sole Coordinator path with bypass guards | 87% |
| EF0-A4 | Normal, failure, retry, cancellation, idempotency, stale response, and restart verification | 88% |
| EF0-A5 | Reproducible Application Boundary freeze and regression governance | 89% |
| EF0-B | Repository Port and Adapter boundary proven against direct-access violations | 90.5% |
| EF0-C | AI Capability/Gateway/Provider boundary with structured validation and audit | 92% |

No increment is awarded for a design document, type name, mock page, unused abstraction, or test that does not exercise the owned boundary.

## 4. EF0-A2 current-state finding

An untracked EF0-A2 candidate implementation exists in the current workspace. It is useful review input but does not satisfy the approved Contract plan:

| Surface | Current candidate | Approved V1 |
| --- | ---: | ---: |
| Planning Intent variants | 3 | 11 |
| Planning Query variants | 2 | 3 |
| Planning Result variants | 4 | 7 |
| Request envelope | version + requestId | version + requestId + subjectId + purpose |
| Shared fixtures | one valid bundle | valid and invalid corpora |
| Swift unknown-field rejection | absent | mandatory |
| Contract specification | absent | mandatory |
| Validation report | absent | mandatory |

Governance is also inconsistent: Registry and generated Dashboard authorize EF0-A2, while the Human Authorization Record still says activation is blocked and implementation has not started. EF0-A2 must reconcile this record without changing the active Dashboard scope.

## 5. EF0-A2 Contract design

### 5.1 Authority structure

```text
TypeScript discriminated unions
↕
Closed JSON Schema Draft 2020-12
↕
Shared valid and invalid fixtures
↕
Fail-closed Swift Codable mirror
```

- TypeScript types and JSON Schema jointly define serialized authority.
- Swift mirrors every discriminator, payload, closed-object rule, and non-blank constraint.
- Shared fixtures prove equivalent meaning and equivalent rejection behavior.
- Contract validators check shape, version, identity, purpose, closed fields, and public-value constraints only.
- Contract validation cannot decide Domain legality, call AI, save data, or dispatch an Intent.

### 5.2 Request envelope

Every Intent and Query contains:

```text
version: "1.0.0"
requestId: non-blank stable request identity
subjectId: non-blank authorized subject identity
purpose: "planning"
```

Unknown versions, variants, fields, purposes, empty IDs, and whitespace-only user text fail closed.

### 5.3 Intent variants

V1 contains exactly:

1. `startPlanning`
2. `submitGoal(goalText)`
3. `confirmUnderstanding(goalId)`
4. `requestReinterpretation(goalId, reason)`
5. `selectStage(goalId, stageId)`
6. `answerPositioning(goalId, questionId, answerId)`
7. `enterCurrentQuest(goalId, questId)`
8. `openMilestone(goalId, milestoneId)`
9. `selectTodayStep(goalId, stepId)`
10. `retryActiveRequest(activeRequestId)`
11. `resumePlanning(goalId)`

These describe semantic user intent. They do not dispatch Commands or imply that the requested transition is legal.

### 5.4 Query variants

Every Query has `effect: "read"` and is side-effect-free:

1. `getFormalEntryAvailability`
2. `getCurrentPlanningPresentation(goalId?)`
3. `getGoalPlanningPresentation(goalId)`

A Query cannot generate AI output, resume a process, recover mutation, advance Planning, or save state.

### 5.5 Result variants

V1 contains exactly:

1. `success(value)`
2. `loading(requestId)`
3. `confirmationRequired(requestId, message)`
4. `stale(requestId, message)`
5. `empty(reason)`
6. `unavailable(reason)`
7. `failure(error)`

Public errors use a closed error-code set and a `retryable` flag. They cannot expose provider messages, storage paths, Domain aggregates, stack traces, Prompt content, or private audit payloads.

### 5.6 Presentation ViewState

The Contract exposes read-only presentation state using the routes:

```text
welcome
collectingGoal
reviewingUnderstanding
selectingStage
positioning
questReady
milestoneReady
stepReady
unavailable
failed
```

ViewState may contain display-safe text, stable IDs, available semantic actions, and selected Stage/Quest/Milestone/Step identifiers. It cannot contain services, repositories, SwiftData records, provider data, mutable Domain entities, persistence closures, or transition authority.

## 6. EF0-A2 execution scope

Allowed outputs are limited to:

- reconciled EF0-A2 authorization and Task Package records;
- generated Dashboard with the same A2-only authorization;
- formal Planning Application Contract specification;
- TypeScript types, validators, index, and closed JSON Schema;
- valid and invalid shared fixture corpora;
- fail-closed Swift Contract mirror;
- focused Contract, schema, static-boundary, and Swift parity tests;
- Contract Validation Report.

Forbidden in EF0-A2:

- Application Session, handler, dispatch, or composition;
- construction or behavior changes to `PlanningCoordinator`;
- SwiftUI/ViewModel migration;
- Repository Port or Adapter changes;
- SwiftData, file, UserDefaults, migration, or sync work;
- AI Port, AI Gateway, Provider, Prompt, or audit implementation;
- Kernel, CSE, Domain Command/Event/state-machine changes;
- EF0-A3, EF0-B, EF0-C, M7, or Frozen M1–M6 work.

## 7. EF0-A2 verification and stop gate

EF0-A2 acceptance requires fresh evidence for:

- Gate and Registry fail-closed behavior;
- all 11/3/7 variants;
- valid Fixture acceptance in TypeScript and Swift;
- invalid Fixture rejection in TypeScript and Swift;
- closed objects and unknown-key rejection;
- Query purity;
- forbidden dependency absence;
- TypeScript compilation and scoped lint;
- M1–M6 regression;
- Golden Dataset;
- iOS Debug Build;
- exact allowlist and protected-path integrity.

The Validation Report ends with `PASS — HUMAN ACCEPTANCE REQUIRED`. It does not close EF0-A2 automatically. Work stops before EF0-A3 until the project owner accepts the report and separately activates the A3 Gate.

## 8. Success condition

This design is successful when EF0-A2 reaches an accepted, versioned, machine-verifiable Contract boundary with no Runtime behavior, and the repository has a truthful next-stage decision. The technical-architecture score then reaches at most 84%; the final 92% remains contingent on accepted EF0-A3–A5, EF0-B, and EF0-C evidence.
