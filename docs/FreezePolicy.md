# Freeze Policy

## M1 Frozen

RMP Core Milestone M1 is frozen.

The following areas must not be modified freely:
- ConversationState
- StateTransition
- EngineContract
- Intent Engine
- Result Retrieval Engine
- Result Confirm Engine

## Exception Rule

M1 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M1 frozen modules is forbidden.

## M3 Frozen

RMP Milestone M3 Stage System is frozen.

The following areas must not be modified freely:
- Stage Library
- Stage Contract
- Stage Retrieval Engine

M3 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M3 frozen modules is forbidden.

## M4 Frozen

RMP Milestone M4 Position System is frozen.

The following areas must not be modified freely:
- Position Knowledge Library
- Position Contract
- Position Evaluation Engine

M4 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M4 frozen modules is forbidden.

## M5 Frozen

RMP Milestone M5 Blueprint System is frozen.

The following areas must not be modified freely:
- Blueprint Knowledge Library
- Blueprint Contract
- Blueprint Retrieval Engine

M5 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M5 frozen modules is forbidden.

## M6 Frozen

M6 Status: Frozen

RMP Milestone M6 Execution / Action System is frozen.

The following areas must not be modified freely:
- Action Knowledge Library
- Action Contract
- Action Retrieval Engine
- Action Loop

M6 frozen modules may be modified only when at least one condition is true:
- Kernel Test fails.
- Architecture Review fails.
- Regression Test fails.
- A P0 bug is found.

If none of these conditions is true, modifying M6 frozen modules is forbidden.

## Personal Evolution Intelligence Architecture v3.0 Frozen

`docs/RMP-Life-OS-Personal-Evolution-Intelligence-Architecture-v3.0.md` is frozen as the canonical unified architecture and succession index.

The freeze protects:

- the authority succession from Personal Intelligence OS through Personal Evolution Theory and Personal Evolution Architecture to Kernel / CSE and RMP Life OS;
- the preservation of every existing frozen domain authority;
- Kernel as the single semantic fact and rule system, and CSE as the single semantic commit authority;
- the ten semantic roles as governed mappings rather than new peer authorities;
- the separation of Action, Governed Model Update, and Validated Adaptive Change;
- governed Capability and Identity transition, including No Identity Change;
- Challenge as a cross-layer, user-rejectable mechanism;
- Personal Evolution Assets as user-owned, high-sensitivity personal data;
- the separation between the current Closed Beta scope and the ten-year architecture.

This freeze does not freeze or authorize code, JSON Schema, persistence schema, API, UI, Prompt, provider, deployment, Earth Online, Eight Islands, AI Agent, Character System, M7, or any future implementation module.

Changes to the frozen v3.0 scope require an Architecture Exception with rationale, affected-domain authority analysis, updated architecture review and freeze record, and a passing:

```bash
npx vitest run tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts
```

## Product Positioning Specification v1.0 Frozen

Status: FROZEN

Freeze evidence:

- `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md`;
- `docs/ProductPositioningV1Review.md`;
- `docs/ProductPositioningV1FreezeRecord.md`;
- `tests/kernel/product-positioning-v1.acceptance.test.ts`.

Authority: STRATEGIC PRODUCT POSITIONING

Implementation Authority: NONE

The freeze protects:

- the product category;
- target users, including the Closed Beta user;
- core problems, value, and differentiation;
- the strategic Personal Evolution Loop;
- the six product systems and their authority boundaries;
- the eight product-design review questions.

This freeze defines only the product category, target user, user value, and strategic positioning. It does not change Kernel, M7, or authorize implementation.

Any change to this protected scope requires:

- a new positioning review;
- explicit user confirmation;
- a versioned freeze record/update;
- applicable Architecture Exception handling;
- a passing acceptance test before merge:

```bash
npx vitest run tests/kernel/product-positioning-v1.acceptance.test.ts
```

The Dashboard and MDS cannot be bypassed.

## Technical Architecture Specification v1.1 Frozen

`docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md` is frozen as the canonical system-level technical architecture.

The freeze protects:

- Product, Application, Kernel, AI, and Infrastructure layer boundaries;
- Domain Architecture, dependency direction, and single fact ownership;
- CSE as the single semantic commit authority and stateless Engine rules;
- SwiftUI, TypeScript RMP Core, Repository, Persistence, and Deployment boundaries;
- AI Gateway, Event Governance, security, privacy, recovery, and idempotency rules;
- Personal Evolution Runtime as a cross-layer protocol rather than a sixth technical layer;
- Evolution Orchestrator as the single Personal Evolution Loop application entry;
- Model Alignment as a rebuildable Projection;
- Prediction Error and Model Error separation;
- the four semantic contracts and target-specific Self / World correction paths;
- the non-authorizing MVP and ten-year evolution boundary.

This freeze does not freeze or authorize database fields, API details, JSON Schema, UI, Prompt, Provider, runtime code, cloud synchronization, microservices, M7, or any implementation module.

Changes to the frozen scope require an Architecture Exception, upstream compatibility analysis, updated Architecture Review and Freeze Record, explicit user confirmation, and a passing:

```bash
npx vitest run tests/kernel/technical-architecture-v1.1.acceptance.test.ts
```

### TA-V1.1-EX1 Closed Beta Progression Compatibility

`TA-V1.1-EX1` is closed and frozen. It permits only the Technical Architecture acceptance regression to recognize the certified `Growth Path AI (CBP4)` Dashboard entry while continuing to reject Database Design、API Design and M7 as an Allowed Next Step.

Evidence:

- `docs/Exceptions/TA-V1.1-EX1-Closed-Beta-Progression.md`;
- `docs/TechnicalArchitectureV1.1ProgressionCompatibilityReview.md`;
- `docs/TechnicalArchitectureV1.1ProgressionCompatibilityFreezeRecord.md`;
- `tests/kernel/technical-architecture-v1.1.acceptance.test.ts`.

The exception does not modify the Technical Architecture specification or authorize any work beyond the certified CBP2-EX1 integration.

`PEI-V3-EX1` permits the state-only compatibility update from the broad Closed Beta Preparation
label to its generated next sub-milestone, Growth Path AI (CBP4). It does not change the frozen
architecture or authorize implementation outside the Dashboard and MDS.

## PA-GOV-EX1 Product Architecture Progression Closure

`PA-GOV-EX1` is approved, closed and frozen. It corrects only the time semantics of Dashboard
gate wording across the current product architecture authorities:

- freeze-time value: `Closed Beta Preparation`;
- current value after certified CBP2-EX1 integration: `Growth Path AI (CBP4)`.

Evidence:

- `docs/Exceptions/PA-GOV-EX1-Closed-Beta-Progression-Closure.md`;
- `docs/ProductArchitectureProgressionClosureReview.md`;
- `docs/ProductArchitectureProgressionClosureFreezeRecord.md`;
- `tests/kernel/product-architecture-progression-closure.acceptance.test.ts`.

This exception changes no product meaning, Kernel/CSE semantics, implementation authority or
milestone scope. M1–M6 remain Frozen, M7 remains locked, and CBP4 still requires the complete MDS.

## CBP1 Frozen

CBP1 Status: Frozen

Planning Data Foundation is frozen.

The following areas must not be modified freely:
- Planning Knowledge Library
- Planning Contract and JSON Schemas
- Planning fixtures and validators
- Planning state machine
- Swift Planning Contract mirrors

CBP1 frozen artifacts may be modified only for a failed Planning regression, a failed Architecture Review, or a confirmed P0 contract defect.

## CBP2 Frozen

CBP2 Status: Frozen

Planning Local Persistence is frozen.

The following areas must not be modified freely:
- Planning Persistence Knowledge Library
- Planning Persistence Contract and JSON Schemas
- Planning Persistence fixtures and validators
- Swift Planning Persistence Engine, Repository, codecs, and recovery rules
- Planning Persistence unit, integration, and architecture tests

CBP2 frozen artifacts may be modified only for a failed Planning Persistence regression, a failed Architecture Review, or a confirmed P0 persistence defect. Any change must preserve immutable user-confirmed history, legal version transitions, safe recovery, redacted errors, the Repository-only I/O boundary, and the reviewed CBP1 concurrency exception.

## CBP3 Frozen

CBP3 Status: Frozen

Planning Mock Flow is frozen.

The following areas must not be modified freely:
- Planning Mock Flow Knowledge Library
- Planning Mock Flow Contract, JSON Schemas, and fixtures
- TypeScript and Swift Planning Mock Flow Engines
- PlanningCoordinator mock runtime, adapter, presenter, and Domain Reducer
- SwiftUI Planning Mock Flow pages and Starter Guide delegation
- Planning Mock Flow unit, parity, integration, source-contract, and architecture tests

