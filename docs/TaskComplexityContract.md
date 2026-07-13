# Task Complexity Contract

Status: DESIGN

## Position

Task Complexity Contract defines the boundary for a future Task Complexity Engine.

It is not the Engine.

It only defines:

```text
Action goal / current action
-> Task Complexity Knowledge Library
-> patch: { taskComplexity, expeditionSessionDraft }
```

The future engine must not freely mutate RMP state, rewrite the user's goal, save focus progress, or render UI.

## Input

```ts
export interface TaskComplexityInput {
  readonly state: Readonly<ConversationState>;
  readonly currentAction?: Readonly<ActionResult>;
  readonly goalTitle: string;
  readonly actionTitle: string;
  readonly actionDescription?: string;
  readonly successCriteria?: string;
  readonly expectedEvidence?: string;
}
```

Rules:

1. `state` is read-only.
2. `goalTitle` must come from the active goal or current action context.
3. `actionTitle` must be the user's current real-world action target.
4. `successCriteria` and `expectedEvidence` are optional hints.
5. The engine may classify complexity, but must not alter the source goal.

## Output

```ts
export interface TaskComplexityPatch {
  taskComplexity: TaskComplexity;
  expeditionSessionDraft: ExpeditionSessionDraft;
}

export interface TaskComplexity {
  complexityScore: number;
  estimatedMinutes: number;
  recommendedStages: 2 | 3 | 5;
  band: "low" | "medium" | "high";
  reasons: string[];
}

export interface ExpeditionSessionDraft {
  id: string;
  title: string;
  duration: number;
  currentStage: number;
  totalStages: 2 | 3 | 5;
  stages: ExpeditionStageDraft[];
}

export interface ExpeditionStageDraft {
  id: string;
  order: number;
  title: string;
  status: "completed" | "active" | "locked";
  completionCriteria: string[];
}
```

## Patch Permission

`task_complexity` may only return:

```ts
{
  taskComplexity: TaskComplexity,
  expeditionSessionDraft: ExpeditionSessionDraft
}
```

Forbidden fields include `blueprint`, `currentStageId`, `currentGateId`, `currentPosition`, `verificationGoal`, `result`, `currentStep`, `version`, `history`, `goals`, `activeGoalId`, `currentAction`, and settlement rewards.

The future patch allowlist must be:

```ts
ENGINE_PATCH_ALLOWED_FIELDS.task_complexity = [
  "taskComplexity",
  "expeditionSessionDraft"
]
```

## Stage Draft Rules

Expedition stages are UX-facing momentum markers. They are not the same as AI backend steps.

Rules:

1. Stage count must equal `taskComplexity.recommendedStages`.
2. Stage count must be `2`, `3`, or `5`.
3. `currentStage` starts at `1`.
4. Stage 1 starts as `active`.
5. Later stages start as `locked`.
6. No more than one stage may be `active`.
7. Stage titles must be short and action-oriented.
8. Completion criteria must be concrete but compact.

Example:

```json
{
  "id": "session001",
  "title": "优化首页路线设计",
  "duration": 15,
  "currentStage": 1,
  "totalStages": 3,
  "stages": [
    {
      "id": "stage-1",
      "order": 1,
      "title": "确认路线问题",
      "status": "active",
      "completionCriteria": ["指出多余节点", "确认保留核心路线"]
    },
    {
      "id": "stage-2",
      "order": 2,
      "title": "调整路线结构",
      "status": "locked",
      "completionCriteria": ["减少干扰节点", "保留推进反馈"]
    },
    {
      "id": "stage-3",
      "order": 3,
      "title": "检查完成体验",
      "status": "locked",
      "completionCriteria": ["确认按钮状态", "确认结算入口"]
    }
  ]
}
```

## Patch Validation

`validateTaskComplexityPatch(patch: unknown): boolean` requires:

1. Patch contains exactly `taskComplexity` and `expeditionSessionDraft`.
2. `complexityScore` is a finite number from `0` to `10`.
3. `estimatedMinutes` is a positive finite number.
4. `recommendedStages` is `2`, `3`, or `5`.
5. `band` matches the score range.
6. `expeditionSessionDraft.totalStages` equals `recommendedStages`.
7. `stages.length` equals `totalStages`.
8. Stage orders start at `1` and are continuous.
9. Exactly one stage is `active` at session start.
10. Active stage order equals `currentStage`.
11. Locked stages must have order greater than `currentStage`.
12. Patch passes `validatePatchFields("task_complexity", patch)`.

## Error Codes

- `NO_ACTIVE_GOAL`
- `NO_ACTION_TITLE`
- `INVALID_COMPLEXITY_INPUT`
- `COMPLEXITY_RULE_NOT_FOUND`
- `INVALID_STAGE_COUNT`
- `INVALID_EXPEDITION_STAGE`
- `INVALID_TASK_COMPLEXITY_PATCH`

## Prohibited

Task Complexity Contract must not:

- Implement complexity scoring.
- Call an LLM.
- Save expedition progress.
- Modify focus session runtime state.
- Trigger settlement.
- Render `FocusExpeditionView`.
