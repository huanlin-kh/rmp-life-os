# MVP-T06 Legacy Ownership Matrix

| Surface | Canonical owner | Legacy owner | Conflict | Stage B decision |
|---|---|---|---|---|
| AI execution | `ApplicationAICapability` | unreachable `LegacyStarterGuidePage` | no active duplicate | prevent construction and direct service calls |
| Planning commands | `PlanningExistingFlowBridge` / `PlanningCoordinator` | old View-local flow body | unreachable | preserve dead body, fail on renewed reachability |
| Planning persistence | Repository Port / SwiftData | file and UserDefaults sources | no write duplicate | keep sources read-only and auditable |
| Expedition projection | commit-dependent Application projection | `ExpeditionBlueprintStore` | mutators callable but reject `.expedition` | preserve rejection, remove remaining View dependency where Frozen exception permits |
| Action task state | admitted Legacy Isolation boundary (Stage B) | Home, Action and container direct UserDefaults/AppStorage | active duplicate writers | move write ownership behind boundary; keep old bytes readable |
| Focus/reward state | admitted Legacy Isolation boundary (Stage B) | focus Views and overlays | active duplicate writers | commands only; no View write |
| UI preference | owning View/UI preference store | UserDefaults/AppStorage | none | allow exact keys; prohibit business payloads |
| Cognition/Game legacy domains | current model/store pending future Domain Gates | model-owned UserDefaults | no second canonical owner proved | preserve and block new View writers/dependencies |
| Next.js/test/preview | test harness | mocks/fixtures | none in product target | target guard |
| M1–M6 legacy engines | Frozen dedicated engines | inline/old engines | no active Swift product entry | preserve; prevent canonical imports |

## Authority invariants

1. SwiftUI emits intent; it does not own AI, Repository, SwiftData or business
   persistence.
2. `ApplicationAICapability` is the sole product AI execution boundary.
3. `PlanningCoordinator` remains the sole Planning orchestration entry.
4. Planning writes pass Repository Port and SwiftData; old sources are reads.
5. Compatibility can project or reject but cannot accept a second command.
6. UI preference keys are explicit and may never encode Goal, Planning,
   Identity, Meaning, Evidence, Memory or accepted AI proposals.
