# MVP-T05 Result Human Acceptance Request

Date: 2026-08-13
Result: **PASS**

## Final result requested

MVP-T05 closes the Gate 2 Planning persistence boundary through the approved
Exact 6 Runtime Cutover, the EF0-A3 Exception, and the Human-approved baseline
dependency/test-authority reconciliations. The 54 reachable legacy Store
expressions remain audited; all 18 `.expedition` legacy mutators now reject
writes, while the governed post-commit Projection is executable and existing
legacy bytes remain recoverable.

Validation is PASS: focused 24 files/222 tests, Store Guard 70 cases/183 checks,
P1 138 files/1481 tests, P3 8 files/27 tests, both TypeScript checks, Structured
Governance GREEN, Dashboard parity, Golden Dataset 5/5, and fresh iOS Debug
Build. P2 exactly remains 43 failed/137 passed/180 total/49 blocks; P0 retains
the same 45 accepted product failures with the new authorized tests visible.
The full evidence and six-part local acceptance are recorded in
`MVP-T05-Validation-Evidence-Report.md` and `MVP-T05-Completion-Report.md`.

Candidate: the single commit containing this request over parent
`31a4408a6827496be247f2ab579fb77f76a2361b`; its final SHA and tree are recorded
in the post-commit Human handoff because a commit cannot embed its own SHA.

Residual risk: the Candidate is not Human accepted, formally promoted, or
Frozen. Rollback requires no data deletion: discard the isolated Candidate
before acceptance, or separately authorize a single-commit revert afterward.

### Option A — Accept result

Accept MVP-T05 as `HUMAN ACCEPTED`. Do not start MVP-T06 automatically; any Gate
2 freeze, governance synchronization, or successor opening remains separately
controlled by Dashboard and Human authority.

### Option B — Require correction

Keep MVP-T05 unaccepted and identify the exact evidence or implementation defect.

### Option C — Reject result

Reject the Candidate and preserve the formal authority branch unchanged.

---

## Preserved dependency reconciliation history

# MVP-T05 Current-Parent Baseline Dependency Reconciliation Blocker Decision Request

Date: 2026-08-12
Task: MVP-T05 — Gate 2 Persistence Boundary Closure
Request type: Consolidated baseline dependency reconciliation
Status: **BLOCKED / READ-ONLY ATTRIBUTION COMPLETE / NO DEPENDENCY RESTORATION**

## Current MVP-T05 Blocker Decision Request evidence binding

This file preserves the complete Current-Parent Baseline Dependency Reconciliation history below and binds it to the subsequently Human-approved Runtime cutover authority. The dependency history remains negative and recovery evidence; it is not rewritten as if the Exact 82 closure had never been required.

### Reachable legacy Store audit

The lexical and call-graph audit identified **54 reachable expressions** that could reach the legacy `.expedition` Store before cutover. The authoritative per-file inventory is:

| File | Reachable calls | Required classification after cutover |
| --- | ---: | --- |
| `HomeView.swift` | 1 | read-only-after-cutover UI |
| `InsightGoalBlueprintBridge.swift` | 3 | formal Planning Command migration |
| `BlueprintPageLayout.swift` | 32 | read-only-after-cutover UI |
| `DragonLairTerritoryDetailPage.swift` | 15 | read-only-after-cutover UI |
| `BlueprintLevelRoutePage.swift` | 1 | read-only-after-cutover UI |
| `TerritoryPlanningBlueprintBridge.swift` | 2 | read-only-after-cutover UI |

The audit also binds the mediated bridge boundary to **seven Store writes** and requires **zero constructor** or hidden receiver aliases outside the reviewed receiver inventory. No View, Coordinator, Repository, SwiftData model, schema, or Human-authority semantic expansion is authorized by this classification.

### Exact Runtime and EF0-A3 authority

The approved Runtime Cutover is bounded by exactly these **6 paths**:

1. `mylifeos/mylifeos/Application/Planning/PlanningExistingFlowCompatibility.swift` — EF0-A3 Exception; replace the production No-Op projection without changing the Application entry or `PlanningCoordinator` ownership.
2. `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift` — make legacy `.expedition` mutation fail closed and retain read-only migration/recovery bytes.
3. `tests/kernel/planning-swiftdata-store-guard.acceptance.test.ts` — executable Store Guard and receiver inventory.
4. `tests/kernel/planning-swiftdata-cutover-source-audit.test.ts` — 54-expression reachability and source-boundary audit.
5. `docs/EngineeringFoundation/MVP-T05-Completion-Report.md` — task outcome and rollback evidence.
6. `docs/EngineeringFoundation/MVP-T05-Result-Human-Acceptance-Request.md` — Human result decision boundary and validation identity.

