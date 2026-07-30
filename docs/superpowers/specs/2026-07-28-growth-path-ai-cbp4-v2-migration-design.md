# Growth Path AI (CBP4) v2 Migration Design

Status: USER-APPROVED DESIGN

Date: 2026-07-28

Milestone: CBP4

Target branch: `codex/growth-path-ai-cbp4-v2`

Baseline: `codex/cbp2-ex1-tech-v11-integration` at `5a1d7ae77`

Historical source: `codex/growth-path-ai-cbp4`

## 1. Goal

Migrate the previously certified CBP4 Growth Path AI assets onto the current
Technical Architecture v1.1 baseline, re-audit them under the current Dashboard
and MDS rules, and freeze CBP4 without importing any M7 implementation or
governance state.

This is a compatibility migration, not a new product expansion. It replaces
only CBP3's initial growth-path mock generation responsibility.

## 2. Selected approach

Use selective, MDS-ordered migration rather than merging the historical branch.
Historical assets may be reused only after comparison with the current baseline.
Current Technical Architecture v1.1, CBP2-EX1 governance, gate lifecycle fixes,
and frozen authority rules take precedence whenever histories differ.

The migration sequence is:

```text
Current Technical Architecture v1.1 baseline
→ CBP4 Knowledge Library
→ CBP4 Contract
→ pure CBP4 Engine
→ governed CBP3 cutover exception
→ integration and architecture acceptance
→ CBP4 freeze
```

The historical branch is not merged wholesale. Each artifact group is migrated
and verified independently so later M7 commits cannot enter the target branch.

## 3. Authorized responsibility

CBP4 may propose only:

- normalized goal understanding;
- an observable success definition;
- domain and approved path type;
- confidence and explicit warnings;
- one Roadmap summary containing 3–6 display nodes;
- 3–8 Stage skeletons with evidence boundaries and dependencies.

CBP4 must not generate:

- Positioning results;
- Quest, Milestone, or Step details;
- Today Action;
- dynamic replanning;
- Evolution State or Personal Evolution Runtime state;
- M7 Feedback state;
- Earth Online, Eight Islands, or AI Companion ecosystem state.

## 4. Authority boundaries

- `PlanningCoordinator` remains the only product orchestration entry.
- TypeScript RMP Core remains authoritative for protocol, JSON Schema, business
  validation, and state-machine semantics.
- AI/provider output is an untrusted candidate and has no Command, Event,
  canonical-state, route, or persistence authority.
- The existing Planning state machine/CSE path is the only authority that may
  accept a validated candidate.
- Repository persistence must atomically save the accepted Roadmap candidate and
  internal AI generation audit, or save neither.
- SwiftUI consumes typed ViewState only and cannot consume raw model output,
  provider diagnostics, or persistence implementation details.
- No second state system, product entry, or fact authority may be introduced.

## 5. Components

### 5.1 Growth Path AI Knowledge Library

The Library is the single declarative source for CBP4 generation responsibility,
allowed inputs and outputs, evidence rules, uncertainty, privacy, versioning,
failure behavior, and prohibitions. It contains no provider, prompt execution,
Engine, Repository, Coordinator, or UI behavior.

### 5.2 Growth Path AI Contract

The Contract defines the exact request, response, candidate Patch, audit envelope,
permission boundary, and JSON Schemas. It validates exact fields, approved CBP1
business rules, active request identity, versions, and aggregate fingerprint.

### 5.3 Growth Path AI Engine

The Engine is pure and deterministic. It receives an untrusted response plus
trusted request context, validates both, and returns either a minimal legal Patch
or a typed rejection. It performs no I/O and cannot save state.

### 5.4 Provider adapter

The adapter invokes the configured model and captures prompt version, model,
latency, provider request identity, raw response, and outcome for internal audit.
It cannot create canonical Events or state.

### 5.5 Existing Planning runtime

`PlanningCoordinator`, the legal Planning Command, the frozen state machine, and
the approved persistence path remain responsible for orchestration, acceptance,
state transition, atomic commit, and projection.

