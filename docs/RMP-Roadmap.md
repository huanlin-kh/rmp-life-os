# RMP Roadmap

RMP roadmap is milestone-gated.

Every milestone must follow the same order:

```text
Library
↓
Contract
↓
Engine
↓
Unit Test
↓
Integration Test
↓
Architecture Review
↓
Freeze
```

No step may be skipped.

## Fixed Milestone Gate

1. Library
2. Contract
3. Engine
4. Unit Test
5. Integration Test
6. Architecture Review
7. Freeze

Rules:

- Library must exist before Contract.
- Contract must exist before Engine.
- Engine must return only Contract-approved patches.
- Unit Test must pass before Integration Test.
- Integration Test must pass before Architecture Review.
- Architecture Review must pass before Freeze.
- Frozen milestones may only change through Freeze Policy exceptions.
- Retrieval modules must read Library data only; they must not freely generate Library data.
- Engines must not save state, mutate `ConversationState`, modify `currentStep`, or call other Engines.

## M1: Kernel + Result Clarification

Status: Frozen

Scope:

1. ConversationState
2. StateTransition
3. EngineContract
4. AcceptanceTest
5. Intent Engine
6. Result Library
7. Result Retrieval Engine
8. Result Confirm Engine

Freeze requirement:

- `npm run test:m1`

## M2: Verification

Status: Frozen

Milestone order:

1. Verification Library
2. Verification Contract
3. Verification Engine
4. Verification Unit Test
5. Verification Integration Test
6. Architecture Review
7. Freeze

Rules:

- Verification Engine maps selected result data to `verificationGoal`.
- Verification Engine must not return `stages`, `currentPosition`, `blueprint`, or `currentAction`.

## M3: Stage

Phase: 2

Status: Frozen

Goal:

- Convert `verificationGoal / resultCandidateId / verificationTemplateId` into a fixed `StageRoute` from Stage Library.

Milestone order:

1. Stage Library
2. Stage Contract
3. Stage Retrieval Engine
4. Stage Unit Test
5. Stage Integration Test
6. Architecture Review
7. Freeze

Rules:

- Stage Retrieval Engine reads Stage Library only.
- Stage Retrieval Engine returns only `{ stages }`.
- Stage Retrieval Engine must not return `currentPosition`, `blueprint`, `currentAction`, or `currentStep`.
- Stage System changes must pass `npm run test:m3` before merge.

Freeze requirement:

- `npm run test:m3`

## M4: Position

Phase: 3

Status: Frozen

Goal:

- Evaluate the active position from fixed stage rules and user evidence.

Milestone order:

1. Position Library
2. Position Contract
3. Position Evaluation Engine
4. Position Unit Test
5. Position Integration Test
6. Architecture Review
7. Freeze

Rules:

- Position Evaluation Engine returns only:

```ts
{
  currentStageId: string;
  currentPosition: PositionResult;
}
```

- Position Evaluation Engine must not generate `stages`, `blueprint`, `currentAction`, or `currentStep`.

- Position System changes must pass `npm run test:m4` before merge.

Freeze requirement:

- `npm run test:m4`

## M5: Blueprint

Phase: 4

Status: Frozen

Goal:

- Retrieve the blueprint for the evaluated position.

Milestone order:

1. Blueprint Library
2. Blueprint Contract
3. Blueprint Retrieval Engine
4. Blueprint Unit Test
5. Blueprint Integration Test
6. Architecture Review
7. Freeze

Rules:

- Blueprint Retrieval Engine reads Blueprint Library only.
- Blueprint Retrieval Engine returns only `{ blueprint }`.
- Blueprint Retrieval Engine must not save state, modify `currentStep`, call Action, generate `currentAction`, or modify upstream state.
- Blueprint System changes must pass `npm run test:m5` before merge.

Freeze requirement:

- `npm run test:m5`

## M6: Action

Phase: 5

Status: Frozen

Goal:

- Retrieve the current action from the selected blueprint step.

Milestone order:

1. Action Library
2. Action Contract
3. Action Retrieval Engine
4. Action Unit Test
5. Action Integration Test
6. Architecture Review
7. Freeze

