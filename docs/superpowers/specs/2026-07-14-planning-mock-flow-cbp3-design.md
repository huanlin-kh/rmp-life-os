# Planning Mock Flow (CBP3) Design

Status: APPROVED

Date: 2026-07-14

Milestone: CBP3

Depends on: Frozen CBP1 Planning Data Foundation and frozen CBP2 Planning Local Persistence

## 1. Goal

Deliver the complete native mock planning chain without a network or real model call:

```text
Goal Input
→ Goal Understanding
→ Growth Stage Selection
→ Optional Position Follow-up
→ Quest Generation Transition
→ Current Quest
→ Milestones
→ Steps
→ Add to Today
```

The existing `StarterGuidePage` product entry delegates into the new flow. The user sees one core question per page, while typed contracts, legal transitions, version history, recovery, and mock generation remain behind `PlanningCoordinator`.

## 2. MDS Boundary

CBP3 is a new RMP module and follows the complete sequence:

```text
Planning Mock Flow Knowledge Library
→ Planning Mock Flow Contract
→ Planning Mock Flow Engine
→ Unit Test
→ Integration Test
→ Architecture Review
→ Freeze
```

The Knowledge Library defines route order, generation timing, screen questions, retry rules, and forbidden transitions. The Contract defines commands, screen-specific presentation DTOs, mock candidates, effects, and errors. The Engine is pure: it maps validated flow state plus a command to a typed transition/effect plan. It does not call SwiftUI, the Repository, an AI service, a clock, or the Action system.

`PlanningCoordinator` is an application orchestrator, not the Engine. It executes Engine effects through injected adapters, validates returned candidates, persists confirmed domain versions, and publishes display state.

## 3. Runtime Architecture

```text
StarterGuidePage
→ PlanningMockFlowContainer
→ PlanningCoordinator.send(command)
→ PlanningMockFlowEngine.transition(state, command)
→ PlanningMockAdapter / PlanningRepository / PlanningClock / MockTodayActionGateway
→ candidate validation and legal aggregate transition
→ CBP2 immutable commit
→ screen-specific PlanningMockFlowViewState
→ SwiftUI
```

Runtime ownership remains:

- SwiftUI is the only delivery surface.
- TypeScript owns Knowledge Library, Contract, JSON Schema, and authoritative transition fixtures.
- Swift mirrors the CBP3 Contract and pure transition behavior because the native app does not execute TypeScript.
- JSON fixtures prove TypeScript/Swift parity for valid and invalid flows.
- Next.js remains test and preview support only.

No View may call a mock/AI adapter, Repository, `FileManager`, `UserDefaults`, SwiftData, legacy planning store, or existing AI service. No View assigns a domain status or constructs fallback business data.

## 4. Components

### 4.1 Planning Mock Flow Knowledge Library

The TypeScript library is the single knowledge source for:

- the nine routes and their legal forward/back edges;
- the core question for every content route;
- required aggregate facts before a route becomes legal;
- progressive generation timing;
- loading, empty, failed, retrying, and stale behavior;
- maximum three positioning follow-up questions;
- duplicate-command protection;
- resume route derivation;
- forbidden future-Quest and eager-detail behavior.

It contains no UI layout, Swift code, Engine, mock copy, AI prompt, persistence code, or provider rule.

### 4.2 Planning Mock Flow Contract

CBP3 adds a separate contract instead of modifying frozen CBP1 types. It defines:

- `PlanningMockFlowRoute`;
- `PlanningMockFlowStatus`;
- `PlanningMockFlowCommand`;
- `PlanningMockFlowState`;
- `PlanningMockFlowEffect`;
- `PlanningMockFlowTransitionPlan`;
- screen-specific presentation DTOs;
- mock request and candidate envelopes;
- redacted public errors;
- retry and request-fingerprint metadata.

The view-state presentation is a discriminated union. A route can carry only its matching DTO. Public DTOs cannot contain raw model response, provider name, prompt version, validation diagnostics, absolute paths, Repository handles, or domain mutation closures.

### 4.3 Planning Mock Flow Engine

The Engine is deterministic and pure. It:

- rejects commands that are illegal for the current route/status;
- rejects duplicate command IDs;
- returns explicit effects such as `requestGoalAnalysis`, `requestPositionResolution`, `requestQuest`, `requestMilestones`, `requestSteps`, `persistConfirmedAggregate`, or `linkMockTodayAction`;
- never performs an effect;
- derives the next content route only from confirmed aggregate facts;
- keeps back navigation separate from domain rollback;
- represents request completion, failure, retry, and stale output explicitly.

The Swift mirror consumes the same transition fixtures. It may not introduce a Swift-only transition edge.

For native domain mutation, CBP3 provides a pure Swift reducer beside, not inside, frozen CBP1. It accepts `PlanningContractAggregate` plus the authorized CBP1 command subset and returns a proposed aggregate and Events. Shared sequence fixtures are generated from the authoritative TypeScript state machine and require byte-equivalent observable results, so Swift cannot invent a domain shortcut. The reducer performs no save; the Coordinator persists only its validated proposal.