The EF0-A3 Exception applies only to path 1. It preserves the existing Application Boundary, keeps `PlanningCoordinator` as the unique orchestration authority, adds no second product entry, and grants no authority to Memory, Personal Model, Gate 3, or MVP-T06. Store Guard validation must prove that all 18 legacy mutators reject `.expedition`, the 54 audited expressions cannot restore a second write authority, the governed projection is commit-dependent and idempotent, and original legacy bytes remain available for migration and recovery.

### Candidate, validation, Build, and rollback evidence

Candidate SHA/Tree, focused tests, TypeScript, governance parity, P1/P3, accepted P0/P2 classifications, Golden Dataset, iOS Debug Build, scope identity, and the six-part local acceptance are recorded only after fresh validation. Until then they remain pending and must not be inferred from this authorization history. Rollback before Human acceptance is removal of only the isolated MVP-T05 candidate changes; it never deletes or rewrites SwiftData, UserDefaults, migration ledgers, history, checkpoints, Gate 1 evidence, or formal mixed-workspace assets. After Human acceptance, rollback requires a separately authorized revert of the single MVP-T05 Candidate commit.

## 1. Admission and protected state

- Current isolated construction parent: `31a4408a6827496be247f2ab579fb77f76a2361b`.
- Dashboard Allowed Next Step: `MVP-T05 Gate 2 Persistence Boundary Closure only`.
- Gate 1 remains `COMPLETE`; M7 remains `LOCKED`; Gate 3–4 remain inactive.
- Existing Exact 6 Runtime Cutover edits are preserved but were not modified in this audit.
- No dependency file was restored, no Runtime byte was changed, no Candidate was created, and no successor task was started.

## 2. Root cause

The admitted formal lineage contains the Planning Persistence Swift Runtime but omits the upstream TypeScript Contract/Knowledge modules, shared Planning and SwiftData fixtures, the authoritative Planning Persistence Architecture Review, and the TypeScript project boundary that the restored Exact 88 validation suite imports or reads.

This is a construction-manifest closure defect:

1. `src/core/planning-persistence-contract` imports `planning-contract` and `planning-persistence-knowledge-library`.
2. the SwiftData Contract/Engine acceptance tests import `planning-contract`, `planning-swiftdata-knowledge-library`, `planning-swiftdata-contract`, and `planning-swiftdata-engine`;
3. Swift executable runners require `tests/fixtures/planning/valid/full-aggregate.json`;
4. SwiftData Contract tests require the seven `tests/fixtures/planning-swiftdata` cases;
5. the Architecture acceptance requires `docs/PlanningPersistenceArchitectureReview.md` and the complete frozen CBP1 evidence set so its baseline comparison does not classify absent files as drift;
6. the official TypeScript boundary requires `tsconfig.planning.json`.

The missing dependencies are not a new product feature and do not justify changing the Exact 6 Runtime implementation or weakening any test.

## 3. Fixed source identity

All 82 supplemental paths must be restored byte-for-byte from the already identified verified Planning persistence lineage:

- Source commit: `c92fe6e668d4b6115770b95326d39aeb3b56c4f0`
- Source tree: `139b858f48deccff066bb7bec7f76f3aab979344`
- Source parent: `b4018def812717ddb2a82ccce49a3094874ad834`
- Source subject: `feat: compose verified Planning persistence`
- Restore policy: exact Git mode, Blob, and SHA-256 below; no semantic edits, no compatibility rewrite, no generated substitutions.

## 4. Unique Exact 82-Path Supplemental Manifest

This is the only proposed supplement. The count is exactly **82 unique paths**.

