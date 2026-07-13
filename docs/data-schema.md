# RMP Planning Data Schema

Status: DESIGN APPROVED

## 1. Aggregate

```text
Goal
└── RoadmapVersion
    └── Roadmap
        └── Stage
            └── Quest
                └── Milestone
                    └── Step
                        └── TodayActionLink
```

PositioningSession, AIGeneration, UserCorrection, and PlanningEvent reference the aggregate without owning its hierarchy.

## 2. Shared Fields

Every persisted entity has a stable string ID, schema version, entity version, creation timestamp, and update timestamp. Ordered entities use explicit integer order values. References use IDs, never display titles.

## 3. Core Entities

### Goal

Fields: `id`, `originalText`, `normalizedText`, `successDefinition`, `deadline`, `optionalContext`, `status`, `activeRoadmapVersionId`, timestamps, schema version, and entity version.

```text
draft → analyzing → ready_for_positioning → active
active ↔ paused
active → completed
analyzing → draft
```

### Roadmap

Fields: `id`, `goalId`, `versionId`, `pathType`, `status`, `confidence`, `warnings`, tracks, loop metadata, and active Stage ID.

```text
generating → ready → active
active → replanning → active
ready/generating/replanning → failed
active → archived
```

A confirmed Roadmap remains `ready` while positioning is incomplete. Resolving the PositioningSession atomically assigns the current Stage, activates the Roadmap, and moves the Goal to `active`.

### Stage

Fields: `id`, `roadmapId`, `title`, `summary`, `stateBefore`, `stateAfter`, `goalContribution`, entry evidence, completion evidence, dependency IDs, parallel Stage IDs, `status`, and `order`.

```text
upcoming → current → completed
upcoming/current → skipped
```

An active Roadmap has exactly one current Stage.

### Quest

Fields: `id`, `goalId`, `roadmapVersionId`, `stageId`, `title`, `objective`, `whyNow`, `estimatedEffort`, completion criteria, `status`, and `generationId`.

```text
generating → ready → active
ready/active → blocked
blocked → active
active → completed
generating/ready/active/blocked → replaced
```

A Goal has at most one Quest that is generating, ready, active, or blocked.

### Milestone

Fields: `id`, `questId`, `title`, `objective`, completion evidence, dependency IDs, `status`, `order`, and `generationId`.

```text
locked → ready → active → completed
ready/active → skipped
```

### Step

Fields: `id`, `milestoneId`, `title`, `instruction`, completion criterion, estimated minutes, order, `status`, `isRecommended`, and `generationId`.

```text
pending → today → in_progress → completed
pending/today/in_progress → blocked
blocked → pending
today → pending
```

### PositioningSession

Fields: `id`, `goalId`, `roadmapVersionId`, primary selection, answers, current question index, completed/current/upcoming Stage IDs, confidence, follow-up reason, and `status`.

```text
collecting → needs_follow_up → resolved
collecting/needs_follow_up → failed
collecting/needs_follow_up → cancelled
```

### AIGeneration

Fields: generation, Goal, and target IDs; responsibility; request fingerprint; schema version; model; prompt version; provider request ID; raw response; parsed candidate; validation result; retry count; timestamps; latency; and `status`.

```text
queued → running → succeeded
running → invalid → retrying → running
running/retrying → failed
queued/running/retrying → cancelled
running → stale
```

## 4. History Entities

- `RoadmapVersion` stores an immutable snapshot, parent version ID, change reason, creation source, confirmation time, and activation status.
- `UserCorrection` stores target entity, original value, proposed value, reason, resulting version ID, and resolution status.
- `PlanningEvent` stores aggregate ID, command ID, actor, event type, source and destination status, payload, timestamp, and resulting aggregate version.
- `TodayActionLink` stores Step ID, existing TaskItem ID, creation time, and unlink time. Step content is not duplicated.

## 5. Command and Concurrency Rules

- Commands include command ID, aggregate ID, expected aggregate version, actor, timestamp, and payload.
- A version mismatch rejects the command and returns a stale-state error.
- The state machine produces Events; repositories persist state and Events in one transaction.
- AI candidates never mutate persistence directly.
- Request fingerprint and generation ID are checked before accepting a candidate.

## 6. Contract Artifacts

TypeScript owns:

```text
src/core/planning-knowledge-library/
src/core/planning-contract/
src/core/planning-state-machine/
tests/fixtures/planning/
```

Schemas cover the aggregate, every AI candidate, Commands, Events, and public ViewState DTOs. Swift mirror types decode the same valid fixtures and reject the same invalid fixtures.

## 7. Local Persistence

SwiftData stores normalized entities and history records. Repositories expose aggregate operations so Coordinator and Views never depend on storage details.

The first migration imports accepted `GoalPathArchitecture`, `GoalReadinessProfile`, `StartingPointCurrentPosition`, and relevant Action links from `ExpeditionBlueprintStore`. Migration keys are stable and idempotent. Failed migration leaves legacy data unchanged and records a recoverable error.

Repository boundaries are `GoalRepository`, `RoadmapRepository`, `PositioningRepository`, `QuestRepository`, `MilestoneRepository`, `StepRepository`, `AIGenerationRepository`, and `PlanningHistoryRepository`. A transaction service coordinates writes that cross repositories. Closed Beta has no `users` table because it has no account system; future ownership is introduced only with the remote-sync design.

## 8. Future Sync Boundary

`PlanningSyncGateway` accepts versioned Events and snapshots. Closed Beta supplies a disabled local implementation. Remote identity, encryption transport, merge policy, and multi-device conflict resolution are deferred.
