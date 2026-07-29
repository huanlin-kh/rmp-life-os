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

## CSA-V1-EX1 Conceptual Architecture Documentation

Implementation Authority: NONE

`CSA-V1-EX1` is an architecture-only documentation exception. CBP4 remains the only Dashboard-authorized delivery milestone, with `Growth Path AI (CBP4)` as the exact Allowed Next Step. The exception grants no implementation authority, including no authority to implement CBP4 on this branch. Database Design, API Design, and M7 remain unauthorized.

Only the named sections and entries listed in the exception scope may change; listing a shared governance file never grants whole-file authority:

- `docs/FreezePolicy.md`: only this `CSA-V1-EX1 Conceptual Architecture Documentation` section and, after explicit user freeze confirmation, a `Conceptual System Architecture v1.0 Frozen` section;
- `docs/RMP-Roadmap.md`: only its `Conceptual System Architecture v1.0` section; its byte-zero marker is immutable;
- `docs/CHANGELOG.md`: only a `Conceptual System Architecture v1.0 - Canonical Freeze` entry after explicit user freeze confirmation;
- the exception record, candidate architecture, independent review, freeze evidence, and dedicated test: only the file-specific responsibilities enumerated in `docs/Exceptions/CSA-V1-EX1-CBP4-Progression.md`.

No Database, API, Runtime, Kernel, Engine, AI, UI, M7, or M1–M6 Frozen module work is authorized. The existing byte-zero `RMP-Freeze-Exception-V1` record must not be modified or supplemented. CSE, `PlanningCoordinator`, SwiftUI delivery, non-fact Projection, and stateless Engine invariants remain unchanged.

Before explicit user freeze confirmation, `Status: APPROVED` authorizes only the candidate conceptual architecture and independent Architecture Review; it does not authorize any freeze-registration change.

After explicit user freeze confirmation, authorization is limited to the precisely enumerated freeze-registration changes: candidate metadata, review confirmation, Freeze Record, exception closure, the named FreezePolicy, Roadmap, and CHANGELOG sections or entries, and the dedicated acceptance test.

All freeze-registration changes and the Exception transition from `APPROVED` to `APPROVED AND CLOSED` must be completed in the same atomic commit; no intermediate open state is permitted, and Implementation Authority remains `NONE`.

Every change in this exception scope must pass both:

```bash
npx vitest run tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts
npm run gate
```

## Conceptual System Architecture v1.0 Frozen

Status: FROZEN

Authority: CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE

Implementation Authority: NONE

Frozen scope:

- the Personal Evolution OS system definition and authority hierarchy;
- one Personal Intelligence Kernel and one CSE semantic commit authority;
- the ten governed capability systems and the Reality-to-Learning main loop;
- Runtime, AI, Action, Memory, Evolution Environment, Data Infrastructure, Projection, Contract, deployment, privacy, recovery and delivery-gate boundaries;
- the twenty authority invariants registered in `docs/ConceptualSystemArchitectureV1FreezeRecord.md`.

This architecture-only freeze does not authorize implementation, Database Design, API Design, Runtime, Kernel, Engine, AI, UI, Prompt, Provider, Persistence, Deployment, M7, or CBP4 work. Dashboard and MDS remain the highest execution rules, and `Growth Path AI (CBP4)` remains the only Allowed Next Step.

Any change to the frozen scope requires a new Dashboard-authorized architecture exception, independent Architecture Review, explicit user confirmation, updated freeze evidence, and an atomic governance registration. No existing frozen lower authority may be weakened or silently redefined.

Every proposed change to this frozen scope must pass:

```bash
npx vitest run tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts
```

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

## CSA-V1-EX2 Frozen Lifecycle Consistency Correction

Status: APPROVED AND CLOSED

Implementation Authority: NONE

User Correction Freeze Confirmation: CONFIRMED

`CSA-V1-EX2` is closed after the renewed `CONFIRM` response applied the independently reviewed lifecycle-consistency correction, exact test protection, correction Freeze Record, review confirmation, exception closure, and named governance registrations in one atomic commit. The user's earlier `可以` authorized creation and execution of the exception but was not correction freeze confirmation.

The existing Conceptual System Architecture v1.0 freeze and change rule remains in force and is not weakened or replaced. Architecture semantics, twenty acceptance criteria, twenty freeze invariants, ADR decisions, and all existing frozen upstream authority remain unchanged.

After renewed explicit user correction freeze confirmation, the corrected canonical architecture and tests, review confirmation, new correction Freeze Record, exception closure, and named governance entries must occur in one atomic commit, transitioning `Status: APPROVED` to `Status: APPROVED AND CLOSED`.

Only the exact paths and named responsibilities in `docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md` are authorized. No Product, Theory, Runtime, Kernel, Technical Architecture, source, schema, dependency, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, M7, or implementation change is authorized. Dashboard and MDS remain authoritative, and `Growth Path AI (CBP4)` remains the only Allowed Next Step.

No work remains authorized under `CSA-V1-EX2`. Any future conceptual architecture change requires a new Dashboard-authorized exception, independent Architecture Review, explicit user confirmation, and atomic freeze registration.

## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen

Status: FROZEN

Authority: CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE

Implementation Authority: NONE

Frozen Scope: lifecycle consistency wording and exact acceptance-test protection only; architecture semantics are unchanged.

Proposal Baseline: `0db357b2d95873b016878c698c277fe4a4d70a9a`

Correction Review Baseline: `7709b48f93173db7e6f9b04ab17d830acd223cbd`

Original Reviewed Candidate: `f347f070cdf0acccd67ec9565fc1fd35675a51d1`

