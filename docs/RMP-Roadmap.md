RMP-Freeze-Exception-V1: {"id":"CBP2-EX1","parent":"CBP2","status":"Frozen","trigger":"Failed Architecture Review","baseline":"18587768ebc0a9805ee8af4941de72523ad1b720","scopeHash":"d96ebe7cfe2af9b33cf3313540d0433be05708a2e7efde45a03ae595a30f57a9","restrictionsHash":"834a94c9c4be2ce9b58b4eb85d2b2ed7d5ec4e6304d74aa26965e33de96dab8f"}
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

This record does not authorize implementation. After the certified CBP2-EX1 integration, the Dashboard narrows `Closed Beta Preparation` to its next governed sub-milestone, Growth Path AI (CBP4); M1–M6 remain Frozen and M7 remains locked.

## Conceptual System Architecture v1.0

Status: Frozen Canonical Conceptual System Architecture

Implementation Authority: NONE

Delivery Milestone: Growth Path AI (CBP4) remains unchanged

`CSA-V1-EX1` is limited to the two-stage documentation governance below. Database Design, API Design, and M7 remain unauthorized. Runtime, Kernel, Technical Architecture, and M1–M6 Frozen modules remain unchanged.

Only the named `Conceptual System Architecture v1.0` section is authorized to change; the byte-zero marker remains immutable.

Before explicit user freeze confirmation, `Status: APPROVED` authorizes only the candidate conceptual architecture and independent Architecture Review; it does not authorize any freeze-registration change.

After explicit user freeze confirmation, authorization is limited to the precisely enumerated freeze-registration changes: candidate metadata, review confirmation, Freeze Record, exception closure, the named FreezePolicy, Roadmap, and CHANGELOG sections or entries, and the dedicated acceptance test.

All freeze-registration changes and the Exception transition from `APPROVED` to `APPROVED AND CLOSED` must be completed in the same atomic commit; no intermediate open state is permitted, and Implementation Authority remains `NONE`.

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

## Freeze Exception: CBP2-EX1

Human-readable mirror only. Authorization comes exclusively from the exact byte-0 `RMP-Freeze-Exception-V1` record; this section cannot authorize or expand scope.

Parent: CBP2

Status: Frozen

Trigger: Failed Architecture Review

Goal:

- Add the approved SwiftData adapter and idempotent legacy migration without changing frozen CBP1 semantics or pretending this persistence work is CBP4.
- Preserve `PlanningCoordinator` as the unique formal Planning write entry and fail closed for legacy `.expedition` writes.

Approved reviews:

- `docs/PlanningSwiftDataExceptionArchitectureReview.md`
- `docs/PlanningCoordinatorCutoverExceptionArchitectureReview.md`

