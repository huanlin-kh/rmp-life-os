# CBP-UI-001 Problem Solver Action Home Authorization

- **Status:** APPROVED
- **Track:** Closed Beta Preparation
- **Task ID:** CBP-UI-001
- **Allowed step:** Problem Solver Action Home only
- **Approved design:** `docs/superpowers/specs/2026-08-06-problem-solver-action-home-design.md`
- **Design commit:** `0052328f1`
- **M7:** LOCKED

## Decision

The project owner explicitly authorizes `CBP-UI-001` to run in parallel with
the active `EF0-A2 Application Contract only` Foundation work unit. This
authorization does not replace, broaden, close, or advance EF0-A2.

The executable Dashboard values must be:

```text
EF0-A2 Application Contract only
CBP-UI-001 Problem Solver Action Home only
```

## Authorized files

The implementation may create or modify only:

- this authorization record and the Closed Beta authorization registry;
- the confirmed design and implementation plan;
- `scripts/check-milestone-gate.ts` and its focused test, only to render and
  fail-closed validate this exact parallel authorization;
- the generated `docs/MilestoneDashboard.md`;
- `mylifeos/mylifeos/Models/ProblemSolverActionHomeState.swift`;
- `mylifeos/mylifeos/Models/InsightInitialEntry.swift`;
- `mylifeos/mylifeos/Views/ProblemSolverActionHomePage.swift`;
- the minimum action-home, HomeView, InsightPageContent, container, and root
  status-bar wiring described in the approved design;
- focused Swift/Vitest tests, their runner, and the package script entry;
- Xcode project references only if a build proves the synchronized source
  group did not include a new Swift file.

The existing `b6be` asset may be used but its bytes and catalog metadata must
remain unchanged.

## Restrictions

- No M1-M6 Frozen Core changes.
- No Planning Contract or PlanningCoordinator changes.
- No Repository, SwiftData, storage migration, or remote sync changes.
- No AI Service, Provider, Prompt, or model configuration changes.
- No second action route implementation, second state machine, or Next.js
  product entry.
- No successor task is authorized by completion of CBP-UI-001.

## Required verification

```bash
npx vitest run scripts/check-milestone-gate.test.ts app/problem-solver-action-home.test.ts
npm run test:problem-solver-action-home-state
npm run test:m6
npm run test:golden-dataset
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -sdk iphonesimulator -configuration Debug -derivedDataPath /tmp/codex-problem-solver-home-derived CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
```

The final diff must show no changes under `src/core/**`, `rmp-core/**`,
Planning, Repository, SwiftData, AI Service, Prompt, or the `b6be` asset.
