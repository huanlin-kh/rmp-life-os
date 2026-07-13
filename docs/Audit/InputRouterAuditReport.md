# Input Router Audit Report

Date: 2026-06-27

Scope: Result Clarification Layer 2 Input Router only.

## Verdict

```json
{
  "module": "Input Router",
  "status": "RED",
  "routeType": "PASS",
  "priority": "PASS",
  "optionChoice": "PASS",
  "noDefaultLifeDirection": "PASS",
  "noExternalCalls": "PASS",
  "tests": "FAIL",
  "nextStep": "CandidateId Binding GREEN"
}
```

## Evidence

PASS:
- `npm test -- src/core/input-router/input-router.test.ts`
  - 82 tests passed.
- `npm test -- tests/kernel/input-router-regression.test.ts`
  - 23 tests passed.

FAIL:
- `npm test`
  - 84 test files passed, 4 failed.
  - 980 tests passed, 10 failed.

## Route Layer Checks

- Required routeType coverage: PASS
- Priority order: PASS
  - `free_text_pending`
  - `option_choice`
  - `goal_switch_pending`
  - `specific_goal`
  - `abstract_wish`
  - `domain_unknown`
- A/B/C/D/E option recognition with active unconsumed candidate set: PASS
- `A` without active candidate set is not `option_choice`: PASS
- `goal_switch_pending` A/B/C mapping: PASS
- Specific goal classification: PASS
- Abstract wish classification: PASS
- Unknown input does not default to life_direction: PASS
- Explicit life_direction whitelist only: PASS
- Input Router source has no downstream engine, RCO, CSE, StateTransition, or LLM imports/calls: PASS

## Full Suite Blockers

The full suite failures are outside the allowed scope of this Input Router GREEN task:

- `tests/regression/result-clarification-known-bugs.test.ts`
  - Bug 3: repeated confidence question history.
  - Bug 14: blocked handler list expectation.
- `tests/ui/real-ui-flow-regression.test.ts`
  - UI entry still detects non-RCO legacy calls.
- `tests/kernel/single-entry-audit.test.ts`
  - Existing direct engine/legacy entry/multiple handler audit failures.
- `tests/kernel/result-clarification.integration.test.ts`
  - Existing history sequence mismatch includes `candidate_selected`.

Per task constraints, this pass did not modify RCO, CandidateId binding, CSE, UI, LLM paths, result generation, or result confirmation.

## Decision

Input Router route-layer acceptance is PASS, but the overall GREEN standard requires `npm test` to pass. Because full suite is still failing outside the permitted scope, overall status remains RED and CandidateId Binding GREEN must not start yet.
