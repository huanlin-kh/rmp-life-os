# RMP Life OS Closed Beta Runtime Readiness Design

Status: USER DESIGN APPROVED / WRITTEN SPEC REVIEW REQUIRED

Date: 2026-07-30

Implementation Authority: NONE

## 1. Purpose

This document defines the technical design for the currently authorized `Closed Beta Preparation` work. It does not open M7 and does not authorize Personal Evolution Runtime, a remote backend, a new database design, a network API, AI Agent, Learning Engine, Model Update, Earth Online, or synchronization implementation.

The immediate goal is to make the frozen M1–M6 product path reliable enough for a closed beta while preserving the boundaries needed for later evolution. The system must help the user reach a clear, unique next step without creating a second planning entry, a second fact authority, or a second product delivery surface.

## 2. Authority and Scope

This design is subordinate to:

- `docs/MilestoneDashboard.md`;
- `docs/RMP-Module-Development-Standard.md`;
- the frozen M1–M6 Library, Contract, Engine, tests, reviews, and freeze records;
- `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md`;
- `docs/RMP-Life-OS-Personal-Evolution-Runtime-Architecture-v2.0.md`;
- `docs/RMP-Life-OS-Personal-Evolution-Intelligence-Architecture-v3.0.md`;
- `docs/RMP-Life-OS-Personal-Intelligence-Data-Model-and-Database-Specification-v1.1.md`.

At the time of writing:

- the Dashboard allows only `Closed Beta Preparation`;
- M1–M6 are frozen;
- M7 is locked;
- any change to frozen M1–M6 behavior requires the Exception Rule;
- every new module must follow the complete MDS sequence.

## 3. Decisions

### 3.1 Current deployment

Closed Beta uses a local-first, single-device, single-application runtime. No physical backend server is introduced.

```text
SwiftUI Product Experience
→ Application Contract
→ PlanningCoordinator
→ Frozen M1–M6 Core Contract
→ Repository Port
→ SwiftData / Protected Local Storage
```

An AI Provider may be reached only through the governed AI Gateway Port. The provider remains outside the canonical state boundary.

### 3.2 Logical boundaries before physical services

The project preserves stable logical Contracts, Ports, ownership, versions, and audit semantics. It does not create NestJS, FastAPI, API Gateway, cloud authentication, remote database, Event Bus, or speculative microservices merely to resemble the long-term architecture.

### 3.3 Future architecture treatment

The proposed Prediction → Reality → Feedback → Learning → Model Update loop is retained only as non-authorizing future design input. It must be mapped to the existing frozen architecture rather than becoming a competing Runtime authority.

## 4. Current Component Architecture

### 4.1 SwiftUI Product Experience

SwiftUI is the only official product delivery surface. A screen:

- reads `PlanningViewState`;
- emits user Intent through the Application Contract;
- does not consume raw AI output;
- does not read or write SwiftData directly;
- does not implement planning transitions locally;
- does not force lifecycle state values.

### 4.2 Application Contract

The Application Contract exposes use-case-level Command and Query boundaries. It translates product Intent into a typed request without embedding reusable domain knowledge or persistence behavior.

### 4.3 PlanningCoordinator

`PlanningCoordinator` remains the only planning orchestration entry. It owns recoverable planning process state and may coordinate approved services, cancellation, timeout, retry, and recovery.

It must not:

- duplicate frozen domain rules;
- write storage directly;
- accept raw AI text as state;
- create a second planning lifecycle;
- bypass a Contract or legal state transition.

### 4.4 TypeScript RMP Core

The TypeScript RMP Core remains authoritative for protocol, JSON Schema, and state-machine semantics. M1–M6 behavior remains frozen. Swift adapters and the Next.js harness must conform to the same Contract rather than reimplementing its meaning.

### 4.5 AI Gateway Port

The AI Gateway Port is the sole provider boundary. It receives purpose-scoped, minimum-authorized Context and returns an untrusted provider response for verification.

The gateway does not:

- select canonical facts;
- expand permissions;
- validate business acceptance;
- save state;
- expose the local store to a provider.

### 4.6 Repository Port

Domain and Application code depend on Repository Contracts. SwiftData is a local Adapter, not a Domain Entity model or a second source of truth. Closed Beta has no remote dual-write path.

### 4.7 Projection Builder

Projection Builder creates purpose-specific `PlanningViewState` instances from accepted versions. Projections are replaceable and rebuildable; they never accept domain writes.

### 4.8 Observability, privacy, and export

Closed Beta readiness includes generation diagnostics, failure classification, recovery metadata, minimum-data logging, user export, and deletion coverage. Sensitive content is excluded from logs by default.

### 4.9 Next.js harness

Next.js remains a test, preview, and Mock harness. It consumes the same Contract and cannot become a second product entry or a second owner of planning behavior.

## 5. Main Data Flow