Original Canonical Freeze Commit: `282f02fccef0cb9541b10d14e83895c59a8f9302`

Corrected Canonical SHA-256: `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e`

Freeze Evidence: `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md`

The original Freeze Record remains byte-for-byte and Git-blob immutable. `Growth Path AI (CBP4)` remains the only Allowed Next Step, and Database Design, API Design, M7, product work, source changes, dependency changes, and implementation remain unauthorized.

Any future change requires a new Dashboard-authorized exception, independent Architecture Review, explicit user confirmation, a new atomic freeze record, preserved or explicitly migrated twenty invariants, and this regression command:

```bash
npx vitest run \
  tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts \
  tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts \
  tests/kernel/technical-architecture-v1.1.acceptance.test.ts \
  tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts
```

## CSA-V1-EX3 Refreeze Governance Evidence Correction

Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

`CSA-V1-EX3` is a governance-evidence-only correction. The user's authorization to create and execute EX3 is not the later User Governance Evidence Freeze Confirmation. Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation.

Frozen facts remain: EX2 closure `284c2510cd1e6551b1ea99ff17ef0be0eb231473`; required EX2 closure parent `7709b48f93173db7e6f9b04ab17d830acd223cbd`; corrected canonical SHA-256 `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e`; original canonical freeze commit `282f02fccef0cb9541b10d14e83895c59a8f9302`. The canonical architecture path is forbidden and remains byte-for-byte and blob-identical to EX2 closure.

The exact four defects are: stale contradictory post-closure EX2 Review prose; the unpreauthorized second `## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen` section; missing exact EX2 closure-parent binding; and missing exact CHANGELOG-entry isolation. The unpreauthorized section must remain unchanged before confirmation and be removed, not ratified, after confirmation.

Before final confirmation, the canonical architecture, existing EX2 Review, original and EX2 correction Freeze Records, Dashboard, and unpreauthorized FreezePolicy section remain at their `284c2510cd1e6551b1ea99ff17ef0be0eb231473` blobs. The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority. After confirmation, exactly the nine Task 5 paths authorized by the exception change in one atomic commit, all nine changes occur together, and `Status: APPROVED` transitions atomically to `Status: APPROVED AND CLOSED`. The canonical path is never authorized.

This is the only EX3 FreezePolicy section. It is pre-registered now and may only be updated in place after confirmation; no second EX3 frozen section may be added. Dashboard and MDS remain authoritative, the Roadmap byte-zero marker remains immutable, `Growth Path AI (CBP4)` remains the only Allowed Next Step, and no Product, Theory, Runtime, Kernel, Technical Architecture, source, dependency, schema, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, M7, CBP4 implementation, or other implementation authority is granted.

## CSA-V1-EX4 — EX3 Authorization Chain Remediation

Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

Final Refreeze Confirmation: PENDING

Authorization Provenance Correction: CONFIRMED BEFORE CORRECTION

Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION

Event A: the first external `确认`, before any EX4 file modification, authorized EX4 creation/execution and the then-six-path initial draft.

Event B: after work stopped on discovering the necessary seventh path, the second external `确认`, before that path changed, prospectively added the EX2 lifecycle test to form the seven-path initial commit.

Event C: the third external `确认`, before any provenance-correction modification, authorizes only this one-time correction across the same seven paths.

Event D: the fourth external `确认`, before any review-gap modification, authorizes only these two reviewed fixes across the same seven paths.

Event A did not alone authorize the final seven paths. Events A and B together authorized historical initial checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee`; Event C authorized provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af`; Event D authorizes only this review-gap closure. None is final refreeze confirmation.

EX3 AuthorizationBaseline V1–V4 and commits `5bfc4e2d3138a0274056ed935bdfbc66f8e49bed`, `097851150137effdb1a1f777987cf98401cbf593`, `3547d65c7bfc951d6b4535ec6c2abdbdbf34cfd1`, `1c1fc4aa49fa806e59219cd04815a201bdbaea73`, and `65e8c8830e4fecc4b4fd76afa28f585827b97551` are immutable historical evidence only. Their current authorization effect is `NONE`; no statement inside them supplies present authority.

Historical first-add checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee` has exact parent `65e8c8830e4fecc4b4fd76afa28f585827b97551` and exact seven-path diff. Provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af` has exact parent `b8318acd47bf11cca7c2576c008f883063baa8ee` and the same seven-path diff. Both are historical. The current prospective authority checkpoint is the unique first commit after `e14d911a90719bc73c3e7244c75d89779adaf2af` that introduces the exact review-gap marker in the EX4 exception, has `e14d911a90719bc73c3e7244c75d89779adaf2af` as parent, and changes those same seven paths. Event D authorizes it; markers, text, tests, and commits do not authorize themselves.

After the one-time review-gap closure checkpoint and before one final confirmed atomic closure, the complete EX4 exception and plan and this complete EX4 section are immutable. Proposal, independent review, and mechanical ReviewBaseline stages may change only their pre-authorized stage paths and the dedicated EX4 test. This closure opens no V2, V3, V4, V5, replacement baseline, second correction, or self-expanding authorization record. A new defect requires stopping for new user authorization.

EX4 preserves the four EX3 governance-evidence defects and the exact nine-path correction intent. It authorizes no correction application before the exact final confirmation. The canonical architecture, Dashboard, MDS, original Freeze Record, and EX2 Freeze Record remain unchanged; the Roadmap byte-zero marker remains immutable; `Growth Path AI (CBP4)` remains the only Allowed Next Step; Implementation Authority remains `NONE`.

This is the only EX4 FreezePolicy section. It may change only in the final confirmed atomic closure; no second EX4 frozen section may be added.
