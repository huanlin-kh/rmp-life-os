# MVP-T11 Task Package

Status: **GOVERNANCE OPEN / CONSTRUCTION NOT AUTHORIZED**

## Asset classification

| Asset | Class | Evidence and rule |
| --- | --- | --- |
| Three-file `Planning/Composition` assembly | REUSE / FROZEN | Existing identity-preserving factory seam; bytes remain unchanged |
| `PlanningApplicationSession` | REUSE / FROZEN | Existing actor and in-flight request ownership; no semantic change |
| `PlanningExistingFlowBridge` and `PlanningCoordinator` | REUSE / FROZEN | Existing execution route and unique planning authority remain unchanged |
| `PlanningApplicationComposition` | UPGRADE / FROZEN EXCEPTION | Must construct the default context through the frozen Assembly rather than expose View-owned construction |
| `PlanningMockFlowContainer` | UPGRADE / FROZEN EXCEPTION | Must consume injected context and remove `makeDefaultRuntime()` construction |
| `mylifeosApp` | UPGRADE / GATE 1 EXCEPTION | Must own and inject the single root while preserving AI injection |
| App-level Composition Root | NEW BUILD | Owns lifecycle state, injected factories, context identity and recovery trigger |
| View-owned Session/Coordinator construction | LEGACY / REMOVE | Current Container construction pattern is the duplicate lifecycle authority to cut off |
| EF0-A4-B isolated coordinator | REUSE / NON-ACTIVATED | Remains reference authority; Production Activation is outside T11 |
| Personal Model, Memory, Evolution Loop | BLOCKED | Outside authorized MVP/Phase boundary |

## MDS sequence

1. Contract: TypeScript lifecycle types, closed Schema, Validator and fixtures.
2. RED tests: uniqueness, construction guard, lifecycle, recovery and parity.
3. Runtime: App root and exact three integration modifications.
4. Unit and integration tests, including injected failures and restart.
5. Architecture Review, full validation, iOS Build and scope audit.
6. Six-part local acceptance and Phase 0.5 four-dimension contribution review.
7. One Candidate and one Result Human Acceptance Request.

## Ownership and lifecycle contract

- App root owns context creation; frozen Assembly owns dependency construction.
- One generation invokes each factory exactly once.
- Start is idempotent; concurrent starts share one initialization.
- Background/stop cancels root-owned work and removes the active context only at
  the defined terminal boundary; restart creates one new generation and resumes
  through the existing Repository route.
- Failure exposes a bounded unavailable state and cannot fall back to View
  construction or a second Coordinator.
- Test factories may replace Session/Bridge dependencies but use the same root
  and lifecycle contract.

## Stop conditions

Stop on a 27th path, a fifth new canonical test, a fourth Frozen Runtime path,
any need to change the three EF0-A4-A assembly files or Session/Bridge/
Coordinator semantics, a second root, data loss, hidden failure, Profile drift,
failed Build, M7 unlock, MVP-T12 or successor Phase activation.

## Six-part local acceptance

1. Construction scope: Exact 26, no 27th path, only three approved Runtime
   Exceptions and no successor activation.
2. Product objective: one App-owned root and one Session/context generation;
   no View-owned business construction.
3. Core capability: create, hold, resume, suspend, destroy and restart form a
   lifecycle closure with explicit failure state and test doubles.
4. Engineering validation: focused, parity, TypeScript, Profiles, Frozen
   regression, Golden, governance and iOS Debug Build satisfy the plan.
5. Frozen and architecture boundary: Assembly/Session/Bridge/Coordinator and
   Gate semantics remain fixed outside approved activation Exceptions.
6. Successor foundation: later authorized work can consume one stable App
   lifecycle without opening MVP-T12.

All six must PASS; PARTIAL cannot advance.

## Phase 0.5 four-dimension contribution ceiling

| Dimension | T11 contribution | Ceiling |
| --- | --- | --- |
| Product architecture | sole production dependency/lifecycle owner | does not approve all Phase 0.5 architecture |
| Core system | Session lifecycle and persisted restart closure | adds no Personal Model, Memory or Evolution Loop |
| Engineering domain | injectability, lifecycle tests and Build evidence | does not replace later Phase regression |
| Lifecycle | explicit start/stop/restart/recovery foundation | does not establish release or commercial lifecycle |

Phase 0.5 remains NOT AUTHORIZED after T11 governance opening.
