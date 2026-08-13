# MVP-T06 Validation Plan

## RED/GREEN focused validation

- eight Exact Test Manifest suites;
- inventory row/field/classification completeness;
- AI Boundary, Application entry and State mutation guards;
- UserDefaults key and direct-write guards;
- Store writer and migration-source guards;
- production target/Next.js/Preview isolation;
- negative tests for unknown key, unknown command and new exception.

## Regression and build

- Gate 1 and Gate 2 focused regressions;
- EF0-A2 through A4 and M1–M6 applicable regression;
- P1 serial authoritative profile and P3 cross-track governance;
- Planning and repository TypeScript;
- Structured Governance and Dashboard parity without changing Allowed Step;
- Golden Dataset;
- iOS Debug Build using fresh independent DerivedData;
- P0/P2 visible baseline comparison and anti-hiding scan;
- `git diff --check`, exact path/mode/blob scope audit and Candidate identity.

## Acceptance

All six local criteria and all four Gate 3 pre-review dimensions must PASS.
The Candidate must have one parent and exactly 36 changed paths: 12 Runtime,
8 Test, 14 Governance/Evidence and the two approved Validation Authority
Exception paths:

1. `docs/EngineeringFoundation/FoundationValidationProfileRegistry.json`
2. `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts`

Any different count or any skipped/filtered test fails closed.
