# Clarification Strategy

Status: READY

## Position

Clarification Strategy is the deterministic question strategy layer for Result Clarification.

```text
RCO
↓
Input Router
↓
Clarification Strategy
↓
Handler / CandidateSet / DepthGate
↓
CSE
```

It decides what kind of question should be asked next. It does not decide the final result, generate candidates, retrieve result candidates, confirm a result, or write conversation state.

## Input

```ts
export interface ClarificationStrategyInput {
  rawInput: string;
  routeType: string;
  currentStep: string;
  activeGoal?: Goal;
  activeCandidateSet?: ActiveCandidateSet;
  depth?: "too_abstract" | "direction_only" | "actionable_result";
  selectedCandidateId?: string;
  selectedResult?: string;
}
```

## Output

```ts
export interface ClarificationStrategyResult {
  ok: boolean;
  strategyType:
    | "domain_disambiguation"
    | "result_type_disambiguation"
    | "depth_followup"
    | "specific_result_confirm"
    | "free_text_required"
    | "verification_ready"
    | "blocked_already_confirmed";
  candidateSetId?: string;
  nextStep:
    | "fallback_disambiguation"
    | "result_depth_followup"
    | "free_text_pending"
    | "result_confirming"
    | "verification";
  reason: string;
}
```

## Rules

1. Abstract wishes ask a domain question first and cannot be confirmed directly.
2. Direction-only goals ask for the result type and cannot be confirmed directly.
3. Direction-level selected results ask a depth follow-up.
4. Only actionable results can enter `result_confirming`.
5. Only option `E` can enter `free_text_pending`.
6. Confirmed results or `verification` step block new candidate generation.

## Strategy Table

The strategy table is implemented in `src/core/clarification-strategy/strategy-table.ts` and validated by `validateClarificationStrategyTable`.

Required strategy ids:

- `abstract_success`
- `abstract_confidence`
- `abstract_agency`
- `wealth_followup`
- `creator_followup`
- `learning_followup`
- `project_work_followup`
- `property_goal`
- `relationship_followup`
- `body_health`
- `life_direction_explicit`

Each item contains:

```ts
{
  strategyId: string;
  triggerType: string;
  triggerKeywords: string[];
  candidateSetId: string;
  nextStep: string;
  depth: "too_abstract" | "direction_only" | "actionable_result";
}
```

## CandidateSet Binding

Clarification Strategy only returns `candidateSetId`.

Handlers resolve the id from fixed candidate sources:

- `src/core/input-router/fixed-candidate-table.ts`
- existing result-depth follow-up fixed sets exposed by `getResultDepthFollowUpCandidateSet`

The strategy layer must not generate candidate text at runtime.

## RCO Contract

RCO flow:

```text
userInput
↓
Input Router
↓
Clarification Strategy
↓
single handler selected by strategyType
↓
handler returns patch
↓
CSE merge
```

`ResultDepthGate` remains responsible for judging depth. Clarification Strategy is responsible for deciding the next question.

## Forbidden

Clarification Strategy must not:

- call LLM
- modify `ConversationState`
- directly confirm a result
- generate candidate copy
- call Result Retrieval
- call Unknown Fallback
- call Verification
- allow A/B/C/D to enter `free_text_pending`
