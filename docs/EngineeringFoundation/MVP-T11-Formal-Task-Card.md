# MVP-T11 Formal Task Card

Task: **MVP-T11 — Application Composition Production Lifecycle**

Phase contribution: **Phase 0.5 pre-review foundation only**

Task type: **Application lifecycle ownership and production composition activation**

## Objective

Establish one App-owned Composition Root that creates, holds, restores,
suspends and destroys one Planning Application Session/context lifecycle. Every
active View consumes the injected context and may not create a business Session,
Coordinator, Repository, AI capability or Audit Store.

## Proven starting state

- EF0-A4-A already freezes the three-file dependency assembly seam, but it is
  intentionally inactive in SwiftUI production.
- `PlanningMockFlowContainer` currently calls
  `PlanningApplicationComposition.makeDefaultRuntime()` in its initializer.
- `mylifeosApp` owns `GameState` and injects the AI capability, but owns no
  Planning Application Session/context lifecycle.
- No App-level start/background/restart recovery owner exists for Planning.

## Required outcome

```text
mylifeosApp
→ one ApplicationCompositionRoot
→ frozen PlanningApplicationAssembly
→ one PlanningCompositionContext
→ injected Session + Existing Flow
→ View intent and presentation only
```

The root must support injected factories for tests, create at most one live
context per App lifecycle generation, resume persisted Planning state once on
start/restart, handle background/termination without silent work loss, and make
destruction observable and testable.

## Non-goals

No new business feature, Coordinator semantics, Repository/SwiftData schema,
AI/Prompt behavior, Domain state machine, Audit contract, UI redesign, cloud
sync, Personal Model, Memory, Evolution Loop, M7, MVP-T12 or Phase 0.5 opening.

## Preconditions

- Dashboard explicitly authorizes MVP-T11 only.
- MVP-T10 is PASS / HUMAN ACCEPTED and its governance result is reachable.
- Exact 26 construction paths and the three-path Frozen Runtime Exception are
  Human approved.
- Construction begins from a clean isolated descendant of governance parent
  `3c0efc58cfbc53ecc1843f198be47cfe34a03e2d`.

## Completion standard

MVP-T11 requires Contract/Schema/Swift parity, one App root, one context per
lifecycle generation, View-construction guard, injected test doubles,
start/background/restart/recovery/failure coverage, iOS Debug Build, applicable
Phase 0 Frozen regression, Exact 26 identity, six-part local acceptance and one
Human Result Acceptance Request. Completion does not open MVP-T12 or Phase 0.5.
