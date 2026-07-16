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

## CBP1 Frozen

CBP1 Status: Frozen

Planning Data Foundation is frozen.

The following areas must not be modified freely:
- Planning Knowledge Library
- Planning Contract and JSON Schemas
- Planning fixtures and validators
- Planning state machine
- Swift Planning Contract mirrors

CBP1 frozen artifacts may be modified only for a failed Planning regression, a failed Architecture Review, or a confirmed P0 contract defect.

## CBP2 Frozen

CBP2 Status: Frozen

Planning Local Persistence is frozen.

The following areas must not be modified freely:
- Planning Persistence Knowledge Library
- Planning Persistence Contract and JSON Schemas
- Planning Persistence fixtures and validators
- Swift Planning Persistence Engine, Repository, codecs, and recovery rules
- Planning Persistence unit, integration, and architecture tests

CBP2 frozen artifacts may be modified only for a failed Planning Persistence regression, a failed Architecture Review, or a confirmed P0 persistence defect. Any change must preserve immutable user-confirmed history, legal version transitions, safe recovery, redacted errors, the Repository-only I/O boundary, and the reviewed CBP1 concurrency exception.

## CBP3 Frozen

CBP3 Status: Frozen

Planning Mock Flow is frozen.

The following areas must not be modified freely:
- Planning Mock Flow Knowledge Library
- Planning Mock Flow Contract, JSON Schemas, and fixtures
- TypeScript and Swift Planning Mock Flow Engines
- PlanningCoordinator mock runtime, adapter, presenter, and Domain Reducer
- SwiftUI Planning Mock Flow pages and Starter Guide delegation
- Planning Mock Flow unit, parity, integration, source-contract, and architecture tests

CBP3 frozen artifacts may be modified only for a failed Planning Mock Flow regression, a failed Architecture Review, or a confirmed P0 planning-flow defect. Any change must preserve PlanningCoordinator as the unique entry, progressive generation, exactly one current Quest, request-fingerprint validation, immutable confirmed history, legal aggregate versions, Repository-only persistence, redacted public DTOs, and the no-network mock boundary.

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

Any pull request that modifies CBP1 Planning Library, Contract, schemas, fixtures, state machine, or Swift mirrors must run:

```bash
npm run test:planning:phase1
```

The Planning Phase 1 pipeline must pass before merge.

Any pull request that modifies CBP2 Planning Persistence artifacts must run:

```bash
npm run test:planning:persistence:full
npx tsc --noEmit -p tsconfig.planning.json
npm run test:planning:phase1
```

The complete Planning Persistence runtime, typecheck, and upstream CBP1 regression pipeline must pass before merge.

Any pull request that modifies CBP3 Planning Mock Flow artifacts must run:

```bash
npm run test:planning:mock:full
npm run test:m6
npm run test:golden-dataset
```

The complete Planning Mock Flow runtime, Swift parity and integration runners, planning typecheck, and upstream CBP1/CBP2 regressions must pass before merge.

## Development Rule

New modules must build on top of frozen milestones. Closed Beta Preparation must build on M6 Action. New feature work must not weaken ConversationState, engine contracts, Stage Retrieval guarantees, Position Evaluation guarantees, Blueprint Retrieval guarantees, Action Retrieval guarantees, Action Loop guarantees, result clarification integration, history, versioning, or state-transition guarantees.
