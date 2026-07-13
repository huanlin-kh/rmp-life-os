# Position Contract

## 1. 文件定位

Position Contract defines the input, output, patch permissions, and validation rules for the Position Evaluation Engine.

It is not the Position Engine itself. It only defines what the Position Evaluation Engine must obey.

## 2. 职责

The Position Evaluation Engine may only judge the current position from:

- Position Knowledge Library
- DecisionRule
- Evidence records
- PositionOutput

It must not freely infer. It must not call an LLM. It must not mutate `ConversationState`.

## 3. 输入

```ts
export interface PositionEvaluationInput {
  readonly state: ConversationState;
  readonly stages: readonly Stage[];
  readonly evidence: readonly EvidenceRecord[];
}
```

- `state` is read-only.
- `stages` comes from `ConversationState.activeGoal.stages`.
- `evidence` comes from the Evidence System.
- The engine must not reparse `userInput`.

## 4. 输出

```ts
EngineResult<PositionPatch>
```

```ts
export interface PositionPatch {
  currentStageId: string;
  currentGateId: string;
  currentPosition: PositionResult;
}
```

The patch must not output Blueprint, Action, Result, Verification, or Step data.

## 5. PositionResult

```ts
export interface PositionResult {
  currentStageId: string;
  currentGateId: string;
  confidence: number;
  reason: string;
  missingEvidence: string[];
}
```

`confidence` must be between `0` and `1`.

## 6. Patch 权限

The only allowed fields are:

```ts
{
  currentStageId,
  currentGateId,
  currentPosition,
}
```

Forbidden fields include `stages`, `blueprint`, `currentAction`, `verificationGoal`, `currentStep`, `version`, `history`, `goals`, `activeGoalId`, and `result`.

## 7. Validation

`validatePositionPatch()` must check:

- `currentStageId` exists in the provided stages.
- `currentGateId` exists under the current stage.
- `currentPosition` mirrors `currentStageId` and `currentGateId`.
- `confidence` is within `0..1`.
- `reason` is non-empty.
- `missingEvidence` is an array of strings.
- the patch has no unauthorized fields.
- the patch passes `validatePatchFields("position_evaluation")`.

## 8. 错误

The Position Evaluation Engine must support:

- `NO_ACTIVE_GOAL`
- `NO_STAGE`
- `NO_EVIDENCE`
- `POSITION_RULE_NOT_FOUND`
- `INVALID_POSITION_PATCH`

## 9. 测试

`PositionContract.test.ts` must cover patch shape, validation, errors, boundaries, no LLM/network calls, and no `ConversationState` mutation.

## 10. 最终原则

Position Contract answers only:

- what the Position Evaluation Engine may read
- what it may output
- what it may patch
- what it must not patch

Everything else is outside this contract.
