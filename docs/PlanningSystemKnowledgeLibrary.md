# Planning System Knowledge Library

Status: READY

## Purpose

This Library is the single source of planning hierarchy, path types, lifecycle rules, generation timing, cardinality, and Evidence requirements for Closed Beta Planning Phase 1.

It contains rules only. It does not contain an Engine, LLM, prompt, persistence adapter, repository, Coordinator, or UI text assembler.

## Canonical hierarchy

```text
Goal -> Roadmap -> Stage -> Quest -> Milestone -> Step
```

Competing hierarchy names such as Boss, chapter, capability tree, task tree, or level are not part of the planning contract.

## Path types

- `linear`
- `parallel`
- `iterative`
- `exploratory`
- `maintenance`
- `hybrid`

## Generation timing

- Initial planning creates one Goal, one Roadmap version, and a 3-8 Stage skeleton.
- Initial planning creates no future Quest, Milestone, or Step.
- Quest generation requires a resolved PositioningSession.
- Milestone generation requires the current Quest to be active.
- Step generation requires one Milestone to be opened or activated.
- Generated summary paths contain 3-6 nodes and reference authoritative Stage IDs.
- Generated Milestone sets contain 3-6 outcomes.
- Positioning follow-up contains 1-3 questions when primary evidence is insufficient.

## Lifecycle rules

| Entity | Initial | Legal transitions | Terminal |
| --- | --- | --- | --- |
| Goal | `draft` | `draft -> analyzing`; `analyzing -> ready_for_positioning/draft`; `ready_for_positioning -> active`; `active <-> paused`; `active -> completed` | `completed` |
| Roadmap | `generating` | `generating -> ready/failed`; `ready -> active/failed`; `active -> replanning/archived`; `replanning -> active/failed` | `failed`, `archived` |
| Stage | `upcoming` | `upcoming -> current/skipped`; `current -> completed/skipped` | `completed`, `skipped` |
| Quest | `generating` | `generating -> ready/replaced`; `ready -> active/blocked/replaced`; `active -> blocked/completed/replaced`; `blocked -> active/replaced` | `completed`, `replaced` |
| Milestone | `locked` | `locked -> ready`; `ready -> active/skipped`; `active -> completed/skipped` | `completed`, `skipped` |
| Step | `pending` | `pending -> today/blocked`; `today -> in_progress/pending/blocked`; `in_progress -> completed/blocked`; `blocked -> pending` | `completed` |
| PositioningSession | `collecting` | `collecting -> needs_follow_up/resolved/failed/cancelled`; `needs_follow_up -> resolved/failed/cancelled` | `resolved`, `failed`, `cancelled` |
| AIGeneration | `queued` | `queued -> running/cancelled`; `running -> succeeded/invalid/failed/cancelled/stale`; `invalid -> retrying`; `retrying -> running/failed/cancelled` | `succeeded`, `failed`, `cancelled`, `stale` |

No unlisted transition is legal.

## Evidence rules

- Stage, Milestone, and Step completion require verified Evidence.
- A UI checkbox or presentation state cannot complete a domain entity.
- Today Action links reference an existing Step ID; they do not copy or rewrite Step content.

## Validation

`validatePlanningKnowledgeLibrary` rejects hierarchy/path drift, duplicate statuses, missing initial states, unknown transition endpoints, duplicate edges, invalid generation bounds, and eager future-Quest generation.