Rules:

- Action Retrieval Engine reads Action Library only.
- Action Retrieval Engine returns only `{ currentAction }`.
- Action Retrieval Engine must not modify `blueprint`, `currentPosition`, `stages`, or `currentStep`.
- Action / Execution System changes must pass `npm run test:m6` before merge.

Freeze requirement:

- `npm run test:m6`

## Closed Beta Preparation

Status: Current

Goal:

- Prepare the frozen M1-M6 RMP core loop for closed beta validation.

## Technical Architecture v1.1

Status: Frozen Canonical Technical Architecture

Scope:

- five-layer system architecture and Domain boundaries;
- Kernel / CSE / Engine / Projection authority rules;
- SwiftUI, TypeScript RMP Core, Repository, Persistence, AI Gateway, Event, Security, and Deployment boundaries;
- Personal Evolution Runtime cross-layer mapping;
- Evolution Orchestrator, Model Alignment Projection, four semantic contracts, and Prediction–Reality–Correction flow;
- Local-first MVP and ten-year evolution constraints.

Freeze evidence:

- `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md`;
- `docs/TechnicalArchitectureV1.1Review.md`;
- `docs/TechnicalArchitectureV1.1FreezeRecord.md`;
- `tests/kernel/technical-architecture-v1.1.acceptance.test.ts`.

Technical Architecture v1.1 may serve as the formal upstream for future Database Design and API Design, but this record does not authorize either activity. `Closed Beta Preparation` remains the Dashboard's Allowed Next Step, M1–M6 remain Frozen, and M7 remains locked.

## Personal Evolution Architecture Phase 0

Status: Frozen Architecture

Scope:

- governed Experience Submission and Accepted Life Event protocol boundary;
- CSE atomic commit and Life Event Bus relationship;
- Personal Evolution Runtime component relationship;
- Evolution State Projection;
- Human Governance Layer;
- dynamic Value Model formation;
- AI Companion, Second Self, and Future Simulation authority boundaries.

Freeze evidence:

- `docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.1.md`;
- `docs/PersonalEvolutionArchitectureReview.md`;
- `tests/kernel/personal-evolution-architecture.acceptance.test.ts`.

Phase 1 remains unauthorized. This architecture record does not change `Closed Beta Preparation` as the Dashboard's Allowed Next Step. When a future Dashboard explicitly opens implementation, work must begin with the Experience Submission Knowledge Library and follow the full MDS sequence.

## Personal Evolution Intelligence Architecture v3.0

Status: Frozen Unified Architecture

Scope:

- canonical unified architecture and succession index;
- Personal Intelligence OS, Personal Evolution Theory, Personal Evolution Architecture, Kernel / CSE, and RMP Life OS relationship;
- ten governed semantic roles and their existing authority mappings;
- Challenge, Capability, Identity, Evolution Quality, Velocity, Reinforcement, and Personal Evolution Assets boundaries;
- current MVP and ten-year architecture separation.

Authority preservation:

- existing Frozen domain documents remain authoritative in their detailed domains;
- Kernel remains the single semantic fact and rule system;
- CSE remains the single semantic commit authority;
- no new Entity, Engine, database authority, product module, or milestone is opened.

Freeze evidence:

- `docs/RMP-Life-OS-Personal-Evolution-Intelligence-Architecture-v3.0.md`;
- `docs/PersonalEvolutionIntelligenceArchitectureV3Review.md`;
- `docs/PersonalEvolutionIntelligenceArchitectureV3FreezeRecord.md`;
- `tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts`.

This record does not authorize implementation. `Closed Beta Preparation` remains the Dashboard's Allowed Next Step, M1–M6 remain Frozen, and M7 remains locked.

## Engineering Foundation EF0-A2: Application Contract Foundation

Phase: 0

Status: FROZEN

Version: 1.0.0

Baseline: `fcfa5f47e2c02264bddc8615101f917a38f9e6d9`

Scope:

- Planning Intent and Query;
- Query Result, ViewState, and public Error Contract;
- TypeScript semantic authority;
- JSON Schema structural authority;
- Swift client mirror;
- shared fixture and serialization parity.

