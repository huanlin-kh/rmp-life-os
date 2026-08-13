# MVP-T05 Persistence Authority Map

## Canonical write chain

```text
SwiftUI Intent
→ Planning Application entry authorization
→ PlanningCoordinator command handling
→ PlanningMockDomainReducer
→ PlanningAggregateRepository
→ PlanningPersistenceBootstrap
→ PlanningSwiftDataRepository
→ SwiftData transaction
→ commit receipt
→ Application-owned ViewState
```

## Ownership

| Layer | Owns | Must not own |
|---|---|---|
| SwiftUI | Intent and presentation | Repository, SwiftData, migration, version conflict |
| Application / Coordinator | command orchestration, request identity, error mapping | database types or silent persistence mutation |
| Domain reducer | legal transition and aggregate version | SwiftData, ModelContext, transaction |
| Repository Port | load/save/list/recover capability and explicit results | ViewState, user meaning, business transitions |
| Bootstrap | cutover admission, canonical/fallback/read-only choice | business decisions |
| SwiftData Adapter | mapping, transaction, uniqueness, history, recovery | Domain authority |
| Legacy sources | read-only migration evidence | new writes |
| Next.js | tests/previews/mocks | product persistence |

## Single-authority rule

Production composition holds one process-stable repository. Bootstrap exposes SwiftData after verified migration; file fallback is an explicit compatibility state; UserDefaults and conflict recovery are read-only. No UI receives a Repository or ModelContext.

## Deferred Gate 3 work

Unrelated Store/UserDefaults paths, old UI persistence, and broad compatibility removal remain classified for MVP-T06/Gate 3. This task neither deletes nor migrates them.
