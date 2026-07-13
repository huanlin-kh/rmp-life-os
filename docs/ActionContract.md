# Action Contract

Status: READY

## Position

Action Contract is not Action Retrieval Engine.

It only defines the boundary that a future Action Retrieval Engine must follow:

```text
blueprint.keyStep / currentStepId
→ Action Knowledge Library
→ patch: { currentAction }
```

The future engine must not freely generate actions, call an LLM, reparse `userInput`, or mutate `ConversationState`.

## Input

```ts
export interface ActionRetrievalInput {
  readonly state: Readonly<ConversationState>;
  readonly blueprint: BlueprintResult;
  readonly currentStepId: string;
}
```

- `state` is read-only.
- `blueprint` comes from `activeGoal.blueprint`.
- `currentStepId` must come from `blueprint.keySteps`.

## Patch

```ts
export interface ActionPatch {
  currentAction: ActionResult;
}

export interface ActionResult {
  actionId: string;
  title: string;
  description: string;
  durationMinutes: number;
  successCriteria: string;
  expectedEvidence: string;
  fallbackStrategy: string;
  nextActionHint: string;
}
```

## Patch Permission

`action_retrieval` may only return:

```ts
{
  currentAction: ActionResult;
}
```

Forbidden fields include `blueprint`, `currentStageId`, `currentGateId`, `currentPosition`, `stages`, `verificationGoal`, `result`, `currentStep`, `version`, `history`, `goals`, and `activeGoalId`.

`ENGINE_PATCH_ALLOWED_FIELDS.action_retrieval` must remain:

```ts
["currentAction"]
```

The legacy `action` engine may keep the same compatibility permission.

## Patch Validation

`validateActionPatch(patch: unknown): boolean` requires:

- Patch contains exactly `currentAction`.
- `currentAction` exists.
- `actionId`, `title`, `description`, `successCriteria`, `expectedEvidence`, `fallbackStrategy`, and `nextActionHint` are non-empty strings.
- `durationMinutes` is a finite number greater than `0`.
- Patch passes `validatePatchFields("action_retrieval", patch)`.

## Error Codes

- `NO_ACTIVE_GOAL`
- `NO_BLUEPRINT`
- `NO_STEP`
- `STEP_NOT_FOUND`
- `ACTION_NOT_FOUND`
- `INVALID_ACTION_PATCH`