Freeze evidence:

- `docs/EngineeringFoundation/EF0-A2-Freeze-Evidence-Report.md`;
- `docs/EngineeringFoundation/EF0-A2-Freeze-Decision-Record.md`;
- `docs/EngineeringFoundation/EF0-A2-Final-Freeze-Closure-Report.md`;
- `tests/kernel/ef0-a2-application-contract/ef0-a2-freeze.acceptance.test.ts`.

Runtime is not included. EF0-A3 requires a separate Human Authorization Request; it is not opened by this record. M7 remains locked.

## Engineering Foundation EF0-A3: Application Boundary Foundation

Phase: 0

Status: FROZEN

Boundary Version: 1.0.0

Baseline: `1bb40f4f186337c8bac8f2f71a807145743e8c95`

Scope:

- Planning Application Session and request lifecycle boundary;
- Planning Intent Handling and Entry Handler;
- closed Entry Authorization Result;
- governed SwiftUI Planning entry;
- application-owned composition and Existing Flow bridge;
- EF0-A3 / EF0-A3-B boundary regression.

Freeze evidence:

- `docs/EngineeringFoundation/EF0-A3-Implementation-Report.md`;
- `docs/EngineeringFoundation/EF0-A3-B-Integration-Evidence-Report.md`;
- `docs/EngineeringFoundation/EF0-A3-Freeze-Decision-Record.md`;
- `docs/EngineeringFoundation/EF0-A3-Final-Freeze-Closure-Report.md`;
- `tests/kernel/ef0-a3-application-boundary/ef0-a3-freeze-closure.acceptance.test.ts`.

EF0-A4 is not authorized. The only permitted next Foundation governance action is a separate `EF0-A4 Authorization Request`; M7 remains locked.

## M7: Feedback

Status: Not Started

Milestone order:

1. Feedback Library
2. Feedback Contract
3. Feedback Engine
4. Feedback Unit Test
5. Feedback Integration Test
6. Architecture Review
7. Freeze

Rules:

- Feedback Engine returns only feedback patch data.
- Feedback Engine must not modify `currentStep`.

## Phase 0 Product Boundary and Governance Foundation

Status: **COMPLETE / FROZEN / GREEN**

Accepted Candidate:

- SHA: `56b196977867f3da0e82676c1e3e96aa07e209ab`;
- Tree: `ed326ac53e66d289887237cf2c2d4a3e0c67a461`.

Completed scope:

- Gate 1 AI Boundary Closure;
- Gate 2 Persistence Boundary Closure;
- Gate 3 Legacy Classification and Isolation;
- Gate 4 Governance Runtime Audit Trail;
- MVP-T01 through MVP-T09 Human-accepted evidence chain;
- reproducible double-clean Phase 0 engineering regression;
- Phase 0 formal four-dimension acceptance and Human Final Freeze.

M7 remains Not Started and LOCKED. Phase 0.5, Production Activation and every
successor Phase remain unauthorized. A separate Dashboard governance opening is
required before any successor work.

## Phase 0.5 Application Integration Boundary

Status: **COMPLETE / FROZEN / GREEN**

MVP-T11 through MVP-T15 are PASS / HUMAN ACCEPTED. The frozen integration
object is Candidate `0bc6bce40247401e0089eb88c90907e9aa2d89a8`, Tree
`4b4ea2ce91553bae95a6a7c821290c16b84de5a1`. One Composition Root and Session,
one SwiftUI Intent entry, safe Application ViewState/error mapping and the
production flow are formally integrated and replay-verified.

This record does not open a successor. MVP-T16 and Phase 0.75 remain NOT
AUTHORIZED; M7 remains LOCKED. Any successor requires a separate Formal Task
Card, exact Manifest and Human governance decision.

## Release Path

```text
M1 Freeze
↓
M2 Freeze
↓
M3 Freeze
↓
M4 Freeze
↓
M5 Freeze
↓
M6 Freeze
↓
Closed Beta
↓
Open Beta
↓
V1.0
```

## Final Principle

RMP is:

```text
Kernel + Library + Retrieval + Patch
```

RMP is not:

```text
Free-generation AI chat
```
