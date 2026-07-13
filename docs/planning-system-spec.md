# RMP Planning System Product Specification

Status: DESIGN APPROVED

## 1. Product Goal

Build one planning chain for Closed Beta:

```text
User Goal
→ AI Goal Understanding
→ Growth Stages
→ Starting Position
→ Current Quest
→ Milestones
→ Key Steps
→ Today Action
```

The product keeps complexity in the system and presents one decision at a time to the user.

## 2. Canonical Language

| Domain model | User-facing term |
| --- | --- |
| Goal | 人生目标 |
| Roadmap | 成长路径 |
| Stage | 成长阶段 |
| Quest | 当前关卡 |
| Milestone | 通关目标 |
| Step | 关键步骤 |

Do not introduce competing names such as Boss, chapter, capability tree, task tree, or level when referring to this hierarchy.

## 3. Runtime Ownership

- SwiftUI is the product delivery surface.
- TypeScript RMP Core is authoritative for contracts, state transitions, schemas, and shared fixtures.
- JSON Schema is the cross-language boundary.
- Swift uses mirror types and validates against the same fixtures; the native app does not depend on TypeScript at runtime.
- Next.js is limited to tests, previews, and mock harnesses. It is not a second product entry.

## 4. Single Entry Point

`PlanningCoordinator` is the only planning orchestrator.

```text
SwiftUI View
→ PlanningCommand
→ PlanningCoordinator
→ Contract and transition validation
→ Repository / AI Adapter / legacy Adapter
→ PlanningStore
→ PlanningViewState
→ SwiftUI View
```

Views must not call AI services, write persistence, assign domain status, or assemble business fallback content.

Existing entry points such as `StarterGuidePage` and `HomeView.finishStartingPointPositioning` must delegate to the coordinator when migrated. Frozen M1–M6 modules remain unchanged unless a Freeze Exception is approved.

## 5. Generation Timing

- Initial planning creates Goal, Roadmap, and a 3–8 Stage skeleton only.
- Positioning resolves completed, current, and upcoming Stages.
- A single current Quest may be generated only after positioning resolves.
- Milestones are generated only after the user enters or activates the current Quest.
- Steps are generated only after the user opens one Milestone.
- Initial planning must never generate all future Quests, Milestones, or Steps.

The existing route-enrichment path that pre-generates multiple expedition levels is legacy behavior and must not be called by the new planning flow.

## 6. Functional Flow

### Goal input

The user supplies a goal, completion deadline, and optional context. The system validates that a goal and deadline are present before submission.

### AI understanding

The system normalizes the goal, defines observable success, classifies the domain and path type, creates the Stage skeleton, and produces a compact summary path. The user sees the original goal, normalized goal, success definition, summary path, and material warnings.

### Starting position

The user selects one evidence-based Stage description. If confidence is insufficient, the system asks one to three evidence-based follow-up questions. The result contains completed Stage IDs, exactly one current Stage ID, upcoming Stage IDs, and confidence.

### Current Quest

The system generates exactly one Quest from the confirmed position, remaining time, completed evidence, and user context. The Quest explains its outcome, why it is current, completion criteria, and estimated scope.

### Milestones

The current Quest is decomposed into three to six outcomes with observable completion evidence. Milestones are outcomes, not actions.

### Steps

One selected Milestone is decomposed into executable Steps. Each Step contains an instruction, completion criterion, estimated duration, order, and recommendation state.

### Today Action

The user selects one Step and creates a link to the existing Action system. The Step is not copied or rewritten. Completion returns through the existing Evidence path before advancing Step, Milestone, or Quest state.

## 7. Local-First Closed Beta

- Planning data, version history, AI generation audit, and correction history are stored locally first.
- SwiftData is the native persistence implementation.
- A repository abstraction prevents UI and orchestration from depending on SwiftData directly.
- A `PlanningSyncGateway` boundary is reserved for future cloud sync, but Closed Beta does not implement accounts, remote storage, or multi-device conflict resolution.
- Existing `UserDefaults` planning data is migrated idempotently and remains recoverable until migration is verified.

## 8. Delivery Phases

1. Planning Knowledge Library, Contract, JSON Schema, state machine, shared fixtures, and tests.
2. Local persistence, repositories, migration, transactions, and recovery.
3. Complete SwiftUI flow using mock data only.
4. Goal normalization, routing, path architecture, compression, and output validation.
5. Positioning questions and starting-position resolution.
6. Current Quest, Milestone, and Step generation.
7. Validation, user correction, version comparison, rollback, and dynamic replanning.

Every new module follows the full MDS sequence before the next dependent module begins.

## 9. Required Failure Scenarios

The design and acceptance suite must cover abstract, multi-goal, and unverifiable input; a deadline that is too short; nonlinear and parallel paths; None of These during positioning; progress that does not fit the generated path; incorrect AI stages; disagreement with the current Quest; missing Milestones; user-created Steps; malformed JSON; timeout; network interruption; Goal or deadline changes; and app exit followed by resume.

Failures preserve the last confirmed version. Retry creates a new request and audit record.

## 10. Out of Scope

- Focus mode, rewards, battle reports, pets, cottage, alliance, social sharing, or multiplayer.
- Multiple simultaneous life mainlines in the MVP UI.
- Full future Quest generation.
- Multi-track graph visualization.
- Automatic completion-date prediction.
- Cloud sync and multi-device conflict resolution.
- Long-term AI memory.
- Feedback Engine M7.

## 11. Product Invariants

- One page answers one core question.
- One active Roadmap has exactly one current Stage.
- One Goal has at most one active current Quest.
- AI output is a candidate until contract and transition validation succeed.
- Regeneration creates a version; it never silently overwrites confirmed user data.
- UI never depends on free-form model text.
- No work may bypass the Dashboard, MDS, tests, or the coordinator entry point.
