# Gate 1 AI Boundary Complete Minimal Asset Manifest

Discovery date: 2026-08-11 (Asia/Shanghai)  
Discovery authority: Human-approved discovery only  
Engineering parent candidate: `3f2c39529933f3c3960fbfb0cf89fdc9ab49c037`  
Parent tree: `773a79514e83866dc3e73d6b173c1b2cc3713e5e`  
Manifest status: **PROPOSED GOVERNANCE-FROZEN / HUMAN DECISION PENDING**

This Manifest fixes the unique minimum allowlist proposed for a later construction request. It does not apply any row, create a Candidate SHA, or Freeze Gate 1.

## Manifest invariants

- Exactly **19 unique paths**: 3 additions and 16 modifications.
- No directory copy, glob, dirty-workspace capture, or commit-wide cherry-pick is permitted.
- Target blobs are final post-remediation Gate 1 state layered on the exact `3f2c395...` tree.
- Rows 3, 7, and 19 are collision-resolved target blobs derived from the parent bytes plus only previously accepted Gate 1 changes. They deliberately reject unrelated current-workspace bytes.
- `PlanningCoordinator`, Prompt/provider authority, EF0 Frozen semantics, and B35 ownership do not change.

## Exact manifest

|#|Op|Path|Parent blob|Target Git blob|SHA-256|Gate 1 role|Runtime effect|Collision / dependency closure|
|-:|-|-|-|-|-|-|-|-|
|1|add|`mylifeos/mylifeos/Application/AI/ApplicationAICapability.swift`|ABSENT|`b0283a1b42f99da024237b0a9c76289092848660`|`8d0d8712099cbb10a976b43212511cd75bd8d3ad5e65a527a1e128929cd053c0`|Capability + minimum audit|Delegates accepted AI executions and records terminal audit events|No Frozen collision; depends on existing AI implementations already present in parent|
|2|add|`mylifeos/mylifeos/Application/AI/ApplicationAIComposition.swift`|ABSENT|`06ce41b32a6623032c44456bb8ede2e2a4947289`|`b43d1d3819ec370eeb2f5d534244353518248c6b7755ba9b12b9dee4615d5b29`|Composition|Creates the single live capability and Environment value|Depends on row 1|
|3|modify|`mylifeos/mylifeos/mylifeosApp.swift`|`7e84055e4c23cb518cb961fc224f9351691f1b81`|`c042d65c896530acb6ded2279fa58f5e7fa0bc0d`|`02591507c78b7f1e9d8d533ef1994f912618a060fb3c73988442fbf4ff190027`|Product-root injection|Injects `ApplicationAIComposition.live`|Collision resolved from parent; excludes World Map/AppDelegate additions; depends on row 2|
|4|modify|`mylifeos/mylifeos/Views/BlueprintGoalAIResearchPage.swift`|`b7c7db657a9cd4c6236b0c4bcfddf3f59ffbbe7f`|`94f757c1e9129005346fdda2a1b7c1d09f5e3cd9`|`4b09035b38fcaba56ce11e941458373e301de7ea978a6169e3ad52fe02328379`|Active View migration|Research execution routes through capability|No parent collision; depends on rows 1–3|
|5|modify|`mylifeos/mylifeos/Views/BlueprintPageLayout.swift`|`d96836b2dfbfc19c4b6b9dc1e323edfd5b50a96a`|`f924eced989b95fde2e06ed49bc21f0e1be7c349`|`fb2a084cab7e60e51a50d9af1fa4b13eaf4cc22cc04e6e98ced356cd8008a68c`|Active View migration|Planning, proof, obstacle, resource and expedition AI execution routes through capability|Presentation-only static references remain allowlisted; depends on rows 1–3|
|6|modify|`mylifeos/mylifeos/Views/DragonLairTerritoryDetailPage.swift`|`9a34c8b5999713c208190c39bde68cf76f27d99c`|`46fe1f98ce10f609caec165e7ec0b40e9005d32f`|`3d02783fc9242a5e04a968fcc0f1e33007af1d9142d040891643253c0bc51f3b`|Active View migration|Expedition AI execution routes through capability|Presentation-only fallback references remain allowlisted; depends on rows 1–3|
|7|modify|`mylifeos/mylifeos/Views/HomeView.swift`|`6ae0bb8e050e646f00d58d575dc6178397009c6e`|`b5c97eadebba8c5b7dca485f988ce17f76f63a2b`|`d21bee65c8fff44a77d583eb38ddef6fe515f69e17dfd9bdf6398c65cdfb140e`|Active View migration|Both starting-point requests route through capability|Collision resolved from parent; preserves accepted Action authority and excludes Problem Solver/World routing; depends on rows 1–3|
|8|modify|`mylifeos/mylifeos/Views/InsightGoalSettingPage.swift`|`7707c4f3ea03d431cbe576e763ad8a0917c6c68f`|`2f79844fb6f0cdf966eb5492f40eadde4a7206cf`|`b1fe2f905a7ee6794af5289514966303909e757031db85c322c5d32584792aa6`|Active View migration|Goal-setting research routes through capability|No parent collision; depends on rows 1–3|
|9|modify|`mylifeos/mylifeos/Views/SOPDetailView.swift`|`076dde630669b32adb633b6d1cd80eb40ddf6665`|`1a187333c0c16c5444d5cc3eacb4db680649c497`|`0ce0eb412fcddbbcd1104b9af910d9e3d83725277b5e22cdc10a79e907c83380`|Active View migration|SOP generation/streaming routes through capability|No parent collision; depends on rows 1–3|
|10|modify|`mylifeos/mylifeos/Views/TerritoryPlanningAIChatPage.swift`|`0ebc2667c3676509e0119759bb9e4070ad30b957`|`699026b1fd511e30541e64c8d885259b2462e8e7`|`1bf660a36f1cb0d7ba7a179b10b364213afb15125774ff0e2c3bdd3064f63bbb`|Accepted remediation|Eliminates `Task.detached` direct Result Clarification execution bypass|No parent collision; depends on rows 1–3|
|11|modify|`mylifeos/mylifeos/Views/TerritoryPlanningDeepDiagnosisPage.swift`|`35986c5161948305264d9018d689f4d976aa5bad`|`716655caf76b25550a2674dd2a4ead63ad0a2056`|`832ff75c20440c62136ceb041c69c429c53ec6f18755cbc8cd3f970b14063cdc`|Active View migration|Diagnosis turn/report routes through capability|No parent collision; depends on rows 1–3|
|12|modify|`mylifeos/mylifeos/Views/TerritoryPlanningPositionAnalysisChatPage.swift`|`4f164688e8b6750532c35bbcd90240b65ad404f0`|`01be525c65b7493963e1651935a13ba4fefcf69b`|`acf4aadce81e3a6a09b7e35e22d10d0cd401ae73ab87f72556958767e665eee4`|Active View migration|Position analysis routes through capability|No parent collision; depends on rows 1–3|
|13|modify|`mylifeos/mylifeos/Views/TerritoryPlanningQuickDirectionPage.swift`|`dddd5204b75d2c59d10ac910c1860c48ed496ad9`|`460b561f49d72ede2af14697bb17cd4227f39f7d`|`7bc3e693d9f5ab05cd7b395124986b37076b5a7fc8b927252d6cab0e5b18fdb4`|Active View migration|Quick-direction turn/result routes through capability|No parent collision; depends on rows 1–3|
|14|modify|`mylifeos/mylifeos/Views/TerritoryPlanningResultClarificationDeepPage.swift`|`478860e4ec520cc55ab0fbc405478157b160fee0`|`a3d74fc5ac87d9c8199c8d86cec83fe0183cb2ea`|`8076f1340e1938f3283953ec4f1e0d7a217e43122c0e5f71b9dc150c1c5feeda`|Active View migration|Clarification turn/report routes through capability|No parent collision; depends on rows 1–3|
|15|modify|`mylifeos/mylifeos/Views/TerritoryPlanningSetSpecificGoalPage.swift`|`44ce2b2332451282f0cf90b23db5911fcc8040a1`|`2679904ce441cb2cb2f4f7cbf63f69598c24e26d`|`1df4f536386437495e108e3939bc9f05baf21a81ccded985c144721933fde3d0`|Active View migration|Goal verification and accuracy-choice execution route through capability|No parent collision; depends on rows 1–3|
|16|add|`tests/kernel/phase-0-closure-ai-boundary/ai-boundary-closure.acceptance.test.ts`|ABSENT|`76a5e334cf3cc69f8a6341bd807634a5d848e528`|`55e54bdbb1db57ebd4e0286021362917da583b41ec408b316163edf794f7af16`|Hardened acceptance authority|NONE|Covers 12 Active Views and hidden bypass forms; depends on rows 1–15 and 19|
|17|modify|`app/starter-guide-position-entry-dialog.test.ts`|`3b73733472d165d387b212f7541185548e4d16a0`|`e632a58c81e3cf9aa0692a3fd1ba5d7451769595`|`79a1b74571d5c64f34937c14ae89e476cfe59025bc66ff42c2a7c2d584d4febe`|Legacy boundary assertion|NONE|Proves inactive Starter Guide remains legacy and is not migrated; no runtime dependency|
|18|modify|`app/starter-guide-starting-point-ai.test.ts`|`5fb37b97542bacd91cef2fafbdd3e758fc2b3856`|`e62d6d4af354409ca546fef97eb9c6d3a58be172`|`6cf92223b8dc0ed4666926c34acd86154777b4b7a00f3eaf3e32454cba2b2a2d`|Legacy boundary assertion|NONE|Proves Home is governed while inactive legacy remains non-routable; no runtime dependency|
|19|modify|`docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`|`366f7732006b689a31c46eec4efa4c7e9bf34ffd`|`be56d897dd44151cba70f4da2c9d6f33c29c94b3`|`cbaa70633017def805af970269fd79a39599675c811c94353baf0e39339993a6`|Required governance fixture|NONE|Collision-resolved minimal `phase0Closure` block only; excludes later Registry history; required by row 16|