| Path | Mode | Git Blob | SHA-256 |
| --- | --- | --- | --- |
| `docs/PlanningPersistenceArchitectureReview.md` | `100644` | `793c37f2a934b44b05ec2b169f734c59d3781f7e` | `131e97c264fc6cd9c582a84a9876561c3ab203030ccabd79bfbae643b2d8bb23` |
| `docs/PlanningPhase1ArchitectureReview.md` | `100644` | `3ae24fe8fd4397b9cdf06e69a09ce73f8d56fe31` | `a24835166b385b33e7ae76eff21009cd26675241bff51b5252a2d440eb5bb66b` |
| `docs/PlanningSystemContract.md` | `100644` | `2efcd63b3f24a2cd029d30cb995233db4abb3d64` | `ce5d3099dccb0f48040682684ceb4f961a8b11f2bd986b916f6126cfba773288` |
| `docs/PlanningSystemKnowledgeLibrary.md` | `100644` | `78b2ba3416674a4852db920f68ef16297807350f` | `938c7b6db48be0622b219806ed2414e38719099144ded588799c377b84c172d1` |
| `scripts/run-planning-contract-swift-tests.sh` | `100755` | `757ad99dad2b112c03d52becd9219b6e03ed8119` | `47eb016273977c331043fedffed80091938f3ac8057f0613621ae9c1f5ce15b7` |
| `scripts/test-planning-contract-fixtures.swift` | `100644` | `37e8346cec92d43c743cc21448e393fed75a416e` | `fbf49b57a0772b9f6a30b7527f07fb2625efc0e224c783b85bda70470f2f21a4` |
| `src/core/planning-contract/index.ts` | `100644` | `c4c634f7c22d778046bf53c34f2e7a07c5dc7c8e` | `9287d52757bf78bf96037ff8d15991f02a2478ac458f6804608abd369a4cdf04` |
| `src/core/planning-contract/permissions.ts` | `100644` | `d596d056d8c78d7f7359396fb5a49bad18ffbe35` | `e3963bbb8d9bd06cc26faa51bf5fbf52c3b08936e13b87bc3e5a877920823d89` |
| `src/core/planning-contract/planning-business-rules.test.ts` | `100644` | `1cba6bf0d0fb4b12b06f759f8ca7acad89948677` | `b2ba5026d4dc23e340a2fa090a6b343673c6f5e1e0ab75e6eb43ee6b9c2253a4` |
| `src/core/planning-contract/planning-contract.test.ts` | `100644` | `3e11aa8b294ad161d758e64e029e82c6d46faf10` | `3c90aec673ea57dcd636c21e83aea6bf96c7ff9f399d4a163a0beb322288002f` |
| `src/core/planning-contract/planning-schema.test.ts` | `100644` | `e452551d941c4cb47cd403c01a9ecc5c7de40144` | `939238598fdabb06029caddbc40e5cafe78c74c5270c967d5c5804f5db96e4e9` |
| `src/core/planning-contract/schema-registry.ts` | `100644` | `e43b80054e5edef43bdbeb61318a251fd70155e3` | `dac9b9aad66f13c85b5a818d774d6fa5dbccbd3e9c80d8d1ccb70aa266f09f5c` |
| `src/core/planning-contract/schemas/common.schema.json` | `100644` | `5815e999b35f272240879e54f4d473c94f851152` | `dd53ed6450b9407ef8d60b4ee0340c5da3b8ca0c4c82a64a912196a3cc05e2fb` |
| `src/core/planning-contract/schemas/goal-analysis-candidate.schema.json` | `100644` | `4aac56ba7f2f7e8ac02db1af84901619847b227e` | `0bd6f170505e493d4604ee5b2e0295aafef845f4506af9d4271a0a01eedd1739` |
| `src/core/planning-contract/schemas/milestone-candidate.schema.json` | `100644` | `24c76199b76717c372c661454061682d8ea7bdfe` | `10941cc315f10b8b34c4645d02151ba97e3beb5cbd7bde2232a7c2b8f5abca94` |
| `src/core/planning-contract/schemas/planning-aggregate.schema.json` | `100644` | `b4d60588aa1c7f446134c8f242ec012e510da6b1` | `4ba9d98c60835695dd20ea9cfea0d74baddaeda99d88ae9166968a3acddcbf7d` |
| `src/core/planning-contract/schemas/planning-command.schema.json` | `100644` | `df740e488b11a690364f83e906024d0ba474b82a` | `0b2c7e4782606003d73bf16943a1a08a607ee9ec48f5fb9d68cef9b675a00da8` |
| `src/core/planning-contract/schemas/planning-event.schema.json` | `100644` | `dce076ed9051dccaa1a7f7b0a3987849a44b2ffe` | `6b46cd81cc02d7ddf6ab85f5c0b206d6311803a241d5a8ca4b5403ce2dd1af7b` |
| `src/core/planning-contract/schemas/planning-view-state.schema.json` | `100644` | `fc0a093994d735d1b73aa23d3d9e0ce413232875` | `c5f9f462bf5d49014f7b9aa4c12361227cf54d4e480417ad0d4ca7a98717785c` |
| `src/core/planning-contract/schemas/positioning-candidate.schema.json` | `100644` | `079df560da32a2184f8511860fe995b5140d2ed4` | `9c3cd9e3e483e0a3704a1928852fc05dcfeb95a918603de529228f1da2328959` |
| `src/core/planning-contract/schemas/quest-candidate.schema.json` | `100644` | `eadf6d351f99b6fa51cd291e84000bfa96747945` | `afeb415e851e16f83305a98aa59013684f542f35c53af781fa8d84e35bda7b25` |
| `src/core/planning-contract/schemas/step-candidate.schema.json` | `100644` | `094df61e319fd22aade21ffb8cac6cd249ced5b1` | `c126a9e957beed742927cfb314a90e96d91175d9df5115fecbd07f99327756d7` |
| `src/core/planning-contract/types.ts` | `100644` | `c95cd9c59194741e2b4fbfc011c4920447e17895` | `93a94bc5829983aff5e81634a55f78de9b2468e15d30e6113d8ebd4c964e859c` |
| `src/core/planning-contract/validate-aggregate.ts` | `100644` | `6143bb28c2892744d3ba3156bf79e730d9c55159` | `c1db412cffc3c19dd5950087daf7a09380c35c08b430cb5461c361dc98b17690` |
| `src/core/planning-contract/validate-ai-candidate.ts` | `100644` | `3241817ae645933173a3dd36223e287dadf858a3` | `3529a671a5a0c8e5d5f5069c4de517f64f797c50c7157a6e628bbfc8ae09df0c` |
| `src/core/planning-contract/validate-command.ts` | `100644` | `5d685ebd04ff56c94bb5d9d8318d556f24de6ad1` | `28abaf4d048b453eb5374682dfad0a1aec1e3a0b5651095854ae763ae1c66c53` |
| `src/core/planning-contract/validate-planning-patch.ts` | `100644` | `a50122eba560c0124189beb3073b173c93656f6b` | `9a785025337551a7be9b56ef4c860d609c8d3318f8ed3ab82972d28beba4b2f7` |
| `src/core/planning-contract/validate-schema.ts` | `100644` | `32c8b9247b79701d411e27a310f93229ff8241cc` | `9879566cac29d59638ef9c3523913fbc0649579623be123642357f05140075de` |
| `src/core/planning-contract/validate-view-state.ts` | `100644` | `7375694e4449fbb3e5b8d671389df38e0a88d7ea` | `9c060b39b822b6fb98f6c7676f67bdaf4fcb01e18d026ac43471067a89343c4b` |
| `src/core/planning-knowledge-library/index.ts` | `100644` | `000bbe4303db1c641ae7be629756f6dc0ad3a128` | `24445c624c2d2e9af931e98293756cb4f68700cb17a4624ba2c72f68ed027c29` |
| `src/core/planning-knowledge-library/library.ts` | `100644` | `e98675a9fab883c0777a3ae5553122ce368349e4` | `aa2120c7a03c11c783a8593930c57a8bca16d4d7d5ce326bef37076692c064db` |
| `src/core/planning-knowledge-library/planning-knowledge-library.test.ts` | `100644` | `f8a9f2f980a70c19f3dd10aeff03c591a2868b8b` | `0089de894932a9306c679084b1a9c6a543d24ab1bf7993642e27642449ac2d99` |
| `src/core/planning-knowledge-library/types.ts` | `100644` | `f82a813877f75700e7a3cb37ce1579765da7a258` | `0c25b3f325e15d3f4d36ab87a6d05bf61d07019a9d3af92f3c1739eaf0918593` |
| `src/core/planning-knowledge-library/validate-library.ts` | `100644` | `9bbcf95e1211b5d28c91e0300f19d8ad025c3e00` | `51f6042eb18b976c78090fe1be979bfbef2382a790ff0424faa89db29a32d45d` |
| `src/core/planning-persistence-knowledge-library/index.ts` | `100644` | `632d0ad70e03b670967cbdc3885f6aead36efafe` | `5486fa63b7dbeda1e385e859f8487a8f4c31e22a09cb6374d416f46d29ba3e8e` |
| `src/core/planning-persistence-knowledge-library/library.ts` | `100644` | `635c57ec65c827c0181a2525c8eaab2de2083e8d` | `72736da79982ebd40cc52159ce164554845dc4a1a452681f444129a85f47efd2` |
| `src/core/planning-persistence-knowledge-library/planning-persistence-knowledge-library.test.ts` | `100644` | `eea63f13bcdca5e4d835bbeb578720a06e8397b8` | `d7491e0092c8a700e0f8961fb658c10c8a5550d53b5e93bf2a0578bf62880d28` |
| `src/core/planning-persistence-knowledge-library/types.ts` | `100644` | `6b4cf537378137ca0ba8b85ac8b01be87147e37e` | `3d7a859ecbd4365596a2aa42ac24801bce8f8413c9c1fa67bc8ba098cce3ebee` |
| `src/core/planning-persistence-knowledge-library/validate-library.ts` | `100644` | `5b2c7838168a6a20f733fdd9c4fa14e4897960e2` | `20b3c02976b94a21294fdc1679b5ed4295b252e665f29bc1eca13c05143c5213` |
| `src/core/planning-state-machine/index.ts` | `100644` | `c0c74db908817cbd387055027be1a447cf106377` | `f3ffa1041a6ca95cf38db55a96c2c5ec5ff7edfdf6888908fa024876cb06b99c` |
| `src/core/planning-state-machine/planning-state-machine.test.ts` | `100644` | `eec848e8275bf66825c724693c4ddfdd6e62980b` | `53639900467f89fe9422dda2d1b387222899796c3e3998af70de71e124f5ca5a` |
| `src/core/planning-state-machine/planning-state-machine.ts` | `100644` | `791a39df80a34d081a757160a7a0c17967eab500` | `e98239b69a4a9f8b4d705798db39925dd289454e73b6801082ea8d798144d1c0` |
| `src/core/planning-state-machine/types.ts` | `100644` | `8b940e2b9b4854446b133ebf96e26d59a355d049` | `a579c1f6622f5f5594516e06f117136f6ad647ff3a67c1f2409357327277a1cc` |
| `src/core/planning-swiftdata-contract/index.ts` | `100644` | `8765afcd22b3bda4f0198e3a4923f8d7b19a073e` | `2b64684ea5cfce0ec69fc341b7d00da8392f2e373e4bbdebff97c103d6de235c` |
| `src/core/planning-swiftdata-contract/planning-swiftdata-contract.test.ts` | `100644` | `68022e1d3293e89ddf4bd84ec76f3b365b050bf4` | `f50545a85ce3ae62d0099973a4aff6a6b290b112bd99ab078a70f9531b0f8ada` |
| `src/core/planning-swiftdata-contract/schema.ts` | `100644` | `faa8db0f0923c90026e71330d2f90a3068991f91` | `68735c05c3bcc8b878f3aa77784c663697e402c9a0f762ba2378cb49f8a6c3d9` |
| `src/core/planning-swiftdata-contract/types.ts` | `100644` | `6a748a36472f2930298bcae047d3b182c2d9fd7a` | `55a943bc69c8c7396a40cfbe48a7c711df8daf07e8e9491ad75a6b5d3df43d65` |
| `src/core/planning-swiftdata-contract/validate-contract.ts` | `100644` | `a9ce24ffd91bfbbb5e63400ce209c10ec4e5803c` | `b471ac80b3b8a4499213c8624067e3203b8a1ef3c32aff3357cb7a016f844f50` |
| `src/core/planning-swiftdata-engine/index.ts` | `100644` | `8565d6f198ba5893b270eeb72e5202ab87228c1a` | `994339137afba02ceef25172350a3699049107acac1f4ad9aef7920600bcf50c` |
| `src/core/planning-swiftdata-engine/planning-swiftdata-engine.test.ts` | `100644` | `4d5a1a3439055887008e69beedc8b28c7df2148f` | `1d54e301d481ccc42d3e0952c03a72e0c642015b824af53ed0c310e24fdfd8c2` |
| `src/core/planning-swiftdata-engine/planning-swiftdata-engine.ts` | `100644` | `6459ee8c93b38e70cc826b2e77a0f87ed71a70c4` | `ab0a04c646b8f35d8d24b725e25a093c88b91c38cdd03bff871006d73b0b646c` |
| `src/core/planning-swiftdata-knowledge-library/index.ts` | `100644` | `ff37a270fb680f4de151eb21a1ffa29147dd9cb8` | `8f514a996537b27fda0ec1464ea9345b70edcd152f5c94e0411a57a809a9c618` |
| `src/core/planning-swiftdata-knowledge-library/library.ts` | `100644` | `326fca98fc2e29eb42cec36c8f2135d36ebd3e63` | `edc10c92f45d438c02ad147e3388d138ced2323e58b00f1c5bfa11c47b760786` |
| `src/core/planning-swiftdata-knowledge-library/planning-swiftdata-knowledge-library.test.ts` | `100644` | `2fbfa30165341c679dcbaaca1f563c68bcaba8bb` | `9a139f9464fd3ed20fb8d93497c9ab7656c6db587b24071261ee84198471bad4` |
| `src/core/planning-swiftdata-knowledge-library/types.ts` | `100644` | `b8b81dc9090e1789ce29fe8718ed7e86245ad10c` | `ca23dd5c25c2e8c83a0e3d22df77e9b5e90ed3ccc07f9cf106adb359fc05a0b2` |
| `src/core/planning-swiftdata-knowledge-library/validate-library.ts` | `100644` | `556b447aeefc62bb5fbc2d147ad01cc99321687d` | `d976a29122818b25b9cf6befd6a4bf3f6bc1b56e9df5cae4012f554e4ee87ee9` |
| `tests/fixtures/planning-swiftdata/invalid/immutable-id-collision.json` | `100644` | `cca439a6a54c1c35c898fee0e23c0e9d5da0c5d2` | `a66493e9d3781bb85fac42296bb390c6ac00b36538b8f509c576357195b9ee13` |
| `tests/fixtures/planning-swiftdata/invalid/partial-prepared-import.json` | `100644` | `551a2f96f9bbed200d8f5c13f72e0e2834ef6a08` | `fd650fe6bc1ebffd145885af231f1dc381a6cc2b8a8ba3206f6e56f84fb7ab45` |
| `tests/fixtures/planning-swiftdata/invalid/user-defaults-only-failure.json` | `100644` | `0a00f6e4dbf8a4dcc98d90dd6cd691ffd4089994` | `fbef2825b19eaf3c80a52ec6e18643ab4f003a0994df66416e3fa3cba263eade` |
| `tests/fixtures/planning-swiftdata/valid/changed-source-conflict.json` | `100644` | `0de923969b31c46e7aa3022a965483aeecb0c411` | `54a772eb15264d77808dce0b1dab2a84608ee2eb52c388fba57e598063cc7a7e` |
| `tests/fixtures/planning-swiftdata/valid/multi-file-conflict.json` | `100644` | `41490c81691dc23eb06552fe3a4fd185ee9497ed` | `10f3d22f4a2582d2ed17ee8dab451f3ca612c934f7546bbc97410879d9d24867` |
| `tests/fixtures/planning-swiftdata/valid/user-defaults-only-read-only.json` | `100644` | `8bc12ba4209f71cf9754a6fa3ac4012947236b44` | `59a133f831dfe8be6be141b6cf3dcfdcf759786762be6910d4a7bc04da1e3475` |
| `tests/fixtures/planning-swiftdata/valid/user-defaults-only-unavailable.json` | `100644` | `c1851d38a870d2cd1a1fc4c8d4410779992de20b` | `bab7152ab7882a24928eb139721473019d88fac3baa69911f4fe7156be2c55d9` |
| `tests/fixtures/planning/invalid/dangling-dependency.json` | `100644` | `97270fb2015bd17d7ac5cf270b4a54aaec8dbcd2` | `d27397001d68df84ee435870dee9e641e066a2348d7f03519918f6a45382f9c5` |
| `tests/fixtures/planning/invalid/dependency-cycle.json` | `100644` | `460ccf1d781edb296274b59a443493fad95cf148` | `9151600f7cb60960fb858e65c59d32bf712621d6d1e447a2845116c2da6d2d45` |
| `tests/fixtures/planning/invalid/diagnostic-field-in-view-state.json` | `100644` | `0d4e23b2f07cd350f1db0708457b3094fe986dd7` | `0be2a2f1114040b9e36a546814fb88c851fdd5e7825f5e76bdd5f54d7d127cf4` |
| `tests/fixtures/planning/invalid/duplicate-id.json` | `100644` | `9b1256687bb8869c592e254ac906624a2b4b68b9` | `743648d4a267b2b53b3bd01369ca2b4fe0dc4d8c5e8dd8ea723ddea51727bd64` |
| `tests/fixtures/planning/invalid/missing-id.json` | `100644` | `8eb959112ac24d55d0be151c37f00039fecede42` | `c0f0f70108b6d4d3111fcb6e8b10bade92f48d60b83998b2ba41b27f98a77719` |
| `tests/fixtures/planning/invalid/multiple-current-quests.json` | `100644` | `14377d3b2cd9ad39283dca276009138e6ae9b0a3` | `6363241ef7cdfa2e6f2f366c1271aeab99248da700d4be907a1a82eb3f565f4d` |
| `tests/fixtures/planning/invalid/multiple-current-stages.json` | `100644` | `2806c18746086b6b66f3178a184d79f9390d4a66` | `fbb50f315a6c296935412ccc5147897da57937fc694f44cc839c4ee93ddf31c5` |
| `tests/fixtures/planning/invalid/non-contiguous-order.json` | `100644` | `a2b78488fefab683ffb74e795ef1905821889d99` | `c36bdf2737cac415f511fe22a12894a3d4130cdc61861c06e137bd2098a6fa3f` |
| `tests/fixtures/planning/invalid/ui-field-in-patch.json` | `100644` | `e2cd39a6c3782829c0b849ec87c03b1fd7af7731` | `f186e008cd86a632022e109d01013f563d539e20ca441f8b55fa1564cb5e330a` |
| `tests/fixtures/planning/invalid/unknown-status.json` | `100644` | `fc6f2a99d6fd873b0b1cdf4638c6d3d8f348b30f` | `c6b2bc4d2a7aef388441130d6c6b0e325e71afe6f4bf502c04bd9bd5b23c7537` |
| `tests/fixtures/planning/valid/ai-candidates.json` | `100644` | `d295a6ac985900b825e8ddffa122be32403aa055` | `c73c89dc92858fccdeb63957ecdeca05fb0eb1e7b8e7add366479fde99295aa2` |
| `tests/fixtures/planning/valid/commands.json` | `100644` | `0f87c95798d920904abc956bbdd07f543b1bc5ba` | `7936137b64131a885fad15a753c547eda418d477c5a379e4d253c410bab0e055` |
| `tests/fixtures/planning/valid/events.json` | `100644` | `e33ef652fe722c2f8dfe7be59772cbbd03ab9e88` | `9b73074a1ad5a503902d3ca25f4734d1ba65b3c7e58a04718699ceffa588e510` |
| `tests/fixtures/planning/valid/full-aggregate.json` | `100644` | `266211abecc0ce68333bcb9f6cdee6147c29ec85` | `a38676019a5c7e623e948f715fe1369ddf774ce70c1fba38181a81d49a26b631` |
| `tests/fixtures/planning/valid/view-states.json` | `100644` | `d3dcd914d68aa5cb254e077b67097bcbf77c396e` | `defbd0bb77111773d025d8b0df62a145717c64c745baba18516ae9e2e7e2ea5a` |
| `tests/kernel/planning-architecture.acceptance.test.ts` | `100644` | `3c2782cf50a7a3a5df920189ea736751b21e5d95` | `03c5093c593542204e74e62be08821e9598032fed52797bbb361930e861a54b2` |
| `tests/kernel/planning-contract.acceptance.test.ts` | `100644` | `f5254d195e78ec493955f13f70a086051181c92e` | `7f894329a6f7e321b6911c9c87746fbd94a9ca9db8393d425f47584fdeaaadc2` |
| `tests/kernel/planning-state-machine.integration.test.ts` | `100644` | `0e7495e7b47cdbf3b375c6b69339d92d31f16b13` | `ee582e377e7b0045d1b3d1d56a15c4b1026ccefcddff3cc3f28bbd1f0ecaed89` |
| `tsconfig.planning.json` | `100644` | `d6a2b6a6447c0e91a2258f8f643d2bd27d73eae4` | `2b48dd8a2b1cdab2642877e4ba4d7dc36fbeadb9961077473a4e2d69685473f3` |

