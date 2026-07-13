# Blueprint Knowledge Library

Blueprint Knowledge Library is the RMP M5 knowledge asset for position-level blueprint definitions.

It defines:

```text
Current Position
-> blueprint
-> keySteps
-> recommended order
```

Blueprint Retrieval Engine may only read Blueprint Knowledge Library. It must not freely generate blueprint content or call an LLM.

Blueprint Knowledge Library is not an Engine. It does not call an LLM, generate actions, judge user position, or mutate `ConversationState`.

Future Blueprint Retrieval Engine behavior is limited to:

```text
currentPosition
-> Blueprint Knowledge Library
-> patch: { blueprint }
```

## Responsibilities

Blueprint Knowledge Library stores:

1. Blueprint for each supported current position.
2. Key steps for each blueprint.
3. Success criteria for each key step.
4. Evidence expected from each key step.
5. Suggested action type for each key step.
6. Recommended execution order through `keySteps[].order`.

It does not decide which position the user is currently in.

## Data Shape

```ts
export interface BlueprintKnowledge {
  id: string;
  domain: string;
  resultCandidateId: string;
  verificationTemplateId: string;
  stageId: string;
  gateId: string;
  currentPositionId: string;
  title: string;
  description: string;
  keySteps: BlueprintStep[];
}

export interface BlueprintStep {
  stepId: string;
  title: string;
  description: string;
  order: number;
  successCriteria: string;
  expectedEvidence: string;
  suggestedActionType:
    | "research"
    | "contact"
    | "create"
    | "practice"
    | "record"
    | "submit"
    | "review";
}
```

## First Version Coverage

The first version supports these five result routes:

1. 获得副业收入
2. 获得Offer
3. 获得证书
4. 减重5kg
5. 改善家庭沟通

Each route covers at least four positions. Each blueprint contains at least three key steps.

## Validation

`validateBlueprintKnowledgeLibrary()` returns:

```ts
{
  ok: boolean;
  errors: string[];
}
```

It checks:

1. Blueprint id is unique.
2. `stepId` is globally unique.
3. `domain` is non-empty.
4. `resultCandidateId` is non-empty.
5. `verificationTemplateId` is non-empty.
6. `stageId` is non-empty.
7. `gateId` is non-empty.
8. `currentPositionId` is non-empty.
9. `title` is non-empty.
10. `description` is non-empty.
11. Each blueprint has at least three key steps.
12. `keyStep.order` starts at 1 and is continuous.
13. `successCriteria` is non-empty.
14. `expectedEvidence` is non-empty.
15. `suggestedActionType` is valid.
16. No orphan blueprint exists: each blueprint must bind an existing `stageId` and `gateId` from Stage Library and an existing `currentPositionId` from Position Knowledge Library.

## Prohibited

Blueprint Knowledge Library must not:

- Call an LLM.
- Generate actions.
- Judge position.
- Modify `ConversationState`.
- Modify `currentStep`.
- Modify stages.
- Implement Blueprint Engine.
- Implement Action Engine.
