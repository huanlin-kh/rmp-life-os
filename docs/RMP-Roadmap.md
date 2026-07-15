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

## CBP1: Planning Data Foundation

Status: Frozen

Goal:

- Establish planning knowledge, contracts, JSON Schemas, state transitions, and cross-language fixtures.

Rules:

- Build beside frozen M1-M6 modules.
- Do not implement persistence, UI, or AI in CBP1.
- CBP1 must pass `npm run gate:planning` before Phase 2 begins.

Freeze requirement:

- `npm run test:planning:phase1`

## CBP2: Planning Local Persistence

Status: Frozen

Goal:

- Persist the frozen Planning aggregate, Events, versions, and generation audit records locally without changing CBP1 semantics.

Rules:

- Follow the Dashboard and MDS sequence before implementation.
- Build only on the frozen CBP1 Contract and state machine.
- Do not add Planning UI or real AI in CBP2.

Freeze requirement:

- `npm run test:planning:persistence:full`

## CBP3: Planning Mock Flow

Status: Frozen

Goal:

- Connect the approved Planning hierarchy and progressive generation timing through the SwiftUI delivery flow using typed mock data only.

Rules:

- Follow the Dashboard and MDS sequence before implementation.
- Use `PlanningCoordinator` as the unique orchestration entry.
- Build on frozen CBP1 and CBP2 Contracts; do not call real AI or add remote sync.
- Next.js remains test, preview, and Mock support only; it must not become a second product entry.

Freeze requirement:

- `npm run test:planning:mock:full`

## CBP4: Growth Path AI

Status: Current

Goal:

- Replace only the growth-path mock responsibility with schema-validated, versioned AI generation while preserving the frozen CBP3 flow and Coordinator boundary.

Rules:

- Follow the Dashboard and full MDS sequence before implementation.
- Do not start Engine or provider integration before the CBP4 Knowledge Library and Contract pass.
- Do not implement positioning, Quest, Milestone, Step, or dynamic replanning AI as part of the CBP4 growth-path scope.
- CBP4 is only the allowed next module; this roadmap status does not constitute implementation.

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
