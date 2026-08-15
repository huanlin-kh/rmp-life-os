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

## Personal Evolution Architecture v1.1 Frozen

`docs/RMP-Life-OS-Personal-Evolution-Architecture-v1.1.md` is frozen as the downstream Personal Evolution protocol and runtime architecture.

The freeze protects:

- the governed separation between Experience Submission and Accepted Life Event;
- CSE as the single semantic commit authority;
- Evolution State as a rebuildable Projection;
- Human Governance over Personal Model changes;
- dynamic Value Model formation from user-confirmed upstream entities;
- AI Companion and Second Self authority boundaries;
- the non-authorizing Phase 0–6 dependency order.

This architecture freeze does not freeze concrete code, JSON Schema, persistence schema, Prompt, AI model, transport vendor, or database vendor, and it does not authorize Phase 1–6 implementation.

Changes to the frozen scope require an Architecture Exception with rationale, upstream compatibility analysis, an updated Architecture Review, and a passing:

```bash
npx vitest run tests/kernel/personal-evolution-architecture.acceptance.test.ts
```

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

## EF0-A2 Application Contract Foundation Frozen

Status: FROZEN

Version: 1.0.0

Baseline: `fcfa5f47e2c02264bddc8615101f917a38f9e6d9`

The following Contract-only paths are frozen:

- `src/core/planning-application-contract`;
- `mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift`;
- `tests/kernel/ef0-a2-application-contract/application-contract.test.ts`;
- `tests/kernel/ef0-a2-application-contract/main.swift`.

This freeze does not include or authorize Application Session, Handler Runtime, PlanningCoordinator, Repository, SwiftData, AI Gateway, UI migration, Phase 1, Personal Model, or Memory.

Changes require an explicit governance exception, compatibility and version analysis, updated freeze evidence, Human Approval, and passing EF0-A2 contract and freeze acceptance tests. EF0-A3 is not an automatic successor; only a separately submitted Authorization Request is permitted.

## EF0-A3 Application Boundary Foundation Frozen

Status: FROZEN

Boundary Version: 1.0.0

Baseline: `1bb40f4f186337c8bac8f2f71a807145743e8c95`

The freeze protects the Planning Application Session, Intent Handling, Entry Handler, closed Authorization Result, application-owned composition/bridge, governed `PlanningMockFlowContainer`, active Starter entry delegation, and their EF0-A3 / EF0-A3-B boundary regressions.

The protected active entry chain is:

```text
SwiftUI
→ PlanningApplicationSession
→ PlanningIntentHandling
→ PlanningEntryHandler
→ PlanningEntryAuthorizationResult
→ PlanningExistingFlowBridge
→ Existing Flow
```

This freeze does not authorize EF0-A4 implementation, new Coordinator behavior, Repository/SwiftData/AI Gateway expansion, Memory, Personal Model, Phase 1, broad UI redesign, or M7.

Changes require an explicit governance exception, boundary impact analysis, updated Freeze Evidence and Human Decision records, and passing EF0-A2, EF0-A3, EF0-A3-B, full regression, typecheck, governance Gate, and iOS Debug Build validation. The only permitted successor action is an `EF0-A4 Authorization Request`.

## Phase 0 Product Boundary and Governance Foundation Frozen

Status: **COMPLETE / FROZEN / GREEN**

Candidate: `56b196977867f3da0e82676c1e3e96aa07e209ab`

Tree: `ed326ac53e66d289887237cf2c2d4a3e0c67a461`

The Phase 0 freeze protects:

- the Gate 1 Application AI boundary and Human authority;
- the Gate 2 single Persistence write authority, immutable history and recovery;
- the Gate 3 Legacy classification and isolation boundary;
- the Gate 4 append-only, privacy-minimized Governance Audit boundary;
- TypeScript Contract/Schema/state-machine semantic authority;
- SwiftUI as product delivery surface and PlanningCoordinator as the unique
  Planning orchestration entry;
- all Gate 1–4 Human decisions, Freeze evidence and accepted Candidate identities;
- the accepted MVP-T08 double-clean engineering regression identity.

Any Phase 0 Frozen change requires an explicit Exception Rule, impact analysis,
updated Architecture Review and Human decision, plus the applicable Gate,
Frozen, TypeScript, governance, Dashboard parity and iOS Build validations.

This freeze does not unlock M7, authorize Production Activation, open Phase
0.5, Memory, Personal Model, Evolution Loop or any successor Phase.

Freeze evidence:

- `docs/EngineeringFoundation/Phase-0-Formal-Architecture-Acceptance-Report.md`;
- `docs/EngineeringFoundation/Phase-0-Engineering-Evidence-Report.md`;
- `docs/EngineeringFoundation/MVP-T09-Human-Decision-Record.md`;
- `docs/EngineeringFoundation/Phase-0-Final-Freeze-Report.md`.

## Phase 0.5 Application Integration Boundary Frozen

Status: **COMPLETE / FROZEN / GREEN**

The frozen Phase 0.5 object is MVP-T15 Candidate
`0bc6bce40247401e0089eb88c90907e9aa2d89a8`, Tree
`4b4ea2ce91553bae95a6a7c821290c16b84de5a1`. It preserves the accepted T11
Composition lifecycle, T12 Intent boundary, T13 safe ViewState/error mapping
and T14 production-flow closure as one integrated Application boundary.

Any change to that boundary requires an explicit Exception Rule, impact
analysis, exact Manifest, regression evidence and Human approval. This freeze
does not authorize MVP-T16, Phase 0.75, Personal Model, Memory, Evolution Loop,
Production Activation or M7 unlock.

Freeze evidence:

- `docs/EngineeringFoundation/MVP-T15-Result-Human-Acceptance-Decision-Record.md`;
- `docs/EngineeringFoundation/Phase-0.5-Formal-Four-Dimension-Acceptance-Report.md`;
- `docs/EngineeringFoundation/Phase-0.5-Final-Freeze-Human-Decision-Record.md`;
- `docs/EngineeringFoundation/Phase-0.5-Final-Freeze-Report.md`.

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

Any pull request that modifies the frozen Personal Evolution Architecture scope must run:

```bash
npx vitest run tests/kernel/personal-evolution-architecture.acceptance.test.ts
```

The Personal Evolution Architecture Review must remain PASS. This rule does not advance the Milestone Dashboard or authorize Runtime implementation.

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

Any pull request that modifies the frozen EF0-A2 Application Contract Foundation must run:

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts tests/kernel/ef0-a2-application-contract/ef0-a2-freeze.acceptance.test.ts
```

The EF0-A2 contract baseline and Contract-only boundary must remain PASS. A passing result does not authorize Runtime implementation.

## Development Rule

New modules must build on top of frozen milestones. Closed Beta Preparation must build on M6 Action. New feature work must not weaken ConversationState, engine contracts, Stage Retrieval guarantees, Position Evaluation guarantees, Blueprint Retrieval guarantees, Action Retrieval guarantees, Action Loop guarantees, result clarification integration, history, versioning, or state-transition guarantees.