CBP3 frozen artifacts may be modified only for a failed Planning Mock Flow regression, a failed Architecture Review, or a confirmed P0 planning-flow defect. Any change must preserve PlanningCoordinator as the unique entry, progressive generation, exactly one current Quest, request-fingerprint validation, immutable confirmed history, legal aggregate versions, Repository-only persistence, redacted public DTOs, and the no-network mock boundary.

## CBP4 Frozen

CBP4 Status: Frozen

Growth Path AI is frozen.

The following areas must not be modified freely:
- Growth Path AI Knowledge Library
- Growth Path AI Contract, exact JSON Schemas, validators, and fixtures
- Pure Growth Path AI Engine
- Growth Path AI unit, frozen-lifecycle integration, and Architecture tests
- `PlanningGrowthPathAIGenerator` and its bundled resources
- The `goal_analysis` production cutover and atomic internal generation audit frozen by `CBP4-CUTOVER-EX1`

CBP4 frozen artifacts may be modified only for a failed Growth Path AI
regression, a failed Architecture Review, or a confirmed P0 generation defect.
Any change must preserve `PlanningCoordinator` as the unique entry, bounded
exact-schema and active-request validation, minimal Patch authority, the legal
Planning Command lifecycle, atomic candidate/audit persistence, public DTO
redaction, progressive generation, and the explicit exclusion of Positioning,
Quest, Milestone, Step, dynamic replanning, Personal Evolution Runtime, Human
Governance, and Second Self.

This Freeze does not authorize M7. M7 remains locked until a separate Dashboard
and full MDS sequence explicitly authorizes it.

## CBP2-EX1 SwiftData Freeze Exception

CBP2-EX1 Status: Frozen

Authorization is granted only by the single compact `RMP-Freeze-Exception-V1` JSON record beginning at byte 0 of `docs/RMP-Roadmap.md`. The record must exactly match the registered ID, parent, status, trigger, baseline, and SHA-256 hashes of the canonical scope and restriction arrays. Missing, duplicated, displaced, malformed, extended, or mismatched records fail closed. The Markdown section below is explanatory only and cannot authorize work.

The authorization baseline is the newest Roadmap-history commit whose exact byte-0 first line begins with the machine-record marker and differs from the exact first line in every parent commit. Marker-like prose below byte 0, including its later addition or removal, does not advance the baseline. A merge does not advance it when any parent already has the resulting first line. An uncommitted first-line mismatch fails closed.

The initial authorization commit may change only `scripts/check-milestone-gate.ts`, `scripts/check-milestone-gate.test.ts`, `docs/RMP-Roadmap.md`, `docs/FreezePolicy.md`, `docs/MilestoneDashboard.md`, and `package.json`. The current/latest reapproval commit changes exactly `docs/RMP-Roadmap.md`; gate implementation and policy changes must be committed separately before that Roadmap-only approval. The gate audits the closed commit interval from the previous authorization candidate itself through the current reapproval: every touched path must remain within the new canonical exception scope or the exact Task 0 governance files above. This closed interval lets a Roadmap-only approval safely reapprove an earlier governance-only candidate while preventing that candidate or any intervening commit from hiding a product change. After approval, ordinary changed-path auditing begins after the new authorization commit. Any malformed record, unauthorized authorization-commit path, out-of-scope closed-interval change, history-read failure, or ancestry ambiguity fails closed.

Trigger: Failed Architecture Review

The failed reviews in `docs/PlanningSwiftDataExceptionArchitectureReview.md` and `docs/PlanningCoordinatorCutoverExceptionArchitectureReview.md` authorize only the SwiftData adapter, idempotent two-source migration, verified bootstrap/cutover, and exact single-entry replacement work below.

Exact allowed scope:

- `docs/PlanningSwiftDataExceptionArchitectureReview.md`
- `docs/PlanningCoordinatorCutoverExceptionArchitectureReview.md`
- `docs/PlanningSwiftDataKnowledgeLibrary.md`
- `docs/PlanningSwiftDataAdapterContract.md`
- `docs/PlanningSwiftDataArchitectureReview.md`
- `docs/Milestones/CBP2-EX1.md`
- `docs/CHANGELOG.md`
- `src/core/planning-swiftdata-knowledge-library/**`
- `src/core/planning-swiftdata-contract/**`
- `src/core/planning-swiftdata-engine/**`
- `tests/fixtures/planning-swiftdata/**`
- `tests/kernel/planning-swiftdata-*.test.ts`
- `tests/kernel/planning-legacy-migration.integration.test.ts`
- `tests/kernel/planning-mock-flow-architecture.acceptance.test.ts`
- `mylifeos/mylifeos/Models/PlanningSwiftData/**`
- `scripts/run-planning-swiftdata-*.sh`
- `scripts/test-planning-swiftdata-*.swift`
- `scripts/run-planning-legacy-file-source-swiftc.sh`
- `scripts/run-planning-legacy-file-source-tests.sh`
- `scripts/run-planning-legacy-migration-swiftc.sh`
- `scripts/run-planning-legacy-migration-tests.sh`
- `scripts/run-planning-legacy-userdefaults-swiftc.sh`
- `scripts/run-planning-legacy-userdefaults-tests.sh`
- `scripts/test-planning-legacy-file-source.swift`
- `scripts/test-planning-legacy-migration.swift`
- `scripts/test-planning-legacy-userdefaults.swift`
- `scripts/test-planning-persistence-bootstrap.swift`
- `docs/RMP-Roadmap.md`
- `docs/FreezePolicy.md`
- `docs/MilestoneDashboard.md`
- `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningCoordinator.swift`
- `mylifeos/mylifeos/Models/PlanningMockFlow/PlanningMockFlowDependencies.swift`
- `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- `mylifeos/mylifeos/Models/InsightGoalBlueprintBridge.swift`
- `mylifeos/mylifeos/Models/TerritoryPlanningBlueprintBridge.swift`
- `mylifeos/mylifeos/Views/HomeView.swift`
- `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- `mylifeos/mylifeos/Views/InsightPageLayout.swift`
- `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift`
- `mylifeos/mylifeos/Views/BlueprintPageLayout.swift`
- `mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift`
- `mylifeos/mylifeos/Views/BlueprintLevelRoutePage.swift`

Machine-readable restrictions:

- `mylifeos/mylifeos/Views/StarterGuidePage.swift::struct-StarterGuidePage-only`
- `mylifeos/mylifeos/Views/PlanningMockFlow/PlanningMockFlowContainer.swift::preloaded-resume-seam-only`

This restriction asks `xcrun swiftc -frontend -dump-parse -` for the unique top-level `struct_decl` range of `StarterGuidePage` in both baseline and current source. Only bytes inside that compiler-reported declaration range may change; the prefix and suffix must remain byte-identical to baseline `18587768ebc0a9805ee8af4941de72523ad1b720`. Parser launch failure, diagnostics that prevent a successful parse, missing or duplicate top-level declarations, and invalid ranges fail closed.

The Planning container restriction accepts either the byte-identical foundation baseline or one deterministic transformation only: add the private `resumeLatestOnAppear` flag, preserve `true` for the default initializer and as the injected initializer's default, assign that injected value, and guard the existing `.task` resume with it. Missing or duplicate anchors, file deletion, altered defaults, unrelated container changes, and any byte outside that exact transformation fail closed.

The frozen entry files may change only for the replacements enumerated by the failed cutover review: compose the verified bootstrap Repository, dispatch supported formal edits through Coordinator Commands, publish a non-persistent aggregate projection, remove the duplicate Home positioning entry, make unsupported `.expedition` editors visibly read-only, prevent an already preloaded Coordinator container from starting a second automatic resume, and reject every `.expedition` legacy mutation before changing the in-memory root. Non-expedition behavior and the container's default automatic-resume behavior must remain unchanged.

The exact `tests/kernel/planning-mock-flow-architecture.acceptance.test.ts` path is authorized only to replace its frozen direct-`PlanningFileRepository` assertion with the approved production-composition boundary assertion; similarly named or adjacent Planning mock-flow tests remain outside this exception.

This exception does not authorize CBP1 semantic changes, modifications to the frozen FileRepository/CBP2 engine and recovery implementation, changes to CBP3 reducer/flow Engine/presenter/mock generator semantics, deletion of legacy data, post-cutover dual-write, remote sync, accounts, a second active mainline, or CBP4 behavior. A newly discovered frozen path is outside scope until Roadmap, FreezePolicy, gate scope, and Dashboard are updated and independently approved.

## CBP4-CUTOVER-EX1 Growth Path AI Cutover Freeze Exception

