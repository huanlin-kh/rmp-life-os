# Goal Path Architecture Review

Date: 2026-07-13

## Scope

This review covers the complete starter-guide gate from goal readiness through accepted-only persistence.

## Architecture Findings

- The starter guide has one formal path-generation entry: ready profile → `GoalPathArchitectAIService.generate` → independent Critic.
- The fact analyzer extracts only explicit user facts; the deterministic readiness engine owns the clarify/ready decision and never calls AI or Store.
- Vague goals stay on the goal page and receive one inline question with 3–5 options plus custom input, up to five questions.
- `GoalPathArchitecture` is the authoritative persisted object.
- `GoalDecomposition` and `SummaryGrowthPath` are deterministic compatibility projections, not additional AI calls.
- Only a Critic-accepted architecture is persisted. Profile, fingerprint, architecture, compatibility projections, goal, and milestone titles are written in one store mutation.
- Request ID plus goal fingerprint prevent an old async result from becoming the current path.
- Invalid references, dependency cycles, missing parallel tracks, missing required loops, vague evidence, and unsupported low-confidence output are rejected before persistence.
- Frontend summary nodes must reference backend stages and evidence IDs; every user-confirmed success evidence item must be covered.
- Relay prose surrounding JSON is tolerated by extracting the JSON object, but the same strict production validator still rejects missing or low-quality fields.
- Architect, Critic, parsing, transport, and retry exhaustion failures are visible failures; none can become a fallback success.
- Existing Starting Point and route generation consumers continue to read the compatibility projection without becoming a second source of truth.

## Verification

- Goal Readiness contract assertions: passed.
- Goal Path Architecture contract assertions: passed.
- Independent Critic and Quality Gate assertions: passed.
- Golden dataset: 12 cross-domain fixtures passed, covering all six path types, vague goals, forbidden inference, generic screenshot stages, and evidence gaps.
- Legacy growth path and decomposition assertions: passed.
- Starter guide integration tests: 75 passed across 14 files.
- Live premium-model smoke: vague goal correctly returned clarification; specified App goal produced an accepted linear path with five backend stages and five frontend nodes.
- iOS Debug simulator build: passed using isolated DerivedData (`/tmp/mylifeos-goal-readiness-build`) to avoid shared `build.db` locking.

## Freeze Decision

The following contract is frozen for closed-beta use:

- six path types: linear, parallel, iterative, exploratory, maintenance, hybrid;
- required readiness dimensions: intended outcome, application context, and observable success evidence;
- no model inference may satisfy readiness;
- maximum five clarification questions;
- 3–8 backend stages and 3–6 frontend summary nodes;
- explicit before/after state, goal contribution, evidence coverage, and graph-integrity validation;
- independent Critic review with at most one repair cycle;
- accepted-only atomic persistence with profile and goal fingerprint;
- no generic local architecture fallback.

Changes to this contract require updated knowledge-library and contract documents, failing tests that demonstrate the need, integration regression, and a new architecture review.