### 4.4 PlanningCoordinator

`PlanningCoordinator` is the only planning orchestrator and exposes:

```text
read-only viewState
send(PlanningMockFlowCommand)
resume()
```

It serializes commands, prevents repeated taps from starting duplicate work, executes Engine effects, and records the active request fingerprint. Candidate acceptance follows:

```text
adapter result
→ JSON/Contract validation
→ business validation
→ active request fingerprint check
→ legal aggregate transition
→ Repository save
→ publish new ViewState
```

If validation or saving fails, the last confirmed aggregate remains active. The Coordinator publishes a redacted retryable or non-retryable error and never exposes storage or provider diagnostics to the View.

### 4.5 PlanningMockAdapter

The adapter implements deterministic asynchronous generation for exactly these requests:

- goal analysis and 3–8 Stage skeleton;
- primary position options;
- zero to three follow-up questions;
- resolved completed/current/upcoming Stage IDs;
- exactly one current Quest;
- 3–6 Milestones for the current Quest;
- Steps for one opened Milestone only.

Mock content comes from versioned JSON scenario fixtures. It is not assembled inside Views. The canonical happy-path scenario is `上架 RMP Life OS` with a 180-day deadline. Additional scenarios cover follow-up, empty, malformed, timeout, stale, persistence failure, and relaunch.

### 4.6 Repository and Today Action Boundaries

The Coordinator accesses CBP2 through a narrow repository protocol whose production implementation delegates to `PlanningFileRepository`. Integration tests use a temporary real filesystem root. Relaunch loads the latest valid aggregate and derives the legal resume route.

CBP3 does not modify frozen M6. `MockTodayActionGateway` returns a deterministic mock `taskItemId`; the Coordinator creates exactly one Planning-side `TodayActionLink` referencing the selected Step. Real creation of an M6 Action item remains a separately authorized integration. This is an explicit CBP3 narrowing of the final-product acceptance rule, not a claim that real Action integration is complete.

### 4.7 Clock

`PlanningClock` supplies current time and the minimum three-second Quest-generation transition. Production uses a real clock; tests use a controllable clock and never sleep for three seconds. Timeout remains distinct from the minimum presentation duration.

## 5. Page Flow

### 5.1 Goal Input

Core question: “我要完成什么？”

The page collects goal, deadline, and optional context. Submission is disabled until goal and deadline are valid. Repeated taps resolve to one command ID and one active request.

### 5.2 Goal Understanding

Core question: “系统理解得对吗？”

The page shows original goal, normalized goal, observable success definition, compact path, and material warnings. It does not show the full background graph or future detailed tasks. Reinterpretation starts a new request and preserves the last confirmed version.

### 5.3 Growth Stage Selection

Core question: “我现在在哪里？”

The page presents 3–8 evidence-based descriptions plus “都不符合”. A plain internal Stage label is insufficient. Confirmation either resolves position or opens one follow-up question.

### 5.4 Position Follow-up

The page shows one evidence question and 3–5 choices. The session contains at most three questions. Low confidence cannot create a Quest.

### 5.5 Quest Generation Transition

The page reflects actual asynchronous generation and stays visible for at least three seconds through `PlanningClock`. It supports timeout and retry. A stale response cannot move the route.

### 5.6 Current Quest

Core question: “眼下应该攻克什么？”

The page shows exactly one Quest, why it is current, completion criteria, and estimated scope. Future Quests and Milestone/Step detail are absent. Entering the Quest requests its Milestones.

### 5.7 Milestones

Core question: “怎样算过关？”

The page shows 3–6 observable outcomes. Opening one Milestone requests Steps for only that Milestone. CBP3 does not implement completion Evidence or dynamic redecomposition.

### 5.8 Steps

Core question: “现在具体怎么做？”

The page shows ordered executable Steps, estimated minutes, completion criterion, and one recommendation. User selection may create one Today Action link. Reorder, delete, manual add, and real regeneration remain outside the minimal CBP3 happy path even if legacy screens currently expose them.

### 5.9 Add to Today

Core question: “今天先做哪一步？”

The selected Step is referenced, not copied or rewritten. The mock gateway creates one deterministic task identifier, the Planning aggregate gains one `TodayActionLink`, and the page shows success. Repeated submission remains idempotent.

## 6. Navigation and Resume

- Route is derived from legal flow state and confirmed aggregate facts; no View owns a page counter.
- Back changes presentation route only. It never deletes a commit or silently rolls back a confirmed aggregate.
- Unconfirmed goal input may be edited locally.
- Relaunch uses CBP2 recovery, then derives the last legal screen.
- A recovered aggregate with a running request resumes as retryable/stale; CBP3 never fabricates a success.
- Existing `StarterGuidePage` remains the product entry and delegates to `PlanningMockFlowContainer`. No debug-only second product route is introduced.

## 7. Failure Semantics

All applicable routes support loading, content, empty, failed, retrying, stale, and back behavior.

