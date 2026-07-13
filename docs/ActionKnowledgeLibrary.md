# Action Knowledge Library

Action Knowledge Library (AKL) is the RMP M6 knowledge asset for action templates.

It defines:

```text
Blueprint Step
-> Action Template
-> 15-minute action block
-> Success Evidence
-> Fallback Strategy
```

Future Action Retrieval Engine may only read Action Knowledge Library. It must not freely generate action content or call an LLM.

Action Knowledge Library is not an Engine. It does not execute actions, mutate `ConversationState`, modify `currentStep`, judge Position, or generate Blueprint.

## Responsibilities

Action Knowledge Library stores:

1. Action templates.
2. Recommended duration.
3. Start condition.
4. Success criteria.
5. Expected evidence.
6. Fallback strategy.
7. Recommended next action hint.

It answers:

```text
For this Blueprint Step, what is the best way to start acting?
```

## Data Shape

```ts
export interface ActionKnowledge {
  id: string;
  domain: Domain;
  actionType:
    | "research"
    | "contact"
    | "create"
    | "practice"
    | "record"
    | "submit"
    | "review";
  title: string;
  description: string;
  durationMinutes: number;
  startCondition: string;
  successCriteria: string;
  expectedEvidence: string;
  fallbackStrategy: string;
  nextActionHint: string;
}
```

## First Version Coverage

The first version supports these action types:

1. `research`
2. `contact`
3. `create`
4. `practice`
5. `record`
6. `submit`
7. `review`

Each action type has at least three templates.

All first-version templates use:

```ts
durationMinutes: 15
```

## Validation

`validateActionKnowledgeLibrary()` returns:

```ts
{
  ok: boolean;
  errors: string[];
}
```

It checks:

1. `Action.id` is present.
2. `Action.id` is unique.
3. `domain` is present.
4. `actionType` is valid.
5. Each action type has at least three templates.
6. `durationMinutes` is greater than 0.
7. `title` is present.
8. `description` is present.
9. `startCondition` is present.
10. `successCriteria` is present.
11. `expectedEvidence` is present.
12. `fallbackStrategy` is present.
13. `nextActionHint` is present.
14. No orphan action type exists in first-version coverage.

## Prohibited

Action Knowledge Library must not:

- Call an LLM.
- Execute actions.
- Modify `ConversationState`.
- Modify `currentStep`.
- Judge Position.
- Generate Blueprint.
- Implement Action Retrieval Engine.
- Implement Action Loop.
- Implement UI.
