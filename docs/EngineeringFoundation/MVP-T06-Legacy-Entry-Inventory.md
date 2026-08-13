# MVP-T06 Legacy Entry Inventory

Audit identity: `ad9546c1910be99ed53d32e16c07d5445ba7b716`
Method: tracked-source scan plus production-root, symbol-reference and existing
Gate 1/Gate 2 executable-guard correlation. An entry is an authority surface,
not a raw keyword occurrence; every matched production surface belongs to one
entry below. Test, fixture, preview and documentation matches are separated.

Classification legend: A Frozen Legacy; B Active Compatibility; C Read-only
Legacy; D Migration Source; E Deprecated; F Forbidden Active Path; G Future
Review; H Test/Preview Only; I UI Preference.

| ID | Path / symbol or call sites | Subsystem | Reachability | Reader / writer / owned data | Class | Conflict / required action | Frozen | Test / recovery / evidence | Confidence |
|---|---|---|---|---|---|---|---|---|---|
| AI-001 | `Application/AI/ApplicationAICapability.swift` | AI | Production | Views / capability / governed requests+audit | A | Canonical; preserve | Gate 1 | AI guard; no recovery | High |
| AI-002 | `mylifeosApp.swift` applicationAI injection | Application | Production | root / composition / single capability | A | Canonical; preserve | Gate 1 | composition regression | High |
| AI-003 | `StarterGuidePage.swift:75-2700` `LegacyStarterGuidePage` direct six-service calls | AI | Dead Code | none / legacy View / AI proposals | E | Mark unreachable; block construction/reference | EF0-A4-A protected path, byte unchanged | negative source guard | High |
| AI-004 | active Gate 1 View set in Exact 32 manifest | AI | Production | View intents / ApplicationAI / results | A | Canonical; byte preserve | Gate 1 | Gate 1 regression | High |
| AI-005 | AI service implementations under `Models/*AIService.swift` | AI | Conditional behind Application capability | Application / providers / provider results | B | Keep implementation-only; block View imports | Gate 1 semantics | provider guard | High |
| AI-006 | `app`, `src`, `rmp-core` AI mocks and fixtures | AI | Test Only | tests / mocks / fixtures | H | target/path guard | Non-Frozen test | production target guard | High |
| PS-001 | `PlanningExistingFlowBridge` → `PlanningCoordinator` | Application/State | Production | active wrapper / coordinator / commands | A | Canonical; preserve | EF0-A3/A4 | coordinator guard | High |
| PS-002 | `PlanningApplicationSession` + `PlanningEntryHandler` | Application | Production/Conditional | application / handler / entry authorization | A | canonical admission; preserve | EF0-A2/A3 | entry regression | High |
| PS-003 | Planning Repository Port → SwiftData adapter | Data | Production | Coordinator / Repository / aggregate | A | canonical persistence; preserve | Gate 2 | Gate 2 regression/recovery | High |
| PS-004 | `PlanningLegacyUserDefaultsSource` | Data | Production migration only | migrator / none / old expedition bytes | D | read-validate-migrate-record; write forbidden | Gate 2 | migration source guard | High |
| PS-005 | `PlanningLegacyFileSource` + `PlanningLegacyReadOnlyRepository` | Data | Production fallback/recovery | bootstrap / rejection-only save / old files | C | retain read-only and explicit save rejection | Gate 2 | migration/recovery tests | High |
| PS-006 | `PlanningFileRepository` | Data | Conditional fallback | bootstrap / repository / compatibility records | B | no UI exposure; bootstrap-owned only | Gate 2 | persistence boundary | High |
| LS-001 | `ExpeditionBlueprintStore` `.expedition` snapshot | Data | Production read/projection | Views / governed projection / expedition display | B | projection/read only | Gate 2 | 18-mutator Store Guard | High |
| LS-002 | all 18 `.expedition` mutators in `ExpeditionBlueprintModels.swift` | Data | Production callable, fail-closed | legacy Views / rejection / none | C | preserve rejection; no semantic edit | Gate 2 | Store Guard + negative guard | High |
| LS-003 | `HomeView` rejected `.expedition` update call | State/Data | Production | Home / rejected mutator / none | B | remove dependency or route canonical; no store write | Gate 1 | exception required; recover unchanged | High |
| LS-004 | `StarterGuidePage` `.expedition` writes | State/Data | Dead Code | unreachable legacy / rejected mutators | E | block new reachability; no Runtime edit | EF0-A4-A protected | dead-code reachability guard | High |
| LS-005 | Blueprint/Dragon `ExpeditionBlueprintStore` non-expedition sources | Data | Production | Views / Store / non-Planning blueprint state | G | preserve; no duplicate Planning authority proved | Gate 1 Views | source-scoped regression | Medium |
| UD-001 | `HomeView` onboarding/navigation keys | UI | Production | Home / View / presentation routing | I | allow inventoried preference keys | Gate 1 | key allowlist | High |
| UD-002 | `HomeView` `action_tasks_v2`, preferred task writes | State/Data | Production | Home / View / Action task authority | F | route to admitted isolation boundary | Gate 1 | exception + migration/readback | High |
| UD-003 | `ActionPageLayout` task, reward, inventory, focus and SOP keys | State/Data | Production | Action View / View+stores / business state | F | remove direct business writes; boundary commands | Non-Frozen | key/write guard; retain bytes | High |
| UD-004 | `GamePageContainer` chrome/orb/skin keys | UI | Production | container / View / presentation | I | allow explicit preference inventory | Non-Frozen | key allowlist | High |
| UD-005 | `GamePageContainer` action task/focus target writes | State/Data | Production | container / View / Action state | F | boundary command, no direct write | Non-Frozen | negative write guard | High |
| UD-006 | `TaskViewModel` `action_tasks_v2` | State/Data | Production | Views / ViewModel / Action tasks | F | make boundary-owned compatibility adapter | Non-Frozen | round-trip/recovery | High |
| UD-007 | Companion picker/adjust overlays business keys | State/Data | Production | overlays / View / tasks+focus targets | F | read-only DTO + boundary command | Non-Frozen | overlay source guard | High |
| UD-008 | Action focus/checklist coin and progress keys | State/Data | Production | focus Views / View / reward state | F | boundary command | Non-Frozen | negative write guard | High |
| UD-009 | `InsightPageLayout` SOP fingerprints and pending routing | Mixed | Production | Insight / View / cache+routing | B | writes only through isolated compatibility policy | Non-Frozen | key semantics guard | Medium |
| UD-010 | `HonorReviewPageLayout` task/reward/stat mirrors | Mixed | Production | Honor / View / display mirrors | B | read-only mirrors; forbid mutation | Non-Frozen | read-only guard | Medium |
| UD-011 | `MyPartnerPageLayout` task/monster read mirrors plus partner simulation | Mixed | Production | Partner / View / display+local simulation | G | preserve; no canonical conflict established | Non-Frozen | block new business keys | Medium |
| UD-012 | Base/Backpack/Shop/Cottage presentation and economy mirrors | Mixed | Production | Views / AppStorage / display+legacy economy | G | preserve pending owning-domain Gate | Non-Frozen | inventory guard | Medium |
| UD-013 | `AppAppearanceStore`, character hair, chrome/navigation flags | UI | Production | UI / store / preferences | I | allow exact keys only | Non-Frozen | preference allowlist | High |
| UD-014 | `GameState` UserDefaults-backed identity/reward/progress | State/Data | Production | app / model / broad business state | G | existing sole authority; no duplicate canonical owner yet | Non-Frozen | future domain migration; preserve bytes | Medium |
| UD-015 | `CognitionViewModel` archives, packs, monsters, logs | State/Data | Production | Insight / ViewModel / cognition state | G | preserve; later owning-domain migration | Non-Frozen | byte-preserving recovery | Medium |
| UD-016 | Action/Focus stores (`CommittedAction`, SOP drafts, stats, growth) | State/Data | Production | Action / stores / action records | B | Store-only compatibility; Views lose raw writes | Non-Frozen | store API guard | High |
| UD-017 | DeepFocus selection/session/restriction stores | State/Data | Production | DeepFocus / services / selection+session | B | service-owned; block View UserDefaults | Non-Frozen | service tests | High |
| UD-018 | `PlanningLegacyUserDefaultsSource` key `expedition_blueprint_v1` | Data | Migration only | migration / none / old aggregate | D | immutable read-only source | Gate 2 | migration guard | High |
| ST-001 | View local `@State` presentation values | State | Production | View / View / ephemeral UI | I | allowed; no Domain ownership | Non-Frozen | no persistence guard | High |
| ST-002 | `NotificationCenter` navigation/focus messages | Application/UI | Production | container / posters / ephemeral routing | B | payload may route UI only; no canonical mutation | Non-Frozen | notification mutation guard | Medium |
| ST-003 | `EnvironmentObject GameState` | State | Production | Views / GameState / legacy game state | G | preserve until owning Domain exists; no Planning/AI authority | Non-Frozen | dependency inventory | Medium |
| NX-001 | Next.js `app/**` | Test/Preview | Development only | test harness / none / mock UI | H | never product write authority | Non-Frozen | production target guard | High |
| LG-001 | `src/core/kernel/pipeline.ts` inline result/stage/position/blueprint paths | State/Engine | Test/runtime library, not Swift product entry | kernel tests / legacy functions / old pipeline | A | preserve Frozen; forbid new connection | M1–M6 | Frozen regression | High |
| LG-002 | `rmp-core/position-engine`, legacy blueprint engines | Engine | Test/legacy | tests / engines / legacy outputs | E | block imports from canonical Kernel | historical legacy | dependency guard | High |
| TP-001 | Swift `#Preview` and `PreviewProvider` blocks | UI | Preview Only | Xcode preview / fixture / mock state | H | allow with compile/target guard | Mixed | production target guard | High |
| TP-002 | `tests/**`, `app/*.test.ts`, fixtures and in-memory repositories | Test | Test Only | tests / mocks / fixture state | H | allow; no production composition references | Frozen tests where applicable | anti-hiding + target guard | High |

