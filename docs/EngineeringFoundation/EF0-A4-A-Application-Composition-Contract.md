# EF0-A4-A Application Composition Contract

Status: IMPLEMENTED CANDIDATE — NOT FROZEN  
Scope: Application Composition only

## Composition Authority

`PlanningApplicationAssembly.makeContext()` is the only EF0-A4-A dependency creation authority. It receives two non-optional factory closures through `PlanningCompositionDependencies` and creates one `PlanningApplicationSession` plus one `PlanningExistingFlowBridge` for each requested context.

## Input Contract

- `makeEntrySession`: non-optional factory returning the frozen EF0-A3 Application Session.
- `makeExistingFlow`: non-optional factory returning the frozen Existing Authorized Flow bridge.
- Factory selection belongs to the caller; EF0-A4-A does not supply a default production graph and does not construct a coordinator.

## Output Contract

`PlanningCompositionContext` returns the same two dependency identities created by the supplied factories:

- `entrySession`
- `existingFlow`

Lifetime is **per composition context**. Every call to `makeContext()` invokes each factory exactly once and returns a new context containing those results.

## Invariants

1. Dependencies cannot be absent because the factories and context members are non-optional.
2. Factory failures are not translated or swallowed by this seam; the current factories are synchronous, non-throwing functions.
3. **No execution side effects** are permitted: composition creates references only.
4. The assembly does not submit an intent, invoke a handler, send an Existing Flow command, or change UI state.
5. EF0-A2 contracts and EF0-A3 boundary/runtime assets remain unchanged.

## Non-Goals

No execution ownership migration, Handler ownership migration, Existing Flow replacement, coordinator construction, UI wiring, Store, Repository, SwiftData, AI Gateway, Memory, Personal Model, M7, or Phase 1 work is part of this contract.