```text
User Input
→ PlanningCommand
→ PlanningCoordinator
→ Current State and Request Fingerprint Check
→ Frozen M1–M6 Contract
→ Optional AI Candidate Request
→ Schema, Rule, Fingerprint, and Version Verification
→ User Confirmation
→ Repository Commit
→ PlanningViewState Rebuild
→ Unique Next Step
```

AI generation never skips the user-confirmation and legal-command boundary when confirmation is required.

## 6. Progressive Planning Rules

Planning generation remains progressive:

```text
Initial planning: Goal + Roadmap + Stage skeleton
After positioning: the single current Quest
After entering a Quest: Milestones
After entering one Milestone: Steps
```

The system must not generate all future Quests, Milestones, or Steps during the initial planning flow.

The only planning hierarchy is:

```text
Goal → Stage → Quest → Milestone → Step
```

Roadmap is the planning aggregate/view that organizes the Stage skeleton; it is not a competing user-facing hierarchy level.

## 7. State Ownership

| State | Owner | Boundary |
| --- | --- | --- |
| Ephemeral interaction state | SwiftUI | Never becomes domain truth by assignment |
| Recoverable planning process | PlanningCoordinator | Checkpoint and lifecycle only |
| Protocol and legal transitions | Frozen RMP Core | M1–M6 authority |
| Accepted planning data and history | Repository | Versioned, local-first |
| AI output | Candidate lifecycle | Untrusted until verified and accepted |
| Page read state | Projection Builder | Rebuildable, non-authoritative |

## 8. Failure and Recovery Semantics

- A request-fingerprint mismatch invalidates the stale result.
- A source-version mismatch prevents the result from overwriting current state.
- Schema or business validation failure is audited and may enter an explicit retry state.
- AI timeout or cancellation preserves the last accepted state.
- Storage failure must not be presented as success; user input remains recoverable.
- Application interruption resumes from the persisted Coordinator checkpoint.
- Repeated Commands use `commandId` or `requestId` idempotency.
- Illegal lifecycle transitions are rejected and recorded; UI does not repair them by direct assignment.
- Confirmed versions are never overwritten by later generation attempts.

## 9. Local Data Design

Current storage is limited to Closed Beta needs.

```text
LocalSubject
└── PlanningAggregate
    ├── Goal
    ├── Roadmap
    ├── Stage
    ├── Quest
    ├── Milestone
    └── Step

PlanningProcess
├── CoordinatorCheckpoint
├── CurrentLifecycleState
├── PendingCandidateReference
└── RecoveryMetadata

AIGenerationRecord
├── PromptVersion
├── ModelIdentifier
├── RequestFingerprint
├── RawResponseReference
├── ValidationResult
├── Latency
└── CandidateDisposition

GovernanceRecord
├── CommandID
├── Actor
├── SourceVersion
├── ResultVersion
├── Timestamp
└── AuditReason
```

`LocalSubject` is only a local ownership identifier. It is not Kernel Identity and does not imply a login system.

Candidate, accepted data, and Projection must remain distinguishable. Raw provider responses must be retained as protected generation history or by a protected reference, but cannot be consumed directly by UI or business logic. User export and deletion must cover accepted data, generation records, and recovery metadata according to the applicable product privacy rules.

Current storage must not introduce Prediction, Outcome, Learning, EvolutionModel, FutureSelf, remote-sync, or cloud-authentication tables.

## 10. Application and AI Contracts

### 10.1 Command envelope

A Command contains at least:

- `commandId`;
- local subject identifier;
- aggregate and source version;
- lifecycle state;
- user Intent;
- timestamp;
- required user-confirmation evidence.

### 10.2 Query result

A Query returns:

- current `PlanningViewState`;
- source version;
- Candidate or confirmed disposition;
- the currently allowed operation;
- recovery or failure state.

### 10.3 AI request envelope

An AI request contains at least:

- `requestId`;
- `promptVersion`;
- `schemaVersion`;
- `requestFingerprint`;
- minimum-authorized Context;
- source-state version;
- timeout and cancellation policy.

### 10.4 AI response pipeline

```text
Raw Provider Response
→ JSON Schema Validation
→ Business Rule Validation
→ Request Fingerprint Check
→ Source Version Check
→ Generation Audit
→ Candidate
→ User Confirmation
→ Legal Command
→ Repository Commit
```

Prompt text does not decide whether a state transition is legal. Candidate expiry, version conflict, or fingerprint mismatch invalidates the Candidate.

No future REST paths are defined in this design. Future network deployment must implement approved Ports without changing Domain semantics.

## 11. Security and Privacy

- AI credentials remain in protected configuration and never enter the repository or user export.
- Providers receive only purpose-scoped Context.
- AI Providers cannot access SwiftData.
- Logs use identifiers, timings, validation outcomes, and failure categories instead of full sensitive content by default.
- Data export and deletion include derived operational data where required.
- No remote user-data collection is introduced by this design.

## 12. Verification Strategy

Every applicable change runs the relevant sequence:

```text
Contract / Schema Test
→ Unit Test
→ Coordinator Integration Test
→ Repository Recovery Test
→ Architecture Acceptance Test
→ Type Check
→ iOS Debug Build
```

Required coverage includes:

- UI uses the single Application entry;
- PlanningCoordinator remains the single planning orchestrator;
- illegal transitions are rejected;
- stale AI output cannot overwrite new state;
- repeated Commands are idempotent;
- timeout, offline operation, and invalid JSON preserve accepted state;
- interrupted flows recover from the correct checkpoint;
- confirmed versions survive regeneration attempts;
- progressive planning rules hold;
- SwiftData access occurs only through Repository boundaries;
- Next.js and SwiftUI conform to the same Contract;
- frozen regression remains green.

## 13. Closed Beta Acceptance Criteria

Closed Beta readiness is achieved only when:

1. users can reliably complete the frozen M1–M6 path;
2. each screen exposes a clear current state and unique next step;
3. AI generations are attributable to model, Prompt, Schema, fingerprint, source version, latency, and validation result;
4. failures support safe retry, recovery, or exit;
5. local user data can be viewed, exported, and deleted;
6. no Learning, Model Update, automatic Identity, Evolution Orchestrator, remote synchronization, or cloud backend has been introduced;
7. applicable type checks, tests, architecture acceptance, frozen regression, and iOS Debug Build pass.

## 14. Delivery Sequence

These phases organize Closed Beta work; they are not Milestones and do not open M7.

### Phase 0: Readiness Audit

- audit the single entry;
- audit lifecycle closure;
- audit frozen boundaries;
- establish current test and iOS build baselines.

### Phase 1: Application Boundary

- route SwiftUI Intent through the Application Contract;
- verify PlanningCoordinator as the only planning entry;
- isolate entry bypasses without changing frozen rules.

### Phase 2: Local Persistence Readiness

- define or verify Repository Contract;
- define or verify SwiftData Adapter;
- ensure version, idempotency, checkpoint, history, and recovery behavior.

### Phase 3: AI Governance Readiness

- define or verify AI Gateway Port;
- enforce Schema, fingerprint, source-version, and generation-audit checks;
- support timeout, cancellation, and safe fallback.

### Phase 4: Closed Beta Operations

- enforce privacy and minimum-data collection;
- provide export and deletion;
- provide failure categories and beta observability.

### Phase 5: Release Verification

- run type checks and applicable tests;
- run frozen regression and architecture acceptance;
- run iOS Debug Build;
- complete the Closed Beta checklist.

Each new module follows MDS independently. Any required change to M1–M6 frozen behavior stops and enters the Exception Rule before implementation.

## 15. Future Runtime Isolation

Future Runtime work may begin only after Dashboard authorization. Prediction, Reality Outcome, Feedback, Learning, and Model Update must each enter the MDS sequence at the appropriate authorized Milestone.

Future Runtime:

- uses new, reviewed Application Contracts;
- reads only authorized historical facts;
- receives its own Repository Contract through MDS;
- does not reinterpret current table names to add hidden semantics;
- does not promote Closed Beta action records automatically into Capability, Identity, Memory, Learning, or model-update evidence;
- does not create a second Kernel, CSE, PlanningCoordinator, or fact authority.

Future cloud deployment is an Adapter evolution of the same approved Domain Contracts, not a second domain model.

## 16. Explicit Non-Goals

This design does not authorize or design implementation details for:

- NestJS, FastAPI, API Gateway, JWT, multi-tenancy, or remote account services;
- PostgreSQL, Redis, Vector Database, remote Event Store, or cloud synchronization;
- Prediction Engine, Learning Engine, Model Update Engine, or Evolution Orchestrator;
- automatic Capability or Identity changes;
- AI chat promoted automatically to Memory;
- Earth Online, Eight Islands, Agent autonomy, or a digital twin;
- physical microservice decomposition;
- modifications to frozen M1–M6 behavior.

## 17. Risks and Controls

| Risk | Control |
| --- | --- |
| Future placeholders become a second state model | Do not create unused services, tables, or endpoints |
| SwiftUI bypasses Coordinator | Single-entry acceptance test |
| SwiftData becomes the Domain model | Repository Contract and adapter-only access |
| Raw AI text reaches UI or persistence | Verification pipeline and Candidate lifecycle |
| Candidate and accepted data are mixed | Explicit disposition and separate storage semantics |
| A UI improvement changes frozen behavior | Frozen regression and Exception Rule |
| Next.js becomes a second product | Harness-only architecture acceptance |
| Local diagnostics leak personal data | Minimum-data logging, export, deletion, and privacy review |

## 18. Completion Boundary

Completion of this design means only that the Closed Beta Runtime Readiness engineering direction is specified. It does not mean the implementation is complete, M7 is open, or Personal Evolution Runtime exists.

The next action after written-spec approval is to create an implementation plan under the `writing-plans` workflow. That plan must begin with Phase 0 audits and must not assume that any implementation change is authorized until the audit identifies a specific allowed gap.