## Scan coverage

The audit inspected all **326 tracked Swift product files**. The final
reproducible token profiles resolved to **69 persistence-related files**, **128
AI/provider/generation-related files**, and **39 Application/state-entry files**
files. Overlap is intentional. Every matching file was assigned to one of the
authority surfaces above after comments, DTO names, local deterministic engines
and read-only occurrences were separated from executable writers. The View and
ViewModel storage subset contains 24 files; all are covered by `UD-001` through
`UD-013`. The production root is `mylifeosApp → ContentView → HomeView`;
Xcode Preview blocks, `app/**`, `tests/**`, fixtures and TypeScript Core tests
are classified separately as `TP-001`, `NX-001` and `TP-002`.

## Totals and closure finding

- Inventory entries: **43**; every entry has one primary classification.
- Production-reachable authority conflicts requiring Stage B cutoff: **6**
  (`UD-002`, `UD-003`, `UD-005`, `UD-006`, `UD-007`, `UD-008`).
- Direct AI service calls in an active View: **0**; the six detected calls are
  confined to the unreachable `LegacyStarterGuidePage` body.
- Planning legacy migration sources with write authority: **0**.
- Unknown entries: **0**. Medium-confidence entries do not conflict with the
  current AI/Planning/Persistence authority and are fail-closed against new keys.
