# Stage Contract

## 1. File Location

Stage Contract defines Stage Retrieval Engine input, output, patch permissions, and validation rules.

Stage Contract is not Stage Engine.

It only specifies:

- what Stage Retrieval Engine may receive
- what Stage Retrieval Engine may return
- whether a Stage patch is valid

## 2. Core Principle

Stage Retrieval Engine may only do:

```text
verificationTemplateId + resultCandidateId
-> Stage Library
-> StageRoute
-> patch: { stages }
```

Forbidden:

- freely generating stages
- calling an LLM
- modifying ConversationState
- modifying currentStep
- modifying result
- modifying verificationGoal
- generating position
- generating blueprint
- generating action

## 3. StageRetrievalInput

```ts
export interface StageRetrievalInput {
  state: ConversationState;
  resultCandidateId: string;
  verificationTemplateId: string;
}
```

- `state` is read-only.
- `resultCandidateId` must come from the ResultCandidate for the confirmed result.
- `verificationTemplateId` must come from VerificationTemplate.
- The engine must not re-infer from `userInput`.

## 4. StagePatch

```ts
export interface StagePatch {
  stages: Stage[];
}
```

`Stage` must be compatible with `ConversationState`:

```ts
export interface Stage {
  stageId: string;
  name: string;
  evidenceGoal: string;
  gates: Gate[];
  status: "locked" | "current" | "completed";
}
```

`Gate` must be compatible with `ConversationState`:

```ts
export interface Gate {
  gateId: string;
  name: string;
  evidence: string;
  status: "locked" | "current" | "completed";
}
```

## 5. EngineResult Output

Success:

```ts
{
  ok: true,
  engine: "stage_retrieval",
  patch: {
    stages: [...]
  },
  meta: {
    confidence: 1,
    reason: "retrieved_from_stage_library"
  }
}
```

Failure:

```ts
{
  ok: false,
  engine: "stage_retrieval",
  error: {
    code: "STAGE_ROUTE_NOT_FOUND",
    message: string
  },
  meta: {
    reason: string
  }
}
```

## 6. StagePatch Validation Rules

Implement:

```ts
validateStagePatch(patch: unknown): boolean
```

Required checks:

1. patch may only contain `stages`
2. `stages` must be an array
3. `stages.length === 4`
4. each stage must have `stageId`
5. each stage must have `name`
6. each stage must have `evidenceGoal`
7. each stage must have `gates`
8. `gates` must be an array
9. each stage must have at least 1 gate
10. each `stage.status` must be `locked`, `current`, or `completed`
11. exactly one stage must have `status === "current"`
12. the first stage must be `current`
13. all other stages must be `locked`
14. each gate must have `gateId`
15. each gate must have `name`
16. each gate must have `evidence`
17. each `gate.status` must be `locked`, `current`, or `completed`
18. patch must not contain `currentStep`
19. patch must not contain `verificationGoal`
20. patch must not contain `result`
21. patch must not contain `blueprint`
22. patch must not contain `currentAction`
23. patch must not contain `version`, `history`, `goals`, or `activeGoalId`

## 7. EngineContract Alignment

`EngineName` must support:

```ts
"stage_retrieval"
```

Patch permission:

```ts
stage_retrieval: ["stages"]
```

If the old EngineName has:

```ts
"stage"
```

keep it for compatibility, but new modules must prefer:

```ts
"stage_retrieval"
```

Do not delete old values in a way that breaks old tests.

## 8. Error Codes

```ts
export type StageRetrievalErrorCode =
  | "NO_ACTIVE_GOAL"
  | "NO_VERIFICATION_GOAL"
  | "RESULT_CANDIDATE_ID_MISSING"
  | "VERIFICATION_TEMPLATE_ID_MISSING"
  | "STAGE_ROUTE_NOT_FOUND"
  | "INVALID_STAGE_PATCH";
```

## 9. Test Requirements

`StageContract.test.ts` must test:

1. valid StagePatch passes
2. patch containing `currentStep` fails
3. patch containing `verificationGoal` fails
4. patch containing `result` fails
5. patch containing `blueprint` fails
6. patch containing `currentAction` fails
7. patch containing `version`, `history`, `goals`, or `activeGoalId` fails
8. `stages` is not an array fails
9. `stages.length !== 4` fails
10. stage missing `stageId` fails
11. stage missing `name` fails
12. stage missing `evidenceGoal` fails
13. stage missing `gates` fails
14. stage with no gate fails
15. invalid `stage.status` fails
16. multiple current stages fail
17. no current stage fails
18. first stage is not current fails
19. gate missing `gateId` fails
20. gate missing `name` fails
21. gate missing `evidence` fails
22. invalid `gate.status` fails
23. valid patch passes `validatePatchFields("stage_retrieval", patch)`

## 10. Acceptance Criteria

- `StageRetrievalInput` type exists
- `StagePatch` type exists
- `validateStagePatch` exists
- `stage_retrieval` EngineName is supported
- `stage_retrieval` patch permission only allows `stages`
- all StageContract tests pass
- Stage Retrieval Engine is not implemented here
- Stage Library data is not modified
- no LLM call is made
