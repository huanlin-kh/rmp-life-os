# RMP Development Guide

Version: V0.1

Status: Living Specification

Target: Evolve from `RMP Development Guide V0.x` into `RMP Kernel Bible V1.0`.

This is the single development guide for RMP. It is not a final Bible. It is a living specification that must evolve after each milestone freeze.

## Part 0: Project Philosophy

Status: Stable

RMP is not AI Chat.

RMP is a Human Action Operating System.

The system exists to turn a human intention into a verified result, then into staged action. Chat is only an interface. The kernel is the product.

Core direction:
- The kernel owns state.
- Engines return patches.
- Milestones freeze stable ground.
- New modules build on frozen modules without weakening them.

## Part 1: Kernel

Status: Stable

Scope:
- Architecture
- ConversationState
- StateTransition
- EngineContract
- AcceptanceTest

Rules:
- These are M1 stable foundations.
- Do not modify freely.
- Any modification must follow the Freeze Policy and pass M1 regression.

Reference:
- `docs/Milestones/M1.md`
- `docs/FreezePolicy.md`

## Part 2: Result Clarification

Status: Stable

Scope:
- Intent Engine
- Result Library
- Result Retrieval Engine
- Result Confirm Engine

Rules:
- Result Clarification is part of M1 stable scope.
- It must preserve the chain:

```text
ConversationState
-> Intent Engine
-> Result Retrieval Engine
-> Result Confirm Engine
```

Stable outcome:
- A user input can become a selected result.
- Example: `我想赚钱 -> wealth_income -> 获得副业收入`.

## Part 3: Verification

Status: Draft

Scope:
- Verification Engine
- Verification Library
- Verification Contract

Rules:
- M2 may continue to adjust while Draft.
- Verification Engine only maps `result -> verificationGoal`.
- It must use Result Library verification templates.
- It must not generate Stage, Position, Blueprint, or Action output.

Reference:
- `docs/VerificationEngine.md`

Upgrade target:
- Verification becomes Stable only after M2 tests, architecture audit, regression, and freeze pass.

## Library Specification

Status: Stable

All RMP Libraries must follow `docs/LibrarySpecification.md`.

This applies before writing any Library-specific prompt, document, data file, Contract, Engine, or test.

Rules:
- A Library is a fixed Knowledge Asset.
- A Library stores knowledge only.
- A Library must not calculate, mutate `ConversationState`, mutate `currentStep`, call Engines, or contain chat logic.
- Every Library must expose `types.ts`, `library.ts`, `validate-library.ts`, `index.ts`, and `library.test.ts`.
- Every exported Library item must include `id`, `domain`, `category`, `title`, `description`, and `metadata`.
- Every Library must expose canonical `validateLibrary()`.
- Engines may read Libraries, calculate, and return Patches; Engines must not modify Libraries.

Final separation:

```text
Engine = algorithm
Library = knowledge
Contract = boundary
```

## Part 4: Stage

Status: Draft

Scope:
- Stage Library
- Stage Contract
- Stage Retrieval Engine

Rules:
- Do not implement Stage until M2 is frozen.
- Stage must build on M1 and M2 outputs.
- Stage must follow: Library -> Contract -> Engine -> Unit Test -> Integration Test -> Architecture Review -> Freeze.

## Part 5: Position

Status: Draft

Scope:
- Position Library
- Position Contract
- Position Evaluation Engine

Rules:
- Do not implement Position until Stage is frozen.
- Position must not weaken earlier milestone contracts.
- Position must follow: Library -> Contract -> Engine -> Unit Test -> Integration Test -> Architecture Review -> Freeze.

## Part 6: Blueprint

Status: Draft

Scope:
- Blueprint Library
- Blueprint Contract
- Blueprint Retrieval Engine

Rules:
- Do not implement Blueprint until Position is frozen.
- Blueprint must consume stable upstream state instead of reinterpreting goals.
- Blueprint must follow: Library -> Contract -> Engine -> Unit Test -> Integration Test -> Architecture Review -> Freeze.

## Part 7: Action

Status: Draft

Scope:
- Action Library
- Action Contract
- Action Retrieval Engine
- Action Loop

Rules:
- Do not implement Action until Blueprint is frozen.
- Action must not rewrite upstream result, verification, stage, position, or blueprint state.
- Action must follow: Library -> Contract -> Engine -> Unit Test -> Integration Test -> Architecture Review -> Freeze.

