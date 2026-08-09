# EF0-A2 Freeze Evidence Report

## 1. Contract Identity

| Field | Value |
| --- | --- |
| Contract Name | EF0-A2 Application Contract Foundation |
| Version | 1.0.0 |
| Baseline Commit SHA | `fcfa5f47e2c02264bddc8615101f917a38f9e6d9` |
| Date | 2026-08-09 |
| Phase | Phase 0 — Governance Foundation |
| Scope | Contract only |

The baseline contains the Planning Intent, Planning Query, Planning Query Result, Planning ViewState, and public Error Contract. It also contains the TypeScript contract, JSON Schema, Swift mirror, shared fixture, and cross-language parity test.

## 2. Authority Declaration

| Asset | Authority |
| --- | --- |
| TypeScript Contract | Semantic authority |
| JSON Schema | Structural validation authority |
| Swift Mirror | Client mirror; it does not create independent semantics |
| Shared Fixture | Cross-language consistency evidence |

Authority order is TypeScript semantic contract → JSON Schema structural validation → Swift client mirror. The fixture proves serialization compatibility; it does not become a new authority.

## 3. Validation Evidence

| Evidence | Command | Result |
| --- | --- | --- |
| Contract tests | `npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts` | PASS |
| Freeze governance tests | `npx vitest run tests/kernel/ef0-a2-application-contract/ef0-a2-freeze.acceptance.test.ts` | PASS |
| Milestone governance tests | `npx vitest run scripts/check-milestone-gate.test.ts` | PASS |
| Regression tests | `npm test -- --reporter=dot` | PASS |
| Typecheck | `npx tsc --noEmit` | PASS |
| iOS Debug Build | `xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -sdk iphonesimulator CODE_SIGNING_ALLOWED=NO build` | PASS |

Covered validation behavior:

- unknown fields are rejected by the TypeScript validators and closed JSON Schema objects;
- invalid enum variants are rejected;
- missing required fields are rejected;
- the shared fixture round-trips through the Swift mirror without serialization drift;
- Failure results map to the public `code`, `message`, and `retryable` Error Contract;
- Query remains read-only and validated inputs are not mutated.

## 4. Boundary Declaration

EF0-A2 permits Contract Definition only.

Frozen assets:

- `src/core/planning-application-contract/types.ts`;
- `src/core/planning-application-contract/schema.json`;
- `src/core/planning-application-contract/validate.ts`;
- `src/core/planning-application-contract/index.ts`;
- `src/core/planning-application-contract/fixtures/v1.json`;
- `mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift`;
- `tests/kernel/ef0-a2-application-contract/application-contract.test.ts`;
- `tests/kernel/ef0-a2-application-contract/main.swift`.

Not included and not authorized:

- Application Session;
- Handler Runtime;
- PlanningCoordinator;
- Repository or SwiftData;
- AI Gateway;
- UI migration;
- Phase 1, Personal Model, or Memory.

These exclusions are dependency records only. This freeze does not implement them and does not automatically authorize EF0-A3.

## 5. Reproducibility

The baseline exists as commit `fcfa5f47e2c02264bddc8615101f917a38f9e6d9`. Reproduction requires checking out that commit and running the contract test command above. Freeze acceptance additionally verifies that the current frozen contract paths have no diff from the baseline and contain none of the prohibited Runtime symbols.
