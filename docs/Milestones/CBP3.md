# Milestone CBP3

Milestone: CBP3

Name: Planning Mock Flow

Status: Frozen

Completed:
- Planning Mock Flow Knowledge Library
- TypeScript Contract, JSON Schemas, validators, and versioned scenarios
- Pure TypeScript and Swift state-machine Engines with transition parity
- PlanningCoordinator as the unique product orchestration entry
- Local-first aggregate mutation, history, save rollback, and relaunch resume
- SwiftUI Goal-to-Mock-Today product flow
- Unit, source-contract, parity, real-filesystem integration, and Architecture Review tests

Architecture Review: PASS

Allowed Next Module: Growth Path AI (CBP4)

## Frozen Scope

CBP3 freezes the mock product chain:

```text
Goal Input
→ Goal Understanding
→ Growth Stages
→ Starting Position
→ one current Quest
→ Milestones
→ Steps
→ Mock Today link
```

It freezes PlanningCoordinator as the only orchestration entry, TypeScript RMP Core as the protocol and state-machine authority, SwiftUI as the delivery surface, progressive generation timing, one-current-Quest enforcement, request fingerprint validation, append-only confirmed history, Repository-only local persistence, and redacted presentation DTOs. It introduces no provider call, remote sync, or second Next.js product entry.

Frozen artifacts:
- `docs/PlanningMockFlowKnowledgeLibrary.md`
- `docs/PlanningMockFlowContract.md`
- `docs/PlanningMockFlowArchitectureReview.md`
- `src/core/planning-mock-flow-knowledge-library`
- `src/core/planning-mock-flow-contract`
- `src/core/planning-mock-flow-engine`
- `tests/fixtures/planning-mock-flow*`
- `tests/kernel/planning-mock-flow-*.test.ts`
- `mylifeos/mylifeos/Models/PlanningMockFlow`
- `mylifeos/mylifeos/Resources/PlanningMockFlow`
- `mylifeos/mylifeos/Views/PlanningMockFlow`
- `mylifeos/mylifeos/Views/StarterGuidePage.swift` active delegation
- Planning Mock Flow Swift fixture and runner scripts
- `app/planning-mock-flow-*.test.ts`

## Verification Record

Verified on 2026-07-15:

| Command | Result |
| --- | --- |
| `npm run test:planning:mock` | PASS — 7 files, 93 tests |
| `npx tsc --noEmit -p tsconfig.planning.json` | PASS — no diagnostics |
| `./scripts/run-planning-mock-flow-contract-tests.sh` | PASS — 3 valid accepted, 5 invalid rejected |
| `./scripts/run-planning-mock-flow-engine-tests.sh` | PASS — 30 exact Swift parity cases |
| `./scripts/run-planning-mock-flow-integration-tests.sh` | PASS — 16 real-filesystem scenarios |
| SwiftUI source-contract tests | PASS — 2 files, 12 tests |
| Planning Mock Flow Architecture Review | PASS — 10 tests; no findings |
| `npm run test:planning:phase1` | PASS — 8 files, 90 tests |
| `npm run test:planning:persistence:full` | PASS — 81 TypeScript tests plus all Swift CBP1/CBP2 runners |
| `npm run test:m6` | PASS — complete M1–M6 upstream chain |
| `npm run test:golden-dataset` | PASS — 5 tests; score remains 970/1000 |
| iOS Simulator Debug clean `xcodebuild` | PASS — `BUILD SUCCEEDED`; zero CBP3 warning |
| Simulator cold launch | PASS — Goal Input rendered and flattened bundle fixture loaded |
| `npm test` | 15 historical assertion failures retained; 2 additional full-suite Swift compile timeouts passed 6/6 when rerun alone; no CBP3 failure |
| `npx tsc --noEmit` | Baseline retained — 11 accepted diagnostics; no CBP3 diagnostic |
| `npm run lint` | PASS — 0 errors, 26 accepted warnings; no CBP3 warning |
| `npm audit` | Diagnostic baseline retained — 7 findings: 1 low, 4 moderate, 2 high, 0 critical |
| scope / whitespace / credential audit | PASS — CBP3 and governance scope only; frozen CBP1/CBP2/M1–M6 paths unchanged |

## Manual Path Record

Acceptance data: `上架 RMP Life OS`, 180 days, `正在进行核心开发`, `核心流程已经跑通`, enter the single Quest, open one Milestone, choose `收集20条跨领域失败案例`, and Add to Today.

The Simulator cold launch and first page were visually inspected. macOS denied terminal Accessibility control, so the remaining taps could not be automated in that environment. The same full command/event path, follow-up branch, relaunch/resume, retry, stale response, duplicate command, illegal transition, save rollback, and malformed fixture behavior passed the 16-scenario real-filesystem integration runner.

## Mock Today Limitation

Mock Today saves a deterministic local link record and confirms it through the state machine. It does not insert a production task into the existing Today subsystem. Production Today integration is deferred and may not bypass the frozen PlanningCoordinator, Contract, or state lifecycle.

## Regression Pipeline

Run before any future change to frozen CBP3 artifacts:

```bash
npm run test:planning:mock:full
npm run test:m6
npm run test:golden-dataset
```

All commands must pass before merge. CBP4 work must begin again at the Knowledge Library step and may not modify CBP3 frozen artifacts without the Exception Rule.
