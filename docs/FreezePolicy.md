# Freeze Policy

## M1 Frozen

RMP Core Milestone M1 is frozen.

The following areas must not be modified freely:
- ConversationState
- StateTransition
- EngineContract
- Intent Engine
- Result Retrieval Engine
- Result Confirm Engine

## Exception Rule

M1 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M1 frozen modules is forbidden.

## M3 Frozen

RMP Milestone M3 Stage System is frozen.

The following areas must not be modified freely:
- Stage Library
- Stage Contract
- Stage Retrieval Engine

M3 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M3 frozen modules is forbidden.

## M4 Frozen

RMP Milestone M4 Position System is frozen.

The following areas must not be modified freely:
- Position Knowledge Library
- Position Contract
- Position Evaluation Engine

M4 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M4 frozen modules is forbidden.

## M5 Frozen

RMP Milestone M5 Blueprint System is frozen.

The following areas must not be modified freely:
- Blueprint Knowledge Library
- Blueprint Contract
- Blueprint Retrieval Engine

M5 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M5 frozen modules is forbidden.

## M6 Frozen

M6 Status: Frozen

RMP Milestone M6 Execution / Action System is frozen.

The following areas must not be modified freely:
- Action Knowledge Library
- Action Contract
- Action Retrieval Engine
- Action Loop

M6 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M6 frozen modules is forbidden.

## Personal Evolution Intelligence Architecture v3.0 Frozen

`docs/RMP-Life-OS-Personal-Evolution-Intelligence-Architecture-v3.0.md` is frozen as the canonical unified architecture and succession index.

The freeze protects:

- the authority succession from Personal Intelligence OS through Personal Evolution Theory and Personal Evolution Architecture to Kernel / CSE and RMP Life OS;
- the preservation of every existing frozen domain authority;
- Kernel as the single semantic fact and rule system, and CSE as the single semantic commit authority;
- the ten semantic roles as governed mappings rather than new peer authorities;
- the separation of Action, Governed Model Update, and Validated Adaptive Change;
- governed Capability and Identity transition, including No Identity Change;
- Challenge as a cross-layer, user-rejectable mechanism;
- Personal Evolution Assets as user-owned, high-sensitivity personal data;
- the separation between the current Closed Beta scope and the ten-year architecture.

This freeze does not freeze or authorize code, JSON Schema, persistence schema, API, UI, Prompt, provider, deployment, Earth Online, Eight Islands, AI Agent, Character System, M7, or any future implementation module.

Changes to the frozen v3.0 scope require an Architecture Exception with rationale, affected-domain authority analysis, updated architecture review and freeze record, and a passing:

```bash
npx vitest run tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts
```


## Product Positioning Specification v1.0 Frozen

Status: FROZEN

Freeze evidence:

- `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md`;
- `docs/ProductPositioningV1Review.md`;
- `docs/ProductPositioningV1FreezeRecord.md`;
- `tests/kernel/product-positioning-v1.acceptance.test.ts`.

Authority: STRATEGIC PRODUCT POSITIONING

Implementation Authority: NONE

The freeze protects:

- the product category;
- target users, including the Closed Beta user;
- core problems, value, and differentiation;
- the strategic Personal Evolution Loop;
- the six product systems and their authority boundaries;
- the eight product-design review questions.

This freeze defines only the product category, target user, user value, and strategic positioning. It does not change Kernel, M7, or authorize implementation.

Any change to this protected scope requires:

- a new positioning review;
- explicit user confirmation;
- a versioned freeze record/update;
- applicable Architecture Exception handling;
- a passing acceptance test before merge:

```bash
npx vitest run tests/kernel/product-positioning-v1.acceptance.test.ts
```

The Dashboard and MDS cannot be bypassed.

## Technical Architecture Specification v1.1 Frozen

`docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md` is frozen as the canonical system-level technical architecture.

The freeze protects:

- Product, Application, Kernel, AI, and Infrastructure layer boundaries;
- Domain Architecture, dependency direction, and single fact ownership;
- CSE as the single semantic commit authority and stateless Engine rules;
- SwiftUI, TypeScript RMP Core, Repository, Persistence, and Deployment boundaries;
- AI Gateway, Event Governance, security, privacy, recovery, and idempotency rules;
- Personal Evolution Runtime as a cross-layer protocol rather than a sixth technical layer;
- Evolution Orchestrator as the single Personal Evolution Loop application entry;
- Model Alignment as a rebuildable Projection;
- Prediction Error and Model Error separation;
- the four semantic contracts and target-specific Self / World correction paths;
- the non-authorizing MVP and ten-year evolution boundary.

This freeze does not freeze or authorize database fields, API details, JSON Schema, UI, Prompt, Provider, runtime code, cloud synchronization, microservices, M7, or any implementation module.

Changes to the frozen scope require an Architecture Exception, upstream compatibility analysis, updated Architecture Review and Freeze Record, explicit user confirmation, and a passing:

```bash
npx vitest run tests/kernel/technical-architecture-v1.1.acceptance.test.ts
```

## Merge Rule

Any pull request that modifies M1 frozen modules must run:

```bash
npm run test:m1
```

All M1 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies M3 Stage modules must run:

```bash
npm run test:m3
```

All M3 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies M4 Position modules must run:

```bash
npm run test:m4
```

All M4 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies M5 Blueprint modules must run:

```bash
npm run test:m5
```

All M5 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies Action / Execution related modules must run:

```bash
npm run test:m6
```

All M6 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies the frozen Personal Evolution Intelligence Architecture v3.0 scope must run:

```bash
npx vitest run tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts
```

The v3.0 architecture review must remain PASS. This rule does not advance the Milestone Dashboard, open M7, or authorize implementation.


Any pull request that modifies the frozen Technical Architecture v1.1 scope must run:

```bash
npx vitest run tests/kernel/technical-architecture-v1.1.acceptance.test.ts
```

The Technical Architecture v1.1 Review must remain PASS. This rule does not authorize Database Design, API Design, M7, or implementation and does not change the Dashboard's Allowed Next Step.

## Development Rule

New modules must build on top of frozen milestones. Closed Beta Preparation must build on M6 Action. New feature work must not weaken ConversationState, engine contracts, Stage Retrieval guarantees, Position Evaluation guarantees, Blueprint Retrieval guarantees, Action Retrieval guarantees, Action Loop guarantees, result clarification integration, history, versioning, or state-transition guarantees.
