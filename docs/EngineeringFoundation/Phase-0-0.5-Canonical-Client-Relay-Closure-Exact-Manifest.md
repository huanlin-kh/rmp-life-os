# Canonical Exact 73 Client Authentication and Relay Closure Manifest

- Parent: `3c0d8886894f7af010b3f52131663eb074a9f7a0`
- Parent Tree: `1d3673e212e2c70c9c2d4af1da8ab439f27b1abd`
- Paths: `73`
- Actions: `49 ADD / 24 MODIFY / 0 DELETE`
- Ordered Path SHA-256: `072284c1d119eb866dd3b18914eeaaf1d0f24fbe12d52bb7cf5fb73deb5cf8ac`
- A/B derivation: `73/73 BYTE-FOR-BYTE MATCH`
- Authority / purpose / test / E2E / release mapping: `73/73` each
- Duplicate / unmapped / padding / outside dependency: `0 / 0 / 0 / 0`
- Path 74: `PROHIBITED`

Authority codes: `H` Human-approved Client Auth authority; `R` accepted Relay boundary; `G` accepted governance lineage; `V` required validation/evidence; `I` inherited authoritative regression. Mapping codes: `T` focused plus full regression; `E` Client↔Relay/identity E2E; `L` Hosted/Release/Clean Replay gate.

