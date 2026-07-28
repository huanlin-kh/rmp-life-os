# Milestone CBP2-EX1

Milestone: CBP2-EX1

Name: SwiftData Adapter + Idempotent Legacy Migration

Status: Frozen

Completed:
- SwiftData Knowledge Library and Adapter Contract
- Normalized SwiftData record schema and aggregate Codec
- Actor-isolated `PlanningSwiftDataRepository`
- Atomic versioned commit with immutable Event history
- Idempotent FileRepository and UserDefaults legacy migration
- Migration ledger, source fingerprint verification, relaunch recovery, and failure rollback
- Production Repository bootstrap and controlled fallback states
- PlanningCoordinator unique-entry cutover
- Pre-mutation `.expedition` legacy write guard and non-persistent authoritative projection
- Unit, integration, Swift parity, source-audit, architecture, full-suite, and iOS build verification

Architecture Review: PASS

Allowed Next Module: Growth Path AI (CBP4)

## Frozen Scope

CBP2-EX1 freezes the authorized SwiftData exception scope recorded in `docs/RMP-Roadmap.md`, including:

- `src/core/planning-swiftdata-knowledge-library`
- `src/core/planning-swiftdata-contract`
- `src/core/planning-swiftdata-engine`
- `mylifeos/mylifeos/Models/PlanningSwiftData`
- legacy migration sources and Swift verification runners
- PlanningCoordinator production composition
- reviewed single-entry cutover seams
- SwiftData fixtures and `planning-swiftdata-*` acceptance tests
- `docs/PlanningSwiftDataArchitectureReview.md`

Future changes require a failed regression, failed Architecture Review, or confirmed P0 defect and must follow the Exception Rule. No remote sync, CloudKit, legacy deletion, dual-write, second active mainline, Personal Evolution runtime, CBP4 AI behavior, or M7 behavior is frozen or authorized here.

## Verification Record

Verified on 2026-07-27:

| Command / Evidence | Result |
| --- | --- |
| Integrated Planning suites | PASS — 36 files / 397 tests |
| `npm run test:planning:phase1` | PASS — 8 files / 90 tests |
| `npm run test:planning:persistence:full` | PASS — Vitest plus all Swift runners |
| `npm run test:planning:mock:full` | PASS — Vitest plus Swift contract, engine, integration and upstream regressions |
| Product conflict-adjacent suites | PASS — 18 files / 214 tests |
| `npm test` | PASS — 183 files / 1986 tests |
| `npx tsc --noEmit` | PASS |
| `npm run lint` | PASS — 0 errors, 26 existing warnings |
| `git diff --check` | PASS |
| iOS Simulator Debug build | PASS — `BUILD SUCCEEDED` |
| Architecture Review | PASS |

## Boundary Decision

- `PlanningCoordinator` remains the sole formal Planning orchestration and aggregate-write entry.
- SwiftData is accessed only through a Repository; SwiftUI and AI services do not access persistence directly.
- Migration is retained, idempotent, recoverable, and fails closed before authority cutover.
- CBP1–CBP3 semantics and the certified M1–M6 baseline remain protected.
- CBP4 may start only after the generated Dashboard confirms this exception is Frozen and identifies CBP4 as the Allowed Next Step.
