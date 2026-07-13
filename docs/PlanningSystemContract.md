# Planning System Contract

Status: READY

## Boundary

TypeScript is authoritative for planning entity types, command envelopes, AI candidate boundaries, public ViewState DTOs, patch permissions, and state-machine results. JSON Schema is the cross-language transport boundary. Swift mirrors the same JSON contract but does not redefine it.

This Contract contains no business generation, Engine orchestration, persistence, LLM call, or UI navigation.

## Persisted identity

Every persisted entity has `id`, `schemaVersion`, `entityVersion`, `createdAt`, and `updatedAt`. The aggregate has its own monotonically increasing `aggregateVersion`.

References use stable IDs rather than titles. Ordered children carry a one-based integer `order`.

## Aggregate entities

The Contract defines Goal, RoadmapVersion, Roadmap, Stage, Quest, Milestone, Step, PositioningSession, AIGeneration, UserCorrection, PlanningEvent, and TodayActionLink.

The aggregate owns arrays of those entities plus processed command IDs. RoadmapVersion snapshots are immutable after acceptance.

## Commands

Every command contains:

```text
commandId
aggregateId
expectedAggregateVersion
actor
occurredAt
type
payload
```

An expected-version mismatch is rejected. Commands express user/system intent; they do not carry persistence handles or arbitrary state patches.

Direct `complete_step`, `complete_milestone`, `complete_quest`, and `complete_stage` commands do not exist. Completion enters through `record_verified_completion` with an external Evidence ID.

## AI candidate patches

AI responsibilities are `goal_analysis`, `positioning`, `current_quest`, `milestones`, and `steps`. A candidate patch may contain only:

- `candidate`
- `generationId`
- `requestFingerprint`

Candidates cannot set domain status, aggregate version, active IDs, history, persistence state, or UI state.

## Public ViewState

Public ViewState contains status, screen, aggregate version, display data, and a user-safe error. It must not contain raw model responses, model/provider identifiers, prompt versions, or provider request IDs.

## Deferred work

Coordinator, repositories, SwiftData, migration, UI, AI adapters, prompts, and dynamic replanning are outside Phase 1.