## 5. Dependency groups and necessity

| Group | Paths | Necessity |
| --- | ---: | --- |
| Architecture and frozen Planning evidence | 4 | Supplies the required Persistence Architecture Review and the CBP1 Knowledge/Contract/Review evidence used by the architecture baseline audit. |
| Swift mirror Contract runners | 2 | Makes the restored Planning Contract executable against the shared fixtures. |
| Planning Knowledge, Contract, and state machine | 32 | Provides the TypeScript semantic authority imported by Persistence and SwiftData Contract code; also closes CBP1 frozen parity. |
| Persistence Knowledge | 5 | Supplies error/warning authority imported by `planning-persistence-contract`. |
| SwiftData Knowledge, Contract, and Engine | 13 | Supplies the exact modules imported by the restored SwiftData acceptance suites and official TypeScript project. |
| Planning fixtures | 15 | Includes `full-aggregate.json`, required by migration, repository, history, codec, bootstrap, and Coordinator executables, plus the complete frozen shared fixture set. |
| SwiftData fixtures | 7 | Provides the exact four valid and three invalid migration/selection cases. |
| CBP1 focused acceptance tests | 3 | Preserves the complete frozen CBP1 validation boundary referenced by the Architecture audit. |
| TypeScript project boundary | 1 | Makes `tsc -p tsconfig.planning.json` authoritative and includes the SwiftData Contract/Engine production modules. |
| **Total** | **82** | Exact closure; no optional path. |