Scope:
- docs/PlanningSwiftDataExceptionArchitectureReview.md
- docs/PlanningCoordinatorCutoverExceptionArchitectureReview.md
- docs/PlanningSwiftDataKnowledgeLibrary.md
- docs/PlanningSwiftDataAdapterContract.md
- docs/PlanningSwiftDataArchitectureReview.md
- docs/Milestones/CBP2-EX1.md
- docs/CHANGELOG.md
- src/core/planning-swiftdata-knowledge-library/**
- src/core/planning-swiftdata-contract/**
- src/core/planning-swiftdata-engine/**
- tests/fixtures/planning-swiftdata/**
- tests/kernel/planning-swiftdata-*.test.ts
- tests/kernel/planning-legacy-migration.integration.test.ts
- tests/kernel/planning-mock-flow-architecture.acceptance.test.ts
- mylifeos/mylifeos/Models/PlanningSwiftData/**
- scripts/run-planning-swiftdata-*.sh
- scripts/test-planning-swiftdata-*.swift
- scripts/run-planning-legacy-file-source-swiftc.sh
- scripts/run-planning-legacy-file-source-tests.sh
- scripts/run-planning-legacy-migration-swiftc.sh
- scripts/run-planning-legacy-migration-tests.sh
- scripts/run-planning-legacy-userdefaults-swiftc.sh
- scripts/run-planning-legacy-userdefaults-tests.sh
- scripts/test-planning-legacy-file-source.swift
- scripts/test-planning-legacy-migration.swift
- scripts/test-planning-legacy-userdefaults.swift
- scripts/test-planning-persistence-bootstrap.swift
- docs/RMP-Roadmap.md
- docs/FreezePolicy.md
- docs/MilestoneDashboard.md
- mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift
- mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift
- mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift
- mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift
- mylifeos/mylifeos/Models/TerritoryPlanningBlueprintBridge.swift
- mylifeos/mylifeos/Views/HomeView.swift
- mylifeos/mylifeos/Views/StarterGuidePage.swift
- mylifeos/mylifeos/Views/InsightPageLayout.swift
- mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift
- mylifeos/mylifeos/Views/BlueprintPageLayout.swift
- mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift
- mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift

Restrictions:
- mylifeos/mylifeos/Views/StarterGuidePage.swift::struct-StarterGuidePage-only
- mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift::preloaded-resume-seam-only

Rules:

- The exception follows all seven MDS columns independently from CBP2 and CBP4.
- Frozen CBP1 contracts and the frozen CBP2 FileRepository implementation remain unchanged.
- The exact frozen entry-file scope above is replacement-only: bootstrap composition, Coordinator projection/Commands, removal of the duplicate positioning entry, visibly read-only unsupported `.expedition` editors, preloaded-container automatic-resume suppression with the default behavior preserved, and a pre-mutation fail-closed guard.
- Any newly discovered frozen callsite requires a governance update and approval before modification.
- No legacy deletion, post-cutover dual-write, remote sync, second active mainline, or CBP4 AI behavior is authorized.

## CBP4: Growth Path AI

Status: Current

Goal:

- Replace only the growth-path mock responsibility with schema-validated, versioned AI generation while preserving the frozen CBP3 flow and Coordinator boundary.

Rules:

- Follow the Dashboard and full MDS sequence before implementation.
- Do not start Engine or provider integration before the CBP4 Knowledge Library and Contract pass.
- Do not implement positioning, Quest, Milestone, Step, or dynamic replanning AI as part of the CBP4 growth-path scope.
- CBP4 is the normal route resumed after the Current CBP2-EX1 exception is Frozen; its roadmap status does not authorize implementation while the exception is Current.
- While CBP2-EX1 is Current, the generated Dashboard authorizes only CBP2-EX1.
- CBP4 remains registered so the generic gate reports an ordinary yellow result after the exception freezes; registration does not authorize early development.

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

## CSA-V1-EX2 Frozen Lifecycle Consistency Correction

Status: APPROVED AND CLOSED / FROZEN

Implementation Authority: NONE

`CSA-V1-EX2` is closed after the reviewed lifecycle-consistency wording and test-protection correction was atomically applied and frozen. The Roadmap byte-zero marker remains exactly unchanged, and `Growth Path AI (CBP4)` remains the Dashboard's exact and only Allowed Next Step. The correction grants no delivery or implementation authority.

Frozen evidence binds proposal baseline `0db357b2d95873b016878c698c277fe4a4d70a9a`, final correction review/evidence baseline `7709b48f93173db7e6f9b04ab17d830acd223cbd`, original reviewed candidate `f347f070cdf0acccd67ec9565fc1fd35675a51d1`, original canonical freeze commit `282f02fccef0cb9541b10d14e83895c59a8f9302`, and corrected canonical SHA-256 `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e` through `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md`.

After renewed explicit user correction freeze confirmation, the corrected canonical architecture and tests, review confirmation, new correction Freeze Record, exception closure, and named governance entries must occur in one atomic commit, transitioning `Status: APPROVED` to `Status: APPROVED AND CLOSED`.

The exact correction scope is lifecycle wording and test protection only; architecture semantics and the original twenty invariants are unchanged. The original Freeze Record remains immutable. The existing Conceptual System Architecture v1.0 freeze/change rule and all frozen authority boundaries remain in force. No Product, Theory, Runtime, Kernel, Technical Architecture, source, schema, dependency, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, or M7 change is authorized. Any future change requires a new Dashboard-authorized exception and full review, confirmation, regression, and atomic freeze lifecycle.

## CSA-V1-EX3 Refreeze Governance Evidence Correction

Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

`CSA-V1-EX3` corrects governance evidence only. The user's authorization to create and execute EX3 is not the later User Governance Evidence Freeze Confirmation. Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation.

Frozen facts remain: EX2 closure `284c2510cd1e6551b1ea99ff17ef0be0eb231473`; required EX2 closure parent `7709b48f93173db7e6f9b04ab17d830acd223cbd`; corrected canonical SHA-256 `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e`; original canonical freeze commit `282f02fccef0cb9541b10d14e83895c59a8f9302`. The exact four defects are stale contradictory post-closure EX2 Review prose, the unpreauthorized second FreezePolicy section, missing exact EX2 closure-parent binding, and missing exact CHANGELOG-entry isolation.

Before final confirmation, the canonical architecture, existing EX2 Review, original and EX2 correction Freeze Records, Dashboard, and unpreauthorized FreezePolicy section remain at their `284c2510cd1e6551b1ea99ff17ef0be0eb231473` blobs. The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority. After confirmation, exactly the nine Task 5 paths authorized by `docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md` change in one atomic commit, all nine changes occur together, and `Status: APPROVED` transitions atomically to `Status: APPROVED AND CLOSED`. The canonical path is never authorized.

This single pre-registered EX3 Roadmap section may only be updated in place after confirmation. The Roadmap byte-zero marker remains exactly unchanged, `Growth Path AI (CBP4)` remains the Dashboard's exact and only Allowed Next Step, Implementation Authority remains `NONE`, and no product or implementation work is authorized.

## CSA-V1-EX4 — EX3 Authorization Chain Remediation

Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

Final Refreeze Confirmation: PENDING

Authorization Provenance Correction: CONFIRMED BEFORE CORRECTION

Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION

Event A: the first external `确认`, before any EX4 file modification, authorized EX4 creation/execution and the then-six-path initial draft.

Event B: after work stopped on discovering the necessary seventh path, the second external `确认`, before that path changed, prospectively added the EX2 lifecycle test to form the seven-path initial commit.

Event C: the third external `确认`, before any provenance-correction modification, authorizes only this one-time correction across the same seven paths.

Event D: the fourth external `确认`, before any review-gap modification, authorizes only these two reviewed fixes across the same seven paths.

Event A did not alone authorize the final seven paths. Events A and B together authorized historical initial checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee`; Event C authorized provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af`; Event D authorizes only this review-gap closure. None is final refreeze confirmation.

`CSA-V1-EX4` prospectively replaces every current-authority claim made by EX3 AuthorizationBaseline V1–V4. Those records and their commits, including `65e8c8830e4fecc4b4fd76afa28f585827b97551`, remain immutable historical evidence with current authorization effect `NONE`.

Historical first-add checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee` and provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af` retain their exact parent/diff evidence but are not final current bytes. The current prospective authority checkpoint is the unique first commit after `e14d911a90719bc73c3e7244c75d89779adaf2af` that introduces the exact review-gap marker in the EX4 exception, has `e14d911a90719bc73c3e7244c75d89779adaf2af` as parent, and changes the same seven paths. Event D authorizes it; markers/prose/tests/commits do not self-authorize.

The complete EX4 exception, plan, and this section are immutable after the one-time review-gap closure checkpoint until one final confirmed atomic closure. The only preconfirmation stages are the exact proposal, independent review, and mechanical ReviewBaseline commits registered in the exception. Any new authorization defect stops work and requires new user authorization. This closure opens no V2/V3/V4/V5, successor baseline, or second correction.

The four EX3 defects and exact nine-path correction intent remain pending. No correction is applied in Task 1. The canonical architecture, Dashboard, MDS, original Freeze Record, and EX2 Freeze Record remain unchanged. The Roadmap byte-zero marker remains exactly unchanged, `Growth Path AI (CBP4)` remains the exact and only Allowed Next Step, and Implementation Authority remains `NONE`.

This is the only EX4 Roadmap section. It may change only in the final confirmed atomic closure; no second EX4 frozen section may be added.
