# MVP-T14 Task Package

Status: **GOVERNANCE OPEN / CONSTRUCTION NOT AUTHORIZED**

## Authority and fixed predecessor

- Dashboard remains the admission authority.
- MDS order remains Knowledge → Contract → Runtime → Unit Test → Integration
  Test → Architecture Review → Freeze Preparation.
- Formal governance parent at design time:
  `52a94169c75dac5ce4b874d8c4695c59de8485fa`.
- Accepted predecessor Candidate:
  `11ed99d82038917bea554b5dd4506234ce516037`.
- Accepted predecessor Tree:
  `d648a7a43b0b704e23a38bd93a28265c5da573a4`.

These identities are read-only design evidence. A construction admission must
fix its own parent without rewriting the accepted predecessor.

## Production-flow audit

The production graph begins at `mylifeosApp` → one
`ApplicationCompositionRoot` → `ContentView` → `HomeView`. Existing T11–T13
assets already provide one Composition Root, one Session/Handler/Router Intent
chain and one safe ViewState/error boundary. T14 therefore migrates remaining
reachable presentation surfaces; it does not replace those authorities.

| Flow family | Exact production surfaces | Current gap | Required closure |
| --- | ---: | --- | --- |
| Action/focus/expedition | 4 | View-owned GameState, preference or Legacy operations | existing action/expedition Intent plus safe projections |
| Base/economy/inventory | 6 | View-owned business AppStorage or GameState | bounded target vocabulary and Application-owned dependencies |
| Honor/alliance/rank | 4 | direct business state mutation or concrete authority access | Confirm/Submit through Router with Human rules preserved |
| Insight/evidence/SOP | 8 | concrete Cognition authority or direct write/service paths | evidence/SOP Intent plus safe ViewState |
| Companion/planning | 2 | concrete Store/Legacy reads and recovery decisions | planning/resume Intent plus immutable projection |

The exact 24 surfaces are enumerated in the Manifest. Preview-only and
unreachable Legacy surfaces are excluded. Application-internal downstream
authorities remain legitimate and are not misclassified as View bypasses.

## Reuse and upgrade matrix

| Asset | Classification | T14 disposition |
| --- | --- | --- |
| T11 Composition Root and lifecycle | REUSE / FROZEN | remain the only dependency and lifecycle owner |
| T12 operations, Session and Handler | REUSE / FROZEN | seven operations and one execution chain remain fixed |
| T12 Intent Contract target vocabulary | UPGRADE / EXACT EXCEPTION | add only missing production-domain targets in the same Contract |
| T12 Router | UPGRADE / EXACT EXCEPTION | route migrated flows to existing authorities |
| T13 safe ViewState/error mapping | UPGRADE / EXACT EXCEPTION | add immutable domain projections; preserve eight statuses |
| Repository, SwiftData, Stores and business models | REUSE / FROZEN | internal semantics and data keys remain unchanged |
| 24 production Views | UPGRADE / EXACT EXCEPTION | remove direct writable/business authority access |
| isolated Legacy/preview paths | LEGACY / OUT OF SCOPE | remain isolated and unmodified |
| Personal Model, Memory, Evolution Loop | BLOCKED | not part of T14 |

## Chosen architecture

T14 uses a vertical-slice migration through the existing single chain. It does
not introduce a generic service locator, View-owned facade or second Router.
TypeScript remains the Intent semantic authority; JSON Schema, Validator,
fixture and Swift mirror maintain parity. The Application Root injects existing
authorities into the existing Router, which publishes immutable projections and
safe T13 operation state. Views retain only presentation state.

## MDS construction sequence

1. **Knowledge**: freeze the production reachability inventory, flow families,
   business-equivalence rules, data keys and recovery expectations in tests.
2. **Contract**: tests first; extend only existing target vocabulary as proven
   necessary. Keep operations and payload field policy closed.
3. **Runtime**: migrate one vertical slice at a time in Manifest order:
   Action/focus → Base/economy → Honor/alliance → Insight/evidence → Companion.
4. **Unit Test**: Contract rejection/parity, Router behavior, immutable
   projection, safe error and idempotency tests.
5. **Integration Test**: SwiftUI interaction → Intent → existing authority →
   ViewState → retry/cancel/resume, including restart and recovery.
6. **Architecture Review**: reachability, anti-bypass, authority uniqueness,
   Human Decision, Frozen and scope review.
7. **Freeze preparation**: one Exact 55 Candidate and one Result Human
   Acceptance Request; no automatic successor or Phase activation.

## Flow acceptance rules

Each vertical slice must demonstrate:

- its View has no business `UserDefaults`/`@AppStorage` write, direct Store or
  Service mutation, writable Domain ownership or technical-error rendering;
- the same user action reaches the same existing business authority and result;
- data keys, version rules, recovery behavior and audit correlation are stable;
- retries are idempotent or explicitly rejected; cancellation does not deliver
  a late success; resume does not create a second Session;
- Human confirmation remains required for protected Confirm/Delete outcomes.

## Six-part local acceptance

1. Construction scope: Exact 55 only and no successor activation.
2. Product goal: production-reachable flows close end to end through T11–T13.
3. Core capability: interaction, result, safe state, failure and recovery work.
4. Engineering validation: focused, parity, profiles, regressions and Build pass.
5. Frozen/architecture boundary: exact Exceptions only; no second authority.
6. Successor foundation: subsequent MVP work can add capability behind one
   stable product boundary without reopening View ownership.

All six must PASS. PARTIAL or BLOCKED cannot authorize MVP-T15 or Phase 0.5.

## Phase 0.5 contribution ceiling

| Dimension | T14 contribution | Ceiling |
| --- | --- | --- |
| Product architecture | production surfaces consistently use T11–T13 boundaries | does not approve the full Phase architecture |
| Core system | real end-to-end interaction/result/recovery loops | adds no Personal Model, Memory or Evolution Loop |
| Engineering domain | reachability, equivalence, regression and Build evidence | does not replace Phase-wide final regression |
| Lifecycle | restart, recovery, audit and future-flow extension foundation | does not authorize release or Phase activation |