CBP4-CUTOVER-EX1 Status: Frozen

Authorization is granted only by the compact
`RMP-Freeze-Exception-V1-CBP4-CUTOVER` JSON record on the exact second line of
`docs/RMP-Roadmap.md`, immediately after the preserved byte-0 CBP2-EX1 record.
The record must match the registered ID, parent, status, trigger, baseline, and
SHA-256 hashes of the canonical scope and restriction arrays. Missing,
duplicated, displaced, malformed, extended, or mismatched records fail closed.
The Markdown section is explanatory only.

Trigger: Failed Architecture Review

Evidence:

- `docs/GrowthPathAICutoverExceptionArchitectureReview.md`

Exact allowed scope is the canonical gate scope: the five frozen Swift files
named by the failed review; cutover-only documentation, source, fixtures, tests,
adapter resources, and test harnesses; gate governance; Dashboard; CHANGELOG;
milestone evidence; and the exact Allowed Next Step assertion replacements in
the Technical Architecture v1.1, Personal Evolution v3, and SwiftData source
audit freezes. No View, route, Repository, remote-sync, or second-entry path is
authorized.

The five frozen Swift files are replacement-only and must pass their registered
machine-readable restrictions. Only `goal_analysis` may be replaced; public
ViewState/DTO redaction, the `PlanningCoordinator` unique entry, and atomic
candidate plus generation-audit persistence remain mandatory. The exception
passed all seven MDS columns independently before Freeze.

This exception is closed and frozen. It does not freeze CBP4 or authorize M7;
Allowed Next Step returns to Growth Path AI (CBP4), while M7 remains locked.

## Merge Rule

Any pull request that modifies M1 frozen modules must run:

```bash
npm run test:m1
```

All M1 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies M3 Stage modules must run:

```bash
npm run test:m3
```

All M3 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies M4 Position modules must run:

```bash
npm run test:m4
```

All M4 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies M5 Blueprint modules must run:

```bash
npm run test:m5
```

All M5 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies Action / Execution related modules must run:

```bash
npm run test:m6
```

All M6 tests must pass. Otherwise, the pull request must not merge.

Any pull request that modifies the frozen Personal Evolution Intelligence Architecture v3.0 scope must run:

```bash
npx vitest run tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts
```

The v3.0 architecture review must remain PASS. This rule does not advance the Milestone Dashboard, open M7, or authorize implementation.

Any pull request that modifies the frozen Technical Architecture v1.1 scope must run:

```bash
npx vitest run tests/kernel/technical-architecture-v1.1.acceptance.test.ts
```

The Technical Architecture v1.1 Review must remain PASS. This rule does not authorize Database Design, API Design, M7, or implementation and does not change the Dashboard's Allowed Next Step.

Any pull request that modifies CBP1 Planning Library, Contract, schemas, fixtures, state machine, or Swift mirrors must run:

```bash
npm run test:planning:phase1
```

The Planning Phase 1 pipeline must pass before merge.

Any pull request that modifies CBP2 Planning Persistence artifacts must run:

```bash
npm run test:planning:persistence:full
npx tsc --noEmit -p tsconfig.planning.json
npm run test:planning:phase1
```

The complete Planning Persistence runtime, typecheck, and upstream CBP1 regression pipeline must pass before merge.

Any pull request that modifies CBP3 Planning Mock Flow artifacts must run:

```bash
npm run test:planning:mock:full
npm run test:m6
npm run test:golden-dataset
```

The complete Planning Mock Flow runtime, Swift parity and integration runners, planning typecheck, and upstream CBP1/CBP2 regressions must pass before merge.

Any pull request that modifies CBP2-EX1 artifacts must run the current MDS-stage tests plus:

```bash
npm run gate:planning:swiftdata
npm run gate:planning:persistence
npm run gate:planning:mock
```

Before the exception is frozen, its dedicated gate and complete SwiftData/Planning regressions must pass. The generic gate must evaluate CBP2-EX1 while it is Current and return to registered CBP4 only after CBP2-EX1 is Frozen.

## Development Rule

New modules must build on top of frozen milestones. Closed Beta Preparation must build on M6 Action. New feature work must not weaken ConversationState, engine contracts, Stage Retrieval guarantees, Position Evaluation guarantees, Blueprint Retrieval guarantees, Action Retrieval guarantees, Action Loop guarantees, result clarification integration, history, versioning, or state-transition guarantees.
