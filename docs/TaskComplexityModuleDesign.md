# Task Complexity Module Design

Status: IMPLEMENTED - NOT FROZEN

## Purpose

Task Complexity Module turns a real-world action target into a compact focus expedition plan.

The product goal is:

```text
User completes real action
-> character advances
-> stage lights up
-> endpoint approaches
-> settlement rewards the completed push
```

This module is not a tomato timer and not a task list. It is the planning boundary behind the Focus Expedition experience.

## MDS Position

This design follows RMP Module Development Standard.

Current phase:

```text
Step 1 Knowledge Library: PASS
Step 2 Contract: PASS
Step 3 Engine: PASS
Step 4 Unit Test: PASS
Step 5 Integration Test: PASS
Step 6 Architecture Review: PASS
Step 7 Freeze: NOT STARTED
```

Forbidden until freeze:

1. Do not implement Engine.
2. Do not call an LLM.
3. Do not modify `ConversationState`.
4. Do not wire production UI to a fake AI result.
5. Do not bypass Knowledge Library and Contract validation.

## Product Definitions

### TaskComplexity

```ts
export interface TaskComplexity {
  complexityScore: number; // 0-10
  estimatedMinutes: number;
  recommendedStages: 2 | 3 | 5;
  band: "low" | "medium" | "high";
  reasons: string[];
}
```

### ExpeditionSession

Runtime UI consumes a session shape like this:

```ts
export interface ExpeditionSession {
  id: string;
  title: string;
  duration: number;
  currentStage: number;
  totalStages: number;
  stages: ExpeditionStage[];
}

export interface ExpeditionStage {
  id: string;
  order: number;
  title: string;
  status: "completed" | "active" | "locked";
  completionCriteria: string[];
}
```

Example:

```json
{
  "id": "session001",
  "title": "优化首页路线设计",
  "duration": 15,
  "currentStage": 2,
  "totalStages": 4,
  "stages": [
    {
      "id": "stage-1",
      "order": 1,
      "title": "确认首页结构",
      "status": "completed",
      "completionCriteria": ["确认入口", "确认路线层级"]
    },
    {
      "id": "stage-2",
      "order": 2,
      "title": "调整路线长度",
      "status": "active",
      "completionCriteria": ["减少多余节点", "保留核心路线"]
    },
    {
      "id": "stage-3",
      "order": 3,
      "title": "优化奖励反馈",
      "status": "locked",
      "completionCriteria": ["检查点亮反馈", "检查奖励提示"]
    },
    {
      "id": "stage-4",
      "order": 4,
      "title": "视觉细节优化",
      "status": "locked",
      "completionCriteria": ["检查间距", "检查状态文案"]
    }
  ]
}
```

Note: the production stage count is limited to `2`, `3`, or `5`. The example above is an illustrative runtime shape, not the first-version generation limit.

## Complexity Algorithm

First version uses deterministic rules from Task Complexity Knowledge Library.

```ts
export function generateStages(complexityScore: number): 2 | 3 | 5 {
  if (complexityScore <= 3) return 2;
  if (complexityScore <= 6) return 3;
  return 5;
}
```

Classification:

| Band | Conditions | Score | Stages |
| --- | --- | ---: | ---: |
| Low | single action, within 5 minutes, no obvious artifact | 2 | 2 |
| Medium | 2-4 actions, simple artifact or visible change | 5 | 3 |
| High | multi-step, long-cycle, uncertain or dependency-heavy | 8 | 5 |

## UI Contract For Focus Expedition

The Focus Expedition UI should consume `ExpeditionSession`. It should not run complexity analysis directly.

Required sections:

1. Current expedition header.
2. Small remaining time display.
3. Horizontal stage path.
4. Character on current stage.
5. Current push target.
6. Completion criteria.
7. Buttons: `暂停专注`, `完成当前推进`.
8. Settlement state after final stage.

UI states:

| Stage Status | Visual |
| --- | --- |
| completed | green glow, checkmark |
| active | gold highlight, character position |
| locked | gray locked node |
| endpoint | flag or crystal |

## Runtime Interaction

When the user taps `完成当前推进`:

```text
1. Mark current stage completed.
2. Play stone light animation.
3. Move character to next stage.
4. Unlock next stage.
5. If final stage completed, enter settlement.
```

Pseudocode:

```ts
function completeCurrentStage(session: ExpeditionSession): ExpeditionSession {
  if (session.currentStage >= session.totalStages) {
    return {
      ...session,
      stages: session.stages.map(stage =>
        stage.order === session.currentStage
          ? { ...stage, status: "completed" }
          : stage
      )
    };
  }

  return {
    ...session,
    currentStage: session.currentStage + 1,
    stages: session.stages.map(stage => {
      if (stage.order < session.currentStage + 1) return { ...stage, status: "completed" };
      if (stage.order === session.currentStage + 1) return { ...stage, status: "active" };
      return { ...stage, status: "locked" };
    })
  };
}
```

## Settlement Contract

After final stage:

```text
本局完成！
路线点亮
小人抵达终点
行动胜率: 83% -> 86%
获得:
行动晶石 +1
路线推进 +1
经验 +50
```

Settlement is outside Task Complexity Engine. A future reward or settlement module should own reward calculation.

Task Complexity Module may provide only:

```text
session completed signal
stage count
duration estimate
```

## Single Entry And State Lifecycle

Single entry:

```text
Action current target
-> TaskComplexityInput
-> Task Complexity Engine
-> TaskComplexityPatch
-> Focus Expedition session creation
```

State lifecycle:

1. `expeditionSessionDraft` is created from the patch.
2. UI creates a runtime `ExpeditionSession`.
3. Stage progress is local to the focus session.
4. Settlement writes rewards through the future settlement boundary.
5. Complexity result remains read-only evidence for how the session was generated.

## Testing Plan

Knowledge Library tests:

1. Low examples return 2 stages.
2. Medium examples return 3 stages.
3. High examples return 5 stages.
4. Score is always within `0...10`.
5. Stage count is only `2`, `3`, or `5`.

Contract tests:

1. Valid patch passes.
2. Patch with forbidden fields fails.
3. Patch with mismatched `recommendedStages` and `totalStages` fails.
4. Patch with multiple active stages fails.
5. Patch with missing completion criteria fails.

Integration tests:

1. Current action target creates a valid expedition draft.
2. UI receives only compact stage count.
3. Backend reasoning steps are not exposed as UI stages.
4. Completion moves active stage forward.
5. Final completion emits settlement-ready state.

Architecture review checks:

1. Knowledge Library is the source of complexity bands.
2. Contract is the only patch boundary.
3. Engine does not save state.
4. Engine does not mutate `ConversationState`.
5. UI does not call LLM.
6. Settlement is not calculated inside complexity module.

## Implementation Sequence

Follow MDS exactly:

1. Create `TaskComplexityKnowledgeLibrary` types, library, validator, and tests.
2. Create `TaskComplexityContract` types, patch validator, and tests.
3. Implement `TaskComplexityEngine` from Library to Patch.
4. Add unit tests for Engine only.
5. Add integration tests from current action to expedition draft.
6. Run architecture review.
7. Freeze the module if all tests pass.

## Explicit Non-Goals

1. Do not build a generic timer.
2. Do not expose all AI steps.
3. Do not let users configure stage count.
4. Do not make countdown the primary feedback.
5. Do not calculate rewards in this module.
6. Do not render the full Focus Expedition page in the complexity module.
