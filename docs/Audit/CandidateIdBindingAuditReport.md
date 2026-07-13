# CandidateId Binding Audit Report

```json
{
  "module": "CandidateId Binding",
  "status": "RED",
  "candidateBinding": "PASS",
  "candidateSetConsistency": "PASS",
  "optionConsumption": "PASS",
  "noReRetrieval": "PASS",
  "historyVersion": "PASS",
  "tests": "FAIL",
  "nextStep": "Resolve Single Entry audit failures before CSE State Persistence GREEN"
}
```

## Scope

- Layer: Result Clarification 第 3 层 CandidateId Binding
- Entry: current `activeCandidateSet`
- Choices: A/B/C/D bind current `candidateId` and `candidate.result`; E enters `free_text_pending`
- Forbidden path checked: Result Retrieval, Unknown Fallback, Intent, legacy `resultCandidates`, stale `candidateSet`

## Evidence

- `tests/kernel/candidate-id-binding-regression.test.ts`
  - A/B/C/D bind current candidate result.
  - E consumes current candidate set and enters free text.
  - Consumed candidate sets reject repeat choices.
  - `candidateSetId` is read from current top-level `activeCandidateSet`, not stale goal or last ids.
  - History records `candidate_selected` with `candidateId`.
  - Version increments on selection.
  - Historical regressions are locked: choice right, property purchase, money uncertainty, success.
- `src/core/result-confirm-engine/result-confirm-engine.test.ts`
  - Result Confirm no longer confirms from legacy `resultCandidates`.
  - Missing active candidate set returns `NO_ACTIVE_CANDIDATE_SET`.
  - Consumed active candidate set returns `CANDIDATE_SET_ALREADY_CONSUMED`.
- `src/core/result-clarification-orchestrator/result-clarification-orchestrator.test.ts`
  - Option choices are consumed by `option_choice_handler`.
  - Retrieval and fallback handlers are blocked for A/B/C/D/E selection turns.

## Audit Notes

- User choices A/B/C/D/E are treated as operations on the current `activeCandidateSet`, not as new user goals.
- `ResultConfirmEngine` now requires an unconsumed active candidate set and binds only `candidate.result`.
- `wealth_unclear` option A now binds `wealth_unclear_a` to `获得收入增长`; it no longer creates `wealth_income_candidates` or asks `你更想通过它获得哪种收入？`.
- No Stage, Position, Blueprint, or Action code was changed.
- CandidateId Binding targeted acceptance is PASS, but overall status is RED because full `npm test` still fails on Single Entry / Swift legacy entry audit outside the CandidateId Binding layer.