## 6. Runtime data flow

```text
User goal evidence
→ PlanningCoordinator
→ versioned GrowthPathAIRequest
→ provider adapter
→ untrusted raw candidate
→ JSON Schema validation
→ CBP4 Contract validation
→ frozen CBP1 business validation
→ request ID/version/fingerprint validation
→ minimal GrowthPathAIPatch
→ existing Planning Command
→ Planning state machine / CSE-compatible transition
→ atomic Roadmap candidate + generation audit persistence
→ frozen CBP3 ViewState projection
→ user review and confirmation
```

No model result becomes fact merely because generation succeeded.

## 7. Failure behavior

All failures are fail-closed and preserve the last confirmed aggregate:

| Failure | Required result |
| --- | --- |
| Provider timeout or failure | No Patch; append a typed failed audit record |
| Malformed JSON | Reject the candidate |
| Schema or business-rule failure | Reject and record validation outcome |
| Stale request ID, version, or fingerprint | Mark stale; do not write canonical state |
| Persistence failure | Roll back candidate and audit together |
| User has not confirmed | Candidate remains non-authoritative |
| Retry | Create a new request ID and audit record |

Provider credentials, raw responses, model identifiers, validation diagnostics,
and private context must never enter public ViewState.

## 8. Migration method

1. Compare each historical CBP4 artifact group against the current baseline.
2. Migrate the Knowledge Library and prove its tests before any Contract work.
3. Migrate the Contract and schemas and prove their tests before Engine work.
4. Migrate the pure Engine and unit tests without activating production cutover.
5. Re-register and re-audit the minimum CBP3 cutover exception against current
   frozen-file hashes and restrictions.
6. Integrate only through `PlanningCoordinator` and the existing atomic command
   path.
7. Run integration, architecture acceptance, complete regressions, and iOS builds.
8. Update freeze records and the generated Dashboard only after all evidence is
   current and green.

Migration is selective at the artifact and commit level. A historical change
that is already superseded by current gate or architecture fixes is omitted.
Conflict resolution always preserves the current baseline's semantics.

## 9. Explicit exclusions

The migration excludes every historical commit or artifact whose responsibility
belongs to M7 or later, including Feedback Runtime, Reality Feedback Foundation,
Personal Evolution Runtime, Human Governance, Future Simulation, Second Self,
Earth Online, Eight Islands, and full AI Companion behavior.

The target branch must still show M7 as locked when CBP4 freezes.

## 10. Verification and freeze criteria

The following evidence must be produced freshly on the migration branch:

1. Knowledge Library tests pass.
2. Contract and exact JSON Schema tests pass.
3. Engine unit tests pass.
4. Planning lifecycle integration tests pass.
5. Swift/TypeScript parity tests pass.
6. CBP3 mock-flow regressions pass.
7. CBP2 and CBP2-EX1 persistence regressions pass.
8. M1–M6 frozen regressions pass.
9. Golden Dataset passes.
10. TypeScript type checks and lint pass without errors.
11. The complete repository test suite passes.
12. Both iOS Simulator Debug schemes build successfully.
13. CBP4 Architecture Acceptance passes with no blocking finding.
14. The CBP4 gate reports all seven MDS columns green.

CBP4 may freeze only when:

- `PlanningCoordinator` remains the unique entry;
- AI output remains a non-authoritative candidate;
- Roadmap plus audit persistence is atomic;
- current Technical Architecture v1.1 rules remain intact;
- M7 remains locked;
- the Dashboard is generated by the gate tooling rather than edited manually.

Historical PASS records are context only and cannot replace fresh verification.

## 11. Delivery strategy

CBP4 v2 is developed in the isolated worktree:

`/Volumes/SSD/MyProjects/my-life-os真身/.worktrees/growth-path-ai-cbp4-v2`

It remains separate from Draft PR #1. After all freeze criteria pass, it is
published as a follow-up branch/PR based on the Technical Architecture v1.1
integration line. No M7 work is started as part of this delivery.
