# Verification Engine

## 1. Module

Verification Engine is the RMP M3 module.

It only does one thing:

```text
result -> verificationGoal
```

It does not:
- Generate result candidates
- Confirm results
- Generate stages
- Judge current position
- Generate blueprints
- Generate actions
- Modify `currentStep`
- Modify `ConversationState`

## 2. Core Principles

### 2.1 Read Only Verification Templates

Verification Engine must not freely generate `verificationGoal`.

It must find the matching `ResultCandidate` from `activeGoal.result`, read its `verificationTemplateId`, then read the matching `VerificationTemplate.defaultGoal`.

### 2.2 Return Patch Only

Verification Engine may only return:

```ts
{
  verificationGoal: string;
}
```

It must not return:
- `result`
- `domain`
- `stages`
- `currentPosition`
- `blueprint`
- `currentAction`
- `currentStep`
- `version`
- `history`
- `goals`
- `activeGoalId`

### 2.3 Do Not Modify State

Verification Engine reads `ConversationState` only.

Conversation State Engine must merge the patch with `applyEnginePatch`.

## 3. Input

```ts
export interface VerificationInput {
  state: ConversationState;
  result: string;
}
```

Rules:
- `state` is read only.
- `result` comes from `activeGoal.result`.
- User input must not be reinterpreted.

## 4. Output

```ts
export interface VerificationPatch {
  verificationGoal: string;
}
```

Success:

```ts
{
  ok: true,
  engine: "verification",
  patch: {
    verificationGoal: "30天内获得第一笔副业收入或累计≥1000元",
  },
  meta: {
    confidence: 1,
    reason: "from_verification_template",
  },
}
```

Failure:

```ts
{
  ok: false,
  engine: "verification",
  error: {
    code: "NO_VERIFICATION_TEMPLATE",
    message: "No verification template found.",
  },
  meta: {
    reason: "template_not_found",
  },
}
```

## 5. Generation Rule

M3 only uses templates. It must not call an LLM.

Flow:

```text
ResultCandidate.verificationTemplateId
-> VerificationTemplate.defaultGoal
```

Examples:
- `获得副业收入` -> `30天内获得第一笔副业收入或累计≥1000元`
- `获得证书` -> `90天内通过目标考试并获得证书或通过证明`
- `改善家庭沟通` -> `14天内完成3次低冲突沟通，并记录一次正向反馈`

## 6. Failure Rules

Verification Engine must fail in these cases:

- No active goal: `NO_ACTIVE_GOAL`
- No selected result on active goal: `NO_RESULT_SELECTED`
- `input.result` differs from `activeGoal.result`: `RESULT_MISMATCH`
- No matching `ResultCandidate`: `RESULT_CANDIDATE_NOT_FOUND`
- No matching `VerificationTemplate`: `NO_VERIFICATION_TEMPLATE`

## 7. Forbidden

Verification Engine must not:
- Call an LLM
- Freely generate a goal
- Modify `ConversationState`
- Modify `currentStep`
- Modify `result`
- Modify `domain`
- Generate `stages`
- Generate `blueprint`
- Generate `currentAction`
- Handle user input
- Handle goal switching
- Handle Result Confirm
- Return unauthorized patch fields

## 8. Tests

Required unit coverage:
- `获得副业收入` returns its template verification goal.
- `获得证书` returns its template verification goal.
- `改善家庭沟通` returns its template verification goal.
- Missing active goal returns `NO_ACTIVE_GOAL`.
- Missing selected result returns `NO_RESULT_SELECTED`.
- Result mismatch returns `RESULT_MISMATCH`.
- Missing candidate returns `RESULT_CANDIDATE_NOT_FOUND`.
- Missing template returns `NO_VERIFICATION_TEMPLATE`.
- Patch only contains `verificationGoal`.
- Patch passes `validatePatchFields("verification", patch)`.
- Engine result passes `validateEngineResult`.
- Input state is not mutated.
- No `stages`, `blueprint`, or `currentStep` is returned.
- No LLM is called.

Required integration coverage:

```text
CSE
-> Intent Engine
-> Result Retrieval Engine
-> Result Confirm Engine
-> Verification Engine
```

The integration test must stop at `currentStep === "verification"` and must not produce stages, blueprint, or action.