| # | Action | Parent Blob | Path | Capability | Authority | Purpose | Test | E2E | Release |
|---:|---|---|---|---|---|---|---|---|---|
| 1 | MODIFY | `af7c4f95d260da4082b80210d5cf655feb9146c9` | `.github/workflows/rmp-core.yml` | Hosted validation | V | Build/test exact Client candidate | T | E | L |
| 2 | MODIFY | `dd99ab77026cf556a6455275ce65f084fe121e5f` | `app/api-config-blueprint-provider-fallback.test.ts` | Provider boundary regression | I | Require Relay-only Client routing | T | E | L |
| 3 | MODIFY | `1a183bc82293595698d6d41e359b01669a04de06` | `app/starter-guide-growth-path-compressor.test.ts` | Provider boundary regression | I | Preserve governed AI entry | T | E | L |
| 4 | MODIFY | `f6f1127455eb87045d564908b6b586670a5a5a8b` | `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json` | Governance registry | G | Freeze Exact 73 authority/status | T | E | L |
| 5 | MODIFY | `99673cab6c515f1f01c8cbfe863f2be527f494bd` | `docs/EngineeringFoundation/FoundationValidationProfileRegistry.json` | Validation registry | G | Register Exact 73 validation | T | E | L |
| 6 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Accessibility-Evidence.md` | Accessibility evidence | V | Record product accessibility gate | T | E | L |
| 7 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Action-Identity-Report.md` | Action identity | G | Bind Parent actions and blobs | T | E | L |
| 8 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Capability-Test-E2E-Release-Matrix.md` | Coverage matrix | V | Map capabilities to all gates | T | E | L |
| 9 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Client-Candidate-Identity-Report.md` | Candidate identity | G | Bind final Client Commit/Tree | T | E | L |
| 10 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Client-Relay-E2E-Evidence.md` | E2E evidence | V | Record zero-secret/real E2E | T | E | L |
| 11 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Construction-Evidence.md` | Construction evidence | V | Record RED/GREEN and drift | T | E | L |
| 12 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Double-Clean-Replay-Evidence.md` | Replay evidence | V | Bind Clean Replay A/B | T | E | L |
| 13 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Exact-Manifest.md` | Exact identity | G | Freeze Canonical Exact 73 | T | E | L |
| 14 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Final-Human-Acceptance-Request.md` | Human gate | G | Request final acceptance only | T | E | L |
| 15 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Final-Score-and-Readiness-Report.md` | Readiness | V | Separate maturity/readiness | T | E | L |
| 16 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Five-System-Evidence.md` | Five-system evidence | V | Bind Security→Recovery chain | T | E | L |
| 17 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Frozen-Impact-and-Exception-Analysis.md` | Frozen analysis | G | Prove protected drift zero | T | E | L |
| 18 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Full-Test-Evidence.md` | Full test evidence | V | Record complete local gates | T | E | L |
| 19 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Historical-Exact-80-Supersession-Record.md` | Supersession | G | Retire Exact 80 and Exact 54 | T | E | L |
| 20 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Hosted-CI-Evidence.md` | Hosted CI evidence | V | Bind hosted executions | T | E | L |
| 21 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Identity-Human-Acceptance-Decision-Record.md` | Identity decision | H | Record conditional Human acceptance | T | E | L |
| 22 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Identity-Reconciliation-Report.md` | Identity reconciliation | G | Record A/B natural N derivation | T | E | L |
| 23 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Necessary-UI-Evidence.md` | UI evidence | V | Record auth/UI state matrix | T | E | L |
| 24 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-P0-P1-Stabilization-Evidence.md` | Stabilization | V | Record P0/P1 zero | T | E | L |
| 25 | ADD | — | `docs/EngineeringFoundation/Phase-0-0.5-Canonical-Client-Relay-Closure-Release-Operations-Evidence.md` | Release operations | V | Record non-production drills | T | E | L |
| 26 | MODIFY | `0e1bda415d5fa40602823fdf99244426b797a229` | `docs/MilestoneDashboard.md` | Project entry | G | Publish accepted Exact 73 gate | T | E | L |
| 27 | ADD | — | `docs/superpowers/plans/2026-08-22-canonical-client-relay-closure.md` | Execution plan | H | Freeze ordered TDD work | T | E | L |
| 28 | ADD | — | `docs/superpowers/specs/2026-08-22-canonical-client-relay-closure-design.md` | Design | H | Freeze Auth/lifecycle architecture | T | E | L |
| 29 | MODIFY | `16cd73811030b809254d3dedd7f33ad3dc3548c0` | `mylifeos/mylifeos.xcodeproj/project.pbxproj` | iOS build graph | H | Link Supabase and test targets | T | E | L |
| 30 | ADD | — | `mylifeos/mylifeos.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` | Dependency lock | H | Pin official Supabase Swift | T | E | L |
| 31 | MODIFY | `2ae0beff72e1089198bb8c2d02944e297ff96944` | `mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeos.xcscheme` | Offline XCTest scheme | V | Run lifecycle tests | T | E | L |
| 32 | ADD | — | `mylifeos/mylifeos.xcodeproj/xcshareddata/xcschemes/mylifeosStagingE2E.xcscheme` | Staging scheme | V | Run production-root E2E | T | E | L |
| 33 | MODIFY | `1fa8d44b743d7873c1d823d1ada74a8033111254` | `mylifeos/mylifeos/Application/ApplicationCompositionRoot.swift` | Composition authority | H | Install Auth adapter/lifecycle | T | E | L |
| 34 | ADD | — | `mylifeos/mylifeos/Infrastructure/Auth/ClientAuthEnvironment.swift` | Non-secret config | H | Centralize validated endpoints/key | T | E | L |
| 35 | ADD | — | `mylifeos/mylifeos/Infrastructure/Auth/ClientAuthLifecycleController.swift` | Session lifecycle | H | Project Supabase session to Relay | T | E | L |
| 36 | ADD | — | `mylifeos/mylifeos/Infrastructure/Auth/ClientAuthSession.swift` | Session contract | H | Validate UUID/expiry/token projection | T | E | L |
| 37 | ADD | — | `mylifeos/mylifeos/Infrastructure/Auth/ClientAuthSessionProvider.swift` | Auth port | H | Prevent second Auth authority | T | E | L |
| 38 | ADD | — | `mylifeos/mylifeos/Infrastructure/Auth/SupabaseAuthSessionAdapter.swift` | Supabase adapter | H | Restore/refresh/sign-in/sign-out | T | E | L |
| 39 | ADD | — | `mylifeos/mylifeos/Infrastructure/Relay/RelayContract.swift` | Relay Client contract | R | Strict typed safe result | T | E | L |
| 40 | ADD | — | `mylifeos/mylifeos/Infrastructure/Relay/RelayRequestAdapter.swift` | Request adapter | R | Fingerprint and typed boundary | T | E | L |
| 41 | ADD | — | `mylifeos/mylifeos/Infrastructure/Relay/RelaySessionAuthority.swift` | Relay projection | H | Atomic in-memory session only | T | E | L |
| 42 | ADD | — | `mylifeos/mylifeos/Infrastructure/Relay/RelayURLProtocol.swift` | Network boundary | R | Relay-only routing/invalidation | T | E | L |
| 43 | MODIFY | `8f7f713028e1713daa92bd24c9455ab8c2079356` | `mylifeos/mylifeos/Models/APIConfig.swift` | AI entry | R | Remove Client Provider route | T | E | L |
| 44 | ADD | — | `mylifeos/mylifeos/Views/ClientAuthenticationGateView.swift` | Minimal Auth UI | H | Render safe session states/actions | T | E | L |
| 45 | MODIFY | `6262b29c43a2c12b72adf1d9bf846773d8beee2f` | `mylifeos/mylifeos/mylifeosApp.swift` | App lifecycle | H | Forward cold/scene lifecycle | T | E | L |
| 46 | ADD | — | `mylifeos/mylifeosLifecycleTests/ClientAuthLifecycleTests.swift` | Offline XCTest | V | Verify lifecycle/concurrency | T | E | L |
| 47 | ADD | — | `mylifeos/mylifeosStagingE2ETests/ClientRelayStagingE2ETests.swift` | Real E2E XCTest | V | Exercise production root/session | T | E | L |
| 48 | MODIFY | `3a1d872b1397406f65b960a3d5cdea9dc4af8a07` | `scripts/check-milestone-gate.test.ts` | Dashboard test | G | Freeze new exact gate projection | T | E | L |
| 49 | MODIFY | `3ee91344c814a3806630959dff3024f2974765cf` | `scripts/check-milestone-gate.ts` | Dashboard generator | G | Generate synchronized entry | T | E | L |
| 50 | ADD | — | `tests/fixtures/phase-0-0.5/client-relay/client-auth-lifecycle-matrix.json` | Lifecycle fixture | V | Freeze eleven transitions | T | E | L |
| 51 | ADD | — | `tests/fixtures/phase-0-0.5/client-relay/relay-contract-fixtures.json` | Relay fixture | R | Freeze request/response bytes | T | E | L |
| 52 | ADD | — | `tests/fixtures/phase-0-0.5/client-relay/relay-negative-matrix.json` | Negative fixture | R | Freeze safe failure matrix | T | E | L |
| 53 | MODIFY | `17cd69e61c18e75118bf58a6fb2dc0cf92c4adc2` | `tests/kernel/ef0-a3-application-boundary/ef0-a3-freeze-closure.acceptance.test.ts` | Frozen regression | I | Preserve single app boundary | T | E | L |
| 54 | MODIFY | `d7d9e0948ad7dac5c82ee9168c9317c03a0bc6c9` | `tests/kernel/ef0-a4-a-application-composition/authorization.acceptance.test.ts` | Composition regression | I | Admit Auth composition only | T | E | L |
| 55 | MODIFY | `63471e7a3cff1eae52b11cd4ab2bd17fb1d40b75` | `tests/kernel/ef0-a4-a-application-composition/freeze-closure.acceptance.test.ts` | Composition regression | I | Preserve frozen ownership | T | E | L |
| 56 | MODIFY | `4a49860334c4a545fc83e7c12708d63289e381e8` | `tests/kernel/ef0-a4-a-application-composition/governance-state-migration.acceptance.test.ts` | Governance regression | I | Reconcile exact gate state | T | E | L |
| 57 | MODIFY | `c70c62c7d5a43a6dd8a90ebfb6d1052fbba489a5` | `tests/kernel/ef0-a4-b-runtime-coordination/authorization.acceptance.test.ts` | Runtime regression | I | Preserve unique runtime authority | T | E | L |
| 58 | MODIFY | `8626833a4c18e7295ebe844fc9bca74e2a94d924` | `tests/kernel/ef0-a4-b-runtime-coordination/freeze-closure.acceptance.test.ts` | Runtime regression | I | Preserve frozen runtime rules | T | E | L |
| 59 | MODIFY | `48466cdbbfb8d8fced2a38ccb5e08bb4df0df625` | `tests/kernel/ef0-a4-b-runtime-coordination/freeze-review.acceptance.test.ts` | Runtime regression | I | Preserve review identity | T | E | L |
| 60 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-auth-application-lifecycle.integration.test.ts` | App lifecycle test | V | Prove production-root wiring | T | E | L |
| 61 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-auth-security-boundary.test.ts` | Auth security test | V | Reject token sinks/second authority | T | E | L |
| 62 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-auth-session-lifecycle.test.ts` | Lifecycle contract test | V | Verify matrix and fail-closed | T | E | L |
| 63 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-auth-supabase-adapter.test.ts` | Adapter contract test | V | Pin official Auth source/storage | T | E | L |
| 64 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-relay-application-entry.integration.test.ts` | Product entry test | R | Preserve PlanningCoordinator entry | T | E | L |
| 65 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-relay-contract.test.ts` | Contract test | R | Validate typed Relay bytes | T | E | L |
| 66 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-relay-e2e-negative-matrix.test.ts` | Negative E2E | R | Verify safe denials | T | E | L |
| 67 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-relay-release-readiness.test.ts` | Release test | V | Bind all readiness gates | T | E | L |
| 68 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-relay-security-boundary.test.ts` | Relay security test | R | Keep Provider secret server-only | T | E | L |
| 69 | ADD | — | `tests/kernel/phase-0-closure-client-relay/client-relay-swift-main.swift` | Swift runner | V | Exercise typed Client boundary | T | E | L |
| 70 | MODIFY | `e2015062ca32d08c85f53d87329c0dc0ab70423e` | `tests/kernel/phase-0-closure-governance-state-migration/governance-state-migration.acceptance.test.ts` | Governance regression | I | Freeze Exact 73 state lineage | T | E | L |
| 71 | MODIFY | `1f34004490a587ad4f8bfaf131bfe73aaf113ebf` | `tests/kernel/phase-0-closure-validation-profiles/validation-profiles.acceptance.test.ts` | Validation regression | I | Preserve profile authority | T | E | L |
| 72 | MODIFY | `cd54dda0c5781e6140a65d0346fccb6301bac851` | `tests/kernel/planning-swiftdata-cutover-source-audit.test.ts` | Persistence regression | I | Prevent Auth token persistence drift | T | E | L |
| 73 | MODIFY | `417010cf264d12ffef0d946b1e476be44424af6b` | `tests/kernel/product-architecture-v2-authority-hygiene.acceptance.test.ts` | Architecture regression | I | Preserve unique product/auth entry | T | E | L |
