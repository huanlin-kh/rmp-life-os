# Planning Mock Flow Architecture Review

Status: PASS  
Milestone: CBP3  
MDS step: Architecture Review  
Reviewed toolchain: Xcode 26.3 / Build version 17C529

## Decision

CBP3 is approved to proceed to Freeze. The implementation delivers the local-first mock planning chain while preserving the established ownership boundary:

```text
SwiftUI View
→ PlanningCoordinator
→ pure Planning Mock Flow Engine
→ typed effect
→ mock adapter or Planning Repository
→ validated event
→ pure Domain Reducer
→ versioned aggregate save
→ redacted presentation DTO
```

The TypeScript RMP Core remains authoritative for the Knowledge Library, Contract, JSON Schema, route permissions, and state-machine semantics. Swift mirrors those contracts for the product runtime. SwiftUI remains the only product delivery surface; no Next.js product route was added.

## Review findings

### Knowledge Library and progressive generation

`PLANNING_MOCK_FLOW_KNOWLEDGE` is the single route and generation-policy source. The TypeScript Engine imports `flowRule` and `deriveResumeRoute` from it. Generation remains progressive generation:

1. initial Goal, Roadmap, and Stage skeleton;
2. positioning for the selected Stage;
3. exactly one current Quest;
4. Milestones only after entering that Quest;
5. Steps only after opening one Milestone;
6. one selected Step linked to Mock Today.

Scenario validation rejects duplicate current Quest output and generation-order skips. The Engine separately rejects a second confirmed current Quest.

### Contract, DTO boundary, and transition parity

Commands and effects are typed and route-gated. TypeScript and Swift transition parity is locked by 30 shared fixtures, covering accepted transitions, illegal commands, duplicate commands, stale events, retry, back navigation, and resume.

Public presentation DTOs contain only display data. Provider diagnostics such as raw response, model, provider identifier, and prompt version are rejected by the public-view validator. Views receive presentation DTOs and callbacks; they never receive provider candidates or persistence models.

### Pure Engines and single entry

Both the TypeScript and Swift Engines are pure: neither performs file access, network access, clock access, model invocation, or state persistence. They return new state plus typed effects.

`PlanningCoordinator` is the single orchestration entry. It is the only type that composes the concrete `PlanningMockAdapter` and `PlanningFileRepository`. `StarterGuidePage` delegates its active body to `PlanningMockFlowContainer`, and every View action becomes a Command sent through `PlanningCoordinator`.

### Persistence, history, and version closure

Confirmed domain changes run through `PlanningMockDomainReducer`, which rejects stale aggregate versions, duplicate mutations, unknown entities, illegal lifecycle changes, and mismatched request fingerprint values. Persistence uses the frozen CBP2 Repository and atomic commit path.

Each accepted generated result appends history rather than replacing confirmed user data. Aggregate version advances only through legal mutations and successful saves. A save error restores the prior presentation instead of displaying unsaved state. Relaunch uses `resumeLatest()` and derives the deepest legal route from persisted facts.

### Failure lifecycle

Loading, content, empty, failed, retrying, and stale states are explicit. Active requests carry request ID and request fingerprint. Adapter output must match both before mutation. Retry creates a new request identity; late and mismatched responses cannot update the aggregate. The 3-second Quest transition is owned by the Coordinator clock effect, not a View timer.

### No-network and AI boundary

The CBP3 sources contain no `URLSession`, web provider SDK, OpenAI, Anthropic, Gemini, or legacy AI-service invocation. This is a no-network mock runtime. Scenario-specific goal, Stage, Quest, Milestone, and Step content resides in versioned JSON fixtures and enters the UI only through validation and presentation.

### UI entry and legacy isolation

`StarterGuidePage` retains the signature used by `HomeView` but delegates to the new flow. The former implementation remains isolated as `LegacyStarterGuidePage`; it is not reachable from the active planning entry. The new Views do not import Repository, SwiftData, UserDefaults, FileManager, network, or legacy AI services.

### Mock Today limitation and deferred scope

Mock Today creates and persists a deterministic local link record only. It does not insert a production task into the existing Today subsystem. That integration, real model providers, prompt versioning for live generations, dynamic replanning, rewards, pets, and battle reports remain outside CBP3.

CBP4 is the deferred Growth Path AI module. This review authorizes no CBP4 implementation.

## Frozen-boundary evidence

- CBP1 and CBP2 frozen paths have no diff from `94345134`.
- M1–M6 frozen core paths have no diff from `38e660f7`.
- The Xcode project uses a synchronized `mylifeos` root group, includes every new Swift source, and has no PlanningMockFlow membership exclusion.
- Scenario-specific manual-path copy appears only in JSON fixtures, not in Engines or Views.

## Verification evidence

Targeted verification commands:

```bash
npx vitest run tests/kernel/planning-mock-flow-architecture.acceptance.test.ts
npm run test:planning:mock
npx tsc --noEmit -p tsconfig.planning.json
./scripts/run-planning-mock-flow-contract-tests.sh
./scripts/run-planning-mock-flow-engine-tests.sh
./scripts/run-planning-mock-flow-integration-tests.sh
npm run test:planning:phase1
npm run test:planning:persistence:full
npm run test:m6
npm run test:golden-dataset
```

iOS verification command:

```bash
rm -rf /Volumes/SSD/Xcode/DerivedData/cbp3-final
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos -configuration Debug -destination 'generic/platform=iOS Simulator' -derivedDataPath /Volumes/SSD/Xcode/DerivedData/cbp3-final CODE_SIGNING_ALLOWED=NO clean build
```

The Simulator cold launch displayed the Goal Input page and loaded the flattened `happy-path.json` bundle resource successfully. Automated integration exercised the full happy path, follow-up path, relaunch/resume, retry, stale response, duplicate command, illegal transition, save rollback, and malformed fixture cases against a real temporary filesystem.

The planned manual click-through could not be automated because macOS denied terminal Accessibility control of Simulator. This is recorded as a manual-environment limitation, not hidden as automated coverage; the launch was visually inspected and the entire command/event path remains covered by the 16 filesystem integration scenarios.