## Part 8: Coding Rules

Status: Stable

Engine rules:
- Engines must not save state.
- Engines must not call each other.
- Engines must not modify `currentStep`.
- Engines must not mutate `ConversationState`.
- Engines must return `EngineResult<Patch>`.
- Patches must only contain fields allowed by `EngineContract`.
- Conversation State Engine must merge patches.
- Step changes must go through StateTransition.

Forbidden patch fields:
- `currentStep`
- `version`
- `history`
- `goals`
- `activeGoalId`
- `switchPending`

## Part 9: Folder Rules

Status: Stable

Standard folders:
- `docs/`
- `src/core/`
- `tests/`
- `legacy/`

Planned logical categories:
- `core/`
- `modules/`
- `libraries/`
- `tests/`
- `legacy/`

Rules:
- Do not create new top-level architecture folders casually.
- New folders require this guide to be updated first.
- Legacy code must be documented before cleanup or migration.

## Part 10: Testing Rules

Status: Stable

Every milestone must pass, in order:
- Library
- Contract
- Engine
- Unit Test
- Integration Test
- Architecture Review
- Regression Test
- Freeze

Merge rule:
- No milestone can merge unless its tests pass.
- Any change touching frozen scope must run the frozen milestone regression command.

Current required commands:

```bash
npm run test:m1
npm test -- tests/kernel/*.test.ts
npm test
```

## Part 11: Milestone Rules

Status: Stable

Milestone sequence:

```text
M1 Kernel
-> Freeze
-> M2 Verification
-> Freeze
-> M3 Retrieval Naming + Contract Governance
-> Freeze
-> M4 Stage
-> Freeze
-> M5 Position
-> Freeze
-> M6 Blueprint
-> Freeze
-> M7 Action
-> Freeze
```

Upgrade rule:
- A Draft module can become Stable only when all of these pass:
  - Library
  - Contract
  - Engine
  - Unit Test
  - Integration Test
  - Architecture Review
  - Regression Test
  - Freeze

Version rule:
- Each completed milestone upgrades this guide.
- Example: `V0.1 -> V0.2 -> V0.3`.
- The first complete kernel specification becomes `RMP Kernel Bible V1.0`.

## Legacy Rule

Status: Stable

Legacy modules must be documented in `docs/Legacy.md` or moved under `legacy/` before further work.

Rules:
- Do not extend legacy engines.
- Do not reconnect legacy engines to the kernel.
- Migration requires a dedicated plan and tests.

## AI Rule

Status: Stable

Before any future development, every AI agent and developer must read the project entry point first:

```text
docs/MilestoneDashboard.md
```

The Dashboard decides the only allowed next development step.

Then read:

```text
docs/RMP-Development-Guide.md
```

This applies to:
- Codex
- Claude Code
- Any prompt-driven development
- Any engine work
- Any library work
- Any architecture change

Dashboard first. Guide second. Development third.

If a planned feature is not represented in this guide, update the guide before development.

## Milestone Dashboard

Status: Stable

| Milestone | Module | Status | Notes |
| --- | --- | --- | --- |
| M1 | Kernel + Result Clarification | Stable | Frozen. `npm run test:m1` must pass. |
| M2 | Verification | Draft | Implemented as M2 draft; freeze pending. |
| M3 | Retrieval Naming + Contract Governance | Draft | Adds retrieval naming and patch permission compatibility. |
| M4 | Stage | In Progress | Stage Library -> Stage Contract -> Stage Retrieval Engine -> Stage Unit Test -> Stage Integration Test -> Architecture Review -> Freeze. |
| M5 | Position | Not Started | Position Library -> Position Contract -> Position Evaluation Engine -> Position Unit Test -> Position Integration Test -> Architecture Review -> Freeze. |
| M6 | Blueprint | Not Started | Blueprint Library -> Blueprint Contract -> Blueprint Retrieval Engine -> Blueprint Unit Test -> Blueprint Integration Test -> Architecture Review -> Freeze. |
| M7 | Action | Not Started | Action Library -> Action Contract -> Action Retrieval Engine -> Action Unit Test -> Action Integration Test -> Architecture Review -> Freeze. |

## Final Principle

RMP development is Guide-driven.

Not prompt-driven.

Not AI-driven.

The guide is the project's development truth. Every engine, prompt, library, test, and milestone must obey it first.