## Per-row provenance and collision authority

|#|Accepted provenance|Frozen collision|Product Track collision|Explicit dependency closure|
|-:|-|-|-|-|
|1|Original Gate 1 implementation; accepted checksum evidence; remediation method included in final blob|NONE|NONE|Inherited existing AI service definitions in parent|
|2|Original Gate 1 implementation; accepted checksum evidence|NONE|NONE|Row 1|
|3|Original Gate 1 product-root injection, deterministically replayed on parent blob|NONE|Current World Map/AppDelegate hunks rejected|Row 2|
|4|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3|
|5|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3 plus inherited presentation DTOs/helpers|
|6|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3 plus inherited presentation fallbacks|
|7|Original Gate 1 Home migration replayed on accepted parent Home blob|NONE|Problem Solver/World hunks rejected; parent Action authority preserved|Rows 1–3 plus inherited local fallback|
|8|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3|
|9|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3 plus inherited local fallback|
|10|Human-accepted `TerritoryPlanningAIChatPage` remediation; representative checksum evidence|NONE|NONE|Rows 1–3 plus inherited Result Clarification presentation helpers|
|11|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3 plus inherited presentation DTOs/helpers|
|12|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3 plus inherited opening message|
|13|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3 plus inherited presentation DTOs/helpers|
|14|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3 plus inherited presentation constants|
|15|Original Gate 1 Active View migration; parent-to-target delta verified|NONE|NONE|Rows 1–3 plus inherited verification DTOs/fallback|
|16|Human-accepted remediation acceptance hardening; representative checksum evidence|NONE|NONE|Rows 1–15 and 19|
|17|Original Gate 1 legacy-boundary test update; parent-to-target delta verified|NONE|NONE|Inherited `LegacyStarterGuidePage` and Home source fixtures|
|18|Original Gate 1 legacy-boundary test update; parent-to-target delta verified|NONE|NONE|Inherited `LegacyStarterGuidePage` and Home source fixtures|
|19|Human-approved Gate 1 governance state migration, deterministically reduced onto parent Registry|NONE|All later governance history rejected|Row 16 reads this fixture; no runtime dependency|

## Frozen collision statement

No row modifies EF0-A2 Contract authority, EF0-A3 Application Boundary authority, EF0-A4-A Composition authority, EF0-A4-B non-production coordination authority, M1–M6 semantics, `PlanningCoordinator`, provider selection, Prompt behavior, result semantics, persistence, Memory, or Personal Model.

## Manifest stop state

```text
Manifest Paths                         19 UNIQUE
Unapproved Dependency                  NONE FOUND
Manifest Governance Freeze             PROPOSED / HUMAN DECISION PENDING
Reconciliation Implementation          NOT AUTHORIZED
New Candidate SHA                      NOT CREATED
Gate 1 Freeze                          BLOCKED / NOT AUTHORIZED
```
