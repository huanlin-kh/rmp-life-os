# Goal Path Architect Design

## Goal

Replace the two-step `Goal Decomposer → Growth Path Strategist` generation chain with one authoritative Goal Path Architect call that chooses the correct path topology, persists a complete 3–8-stage skeleton, and exposes a compact 3–6-node summary to the existing one-screen UI.

## Single Source of Truth

```text
goal + deadline + knownContext
→ GoalPathArchitectAIService
→ validated GoalPathArchitecture
→ ExpeditionBlueprintStore.updateGoalPathArchitecture (only write entry)
   ├─ complete architecture for future positioning / level generation / replanning
   ├─ summaryPath for the confirmation screen
   └─ derived GoalDecomposition for legacy consumers during migration
```

No second AI may generate a competing decomposition. `GoalDecomposition` becomes a compatibility projection derived deterministically from the full architecture.

## Path Types

`GoalPathType` is a closed enum:

- `linear`: strict prerequisite chain;
- `parallel`: two or more tracks advance together;
- `iterative`: execution, feedback, adjustment, and repetition;
- `exploratory`: candidates, experiments, feedback, and convergence;
- `maintenance`: establish, stabilize, maintain, and handle relapse;
- `hybrid`: two or more structures are genuinely necessary.

Hybrid is not a default escape hatch. The AI must explain why a single type is insufficient.

## Full Contract

The full output follows the user-provided JSON shape: goal understanding, architecture classification, 3–8 stages, tracks, loop rules, 3–6 summary nodes, positioning seeds, and warnings.

Validation guarantees:

- all identifiers are unique and non-empty;
- every reference points to a real stage;
- `dependsOn` is acyclic because loops are represented only by `loopRules`;
- parallel paths contain at least two non-empty tracks;
- iterative and maintenance paths enable valid loop rules;
- entry and completion evidence are concrete and non-empty;
- summary nodes reference at least one real stage;
- positioning seeds reference a real stage and include evidence dimensions;
- confidence is within `0...1`;
- low-confidence output is allowed only with non-empty warnings and positioning seeds.

## Frontend Summary

The existing confirmation view remains unchanged structurally. It receives a derived `SummaryGrowthPath`:

- 3–6 nodes;
- title: 2–6 Han characters;
- summary: 4–18 characters;
- no technical implementation details, task instructions, rewards, or percentages;
- generic screenshot phrases remain rejected.

Six nodes fit the existing fixed card budget; no scrolling is added.

## Legacy Adapter

`LegacyGoalDecompositionAdapter` is deterministic and performs no AI call:

- each architecture stage becomes one legacy capability node and one milestone;
- the first dependency is projected into legacy `dependsOn`; the complete dependency set remains in the authoritative architecture;
- completion evidence becomes milestone evidence;
- positioning seeds become legacy seed strings;
- path type becomes the legacy goal type.

The adapter exists only so current Starting Point AI and Blueprint consumers continue working. New features must read the full architecture.

## Model and Failure Policy

- dedicated `.growthPath` premium route;
- default model `claude-opus-4-8`;
- one retry for invalid JSON or contract failure;
- no DeepSeek fallback;
- no generic local route fallback;
- service or validation failure leaves the current generation screen in a retryable error state and writes nothing.

## Persistence and Migration

`ExpeditionTerritorySnapshot` gains optional `goalPathArchitecture` for backward-compatible decoding. The only update method writes the full architecture, derived legacy decomposition, derived summary, goal, and stage titles in one persistence transaction.

Old snapshots that only contain `goalDecomposition` remain readable. Newly generated paths always contain the full architecture.

## Tests

- valid linear, parallel, iterative, exploratory, maintenance, and hybrid fixtures;
- valid 3-stage and 8-stage boundaries;
- invalid duplicate IDs, dangling references, dependency cycles, bad tracks, bad loops, bad summary references, and bad positioning seeds;
- low confidence without warnings is rejected;
- adapter output is deterministic;
- starter guide calls only Goal Path Architect;
- store performs one atomic write;
- summary page remains one screen;
- iOS Debug build passes.

## Out of Scope

- Native visualization of parallel tracks or loops on the first confirmation screen.
- Rewriting Blueprint UI to display graph topology.
- The previously requested starting-stage selection popup, which remains paused.