## 6. Frozen impact

- The Planning Knowledge/Contract/state-machine documents, sources, fixtures, focused tests, and Swift mirror runners are historical CBP1 Frozen evidence.
- Restoration is proposed only as byte-identical evidence recovery from `c92fe6e66`; no Frozen semantics, schema, state transition, fixture expectation, or test threshold may change.
- `docs/PlanningPersistenceArchitectureReview.md` is historical accepted architecture evidence and must remain byte-identical.
- The supplement does not touch M1–M6, Gate 1 Candidate/Freeze evidence, EF0-A2/A3/A4, Dashboard, Registry, generator, Swift Runtime, View, Repository, SwiftData model, data store, or user data.
- Any Blob/mode mismatch, import requiring an 83rd path, or need to edit a restored byte is fail-closed.

## 7. Reconciliation topology

If Human approves Option A, the implementation must:

1. keep `31a4408a6827496be247f2ab579fb77f76a2361b` as the fixed admitted parent;
2. preserve the already authorized Exact 6 Runtime Cutover and existing Exact 88 construction assets;
3. restore these Exact 82 supplemental paths byte-for-byte from `c92fe6e66`;
4. treat the effective construction ceiling as `Exact 88 + Exact 6 + Exact 82`, deduplicated by repository path;
5. reject every path outside those approved sets;
6. create no intermediate or final Candidate unless the full validation profile passes.

