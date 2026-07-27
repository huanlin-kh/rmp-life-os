# CBP-BASELINE-EX1: Frozen Core Type Coherence Exception

**Status:** CLOSED — PASS
**Date:** 2026-07-27  
**Parent:** Closed Beta Integration Baseline  
**Milestone effect:** None; M1-M6 remain Frozen and M7 remains Not Started

## Trigger

`npx tsc --noEmit` fails on the clean Closed Beta integration baseline after all 294 runtime test files and 1492 tests pass. The failure is a release-blocking inconsistency between already-present authoritative types and exhaustive switch/fixture code in frozen M1/M6 paths.

This satisfies the FreezePolicy exception condition `A P0 bug is found`: the TypeScript authority layer cannot compile and therefore cannot produce a Closed Beta build or safely accept the Planning integration.

## Exact scope

- `src/core/conversation-state/requirements.ts` — handle already-defined `goal_switch_pending` and `result_depth_followup` steps.
- `src/core/conversation-state/state.ts` — preserve required candidate-set `createdAt` during consumption.
- `src/core/conversation-state/transitions.ts` — exhaustively declare the already-defined pending switch step.
- `src/core/conversation-state/transitions.test.ts` — make the existing Action fixture conform to the current contract.
- `src/core/kernel/pipeline.ts` — make the fallback Action result conform to the current Action contract.
- `src/core/result-clarification-orchestrator/result-clarification-orchestrator.ts` — remove an impossible narrowed comparison rejected by the compiler.
- `src/core/result-depth-gate/types.ts` — preserve the required prompt invariant for result-depth follow-up candidate sets.
- `tests/e2e/conversation-flow.test.ts` — narrow required identifiers before calling the Blueprint engine.
- `tests/kernel/action.integration.test.ts` — make the existing Action fixture conform to the current contract.
- `tests/kernel/cse-state-persistence-regression.test.ts` — avoid an impossible literal comparison while preserving the same state-closure assertion.

No Knowledge Library, retrieval data, public contract field, prompt, model, persistence implementation, or M1-M6 milestone status changes.

## Compatibility analysis

- The two state cases already exist in the `RMPStep` authority type; the exception closes missing exhaustive handlers rather than adding states.
- `createdAt` is restored only when a legacy candidate set omitted it, preserving history/version completeness.
- Action fallback/fixture values populate fields already required by `ActionResult`; no consumer loses data.
- The orchestrator deletion removes an unreachable branch after TypeScript narrowing; runtime tests prove behavior remains intact.
- Test narrowing changes compile-time certainty only and preserves their runtime assertions.

## Required evidence

Before this exception can be considered closed, all must pass:

```bash
npx tsc --noEmit
npm test
npm run test:m1
npm run test:m6
npm run gate
npm run test:golden-dataset
```

The iOS Debug build and all Closed Beta baseline checks must also remain green. Any failure rejects the exception and prevents integration/freeze.

## Closure evidence

- `npx tsc --noEmit`: PASS.
- `npm test`: PASS, 145 files / 1492 tests.
- `npm run test:m1`: PASS, 5 files / 29 tests.
- `npm run test:m6`: PASS through M1-M6; final M6 slice 7 files / 105 tests.
- `npm run gate`: GREEN, next milestone remains `Closed Beta Preparation`.
- `npm run test:golden-dataset`: PASS, 1 file / 5 tests; governed Dashboard score remains 970/1000.
- iOS Debug build: PASS before the TypeScript-only exception; no Swift or Xcode project file is part of this exception.

Conclusion: the P0 type-coherence defect is closed without changing public contract fields, frozen milestone status, or runtime authority boundaries.