- Empty candidate: no domain write; show an empty state with retry.
- Malformed candidate: mark generation invalid; preserve confirmed data.
- Timeout: cancel the active mock request; preserve confirmed data; allow retry.
- Network use: prohibited, so any network symbol in CBP3 is an architecture failure.
- Stale fingerprint: discard output and leave the current route unchanged.
- Save failure: do not publish the proposed aggregate; display the last confirmed ViewState.
- App exit: no special in-memory recovery claim; resume only from durable CBP2 state.
- Retry: create a new request ID, fingerprint, and audit entry.
- Return: never deletes a confirmed version.

Errors shown to the user contain only a stable code, safe message, and retryability. Raw adapter and filesystem errors remain internal.

## 8. Existing UI Reuse

CBP3 may reuse visual primitives and focused child views from the current Starter Guide and Territory Planning screens. Reuse is allowed only when the component accepts display DTOs and callbacks. Existing screens that call `PathStagePlanningAIService`, `TerritoryPlanningPositionAnalysisAIService`, `TerritoryPlanningStageAIService`, `TerritoryPlanningStepAIService`, persistence, or legacy stores are not reused as orchestration units.

Migration is incremental:

1. `StarterGuidePage` delegates to the new container.
2. New route pages reuse existing visual components where their dependencies are clean.
3. Legacy planning flows remain untouched unless required to remove a second entry into the new chain.

No unrelated redesign or broad cleanup is part of CBP3.

## 9. Test Strategy

### Knowledge and Contract

- Library integrity covers routes, edges, questions, prerequisites, progressive generation, retries, and forbidden eager generation.
- JSON Schema rejects wrong route/presentation pairs, unknown fields, free-form diagnostics, missing request fingerprints, and unsafe errors.
- Shared fixtures contain valid happy/follow-up/resume flows and invalid skipped/eager/stale/duplicate flows.

### Engine Unit

- Every legal command/route edge passes.
- Every undocumented edge fails without mutation.
- Duplicate command IDs produce no second effect.
- Back does not change aggregate version.
- Request, success, failure, retry, and stale lifecycles are closed.

### Integration

- Complete Goal-to-Mock-Today-Link happy path without network.
- Optional positioning follow-up path.
- Empty, malformed, timeout, retry, and stale candidate paths.
- Save failure preserves the previous confirmed version.
- Relaunch restores the correct legal route.
- Opening one Milestone generates no Steps for another Milestone.
- Repeated Add to Today produces exactly one link.

### Architecture

- `PlanningCoordinator` is the only orchestration entry.
- Views contain no adapter, AI service, Repository, persistence, or domain status mutation.
- Engine is pure and contains no I/O.
- Mock data is fixture-backed and absent from View source.
- CBP1 and CBP2 frozen artifacts remain unchanged unless their Architecture Review or Regression fails and an exact exception is recorded.
- M1–M6 frozen modules remain unchanged.
- No first-pass future Quest, Milestone, or Step generation exists.
- No reward, pet, battle report, cottage, alliance, social, remote sync, or real model behavior enters CBP3.

### Completion Verification

CBP3 completion requires focused TypeScript and Swift tests, shared-fixture parity, CBP1 and CBP2 regression pipelines, M1–M6 regression, Golden Dataset, lint and diagnostic comparison, a clean iOS Simulator Debug build, an Architecture Review, and a reproducible manual acceptance path.

## 10. Manual Acceptance Path

Use goal `上架 RMP Life OS` with a 180-day deadline:

```text
open Starter Guide
→ enter goal and deadline
→ confirm normalized goal and summary path
→ choose 正在进行核心开发
→ choose 核心流程已经跑通
→ observe the real three-second Quest transition
→ open the single current Quest
→ view 3–6 Milestones
→ open one Milestone
→ select 收集20条跨领域失败案例
→ add it to Today
→ relaunch and resume at the legal confirmed route
```

No step makes a network request. The Today result is a Planning-side mock link, not a claim of real M6 Action creation.

## 11. Explicitly Deferred

- Real model endpoints, prompts, prompt versions, and provider selection.
- Real M6 Action item creation and Evidence completion.
- SwiftData replacement and legacy `UserDefaults` migration.
- Remote sync, accounts, and multi-device conflicts.
- User correction, version comparison UI, rollback UI, and dynamic replanning.
- Milestone/Step completion, reorder, delete, manual add, and AI redecomposition.
- Rewards, pets, battle reports, cottage, alliance, social, multiplayer, and feedback M7.

## 12. Success Criteria

CBP3 is complete only when:

1. Dashboard shows CBP3 green and frozen after all seven MDS steps.
2. The existing Starter Guide entry runs the full typed mock chain without a network call.
3. UI reads view state and emits commands only.
4. Progressive generation timing is enforced by tests and runtime behavior.
5. Every confirmed transition is durably versioned through CBP2.
6. Failure, retry, stale response, return, and relaunch preserve the last confirmed version.
7. Swift and TypeScript accept and reject the same flow fixtures.
8. The final iOS Debug build succeeds with no CBP3 warning.
9. The manual path is reproducible.
10. No real AI, real M6 write, remote sync, or unrelated feature is introduced.