## 8. Required validation after approval

Run in this order without changing timeout, assertions, profiles, skip/todo/only, or accepted failure classifications:

1. source preflight: source commit/tree, 82 paths, modes, Blobs, SHA-256, and no 83rd path;
2. TypeScript import resolution and `tsc --noEmit`;
3. `tsc -p tsconfig.planning.json` plus file-list parity;
4. Planning Contract/Knowledge/state-machine focused suites;
5. Persistence Contract, Engine, Repository, and Architecture suites;
6. SwiftData Knowledge, Contract, Engine, codec, repository, history, migration, bootstrap, Coordinator projection, Store Guard, and cutover source audit;
7. recovery, corruption, transaction, idempotency, version-conflict, and legacy-source validation;
8. governance tests and Dashboard generator parity, keeping Gate 1 COMPLETE and M7 LOCKED;
9. M1–M6 and applicable EF0/Gate 1 regressions;
10. P0/P2 authoritative visibility and anti-hiding;
11. Golden Dataset;
12. fresh-DerivedData iOS Debug Build;
13. exact scope audit, `git diff --check`, Frozen byte audit, and rollback/recovery validation.

The prior combined run is retained as negative evidence: 12 suites failed because these dependencies were absent; the isolated Exact 6 Store Guard had already passed 11/11 before the combined run.

## 9. Rollback

- Before Candidate construction: remove only the isolated supplemental restoration from the T05 worktree; the formal authority branch and user data remain untouched.
- After a future Human-accepted promotion: revert the single T05 Candidate only under separate Human authority.
- Never delete or rewrite SwiftData, UserDefaults, migration ledgers, history, checkpoints, Gate 1 evidence, or the user’s mixed-workspace assets.

## 10. Human decision requested

### Option A — Approve Exact 82-Path Baseline Dependency Reconciliation

Authorize byte-identical restoration of the Exact 82 paths from the fixed `c92fe6e66` source identity, followed by the full MVP-T05 validation plan. The authorization does not permit an 83rd supplemental path, semantic edits to restored files, test weakening, a new Runtime path, MVP-T06, Gate 3, Phase transition, push, or PR.

### Option B — Require correction

Do not restore dependencies. Specify the exact source, path, Frozen, or validation correction required.

### Option C — Reject

Reject dependency reconciliation. Preserve the isolated T05 assets and Exact 6 edits; MVP-T05 remains BLOCKED.

This request creates no construction authority by itself. After creation, work stops for Human decision.
