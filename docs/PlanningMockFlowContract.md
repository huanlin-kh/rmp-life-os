# Planning Mock Flow Contract

Status: Draft for CBP3

## Purpose

This Contract is the typed boundary between SwiftUI, `PlanningCoordinator`, the pure Planning Mock Flow Engine, deterministic mock generation, and frozen CBP1/CBP2 data. It does not execute effects, mutate an Aggregate, perform persistence, call a model, or assemble UI fallback data.

Contract version: `1.0.0`.

## Routes and lifecycle

The only routes are:

```text
goal_input | goal_understanding | stage_selection | position_follow_up |
quest_generation | current_quest | milestones | steps | today_action
```

The only public statuses are:

```text
idle | loading | content | empty | failed | retrying | stale
```

`PlanningMockFlowViewState` is a discriminated union. Its top-level `route` and `presentation.route` must match. Each presentation owns only display data for that route.

## Command envelope

Every command contains:

- `schemaVersion: "1.0.0"`;
- a non-empty `commandId`, which is also its idempotency identity;
- `goalId`, nullable only before Goal creation;
- `expectedAggregateVersion`, nullable only before Goal creation;
- ISO-8601 `occurredAt`;
- a closed command `type` and matching `payload`.

The command types are:

```text
submit_goal
confirm_goal_understanding
reinterpret_goal
select_stage
answer_position_follow_up
retry_active_request
enter_current_quest
open_milestone
add_step_to_today
navigate_back
resume
```

Unknown fields are rejected. `add_step_to_today` is idempotent through the required command ID plus expected Aggregate version; it must not carry a second, freely generated action payload.

## Flow state and effects

`PlanningMockFlowState` contains the current route/status, presentation back stack, active request metadata, processed command IDs, Aggregate version, and confirmed facts only. It contains no Repository handle, View callback, provider object, or raw response.

The closed Effect set is:

```text
create_goal
request_goal_analysis
start_positioning
request_position_resolution
request_current_quest
wait_for_minimum_transition
request_milestones
request_steps
link_mock_today_action
persist_confirmed_aggregate
```

Effects describe work; only `PlanningCoordinator` may execute them.

## Mock request/response boundary

Every mock request and response carries the same non-empty `requestId`, `requestFingerprint`, and responsibility. A response with an absent or different fingerprint is invalid/stale and cannot advance state.

Responsibilities are:

```text
goal_analysis | positioning | current_quest | milestones | steps
```

Candidate rules remain progressive:

- goal analysis contains 3–8 Stage skeletons and no Quest/Milestone/Step details;
- positioning precedes current Quest generation;
- exactly one current Quest response is allowed;
- current Quest contains no future Quest details;
- Milestones contain 3–6 outcomes for one current Quest;
- a Step response targets exactly one opened Milestone;
- Today creates a Planning-side link only.

## Scenario fixtures

A scenario fixture contains goal input, ordered request/response exchanges, route-specific ViewState checkpoints, and an optional expected mock Today link. Runtime-valid fixtures live in `mylifeos/mylifeos/Resources/PlanningMockFlow`; invalid fixtures remain test-only under `tests/fixtures/planning-mock-flow/invalid`.

The three valid scenarios are happy path, optional follow-up, and durable resume. The invalid scenarios prove rejection of skipped positioning, eager details, stale success, route/presentation mismatch, and public diagnostics.

## Public safety

Public state is rejected when any nested field exposes:

- raw response or raw result;
- model/provider name or provider request ID;
- prompt version or validation diagnostics;
- Repository/storage handles or absolute filesystem paths;
- mutation callbacks or unknown properties.

Public errors contain only a stable code, safe message, and retryability:

```text
EMPTY_RESULT | INVALID_CANDIDATE | TIMED_OUT | STALE_RESPONSE | SAVE_FAILED | NOT_FOUND
```

## Validation order

```text
JSON Schema Draft 2020-12
→ closed-union validation
→ public-data redaction
→ progressive-generation business rules
→ request fingerprint and route/presentation checks
```

Schema or business failure produces stable issues with `code`, `path`, and a safe message. Validation never repairs input.
