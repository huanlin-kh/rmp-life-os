import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const EX4_PARENT = "65e8c8830e4fecc4b4fd76afa28f585827b97551";
const INITIAL_EX4_CHECKPOINT = "b8318acd47bf11cca7c2576c008f883063baa8ee";
const CORRECTED_AUTHORITY_MARKER =
  "Authorization Provenance Correction: CONFIRMED BEFORE CORRECTION";
const PROVENANCE_CORRECTION_CHECKPOINT =
  "e14d911a90719bc73c3e7244c75d89779adaf2af";
const REVIEW_GAP_MARKER =
  "Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION";
const EX2_CLOSURE = "284c2510cd1e6551b1ea99ff17ef0be0eb231473";
const EX2_CLOSURE_PARENT = "7709b48f93173db7e6f9b04ab17d830acd223cbd";
const TASK2_PARENT = "a360613c1388b2f94668c140e9d60587c94fd827";
const TASK3_PARENT = "50d3c146528de577c8c548a1b3120aab2e386550";
const TASK3_REVIEW_CHECKPOINT =
  "a492a8cb2d2064f568608349c5fc06c395a93b63";
const TASK4_PARENT = "9df1817a06f30a0fd4117879c8b6504e74dd43f7";
const REVIEW_SHA256 =
  "d0e5296c0794690d6dc0cdd461a6dd4c5155689f5187169d40d602d3928f78e1";
const CURRENT_AUTHORITY_CHECKPOINT =
  "93c106f92b81ec4fb9b98e65e92e362ba3ec70f6";
const HISTORICAL_PROPOSAL_CHECKPOINT =
  "a57228a70eae8b691b42c5aff9f41d0dbf3f8239";
const HISTORICAL_PROPOSAL_SHA256 =
  "5ba62fd9d8b9061fba8c536414dfa681d74cc7c0521270892accbc2e5535ee31";
const PROPOSAL_REVISION_MARKER =
  "Proposal Byte-Isolation Revision: CONFIRMED BEFORE REVISION";
const REVISED_PROPOSAL_CHECKPOINT =
  "e1e64247bdfb224ae2b0eeeff0bfce0dda012437";
const REVISED_PROPOSAL_SHA256 =
  "56e60bba06fcb9410eb8c844a9ea1a43ed38384a64138ff86c67e1bb429d9b93";
const CANONICAL_SHA256 =
  "1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e";
const EX4_EXCEPTION =
  "docs/Exceptions/CSA-V1-EX4-EX3-Authorization-Chain-Remediation.md";
const EX4_PLAN =
  "docs/superpowers/plans/2026-07-29-csa-v1-ex4-ex3-authorization-chain-remediation.md";
const EX4_TEST =
  "tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts";
const EX3_TEST =
  "tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts";
const EX2_LIFECYCLE_TEST =
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts";
const POLICY_PATH = "docs/FreezePolicy.md";
const ROADMAP_PATH = "docs/RMP-Roadmap.md";
const HEADING = "## CSA-V1-EX4 — EX3 Authorization Chain Remediation";

const TASK1_PATHS = [
  EX4_EXCEPTION,
  POLICY_PATH,
  ROADMAP_PATH,
  EX4_PLAN,
  EX4_TEST,
  EX3_TEST,
  EX2_LIFECYCLE_TEST,
] as const;

const PROPOSAL_PATH =
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationProposal.md";
const REVIEW_PATH =
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReview.md";
const REVIEW_BASELINE_PATH =
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReviewBaseline.md";
const FREEZE_RECORD_PATH =
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationFreezeRecord.md";

const TASK2_PATHS = [PROPOSAL_PATH, EX4_TEST] as const;
const TASK3_PATHS = [REVIEW_PATH, EX4_TEST] as const;
const TASK4_PATHS = [REVIEW_BASELINE_PATH, EX4_TEST] as const;
const COMPLETE_REVIEW_BASELINE_SEMANTIC_LINES = [
  "# Conceptual System Architecture v1 Authorization Chain Remediation ReviewBaseline",
  "",
  "Status: READY / IMMUTABLE",
  "",
  "Review Status: PASS",
  "",
  "Architecture Exception: PASS",
  "",
  "Implementation Authority: NONE",
  "",
  "User Final Refreeze Confirmation: PENDING",
  "",
  "Proposal Path: docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationProposal.md",
  "",
  "Proposal SHA-256: 56e60bba06fcb9410eb8c844a9ea1a43ed38384a64138ff86c67e1bb429d9b93",
  "",
  "Proposal Git Blob: d6ca18a987275d1d4905ab79aa538b649ed033ae",
  "",
  "Review Path: docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReview.md",
  "",
  "Review SHA-256: d0e5296c0794690d6dc0cdd461a6dd4c5155689f5187169d40d602d3928f78e1",
  "",
  "Review Git Blob: 50f8ede916f786c1ff718dd2efd9fcd886de6f81",
  "",
  "## 1. Review Gate and Task 3 History",
  "",
  "The independent review is PASS with Architecture Exception PASS, zero Critical findings, zero Important findings, and Implementation Authority `NONE`. It authorizes only the already pre-authorized Task 4 mechanical record and does not authorize correction application, Task 6, closure, refreeze, implementation, fact change, or canonical mutation.",
  "",
  "The Review was uniquely first-added in `a492a8cb2d2064f568608349c5fc06c395a93b63`, whose exact parent is `50d3c146528de577c8c548a1b3120aab2e386550` and whose exact diff is the Review path plus the dedicated EX4 test. Task 3 then added one test-only semantic-lock checkpoint `9df1817a06f30a0fd4117879c8b6504e74dd43f7`, whose exact parent is `a492a8cb2d2064f568608349c5fc06c395a93b63` and whose exact diff is only the dedicated EX4 test.",
  "",
  "This ReviewBaseline stage starts from exact prebaseline parent `9df1817a06f30a0fd4117879c8b6504e74dd43f7` and may change exactly this ReviewBaseline path and the dedicated EX4 test, in that order and with no intervening commit.",
  "",
  "## 2. Current External Authority Checkpoint",
  "",
  "The current prospective authority checkpoint is Event D checkpoint `93c106f92b81ec4fb9b98e65e92e362ba3ec70f6`, uniquely resolved from Git history by the review-gap marker. Event D is the external authority; the marker, exception, plan, tests, proposal, Review, this record, hashes, blobs, and commits only identify or verify evidence and cannot self-authorize.",
  "",
  "Historical initial checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee` has parent `65e8c8830e4fecc4b4fd76afa28f585827b97551`; Events A and B jointly authorized it, but its collapsed provenance is defective historical evidence and it has no current authority effect.",
  "",
  "Historical provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af` has parent `b8318acd47bf11cca7c2576c008f883063baa8ee`; Event C authorized it, but it is not the current authority bytes.",
  "",
  "Test-only checkpoint `a360613c1388b2f94668c140e9d60587c94fd827` did not change current authorization documents. Historical proposal first-add `a57228a70eae8b691b42c5aff9f41d0dbf3f8239` has parent `a360613c1388b2f94668c140e9d60587c94fd827`; confirmed proposal revision `e1e64247bdfb224ae2b0eeeff0bfce0dda012437` has parent `a57228a70eae8b691b42c5aff9f41d0dbf3f8239`; test-only checkpoints `49011d98c01513a5a0651a93cb1b16ee2ba6ceae` and `50d3c146528de577c8c548a1b3120aab2e386550` preserve the revised proposal blob.",
  "",
  "## 3. Event D Protected Evidence Registry",
  "",
  "The ReviewBaseline commit must inherit these protected current-authority artifacts from Event D checkpoint `93c106f92b81ec4fb9b98e65e92e362ba3ec70f6` byte-for-byte. The Policy and Roadmap entries bind both the full-file blob and the complete exact EX4 section body.",
  "",
  "| Path | Event D Git blob | SHA-256 / exact body SHA-256 | Protected role |",
  "| --- | --- | --- | --- |",
  "| `docs/Exceptions/CSA-V1-EX4-EX3-Authorization-Chain-Remediation.md` | `3e7c87842a0b7c0ac689d5dd50300f3e5f31f558` | `405764d24ea22cb6e634c1679e01b4e63d89edc70f2f3cf47d1ce15cfca35b56` | complete exception |",
  "| `docs/superpowers/plans/2026-07-29-csa-v1-ex4-ex3-authorization-chain-remediation.md` | `93dfa88b7e6c4f4977ad3987110e1fc8ddd56ae9` | `dd7b1a28b71d88cff5309f5c5cb1dcf9f19746d35a6985e10749e7905250dd87` | complete immutable plan |",
  "| `docs/FreezePolicy.md` | `77e5a63948bf9cf278baabdd2eacd33813f83197` | full file `a2956aa7245236908291178b17e7c1d0dc17d7d98a5055cd2da785427bf9ffaf`; EX4 body `8fbe098ae820d02e1cfb713d6e336155badd404dd8952c07e0ba4edff99ce286` | exact complete EX4 Policy body |",
  "| `docs/RMP-Roadmap.md` | `1ca84f86810a99511b3eb783cf81a407d20258d1` | full file `8118f98c01a98f81da34f968d5e787bf0ba9bee0f31e70ed9c888a59322a9584`; EX4 body `b61567db06dccbaa097b8f00b518ffb50066fe038a9b8894d287725765f36d62` | exact complete EX4 Roadmap body and byte zero |",
  "| `tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts` | `f361076a836188281497b2fb5125dd36adb668a7` | `4d40ad121fbc839bb19d0b0cc3cefe640fbcfce039fda5e674b43655c739703b` | current EX3 compatibility test |",
  "| `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` | `ad6f30b7f001458cd4f9d2ebb4558b78052eb159` | `bd8288163f21f6d4de88807d3846b7657dff3c6b16ea517764c37338c18193db` | current EX2 compatibility test |",
  "",
  "## 4. Historical Authorization Records",
  "",
  "AuthorizationBaseline V1–V4 are immutable historical evidence only and every former current, final, sole, successor-baseline, or equality claim has current authorization effect `NONE`. This ReviewBaseline neither rewrites nor ratifies them.",
  "",
  "| Record | Unique first-add commit | Git blob | SHA-256 |",
  "| --- | --- | --- | --- |",
  "| `docs/CSA-V1-EX3-AuthorizationBaseline.md` | `097851150137effdb1a1f777987cf98401cbf593` | `ddd70cc5d997cae8ea442dd0888a22f8387aae61` | `1be6887855161f16e26b1b61a8a6cd1612bacf2f2045a506b16030cbb3bb6c38` |",
  "| `docs/CSA-V1-EX3-AuthorizationBaselineV2.md` | `3547d65c7bfc951d6b4535ec6c2abdbdbf34cfd1` | `c2ea36e88d0c75b932f2a2eb6d3ced33d732a9f6` | `b471209483e919e919a663ed1f13b7b4887bcfb430e3c13a23fb379828719eae` |",
  "| `docs/CSA-V1-EX3-AuthorizationBaselineV3.md` | `1c1fc4aa49fa806e59219cd04815a201bdbaea73` | `35b4f4600c67c18c39a8f630c5b5b3adabbc0ad8` | `9935c12126ec56bd9006a1d74ee4e2148104248c5816eaffd6aafca51b9505c6` |",
  "| `docs/CSA-V1-EX3-AuthorizationBaselineV4.md` | `65e8c8830e4fecc4b4fd76afa28f585827b97551` | `b1f201ab1717beb292727f22f1700f88a2c69c2c` | `d922333e4c0798f8c80367f3b3ea554edecd11f5f307293d2bb36a12f2d82870` |",
  "",
  "## 5. Canonical and Governance Preservation Registry",
  "",
  "| Path | Git blob | SHA-256 | Preserved fact |",
  "| --- | --- | --- | --- |",
  "| `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` | `6cf5e36d7d23b0f6aaeb2ea391d0346d0de1aa80` | `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e` | canonical unchanged |",
  "| `docs/MilestoneDashboard.md` | `a98d32f45ac78d7de7972d2bf0ae0c2a14ff1946` | `cef8fed959114443f5d08d5aa18bd4f73d80a6b39c9df7961cf89ad36e570964` | exact only Allowed Next Step is Growth Path AI (CBP4) |",
  "| `docs/RMP-Module-Development-Standard.md` | `a061b555c185bd8d2e020ae15a9ad886c6780e4d` | `f6991de5cf4b2c01fbac8a53ba05102dc5f50262a442f2e59d8bcc68f2418ec9` | MDS unchanged |",
  "| `docs/ConceptualSystemArchitectureV1FreezeRecord.md` | `0e94663f36da9a0d0a148b26250a9e187f9ac54d` | `5bc20a78f54781e2eaca0ec24243cb995b777d935b403231f9045e51a36396fd` | original Freeze Record inherited unchanged |",
  "| `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md` | `26e2bac8474ab6a1e527dfcf84f54335fcf9c05e` | `22eaaae176e7f1fa479314a783e2a5ef5c411e95604c20b365c56f4ca5ab1dff` | EX2 Freeze Record inherited unchanged |",
  "",
  "The forbidden singular canonical path remains absent; Roadmap byte zero is unchanged; no Task 6 correction target, EX3 FreezeRecord, EX4 FreezeRecord, canonical, Dashboard, MDS, old Freeze Record, Product, Theory, Runtime, Kernel, Technical Architecture, Engine, source, dependency, schema, API, UI, Prompt, persistence, deployment, M1–M6, M7, CBP4 implementation, or fact authority changes here.",
  "",
  "## 6. Hard Closure-Parent and Immutability Rule",
  "",
  "The unique Git first-add commit of this ReviewBaseline path is resolved externally and uniquely from Git history. That commit—not this record, a later FreezeRecord, metadata, prose, marker, test, hash, blob, or claimed successor—is the only hard parent permitted for the future final atomic closure. The first-add commit must have exact parent `9df1817a06f30a0fd4117879c8b6504e74dd43f7` and exact two-path diff in the registered Task 4 order.",
  "",
  "This ReviewBaseline grants no authority beyond the already externally pre-authorized Task 4 checkpoint, cannot self-authorize, cannot redefine its own Git identity, and is immutable forever, including during Task 6. No AuthorizationBaseline V2, V3, V4, V5, successor, replacement authority record, second ReviewBaseline, additional Policy/Roadmap section, intervening commit, or metadata-defined closure parent is permitted.",
  "",
  "While CSA-V1-EX4 remains `Status: APPROVED` with final confirmation pending after this ReviewBaseline commit, `HEAD` must equal the unique ReviewBaseline first-add checkpoint. Only the exact later Task 5 affirmative confirmation may permit its immediate-child, exact thirteen-path, one-commit atomic closure.",
  "",
  "## 7. Pending Final Confirmation",
  "",
  "The final Task 5 question remains unanswered:",
  "",
  "是否确认应用 CSA-V1-EX4 已独立评审的 EX3 授权链修复与九路径治理证据纠正，并一次性原子关闭和重新冻结 CSA-V1-EX3 / CSA-V1-EX4？",
  "",
  "No earlier `确认`, review PASS, proposal approval, record, commit, marker, or continuation answers this question. User Final Refreeze Confirmation remains `PENDING`; correction application, Task 6, closure, and refreeze remain unauthorized.",
  "",
] as const;
const REVIEW_HEADINGS = [
  "## 1. Independent Reviewer Provenance and Scope",
  "## 2. External Authorization and Current Authority Evidence",
  "## 3. Proposal Identity, History, and Authority Boundary",
  "## 4. Four-Defect Evidence Matrix",
  "## 5. Exact Correction and Closure Registries",
  "## 6. Preservation and Authority Evidence",
  "## 7. Test Adequacy",
  "## 8. Residual Risks",
  "## 9. Review Decision",
] as const;
const COMPLETE_REVIEW_SEMANTIC_LINES = [
  "# Conceptual System Architecture v1 Authorization Chain Remediation Independent Review",
  "",
  "Status: PASS",
  "",
  "Review Result: PASS",
  "",
  "Critical Findings: 0",
  "",
  "Important Findings: 0",
  "",
  "Architecture Exception: PASS",
  "",
  "Implementation Authority: NONE",
  "",
  "Proposal SHA-256: 56e60bba06fcb9410eb8c844a9ea1a43ed38384a64138ff86c67e1bb429d9b93",
  "",
  "User Final Refreeze Confirmation: PENDING",
  "",
  "## 1. Independent Reviewer Provenance and Scope",
  "",
  "Reviewer Role: Independent CSA-V1-EX4 Task 3 architecture reviewer.",
  "",
  "Review Separation: The proposal and its revisions were produced before this independent review; this review independently re-read the Dashboard, MDS, EX4 exception, plan, proposal, dedicated test, target evidence, and Git history.",
  "",
  "Provenance Limitation: Git proves content, parentage, and path history but not runtime human or agent identity. Reviewer-role separation is transparent process provenance, not cryptographic identity evidence.",
  "",
  "Scope is strictly CSA-V1-EX4 Task 3. This review changes only itself and the dedicated EX4 test, applies no correction, and creates no ReviewBaseline, closure, FreezeRecord, implementation, or fact authority.",
  "",
  "## 2. External Authorization and Current Authority Evidence",
  "",
  "The external authorization history is A, B, C, then D. The externally supplied confirmations are the authority; markers, documents, tests, hashes, and commits identify evidence and do not self-authorize.",
  "",
  "Events A and B jointly authorize historical initial checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee`; A alone did not authorize its seventh path.",
  "",
  "Event C authorizes historical provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af`.",
  "",
  "Event D authorizes current prospective authority checkpoint `93c106f92b81ec4fb9b98e65e92e362ba3ec70f6`.",
  "",
  "Test-only checkpoint `a360613c1388b2f94668c140e9d60587c94fd827` adds coverage without changing the current authorization documents.",
  "",
  "AuthorizationBaseline V1–V4 and their commits remain immutable historical evidence with current authorization effect `NONE`. The current EX4 chain is prospective, externally authorized, non-self-expanding, and does not self-bootstrap. Final Refreeze Confirmation remains `PENDING`.",
  "",
  "## 3. Proposal Identity, History, and Authority Boundary",
  "",
  "Historical defective proposal first-add `a57228a70eae8b691b42c5aff9f41d0dbf3f8239` has exact parent `a360613c1388b2f94668c140e9d60587c94fd827` and exact two-path diff.",
  "",
  "Externally confirmed revision `e1e64247bdfb224ae2b0eeeff0bfce0dda012437` has exact parent `a57228a70eae8b691b42c5aff9f41d0dbf3f8239`, the same exact two-path diff, and proposal SHA-256 `56e60bba06fcb9410eb8c844a9ea1a43ed38384a64138ff86c67e1bb429d9b93`.",
  "",
  "Later test-only commits `49011d98c01513a5a0651a93cb1b16ee2ba6ceae` and `50d3c146528de577c8c548a1b3120aab2e386550` do not change the revised proposal blob.",
  "",
  "The first-add proposal remains immutable historical defective evidence. The revised proposal is the review subject, is non-authoritative and immutable, and neither version authorizes application, closure, fact change, refreeze, or implementation.",
  "",
  "## 4. Four-Defect Evidence Matrix",
  "",
  "| Defect | External evidence | Applicability result | Decision |",
  "| --- | --- | --- | --- |",
  "| A — EX2 Review contradictions | `a360613c1388b2f94668c140e9d60587c94fd827:docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` | Whole-file source identity and exact whole-file replacement target are applicable and complete; the target preserves PASS/zero findings and is post-closure truthful. | PASS |",
  "| B — Unauthorized FreezePolicy section | `a360613c1388b2f94668c140e9d60587c94fd827:docs/FreezePolicy.md` | The unique heading-to-next-heading deletion boundary is exact; target is absence, ratification is forbidden, and all unrelated bytes plus the separately authorized EX3/EX4 in-place updates are bounded. | PASS |",
  "| C — Missing external parent binding | `git rev-parse 284c2510cd1e6551b1ea99ff17ef0be0eb231473^` | Git resolves the exact parent `7709b48f93173db7e6f9b04ab17d830acd223cbd`; the literal external value cannot be derived from closure-owned prose. | PASS |",
  "| D — Missing CHANGELOG isolation | Git blobs `9ad2372d835636cbf9cb9a7c7b88bcdd7a9bbcf7` and `a2fe6e1d58a65134a803854f0fe8670f3c50ae1d` | Raw-byte offsets, range/prefix/suffix SHA-256 values, two terminal LF bytes, exact removal remainder, and insertion-only diff isolate the historical EX2 entry. | PASS |",
  "",
  "All four defects are preserved and unapplied in Task 3. The proposal's exact whole Review replacement, exact Policy deletion, external `284c` to `7709` parent binding, and raw Buffer CHANGELOG isolation are mechanically applicable without ratification or inference.",
  "",
  "## 5. Exact Correction and Closure Registries",
  "",
  "The proposal contains exactly nine ordered responsibilities and binds them to this exact ordered nine-path correction registry:",
  "",
  "<!-- REVIEW-EX3-NINE-PATHS:BEGIN -->",
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts",
  "docs/FreezePolicy.md",
  "docs/RMP-Roadmap.md",
  "docs/CHANGELOG.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md",
  "tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts",
  "docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
  "<!-- REVIEW-EX3-NINE-PATHS:END -->",
  "",
  "The nine-path correction is distinct from the complete final thirteen-path closure registry:",
  "",
  "<!-- REVIEW-FINAL-THIRTEEN-PATHS:BEGIN -->",
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts",
  "docs/FreezePolicy.md",
  "docs/RMP-Roadmap.md",
  "docs/CHANGELOG.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md",
  "tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts",
  "docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReview.md",
  "tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts",
  "docs/Exceptions/CSA-V1-EX4-EX3-Authorization-Chain-Remediation.md",
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationFreezeRecord.md",
  "<!-- REVIEW-FINAL-THIRTEEN-PATHS:END -->",
  "",
  "Future Task 6 is a two-phase construct-and-validate-before-write operation. Any partial, ambiguous, mixed-baseline, extra-path, wrong-parent, or failed-postcondition state fails closed; a valid already-recorded closure rerun is a read-only no-op. Atomicity is an execution constraint and no new authority is created by this review.",
  "",
  "## 6. Preservation and Authority Evidence",
  "",
  "Canonical SHA-256: `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e` — unchanged.",
  "",
  "Dashboard: CBP4 remains the exact and only Allowed Next Step.",
  "",
  "MDS, both old Freeze Records, and Roadmap byte zero remain unchanged.",
  "",
  "The nine correction targets remain byte-identical to the Task 2 evidence baseline or absent where their future first-add is required. No early correction, Policy/Roadmap closure update, new FreezeRecord, ReviewBaseline, or canonical mutation has occurred.",
  "",
  "Product, Theory, Runtime, Kernel, Technical Architecture, Engine, source, dependency, schema, API, UI, Prompt, persistence, deployment, M1–M6, M7, CBP4 implementation, and fact authority remains unchanged. Implementation Authority remains `NONE`.",
  "",
  "## 7. Test Adequacy",
  "",
  "The dedicated regression validates the Review through a complete semantic registry; semantic validation is independent from whole-file identity and does not hide altered meaning behind a replacement whole-file hash.",
  "",
  "The test locks complete registries, the revised proposal SHA and history, the unique Task 3 first-add parent and exact two-path diff, unchanged targets, and Buffer-level adversarial coverage. It rejects fake PASS findings, wrong proposal SHA, Implementation Authority or canonical/CBP4 widening, premature confirmation, missing defect evidence, altered residual risks, extra paths, and early target mutation.",
  "",
  "Review identity remains separately byte-exact after first-add. The Review is immutable except that the final thirteen-path atomic closure may change only its final-confirmation metadata as already authorized; the Task 6 test revision must bind that exact transition and reject all other Review changes.",
  "",
  "## 8. Residual Risks",
  "",
  "1. Verification depends on the required Git objects and first-add/-S history remaining locally available; shallow or rewritten history must fail closed rather than infer authority.",
  "2. Mechanical application is byte-sensitive: source blobs, UTF-8 bytes, LF line endings, exact offsets, boundary blank lines, and prefix/suffix hashes must match before any write.",
  "3. Final closure must be the immediate child of the unique future EX4 ReviewBaseline first-add commit; ancestry alone is insufficient and any intervening commit blocks closure.",
  "4. Current tooling proves deterministic document, Git, Buffer, and governance invariants; AJV/schema or other broader tooling is not part of this review and remains for the later full verification stage where applicable.",
  "5. Git verifies content, parentage, and path history but not runtime human/agent identity; reviewer-role separation is transparent process provenance, not cryptographic identity evidence.",
  "",
  "## 9. Review Decision",
  "",
  "Independent review result: PASS. Critical Findings: `0`. Important Findings: `0`. Architecture Exception: PASS. Implementation Authority: `NONE`.",
  "",
  "Suitable only to proceed to CSA-V1-EX4 Task 4 mechanical ReviewBaseline.",
  "",
  "This decision does not authorize correction application, Task 6, implementation, canonical mutation, fact change, closure, or refreeze. Only the future uniquely first-added ReviewBaseline may serve as the exact closure parent, and only a later exact affirmative response to the registered Task 5 question may authorize the final atomic closure.",
  "",
] as const;
const EX3_NINE_PATH_CORRECTION = [
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts",
  POLICY_PATH,
  ROADMAP_PATH,
  "docs/CHANGELOG.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md",
  EX3_TEST,
  "docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
] as const;
const FINAL_CLOSURE_PATHS = [
  ...EX3_NINE_PATH_CORRECTION,
  REVIEW_PATH,
  EX4_TEST,
  EX4_EXCEPTION,
  FREEZE_RECORD_PATH,
] as const;

const PROPOSAL_HEADINGS = [
  "## 1. Scope and Authority Boundary",
  "## 2. Preconditions and Frozen Baselines",
  "## 3. Defect A — Whole-Document EX2 Review Replacement",
  "## 4. Defect B — Exact FreezePolicy Section Deletion",
  "## 5. Defect C — Exact Closure-Parent Binding",
  "## 6. Defect D — Exact CHANGELOG Isolation",
  "## 7. Exact Ordered Nine-Path Correction Registry",
  "## 8. Thirteen-Path Final Closure Boundary",
  "## 9. Application, Failure, No-Op, and Atomicity Semantics",
  "## 10. Immutable Proposal Evidence",
] as const;

const PROPOSAL_PREAMBLE = `# Conceptual System Architecture v1 Authorization Chain Remediation Proposal

Status: PROPOSED / NON-AUTHORITATIVE

Architecture Exception: PASS

Implementation Authority: NONE

Final Refreeze Confirmation: PENDING

Current Evidence Baseline: a360613c1388b2f94668c140e9d60587c94fd827

Proposal Byte-Isolation Revision: CONFIRMED BEFORE REVISION

Future Application Stage: CSA-V1-EX4 Task 6 ONLY`;

const EXACT_REVIEW_TARGET_LINES = [
  "# Conceptual System Architecture v1.0 Frozen Lifecycle Consistency Correction Independent Review",
  "",
  "Status: PASS",
  "",
  "Review Type: Independent frozen lifecycle consistency correction review",
  "",
  "Review Date: 2026-07-29",
  "",
  "Reviewed Proposal: docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md",
  "",
  "Reviewer Role: Independent Task 3 correction reviewer",
  "",
  "Review Separation: Proposal authored under csa_ex2_task2_impl; review executed under csa_ex2_task3_review",
  "",
  "Provenance Limitation: Git proves commit parentage, baselines, and content; the recorded task-role separation is transparent historical process provenance, not cryptographic identity evidence.",
  "",
  "Architecture Review Result: PASS",
  "",
  "Critical Findings: 0",
  "",
  "Important Findings: 0",
  "",
  "Implementation Authority: NONE",
  "",
  "User Correction Freeze Confirmation: CONFIRMED",
  "",
  "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
  "",
  "Proposal Baseline: 0db357b2d95873b016878c698c277fe4a4d70a9a",
  "",
  "Correction Review Baseline: 7709b48f93173db7e6f9b04ab17d830acd223cbd",
  "",
  "Original Reviewed Candidate Baseline: f347f070cdf0acccd67ec9565fc1fd35675a51d1",
  "",
  "Canonical Freeze Baseline: 282f02fccef0cb9541b10d14e83895c59a8f9302",
  "",
  "EX2 Closure Commit: 284c2510cd1e6551b1ea99ff17ef0be0eb231473",
  "",
  "EX2 Closure Parent: 7709b48f93173db7e6f9b04ab17d830acd223cbd",
  "",
  "Corrected Canonical SHA-256: 1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e",
  "",
  "Atomic Application Evidence: docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
  "",
  "Dashboard Allowed Next Step: Growth Path AI (CBP4)",
  "",
  "## 1. Review Scope and Authority Boundary",
  "",
  "This independent review evaluated the non-authoritative correction proposal at exact commit `0db357b2d95873b016878c698c277fe4a4d70a9a` under `CSA-V1-EX2` against the original reviewed candidate `f347f070cdf0acccd67ec9565fc1fd35675a51d1` and canonical freeze baseline `282f02fccef0cb9541b10d14e83895c59a8f9302`. The review occurred before the later user confirmation and before the atomic application.",
  "",
  "The review granted no canonical mutation, correction freeze, exception closure, product delivery, or implementation authority. The user later confirmed the exact correction, and closure commit `284c2510cd1e6551b1ea99ff17ef0be0eb231473`, with exact parent `7709b48f93173db7e6f9b04ab17d830acd223cbd`, applied the reviewed correction and exhausted the one-time canonical mutation authority. Dashboard and MDS remain authoritative, `Growth Path AI (CBP4)` remains the exact and only Allowed Next Step, and Implementation Authority remains `NONE`.",
  "",
  "## 2. Review Coverage",
  "",
  "The independent review covered all of the following dimensions, and its conclusions remain unchanged:",
  "",
  "1. Lifecycle accuracy and final-state truth of all thirteen ordered replacements.",
  "2. Mechanical exact applicability with uniform occurrence semantics: every registered source occurred exactly once in the frozen canonical baseline.",
  "3. All six ADR decisions, contexts, rationales, rejected alternatives, and consequences remained unchanged; only their lifecycle status changed from `Proposed for candidate review.` to `Accepted and frozen.`.",
  "4. The exact ordered twenty architecture acceptance criteria remained unchanged.",
  "5. The complete stale-current-state registry was removed by the application, and mutation protection rejects reintroduction, duplicate sources, generic ADR matching, criteria removal, criteria reordering, criteria mutation, a seventh ADR, and authority widening.",
  "6. No architecture semantic, authority, invariant, diagram, capability, contract, implementation, source, dependency, Product, Theory, Runtime, Kernel, Technical Architecture, M1–M6, or M7 change was introduced.",
  "7. The proposal and review remained non-authoritative; the later user confirmation and atomic closure supplied and exhausted the separate correction authority.",
  "8. EX2 preserved durable unique first-add closure history, original Freeze Record immutability, corrected-canonical SHA-256 binding, the exact authorized nine-path set, CBP4, MDS, and Implementation Authority `NONE`.",
  "9. Section 25 preserves the completed original freeze sequence and a durable change lifecycle requiring a Dashboard-authorized Exception Rule, independent Architecture Review, explicit user confirmation, and atomic freeze registration.",
  "10. Section 26 is final-state accurate: both EX1 and EX2 are closed, EX2 is correction-only, and CBP4 remains the sole delivery gate.",
  "",
  "## 3. Findings",
  "",
  "- Critical Findings: 0",
  "- Important Findings: 0",
  "- Minor Findings: 0",
  "",
  "## 4. Evidence",
  "",
  "- Proposal commit `0db357b2d95873b016878c698c277fe4a4d70a9a` contains the reviewed proposal at `docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md`.",
  "- Review baseline `7709b48f93173db7e6f9b04ab17d830acd223cbd` contains this independent review before confirmation.",
  "- The registry contains exactly thirteen unique ordered replacements: six ADR statuses and seven lifecycle corrections across sections 23–28. Every `from` value occurred exactly once under the same occurrence rule.",
  "- Closure commit `284c2510cd1e6551b1ea99ff17ef0be0eb231473` has exact parent `7709b48f93173db7e6f9b04ab17d830acd223cbd` and changed exactly the nine authorized EX2 closure paths.",
  "- The closure removed all eleven registered stale current-state phrases, produced exactly six `Accepted and frozen.` statuses, preserved the exact ordered twenty acceptance criteria, and introduced every exact post-application lifecycle text.",
  "- The corrected canonical SHA-256 is `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e`; the original Freeze Record and Dashboard remain immutable.",
  "- `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md` is the atomic application record; its metadata cross-checks but does not define the externally proven closure parent.",
  "",
  "## 5. Residual Risks",
  "",
  "1. Natural-language regression protection cannot prove every semantic interpretation; later changes continue to require the ordinary Dashboard-authorized exception, independent review, explicit confirmation, regression, and atomic freeze process.",
  "2. Git proves commit parentage, baseline identity, and file content, but not runtime agent identity; the recorded role separation remains transparent process provenance only.",
  "",
  "## 6. Review Decision",
  "",
  "Independent frozen lifecycle consistency correction review result: PASS.",
  "",
  "Critical Findings are `0` and Important Findings are `0`. The original independent decision is preserved exactly as a historical review conclusion.",
  "",
  "The review itself did not apply the proposal, mutate the canonical architecture, freeze the correction, close `CSA-V1-EX2`, advance the Dashboard, or authorize implementation. The user subsequently confirmed the correction, and the exact atomic closure applied it. No implementation authority resulted.",
] as const;

const EXACT_SECTION_9_LINES = [
  "Task 6 is a two-phase deterministic operation. Phase 1 reads Git evidence and current bytes, verifies every unique anchor, constructs all thirteen target blobs in memory, validates exact path order/set and every postcondition, and performs no write. Phase 2 writes all thirteen prepared blobs and creates one commit whose immediate parent is the unique EX4 ReviewBaseline first-add commit. No intermediate or follow-up commit is permitted.",
  "",
  "If every target already equals its prescribed result but the unique closure commit does not exist, the operation fails closed; it must not synthesize history or claim success. If the unique valid closure commit already exists and is an ancestor of `HEAD`, rerunning validation is a read-only no-op. Any partial current result, mixed baseline, ambiguity, duplicate heading, changed source, missing source, unexpected path, intervening commit, failed postcondition, or commit failure requires abort/rollback to the fully verified pre-write state. No placeholder, inferred source, fuzzy match, partial application, follow-up commit, or silent repair is permitted.",
  "",
  "Postconditions require: exact thirteen-path commit diff; all nine correction responsibilities complete; exact EX2 closure parent and CHANGELOG isolation; unauthorized policy heading absent; only existing EX3/EX4 Policy and Roadmap sections updated; canonical SHA-256 unchanged; Dashboard and MDS unchanged; original and EX2 Freeze Records unchanged; Roadmap byte zero unchanged; `Growth Path AI (CBP4)` still the only Allowed Next Step; both EX3/EX4 closed; both new FreezeRecords first-added exactly once; and Implementation Authority `NONE` everywhere.",
] as const;

const EXACT_SECTION_10_LINES = [
  "Historical defective proposal checkpoint: this file was first-added in commit `a57228a70eae8b691b42c5aff9f41d0dbf3f8239`, whose exact parent is `a360613c1388b2f94668c140e9d60587c94fd827`, whose proposal SHA-256 is `5ba62fd9d8b9061fba8c536414dfa681d74cc7c0521270892accbc2e5535ee31`, and whose exact two-path diff is:",
  "",
  "```text",
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationProposal.md",
  "tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts",
  "```",
  "",
  "The external user confirmation immediately before this revision prospectively authorizes only correction of the byte-isolation defect and the two Important test-locking findings across the same exact two paths. The confirmation is not final refreeze confirmation. The exact marker `Proposal Byte-Isolation Revision: CONFIRMED BEFORE REVISION` identifies but does not self-authorize the revision.",
  "",
  "The revised proposal checkpoint is the unique first commit after `a57228a70eae8b691b42c5aff9f41d0dbf3f8239` that introduces that exact marker in this file. It must have exact parent `a57228a70eae8b691b42c5aff9f41d0dbf3f8239` and the same exact two-path diff above. The dedicated EX4 test must resolve it independently from Git `-S` history, compute the revised proposal SHA-256 from the committed bytes, and require the working-tree proposal to equal the revised checkpoint blob forever. The first-add blob remains immutable historical defective evidence; all future proposal immutability and review references point to the revised checkpoint bytes and SHA-256. Neither marker, commit, proposal, test, nor hash grants application, fact, closure, or implementation authority.",
] as const;

const EXACT_SECTION_REGISTRY_NONEMPTY_LINES = [
  [
    "This proposal is a machine-applicable specification for the future `CSA-V1-EX4` Task 6 confirmed atomic closure. It defines the mechanical treatment of the four preserved EX3 governance-evidence defects and the exact ordered nine-path correction intent. It does not apply any correction now and does not change any current target, fact, authority, or lifecycle state.",
    "The proposal itself is evidence only. It cannot confirm the final refreeze, authorize its own application, supply a closure parent, ratify an unauthorized section, grant fact authority, or grant Product, Theory, Runtime, Kernel, Technical Architecture, Engine, source, dependency, schema, API, UI, Prompt, persistence, deployment, M1–M6, M7, CBP4 implementation, or any other implementation authority. `Growth Path AI (CBP4)` remains the exact and only Dashboard Allowed Next Step. Implementation Authority remains `NONE`.",
    "Only a later exact affirmative response to the EX4 Task 5 question may permit Task 6. Until then, all four defects and all nine correction-path effects remain unapplied. The independent conclusions of the original EX2 Review—`Status: PASS`, `Architecture Review Result: PASS`, `Critical Findings: 0`, and `Important Findings: 0`—must not change.",
  ],
  [
    "Task 6 must resolve and verify every precondition before constructing any write:",
    "- Current evidence source commit: `a360613c1388b2f94668c140e9d60587c94fd827`.",
    "- EX2 closure commit: `284c2510cd1e6551b1ea99ff17ef0be0eb231473`.",
    "- EX2 closure external Git parent: `7709b48f93173db7e6f9b04ab17d830acd223cbd`.",
    "- EX2 closure changed exactly nine paths, resolved from `git diff-tree`, not from FreezeRecord or closure prose.",
    "- Corrected canonical SHA-256: `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e`.",
    "- Canonical Git blob at the current evidence source: `6cf5e36d7d23b0f6aaeb2ea391d0346d0de1aa80`.",
    "- Dashboard Git blob: `a98d32f45ac78d7de7972d2bf0ae0c2a14ff1946`; SHA-256: `cef8fed959114443f5d08d5aa18bd4f73d80a6b39c9df7961cf89ad36e570964`.",
    "- MDS Git blob: `a061b555c185bd8d2e020ae15a9ad886c6780e4d`; SHA-256: `f6991de5cf4b2c01fbac8a53ba05102dc5f50262a442f2e59d8bcc68f2418ec9`.",
    "- Original Freeze Record Git blob: `0e94663f36da9a0d0a148b26250a9e187f9ac54d`; SHA-256: `5bc20a78f54781e2eaca0ec24243cb995b777d935b403231f9045e51a36396fd`.",
    "- EX2 Freeze Record Git blob: `26e2bac8474ab6a1e527dfcf84f54335fcf9c05e`; SHA-256: `22eaaae176e7f1fa479314a783e2a5ef5c411e95604c20b365c56f4ca5ab1dff`.",
    "- Roadmap Git blob at the current evidence source: `1ca84f86810a99511b3eb783cf81a407d20258d1`; SHA-256: `8118f98c01a98f81da34f968d5e787bf0ba9bee0f31e70ed9c888a59322a9584`; Roadmap byte zero remains byte-for-byte unchanged.",
    "- The proposal source commit must still be the unique Git first-add commit described in section 10, and the future closure parent must be the unique EX4 ReviewBaseline first-add commit independently resolved from Git history.",
    "- The canonical, Dashboard, MDS, original Freeze Record, EX2 Freeze Record, EX4 plan, and EX4 ReviewBaseline are never Task 6 mutation targets.",
    "Any missing path, wrong blob, wrong SHA-256, non-unique anchor, changed baseline, absent final confirmation, wrong ReviewBaseline parent, or extra proposed path is a hard failure. The executor must abort without writing any path.",
  ],
  [
    "Path: `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md`",
    "Source Commit: `a360613c1388b2f94668c140e9d60587c94fd827`",
    "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
    "Source SHA-256: 79e76d5a04347fed63aa0e3fea5fca9d99f1690133c9b00008eca7a814a923e7",
    "Algorithm: require the current file to be byte-for-byte equal to the source Git blob and SHA-256 above. This whole-file equality is the single unique source anchor and is also a systematic scan boundary: it prevents correcting one stale sentence while leaving another post-closure contradiction. Replace the entire file with the exact target below. Then require every target metadata line and section exactly once, require the four original independent-review conclusions unchanged, and reject every residual `PENDING`, not-applied, future-unprovable, or pre-confirmation authority statement.",
    "<!-- EX2-REVIEW-TARGET:BEGIN -->",
    "<BLOCK:EX2-REVIEW-TARGET>",
    "<!-- EX2-REVIEW-TARGET:END -->",
    "Postcondition: the target file equals the block above byte-for-byte, its independent PASS/zero-finding conclusion is unchanged, its confirmation and closure metadata agree with Git history, and no stale pre-closure statement survives.",
  ],
  [
    "Path: `docs/FreezePolicy.md`",
    "Source Commit: `a360613c1388b2f94668c140e9d60587c94fd827`; Source File Git Blob: `77e5a63948bf9cf278baabdd2eacd33813f83197`; Source File SHA-256: `a2956aa7245236908291178b17e7c1d0dc17d7d98a5055cd2da785427bf9ffaf`.",
    "Unique anchor: the exact level-two heading `## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen` must occur exactly once. Its deletion range begins at that heading and ends immediately before the next level-two heading `## CSA-V1-EX3 Refreeze Governance Evidence Correction`. The source range must equal the complete exact block below.",
    "<!-- FREEZEPOLICY-DELETION-SOURCE:BEGIN -->",
    "<BLOCK:FREEZEPOLICY-DELETION-SOURCE>",
    "<!-- FREEZEPOLICY-DELETION-SOURCE:END -->",
    "Deletion Target: ABSENCE; RETROACTIVE RATIFICATION IS FORBIDDEN",
    "Algorithm: require the source file identity, unique heading, next-heading boundary, and exact source block; remove the complete exact section atomically, including the separator that belongs to the deleted block, so the prior EX2 section is followed by exactly one blank line and the existing EX3 heading. The target heading and every byte of its body must be absent. Retention, partial deletion, renaming, relocation, a substitute frozen heading, or converting the block into an authorized/ratified section fails.",
    "All FreezePolicy bytes outside this deletion range must remain byte-identical to the verified source except for the separately pre-authorized in-place updates of the existing EX3 and EX4 sections in the same final closure. Those two headings must each remain unique; no new EX3, EX4, EX2 correction-frozen, or unrelated section may be added.",
  ],
  [
    "Path: `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts`",
    "Closure Constant: `284c2510cd1e6551b1ea99ff17ef0be0eb231473`",
    "Expected Parent Constant: 7709b48f93173db7e6f9b04ab17d830acd223cbd",
    "Expected Parent Source: external Git evidence and this proposal constant; never FreezeRecord metadata or closure prose",
    "Algorithm: add a hard assertion that `git rev-parse 284c2510cd1e6551b1ea99ff17ef0be0eb231473^` equals the literal expected-parent constant `7709b48f93173db7e6f9b04ab17d830acd223cbd`. Resolve the actual parent directly from Git. The test may cross-check FreezeRecord or review metadata only after the external literal comparison succeeds; neither may initialize, derive, replace, or relax the expected value.",
    "Postcondition: the test fails for any other parent, a missing closure, multiple-parent ambiguity, a shortened SHA, a value read from closure-owned prose, or a value read from `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md`.",
  ],
  [
    "Paths: `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` and historical evidence in `docs/CHANGELOG.md`.",
    "Closure CHANGELOG Git Blob: `9ad2372d835636cbf9cb9a7c7b88bcdd7a9bbcf7`",
    "Closure CHANGELOG SHA-256: 47afb4bb177ddda93ff547600def276ad3499d2ddf7454fcf287f75f82308254",
    "Parent CHANGELOG Git Blob: `a2fe6e1d58a65134a803854f0fe8670f3c50ae1d`",
    "Parent CHANGELOG SHA-256: ead28225e09a9ed91f139bf48214985e8fd64252adbafdabdf6f0e78c7c771b9",
    "Entry Deletion Range Start Offset: 13",
    "Entry Deletion Range End-Exclusive Offset: 1109",
    "Entry Deletion Range Length: 1096",
    "Entry Deletion Range SHA-256: 112b5fde8fb5839925a6aca81de76e8bc94d2aea0b5e5b4ef0523165b2d783c9",
    "Pre-Range Prefix SHA-256: 2d68c5b88ac4872c603d66e65137074cfbf18827dfe756250942f8a213694071",
    "Post-Range Suffix SHA-256: 044856904c424454d3c66da71df02c5e394d4adc67931795ed1f01f6e28daea7",
    "The exact historical EX2 entry is:",
    "<!-- EX2-CHANGELOG-ENTRY:BEGIN -->",
    "<BLOCK:EX2-CHANGELOG-ENTRY>",
    "<!-- EX2-CHANGELOG-ENTRY:END -->",
    "Isolation algorithm:",
    "1. Read closure content only from `284c2510cd1e6551b1ea99ff17ef0be0eb231473:docs/CHANGELOG.md` and parent content only from `7709b48f93173db7e6f9b04ab17d830acd223cbd:docs/CHANGELOG.md`.",
    "2. Require both Git blobs and both SHA-256 values above.",
    "3. Require the exact heading line to occur once and to start at byte offset `13`, immediately after the exact prefix `# Changelog\\n\\n`. Locate the next level-two heading by the unique delimiter `\\n## ` after the entry heading. Define `endExclusive` as one byte after that delimiter's leading LF, so the deletion range includes the separator LF and the next heading itself remains untouched.",
    "4. Require `start = 13`, `endExclusive = 1109`, range length `1096`, exact range SHA-256 `112b5fde8fb5839925a6aca81de76e8bc94d2aea0b5e5b4ef0523165b2d783c9`, exact prefix SHA-256 `2d68c5b88ac4872c603d66e65137074cfbf18827dfe756250942f8a213694071`, and exact suffix SHA-256 `044856904c424454d3c66da71df02c5e394d4adc67931795ed1f01f6e28daea7`. Require the exact deletion-range bytes—including their two final LF bytes—to equal the marker block above.",
    "5. Compute `closure.slice(0, start) + closure.slice(endExclusive)` without normalization or trimming. Require that complete remainder to equal the parent content byte-for-byte and to have SHA-256 `ead28225e09a9ed91f139bf48214985e8fd64252adbafdabdf6f0e78c7c771b9`.",
    "6. Independently require the closure-to-parent CHANGELOG diff to be one insertion of only that exact entry; reject duplicate or wrong headings, ambiguous extraction, and any extra bytes inside or outside the entry.",
    "The current `docs/CHANGELOG.md` retains this exact EX2 historical entry. In final Task 6 it receives one exact EX4 closure entry at the top, describing the combined EX3 governance-evidence correction and EX4 authorization-chain closure, with `Implementation Authority: NONE`, the resolved EX4 ReviewBaseline parent, the proposal/review SHA-256 evidence, the unchanged canonical SHA-256, and CBP4 preservation. The entry is added once; it must not edit, duplicate, relocate, or absorb the historical EX2 entry. The EX2 isolation proof always evaluates the historical `284c` and `7709` commit contents, so the later EX4 entry cannot conceal extra EX2 closure bytes.",
    "The exact future EX4 entry bytes, inserted immediately after `# Changelog\\n\\n`, are:",
    "<!-- EX4-CHANGELOG-ENTRY:BEGIN -->",
    "<BLOCK:EX4-CHANGELOG-ENTRY>",
    "<!-- EX4-CHANGELOG-ENTRY:END -->",
    "At Task 6, the exact entry is followed by one blank line and then the unchanged historical EX2 entry. Any byte inserted into or around this entry, any second copy, any different heading, or any attempt to merge the EX2 entry into it fails.",
  ],
  [
    "The preserved EX3 correction intent is exactly the following nine paths and order. This block is a closed registry, not an illustrative list.",
    "<!-- EX3-NINE-PATHS:BEGIN -->",
    "<BLOCK:EX3-NINE-PATHS>",
    "<!-- EX3-NINE-PATHS:END -->",
    "Mechanical responsibilities, in the same order:",
    "1. Replace the EX2 LifecycleCorrectionReview whole document exactly as section 3 specifies; preserve its independent PASS and zero-finding conclusion.",
    "2. Add only the literal EX2 closure-parent binding and historical CHANGELOG isolation algorithms in sections 5 and 6, while preserving every existing EX2 invariant and later-HEAD ancestry behavior.",
    "3. Delete the exact unauthorized section and update only the existing EX3 and EX4 FreezePolicy sections in place to their confirmed, closed, non-implementation states; preserve all other bytes.",
    "4. Update only the existing EX3 and EX4 Roadmap sections in place to their confirmed, closed, non-implementation states; Roadmap byte zero remains byte-for-byte unchanged and no second section is created.",
    "5. Add one exact EX4 closure entry only, while preserving the historical EX2 entry and proving its `284c`/`7709` isolation exactly as section 6 specifies.",
    "6. Set the EX3 GovernanceEvidenceCorrectionReview confirmation metadata to `CONFIRMED`, retain `Architecture Exception: PASS`, `Critical Findings: 0`, `Important Findings: 0`, and `Implementation Authority: NONE`, bind the EX4 proposal/review evidence, and state that application occurred only in the final atomic closure.",
    "7. Extend the dedicated EX3 regression to resolve the final closure and its ReviewBaseline parent from unique Git first-add history; bind exact nine-path correction membership within the thirteen-path closure, confirmation, immutable review evidence, exact EX3 FreezeRecord content, canonical/Dashboard/Roadmap/old-FreezeRecord preservation, and `Implementation Authority: NONE`.",
    "8. Transition the existing EX3 exception from `Status: APPROVED` to `Status: APPROVED AND CLOSED`, set its final confirmation metadata to confirmed, record that its former V1–V4 authority claims remain immutable historical evidence with current effect `NONE`, and add no successor baseline or authority.",
    "9. Create the EX3 GovernanceEvidenceCorrectionFreezeRecord only in the final closure. It must record `Status: FROZEN`, `Architecture Exception: PASS`, `Implementation Authority: NONE`, confirmed final question/response evidence, the externally resolved EX4 ReviewBaseline parent, proposal and both review SHA-256 values, the exact nine-path correction registry, the containing thirteen-path closure commit, the unchanged canonical SHA-256, Dashboard/CBP4, Roadmap byte-zero, original and EX2 FreezeRecord preservation, closure of all four defects, and a unique first-add/ancestor/immutability rule. Its prose may cross-check but never define the closure parent.",
    "Omission, addition, reordering, replacement of a responsibility, or substitution of the thirteen-path list for this nine-path registry fails before writes.",
  ],
  [
    "The nine-path correction intent is not the thirteen-path final closure diff. EX4 adds four separately pre-authorized closure paths; this proposal does not create that authority.",
    "<!-- FINAL-THIRTEEN-PATHS:BEGIN -->",
    "<BLOCK:FINAL-THIRTEEN-PATHS>",
    "<!-- FINAL-THIRTEEN-PATHS:END -->",
    "The four additional paths confirm the EX4 independent review, bind the dedicated EX4 closure/history regression, close the existing EX4 exception, and create the EX4 FreezeRecord. They come solely from the already approved EX4 exception. They must occur in the same immediate-child closure commit as all nine correction paths, but they must never be counted as part of the nine-path correction intent.",
  ],
] as const;

const EXACT_EX4_CHANGELOG_ENTRY = `## CSA-V1-EX4 — EX3 Authorization Chain Remediation Atomic Closure

Status: Governance Evidence Corrected, Closed, and Refrozen

Date: 2026-07-29

Architecture Exception: PASS

Implementation Authority: NONE

Notes:

- Applied the exact nine-path EX3 governance-evidence correction and the four separately pre-authorized EX4 closure paths together in one thirteen-path atomic commit whose immediate parent is the unique EX4 ReviewBaseline first-add commit resolved from Git history.
- Corrected the EX2 Review to post-closure truth, removed rather than ratified the unauthorized FreezePolicy section, bound EX2 closure \`284c2510cd1e6551b1ea99ff17ef0be0eb231473\` to parent \`7709b48f93173db7e6f9b04ab17d830acd223cbd\`, and proved exact historical EX2 CHANGELOG-entry isolation.
- Preserved canonical SHA-256 \`1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e\`, Dashboard, MDS, Roadmap byte zero, and the original and EX2 Freeze Records unchanged.
- Closed and refroze CSA-V1-EX3 and CSA-V1-EX4 without granting fact or implementation authority; \`Growth Path AI (CBP4)\` remains the exact and only Allowed Next Step.`;

const FINAL_CHANGELOG_SHA256 =
  "015f6dde1738ac77dc2696ea210604e5bf6ffd5c3863fb0907c2e160f8997dd3";
const REVIEW_BASELINE_CHANGELOG_SHA256 =
  "47afb4bb177ddda93ff547600def276ad3499d2ddf7454fcf287f75f82308254";
const FINAL_CHANGELOG_ENTRY_RANGE_SHA256 =
  "dcd9603582865d4770b06f12d0a263249622744e1160b09bbb8d10afcf2b1c13";
const FINAL_CHANGELOG_PREFIX_SHA256 =
  "2d68c5b88ac4872c603d66e65137074cfbf18827dfe756250942f8a213694071";
const FINAL_CHANGELOG_SUFFIX_SHA256 =
  "fd53173b388f7ff1d99cf705dfeceec812718289de01636a376c9c0431009d22";

function digest(source: Buffer): string {
  return createHash("sha256").update(source).digest("hex");
}

function mutateByte(source: Buffer, index: number, value: number): Buffer {
  const result = Buffer.from(source);
  result[index] = value;
  return result;
}

function removeByte(source: Buffer, index: number): Buffer {
  return Buffer.concat([source.subarray(0, index), source.subarray(index + 1)]);
}

function insert(source: Buffer, index: number, bytes: Buffer): Buffer {
  return Buffer.concat([source.subarray(0, index), bytes, source.subarray(index)]);
}

function validateFinalChangelogIsolation(
  current: Buffer,
  reviewBaselineParent: Buffer,
): boolean {
  const heading = Buffer.from(
    "## CSA-V1-EX4 — EX3 Authorization Chain Remediation Atomic Closure",
  );
  const occurrences: number[] = [];
  for (let index = current.indexOf(heading); index >= 0; ) {
    occurrences.push(index);
    index = current.indexOf(heading, index + heading.length);
  }
  if (occurrences.length !== 1) return false;
  const start = occurrences[0]!;
  const separator = current.indexOf(
    Buffer.from("\n## "),
    start + heading.length,
  );
  if (separator < 0) return false;
  const endExclusive = separator + 1;
  const range = current.subarray(start, endExclusive);
  const prefix = current.subarray(0, start);
  const suffix = current.subarray(endExclusive);
  return (
    start === 13 &&
    endExclusive === 1143 &&
    range.length === 1130 &&
    digest(current) === FINAL_CHANGELOG_SHA256 &&
    digest(reviewBaselineParent) === REVIEW_BASELINE_CHANGELOG_SHA256 &&
    digest(range) === FINAL_CHANGELOG_ENTRY_RANGE_SHA256 &&
    digest(prefix) === FINAL_CHANGELOG_PREFIX_SHA256 &&
    digest(suffix) === FINAL_CHANGELOG_SUFFIX_SHA256 &&
    range.equals(Buffer.from(`${EXACT_EX4_CHANGELOG_ENTRY}\n\n`)) &&
    range.subarray(-2).equals(Buffer.from("\n\n")) &&
    Buffer.concat([prefix, suffix]).equals(reviewBaselineParent)
  );
}

const UNQUALIFIED_FINAL_STALE_PATTERN =
  /(Final Refreeze Confirmation remains `?PENDING`?|current EX4 chain is prospective|current prospective authority|Future Task 6|defects? (?:are|remain) (?:preserved and )?unapplied|remains? pending|No correction is applied|authorizes no correction application|Suitable only to proceed|Only the future uniquely|remain prohibited until)/i;
const HISTORICAL_QUALIFIER_PATTERN =
  /(At Task 3 review time|Before final confirmation|Historical preclosure|Historical Event|At the Event D checkpoint|At `Status: APPROVED`|historical evidence|historical rule)/i;
const FINAL_REVIEW_TEMPORAL_SCOPE =
  "Sections 1–9 are immutable Task 3 preclosure evidence. After CONFIRMED closure, their PENDING, prospective, future, and unapplied statements describe the Task 3 review-time state only and do not describe current state.";

function unqualifiedFinalStaleLines(source: string): string[] {
  return source
    .split("\n")
    .filter(
      (line) =>
        UNQUALIFIED_FINAL_STALE_PATTERN.test(line) &&
        !HISTORICAL_QUALIFIER_PATTERN.test(line),
    );
}

function finalReviewOverlayFailures(source: string, baseline: string): string[] {
  const failures: string[] = [];
  const firstSection = "## 1. Independent Reviewer Provenance and Scope";
  const baselineStart = baseline.indexOf(firstSection);
  const sourceStart = source.indexOf(firstSection);
  if (baselineStart < 0 || sourceStart < 0) return ["first-section"];
  const baselinePreamble = baseline.slice(0, baselineStart);
  const expectedPreamble = baselinePreamble.replace(
    "User Final Refreeze Confirmation: PENDING\n\n",
    [
      "User Final Refreeze Confirmation: CONFIRMED",
      "",
      "Final Confirmation Response: 确认",
      "",
      "Final Atomic Closure Parent: 7df6f77ccdd8e5bd77677d487f25595b968b616b",
      "",
      "Final Atomic Closure Evidence: docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationFreezeRecord.md",
      "",
      `Temporal Scope: ${FINAL_REVIEW_TEMPORAL_SCOPE}`,
      "",
      "",
    ].join("\n"),
  );
  if (source.slice(0, sourceStart) !== expectedPreamble)
    failures.push("metadata-overlay");
  if (!Buffer.from(source.slice(sourceStart)).equals(Buffer.from(baseline.slice(baselineStart))))
    failures.push("task3-body-bytes");
  if (source.includes("## 10.")) failures.push("section-10");
  for (const term of ["PENDING", "prospective", "future", "unapplied"]) {
    if (!FINAL_REVIEW_TEMPORAL_SCOPE.includes(term))
      failures.push(`temporal-scope:${term}`);
  }
  return failures;
}

const EXACT_FINAL_CONFIRMATION =
  "是否确认应用 CSA-V1-EX4 已独立评审的 EX3 授权链修复与九路径治理证据纠正，并一次性原子关闭和重新冻结 CSA-V1-EX3 / CSA-V1-EX4？";

const EXCEPTION_STAGE_REGISTRY = [
  ["### Task 2 — Non-authoritative proposal", [TASK2_PATHS]],
  ["### Task 3 — Independent review", [TASK3_PATHS]],
  ["### Task 4 — Mechanical ReviewBaseline", [TASK4_PATHS]],
  ["### Task 5 — Final user confirmation", [[EXACT_FINAL_CONFIRMATION]]],
  [
    "### Task 6 — Final confirmed atomic closure",
    [EX3_NINE_PATH_CORRECTION, FINAL_CLOSURE_PATHS],
  ],
] as const;

const PLAN_STAGE_REGISTRY = [
  [
    "## Task 1 — Establish prospective authorization and regression boundary",
    [TASK1_PATHS],
  ],
  ["## Task 2 — Create the non-authoritative proposal", [TASK2_PATHS]],
  ["## Task 3 — Independently review", [TASK3_PATHS]],
  ["## Task 4 — Create the mechanical ReviewBaseline", [TASK4_PATHS]],
  [
    "## Task 5 — Stop for exact final confirmation",
    [[EXACT_FINAL_CONFIRMATION]],
  ],
  [
    "## Task 6 — One final confirmed atomic closure",
    [EX3_NINE_PATH_CORRECTION, FINAL_CLOSURE_PATHS],
  ],
] as const;

const INITIAL_TASK1_REGISTRY_ANCHOR =
  "The unique Git first-add commit of this exception is historical initial EX4 checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee`. It has exact parent `65e8c8830e4fecc4b4fd76afa28f585827b97551` and exact Task 1 diff:";

const POLICY_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

Final Refreeze Confirmation: PENDING

Authorization Provenance Correction: CONFIRMED BEFORE CORRECTION

Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION

Event A: the first external \`确认\`, before any EX4 file modification, authorized EX4 creation/execution and the then-six-path initial draft.

Event B: after work stopped on discovering the necessary seventh path, the second external \`确认\`, before that path changed, prospectively added the EX2 lifecycle test to form the seven-path initial commit.

Event C: the third external \`确认\`, before any provenance-correction modification, authorizes only this one-time correction across the same seven paths.

Event D: the fourth external \`确认\`, before any review-gap modification, authorizes only these two reviewed fixes across the same seven paths.

Event A did not alone authorize the final seven paths. Events A and B together authorized historical initial checkpoint \`b8318acd47bf11cca7c2576c008f883063baa8ee\`; Event C authorized provenance-correction checkpoint \`e14d911a90719bc73c3e7244c75d89779adaf2af\`; Event D authorizes only this review-gap closure. None is final refreeze confirmation.

EX3 AuthorizationBaseline V1–V4 and commits \`5bfc4e2d3138a0274056ed935bdfbc66f8e49bed\`, \`097851150137effdb1a1f777987cf98401cbf593\`, \`3547d65c7bfc951d6b4535ec6c2abdbdbf34cfd1\`, \`1c1fc4aa49fa806e59219cd04815a201bdbaea73\`, and \`65e8c8830e4fecc4b4fd76afa28f585827b97551\` are immutable historical evidence only. Their current authorization effect is \`NONE\`; no statement inside them supplies present authority.

Historical first-add checkpoint \`b8318acd47bf11cca7c2576c008f883063baa8ee\` has exact parent \`${EX4_PARENT}\` and exact seven-path diff. Provenance-correction checkpoint \`e14d911a90719bc73c3e7244c75d89779adaf2af\` has exact parent \`b8318acd47bf11cca7c2576c008f883063baa8ee\` and the same seven-path diff. Both are historical. The current prospective authority checkpoint is the unique first commit after \`e14d911a90719bc73c3e7244c75d89779adaf2af\` that introduces the exact review-gap marker in the EX4 exception, has \`e14d911a90719bc73c3e7244c75d89779adaf2af\` as parent, and changes those same seven paths. Event D authorizes it; markers, text, tests, and commits do not authorize themselves.

After the one-time review-gap closure checkpoint and before one final confirmed atomic closure, the complete EX4 exception and plan and this complete EX4 section are immutable. Proposal, independent review, and mechanical ReviewBaseline stages may change only their pre-authorized stage paths and the dedicated EX4 test. This closure opens no V2, V3, V4, V5, replacement baseline, second correction, or self-expanding authorization record. A new defect requires stopping for new user authorization.

EX4 preserves the four EX3 governance-evidence defects and the exact nine-path correction intent. It authorizes no correction application before the exact final confirmation. The canonical architecture, Dashboard, MDS, original Freeze Record, and EX2 Freeze Record remain unchanged; the Roadmap byte-zero marker remains immutable; \`Growth Path AI (CBP4)\` remains the only Allowed Next Step; Implementation Authority remains \`NONE\`.

This is the only EX4 FreezePolicy section. It may change only in the final confirmed atomic closure; no second EX4 frozen section may be added.`;

const ROADMAP_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

Final Refreeze Confirmation: PENDING

Authorization Provenance Correction: CONFIRMED BEFORE CORRECTION

Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION

Event A: the first external \`确认\`, before any EX4 file modification, authorized EX4 creation/execution and the then-six-path initial draft.

Event B: after work stopped on discovering the necessary seventh path, the second external \`确认\`, before that path changed, prospectively added the EX2 lifecycle test to form the seven-path initial commit.

Event C: the third external \`确认\`, before any provenance-correction modification, authorizes only this one-time correction across the same seven paths.

Event D: the fourth external \`确认\`, before any review-gap modification, authorizes only these two reviewed fixes across the same seven paths.

Event A did not alone authorize the final seven paths. Events A and B together authorized historical initial checkpoint \`b8318acd47bf11cca7c2576c008f883063baa8ee\`; Event C authorized provenance-correction checkpoint \`e14d911a90719bc73c3e7244c75d89779adaf2af\`; Event D authorizes only this review-gap closure. None is final refreeze confirmation.

\`CSA-V1-EX4\` prospectively replaces every current-authority claim made by EX3 AuthorizationBaseline V1–V4. Those records and their commits, including \`65e8c8830e4fecc4b4fd76afa28f585827b97551\`, remain immutable historical evidence with current authorization effect \`NONE\`.

Historical first-add checkpoint \`b8318acd47bf11cca7c2576c008f883063baa8ee\` and provenance-correction checkpoint \`e14d911a90719bc73c3e7244c75d89779adaf2af\` retain their exact parent/diff evidence but are not final current bytes. The current prospective authority checkpoint is the unique first commit after \`e14d911a90719bc73c3e7244c75d89779adaf2af\` that introduces the exact review-gap marker in the EX4 exception, has \`e14d911a90719bc73c3e7244c75d89779adaf2af\` as parent, and changes the same seven paths. Event D authorizes it; markers/prose/tests/commits do not self-authorize.

The complete EX4 exception, plan, and this section are immutable after the one-time review-gap closure checkpoint until one final confirmed atomic closure. The only preconfirmation stages are the exact proposal, independent review, and mechanical ReviewBaseline commits registered in the exception. Any new authorization defect stops work and requires new user authorization. This closure opens no V2/V3/V4/V5, successor baseline, or second correction.

The four EX3 defects and exact nine-path correction intent remain pending. No correction is applied in Task 1. The canonical architecture, Dashboard, MDS, original Freeze Record, and EX2 Freeze Record remain unchanged. The Roadmap byte-zero marker remains exactly unchanged, \`Growth Path AI (CBP4)\` remains the exact and only Allowed Next Step, and Implementation Authority remains \`NONE\`.

This is the only EX4 Roadmap section. It may change only in the final confirmed atomic closure; no second EX4 frozen section may be added.`;

function read(path: string): string {
  return readFileSync(path, "utf8");
}

function git(...args: string[]): string {
  return execFileSync("git", args, { encoding: "utf8" }).trim();
}

function commitFile(commit: string, path: string): string {
  return execFileSync("git", ["show", `${commit}:${path}`], {
    encoding: "utf8",
  });
}

function commitBuffer(commit: string, path: string): Buffer {
  return execFileSync("git", ["show", `${commit}:${path}`]);
}

function firstAdds(path: string): string[] {
  const output = git("log", "--diff-filter=A", "--format=%H", "--", path);
  return output ? output.split("\n") : [];
}

function changedPaths(parent: string, commit: string): string[] {
  const output = git(
    "diff-tree",
    "--no-commit-id",
    "--name-only",
    "-r",
    parent,
    commit,
  );
  return output ? output.split("\n").sort() : [];
}

function worktreePaths(): string[] {
  const output = execFileSync(
    "git",
    ["status", "--porcelain=v1", "--untracked-files=all"],
    { encoding: "utf8" },
  ).trimEnd();
  return output
    ? output
        .split("\n")
        .map((line) => line.slice(3))
        .sort()
    : [];
}

function section(source: string, heading: string): string {
  const start = source.indexOf(`${heading}\n`);
  if (start < 0) return "";
  const bodyStart = start + heading.length + 1;
  const next = source.indexOf("\n## ", bodyStart);
  return source.slice(bodyStart, next < 0 ? source.length : next).trim();
}

function removeSection(source: string, heading: string): string {
  const start = source.indexOf(`\n${heading}\n`);
  if (start < 0) return source;
  const next = source.indexOf("\n## ", start + heading.length + 2);
  return next < 0
    ? source.slice(0, start)
    : source.slice(0, start) + source.slice(next);
}

function sha256(source: string): string {
  return createHash("sha256").update(source).digest("hex");
}

function exactBlock(source: string, label: string): string {
  const marker = `<!-- ${label}:BEGIN -->\n`;
  const endMarker = `\n<!-- ${label}:END -->`;
  const start = source.indexOf(marker);
  if (start < 0 || source.indexOf(marker, start + marker.length) >= 0)
    return "";
  const end = source.indexOf(endMarker, start + marker.length);
  if (end < 0 || source.indexOf(endMarker, end + endMarker.length) >= 0)
    return "";
  return source.slice(start + marker.length, end);
}

const REVIEW_SOURCE_AT_TASK2_PARENT = commitFile(
  TASK2_PARENT,
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
);
const REVIEW_SOURCE_BLOB_AT_TASK2_PARENT = git(
  "rev-parse",
  `${TASK2_PARENT}:docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md`,
);
const POLICY_AT_TASK2_PARENT = commitFile(TASK2_PARENT, POLICY_PATH);
const CHANGELOG_AT_EX2_CLOSURE = commitFile(EX2_CLOSURE, "docs/CHANGELOG.md");
const CHANGELOG_AT_EX2_PARENT = commitFile(
  EX2_CLOSURE_PARENT,
  "docs/CHANGELOG.md",
);

function immutableProposalIdentityMatches(source: string): boolean {
  return sha256(source) === REVISED_PROPOSAL_SHA256;
}

function validateHistoricalChangelogIsolation(
  closure: Buffer,
  parent: Buffer,
): boolean {
  const digest = (value: Buffer) =>
    createHash("sha256").update(value).digest("hex");
  const heading = Buffer.from(
    "## Conceptual System Architecture v1.0 - Lifecycle Consistency Correction Freeze",
  );
  const nextHeadingDelimiter = Buffer.from("\n## ");
  const count = (source: Buffer, needle: Buffer) => {
    let result = 0;
    let cursor = 0;
    while (cursor <= source.length - needle.length) {
      const index = source.indexOf(needle, cursor);
      if (index < 0) break;
      result += 1;
      cursor = index + needle.length;
    }
    return result;
  };
  const start = closure.indexOf(heading);
  const separator = closure.indexOf(
    nextHeadingDelimiter,
    start + heading.length,
  );
  const endExclusive = separator + 1;
  if (start < 0 || separator < 0) return false;
  const range = closure.subarray(start, endExclusive);
  const prefix = closure.subarray(0, start);
  const suffix = closure.subarray(endExclusive);
  const remainder = Buffer.concat([prefix, suffix]);
  return (
    digest(closure) ===
      "47afb4bb177ddda93ff547600def276ad3499d2ddf7454fcf287f75f82308254" &&
    digest(parent) ===
      "ead28225e09a9ed91f139bf48214985e8fd64252adbafdabdf6f0e78c7c771b9" &&
    count(closure, heading) === 1 &&
    start === 13 &&
    separator === 1108 &&
    endExclusive === 1109 &&
    range.length === 1096 &&
    digest(range) ===
      "112b5fde8fb5839925a6aca81de76e8bc94d2aea0b5e5b4ef0523165b2d783c9" &&
    digest(prefix) ===
      "2d68c5b88ac4872c603d66e65137074cfbf18827dfe756250942f8a213694071" &&
    digest(suffix) ===
      "044856904c424454d3c66da71df02c5e394d4adc67931795ed1f01f6e28daea7" &&
    range.at(-2) === 0x0a &&
    range.at(-1) === 0x0a &&
    !range.includes(0x0d) &&
    remainder.equals(parent)
  );
}

type SemanticProposalFailure =
  | "preamble"
  | "headings"
  | "review-source"
  | "review-target"
  | "canonical-boundary"
  | "policy-deletion"
  | "parent-binding"
  | "changelog-isolation"
  | "authority-boundary"
  | "nine-paths"
  | "nine-responsibilities"
  | "thirteen-boundary"
  | "preservation-atomicity";

function semanticProposalFailures(source: string): SemanticProposalFailure[] {
  const failures = new Set<SemanticProposalFailure>();
  const add = (condition: boolean, failure: SemanticProposalFailure) => {
    if (!condition) failures.add(failure);
  };
  const blockLabels = [
    "EX2-REVIEW-TARGET",
    "FREEZEPOLICY-DELETION-SOURCE",
    "EX2-CHANGELOG-ENTRY",
    "EX4-CHANGELOG-ENTRY",
    "EX3-NINE-PATHS",
    "FINAL-THIRTEEN-PATHS",
  ] as const;
  const blocks = Object.fromEntries(
    blockLabels.map((label) => [label, exactBlock(source, label)]),
  ) as Record<(typeof blockLabels)[number], string>;
  const blockMarkerIsUnique = (label: (typeof blockLabels)[number]) =>
    source.split(`<!-- ${label}:BEGIN -->`).length === 2 &&
    source.split(`<!-- ${label}:END -->`).length === 2 &&
    blocks[label] !== "";
  const proposalSection = (heading: string) => {
    const index = PROPOSAL_HEADINGS.indexOf(
      heading as (typeof PROPOSAL_HEADINGS)[number],
    );
    const start = source.indexOf(`${heading}\n`);
    if (index < 0 || start < 0) return "";
    const bodyStart = start + heading.length + 1;
    const nextHeading = PROPOSAL_HEADINGS[index + 1];
    const end = nextHeading
      ? source.indexOf(`\n${nextHeading}`, bodyStart)
      : source.length;
    return source.slice(bodyStart, end < 0 ? source.length : end).trim();
  };
  const exactlyOnce = (haystack: string, needle: string) =>
    haystack.split(needle).length === 2;
  const exactLineOnce = (haystack: string, line: string) =>
    haystack.split("\n").filter((candidate) => candidate === line).length === 1;
  const registryNonemptyLines = (sectionBody: string) => {
    let normalized = sectionBody;
    for (const label of blockLabels) {
      const begin = `<!-- ${label}:BEGIN -->`;
      const end = `<!-- ${label}:END -->`;
      const beginIndex = normalized.indexOf(begin);
      const endIndex = normalized.indexOf(
        `\n${end}`,
        beginIndex + begin.length,
      );
      if (beginIndex >= 0 && endIndex >= 0) {
        normalized =
          normalized.slice(0, beginIndex + begin.length) +
          `\n<BLOCK:${label}>` +
          normalized.slice(endIndex);
      }
    }
    return normalized.split("\n").filter(Boolean);
  };

  const sectionRegistryFailures: readonly SemanticProposalFailure[] = [
    "canonical-boundary",
    "preservation-atomicity",
    "review-source",
    "policy-deletion",
    "parent-binding",
    "changelog-isolation",
    "nine-responsibilities",
    "thirteen-boundary",
  ];
  for (const [
    index,
    expectedLines,
  ] of EXACT_SECTION_REGISTRY_NONEMPTY_LINES.entries()) {
    add(
      JSON.stringify(
        registryNonemptyLines(proposalSection(PROPOSAL_HEADINGS[index]!)),
      ) === JSON.stringify(expectedLines),
      sectionRegistryFailures[index]!,
    );
  }

  const firstSection = source.indexOf("\n## ");
  add(
    firstSection >= 0 &&
      source.slice(0, firstSection).trim() === PROPOSAL_PREAMBLE,
    "preamble",
  );

  const headingSource = blockLabels.reduce(
    (result, label) => result.replace(blocks[label], ""),
    source,
  );
  const headings = [...headingSource.matchAll(/^## .+$/gm)].map(
    (match) => match[0],
  );
  add(
    blockLabels.every(blockMarkerIsUnique) &&
      JSON.stringify(headings) === JSON.stringify(PROPOSAL_HEADINGS),
    "headings",
  );

  const reviewSourceFields = [
    `Source Commit: \`${TASK2_PARENT}\``,
    "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
    "Source SHA-256: 79e76d5a04347fed63aa0e3fea5fca9d99f1690133c9b00008eca7a814a923e7",
    "This whole-file equality is the single unique source anchor and is also a systematic scan boundary",
    "Replace the entire file with the exact target below.",
  ];
  const defectA = proposalSection(PROPOSAL_HEADINGS[2]);
  add(
    reviewSourceFields.every((field) => exactlyOnce(defectA, field)) &&
      defectA.split("\n").length === 109 &&
      exactLineOnce(
        defectA,
        "Path: `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md`",
      ) &&
      exactLineOnce(defectA, `Source Commit: \`${TASK2_PARENT}\``) &&
      exactLineOnce(
        defectA,
        "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
      ) &&
      exactLineOnce(
        defectA,
        "Source SHA-256: 79e76d5a04347fed63aa0e3fea5fca9d99f1690133c9b00008eca7a814a923e7",
      ),
    "review-source",
  );

  const reviewTarget = blocks["EX2-REVIEW-TARGET"];
  const exactReviewMetadata = [
    "Status: PASS",
    "Architecture Review Result: PASS",
    "Critical Findings: 0",
    "Important Findings: 0",
    "Implementation Authority: NONE",
    "User Correction Freeze Confirmation: CONFIRMED",
    "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
    `EX2 Closure Commit: ${EX2_CLOSURE}`,
    `EX2 Closure Parent: ${EX2_CLOSURE_PARENT}`,
    `Corrected Canonical SHA-256: ${CANONICAL_SHA256}`,
    "Dashboard Allowed Next Step: Growth Path AI (CBP4)",
  ];
  const reviewHeadings = [...reviewTarget.matchAll(/^## .+$/gm)].map(
    (match) => match[0],
  );
  const coverage = [...reviewTarget.matchAll(/^\d+\. (.+)$/gm)].map(
    (match) => match[1],
  );
  const reviewBullets = [...reviewTarget.matchAll(/^- (.+)$/gm)].map(
    (match) => match[1],
  );
  const staleReviewSemantics =
    /(PENDING|has not been applied|remain unprovable|can be proven only after|NONE BEFORE RENEWED CONFIRMATION|awaits application|awaiting application|review awaits|pending application)/i;
  add(
    blockMarkerIsUnique("EX2-REVIEW-TARGET") &&
      JSON.stringify(reviewTarget.split("\n")) ===
        JSON.stringify(EXACT_REVIEW_TARGET_LINES) &&
      exactReviewMetadata.every((field) =>
        exactLineOnce(reviewTarget, field),
      ) &&
      JSON.stringify(reviewHeadings) ===
        JSON.stringify([
          "## 1. Review Scope and Authority Boundary",
          "## 2. Review Coverage",
          "## 3. Findings",
          "## 4. Evidence",
          "## 5. Residual Risks",
          "## 6. Review Decision",
        ]) &&
      coverage.length === 12 &&
      coverage[0]?.startsWith("Lifecycle accuracy and final-state truth") &&
      coverage[9]?.startsWith("Section 26 is final-state accurate") &&
      reviewBullets.length === 10 &&
      reviewBullets.includes("Critical Findings: 0") &&
      reviewBullets.includes("Important Findings: 0") &&
      reviewBullets.includes("Minor Findings: 0") &&
      reviewTarget.includes(
        "The original independent decision is preserved exactly as a historical review conclusion.",
      ) &&
      reviewTarget.includes(
        "The user subsequently confirmed the correction, and the exact atomic closure applied it.",
      ) &&
      !staleReviewSemantics.test(reviewTarget),
    "review-target",
  );

  add(
    reviewTarget.includes(
      "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
    ) &&
      reviewTarget.includes(
        `Corrected Canonical SHA-256: ${CANONICAL_SHA256}`,
      ) &&
      reviewTarget.includes("Implementation Authority: NONE") &&
      proposalSection(PROPOSAL_HEADINGS[0]).split("\n").length === 5 &&
      proposalSection(PROPOSAL_HEADINGS[0]).includes(
        "This proposal is a machine-applicable specification for the future `CSA-V1-EX4` Task 6 confirmed atomic closure.",
      ) &&
      proposalSection(PROPOSAL_HEADINGS[0]).includes(
        "The proposal itself is evidence only.",
      ) &&
      proposalSection(PROPOSAL_HEADINGS[0]).includes(
        "The independent conclusions of the original EX2 Review—`Status: PASS`, `Architecture Review Result: PASS`, `Critical Findings: 0`, and `Important Findings: 0`—must not change.",
      ) &&
      !reviewTarget.includes("CAN MODIFY ARCHITECTURE"),
    "canonical-boundary",
  );

  const policyDeletion = blocks["FREEZEPOLICY-DELETION-SOURCE"];
  const baselinePolicy = POLICY_AT_TASK2_PARENT;
  const policyHeading =
    "## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen";
  const policyStart = baselinePolicy.indexOf(policyHeading);
  const policyEnd = baselinePolicy.indexOf(
    "\n## CSA-V1-EX3 Refreeze Governance Evidence Correction",
    policyStart,
  );
  add(
    blockMarkerIsUnique("FREEZEPOLICY-DELETION-SOURCE") &&
      policyStart >= 0 &&
      policyEnd >= 0 &&
      policyDeletion === baselinePolicy.slice(policyStart, policyEnd) &&
      policyDeletion.split("\n").length === 34 &&
      policyDeletion.split("\n").filter(Boolean).length === 20 &&
      proposalSection(PROPOSAL_HEADINGS[3]).split("\n").length === 48 &&
      source.split(policyHeading).length === 3 &&
      exactLineOnce(
        proposalSection(PROPOSAL_HEADINGS[3]),
        "Deletion Target: ABSENCE; RETROACTIVE RATIFICATION IS FORBIDDEN",
      ) &&
      source.includes(
        "Deletion Target: ABSENCE; RETROACTIVE RATIFICATION IS FORBIDDEN",
      ) &&
      source.includes("remove the complete exact section atomically") &&
      source.includes(
        "Retention, partial deletion, renaming, relocation, a substitute frozen heading, or converting the block into an authorized/ratified section fails.",
      ),
    "policy-deletion",
  );

  add(
    proposalSection(PROPOSAL_HEADINGS[4]).split("\n").length === 11 &&
      proposalSection(PROPOSAL_HEADINGS[4]).split("\n").filter(Boolean)
        .length === 6 &&
      source.split(`Closure Constant: \`${EX2_CLOSURE}\``).length === 2 &&
      source.split(`Expected Parent Constant: ${EX2_CLOSURE_PARENT}`).length ===
        2 &&
      source.split(
        "Expected Parent Source: external Git evidence and this proposal constant; never FreezeRecord metadata or closure prose",
      ).length === 2 &&
      proposalSection(PROPOSAL_HEADINGS[4]).includes(
        "Resolve the actual parent directly from Git.",
      ) &&
      proposalSection(PROPOSAL_HEADINGS[4]).includes(
        "The test may cross-check FreezeRecord or review metadata only after the external literal comparison succeeds",
      ),
    "parent-binding",
  );

  const closureChangelog = CHANGELOG_AT_EX2_CLOSURE;
  const parentChangelog = CHANGELOG_AT_EX2_PARENT;
  const ex2Entry = blocks["EX2-CHANGELOG-ENTRY"];
  const ex2Heading =
    "## Conceptual System Architecture v1.0 - Lifecycle Consistency Correction Freeze";
  const entryStart = closureChangelog.indexOf(ex2Heading);
  const entryEnd = closureChangelog.indexOf(
    "\n## ",
    entryStart + ex2Heading.length,
  );
  const extractedEntry = closureChangelog.slice(entryStart, entryEnd + 1);
  const changelogSection = proposalSection(PROPOSAL_HEADINGS[5]);
  const isolationSteps = [...changelogSection.matchAll(/^\d+\. (.+)$/gm)].map(
    (match) => match[1],
  );
  const changelogRegistryLines = [
    "Closure CHANGELOG Git Blob: `9ad2372d835636cbf9cb9a7c7b88bcdd7a9bbcf7`",
    "Closure CHANGELOG SHA-256: 47afb4bb177ddda93ff547600def276ad3499d2ddf7454fcf287f75f82308254",
    "Parent CHANGELOG Git Blob: `a2fe6e1d58a65134a803854f0fe8670f3c50ae1d`",
    "Parent CHANGELOG SHA-256: ead28225e09a9ed91f139bf48214985e8fd64252adbafdabdf6f0e78c7c771b9",
    "Entry Deletion Range Start Offset: 13",
    "Entry Deletion Range End-Exclusive Offset: 1109",
    "Entry Deletion Range Length: 1096",
    "Entry Deletion Range SHA-256: 112b5fde8fb5839925a6aca81de76e8bc94d2aea0b5e5b4ef0523165b2d783c9",
    "Pre-Range Prefix SHA-256: 2d68c5b88ac4872c603d66e65137074cfbf18827dfe756250942f8a213694071",
    "Post-Range Suffix SHA-256: 044856904c424454d3c66da71df02c5e394d4adc67931795ed1f01f6e28daea7",
  ];
  add(
    blockMarkerIsUnique("EX2-CHANGELOG-ENTRY") &&
      blockMarkerIsUnique("EX4-CHANGELOG-ENTRY") &&
      changelogSection.split("\n").length === 76 &&
      changelogSection.split("\n").filter(Boolean).length === 45 &&
      changelogRegistryLines.every((line) =>
        exactLineOnce(changelogSection, line),
      ) &&
      ex2Entry === extractedEntry &&
      ex2Entry.split("\n").length === 16 &&
      ex2Entry.split("\n").filter(Boolean).length === 9 &&
      blocks["EX4-CHANGELOG-ENTRY"] === EXACT_EX4_CHANGELOG_ENTRY &&
      blocks["EX4-CHANGELOG-ENTRY"].split("\n").length === 16 &&
      blocks["EX4-CHANGELOG-ENTRY"].split("\n").filter(Boolean).length === 10 &&
      entryStart === 13 &&
      entryEnd + 1 === 1109 &&
      Buffer.byteLength(ex2Entry) === 1096 &&
      closureChangelog.slice(0, entryStart) +
        closureChangelog.slice(entryEnd + 1) ===
        parentChangelog &&
      source.includes("Entry Deletion Range Start Offset: 13") &&
      source.includes("Entry Deletion Range End-Exclusive Offset: 1109") &&
      source.includes("Entry Deletion Range Length: 1096") &&
      source.includes(
        "Entry Deletion Range SHA-256: 112b5fde8fb5839925a6aca81de76e8bc94d2aea0b5e5b4ef0523165b2d783c9",
      ) &&
      source.includes(
        "Compute `closure.slice(0, start) + closure.slice(endExclusive)` without normalization or trimming.",
      ) &&
      isolationSteps.length === 6 &&
      isolationSteps[0]?.startsWith("Read closure content only from") &&
      isolationSteps[1] ===
        "Require both Git blobs and both SHA-256 values above." &&
      isolationSteps[2]?.startsWith(
        "Require the exact heading line to occur once",
      ) &&
      isolationSteps[3]?.startsWith(
        "Require `start = 13`, `endExclusive = 1109`",
      ) &&
      isolationSteps[4]?.startsWith(
        "Compute `closure.slice(0, start) + closure.slice(endExclusive)`",
      ) &&
      isolationSteps[5]?.startsWith(
        "Independently require the closure-to-parent CHANGELOG diff",
      ) &&
      source.split(
        "## CSA-V1-EX4 — EX3 Authorization Chain Remediation Atomic Closure",
      ).length === 2 &&
      source.includes(
        "reject duplicate or wrong headings, ambiguous extraction, and any extra bytes inside or outside the entry",
      ),
    "changelog-isolation",
  );

  add(
    source.includes("Implementation Authority: NONE") &&
      !hasForbiddenAuthority(source) &&
      source.includes(
        "`Growth Path AI (CBP4)` remains the exact and only Dashboard Allowed Next Step",
      ) &&
      !source.includes("M7 becomes the Dashboard Allowed Next Step") &&
      !source.includes("apply any current correction target immediately"),
    "authority-boundary",
  );

  const nine = blocks["EX3-NINE-PATHS"].split("\n").filter(Boolean);
  add(
    blockMarkerIsUnique("EX3-NINE-PATHS") &&
      JSON.stringify(nine) === JSON.stringify(EX3_NINE_PATH_CORRECTION),
    "nine-paths",
  );
  const responsibilities = [
    ...proposalSection(PROPOSAL_HEADINGS[6]).matchAll(/^\d+\. (.+)$/gm),
  ].map((match) => match[1]);
  const exactResponsibilities = [
    "Replace the EX2 LifecycleCorrectionReview whole document exactly as section 3 specifies; preserve its independent PASS and zero-finding conclusion.",
    "Add only the literal EX2 closure-parent binding and historical CHANGELOG isolation algorithms in sections 5 and 6, while preserving every existing EX2 invariant and later-HEAD ancestry behavior.",
    "Delete the exact unauthorized section and update only the existing EX3 and EX4 FreezePolicy sections in place to their confirmed, closed, non-implementation states; preserve all other bytes.",
    "Update only the existing EX3 and EX4 Roadmap sections in place to their confirmed, closed, non-implementation states; Roadmap byte zero remains byte-for-byte unchanged and no second section is created.",
    "Add one exact EX4 closure entry only, while preserving the historical EX2 entry and proving its `284c`/`7709` isolation exactly as section 6 specifies.",
    "Set the EX3 GovernanceEvidenceCorrectionReview confirmation metadata to `CONFIRMED`, retain `Architecture Exception: PASS`, `Critical Findings: 0`, `Important Findings: 0`, and `Implementation Authority: NONE`, bind the EX4 proposal/review evidence, and state that application occurred only in the final atomic closure.",
    "Extend the dedicated EX3 regression to resolve the final closure and its ReviewBaseline parent from unique Git first-add history; bind exact nine-path correction membership within the thirteen-path closure, confirmation, immutable review evidence, exact EX3 FreezeRecord content, canonical/Dashboard/Roadmap/old-FreezeRecord preservation, and `Implementation Authority: NONE`.",
    "Transition the existing EX3 exception from `Status: APPROVED` to `Status: APPROVED AND CLOSED`, set its final confirmation metadata to confirmed, record that its former V1–V4 authority claims remain immutable historical evidence with current effect `NONE`, and add no successor baseline or authority.",
    "Create the EX3 GovernanceEvidenceCorrectionFreezeRecord only in the final closure. It must record `Status: FROZEN`, `Architecture Exception: PASS`, `Implementation Authority: NONE`, confirmed final question/response evidence, the externally resolved EX4 ReviewBaseline parent, proposal and both review SHA-256 values, the exact nine-path correction registry, the containing thirteen-path closure commit, the unchanged canonical SHA-256, Dashboard/CBP4, Roadmap byte-zero, original and EX2 FreezeRecord preservation, closure of all four defects, and a unique first-add/ancestor/immutability rule. Its prose may cross-check but never define the closure parent.",
  ];
  add(
    proposalSection(PROPOSAL_HEADINGS[6]).split("\n").length === 27 &&
      JSON.stringify(responsibilities) ===
        JSON.stringify(exactResponsibilities),
    "nine-responsibilities",
  );

  const thirteen = blocks["FINAL-THIRTEEN-PATHS"].split("\n").filter(Boolean);
  add(
    blockMarkerIsUnique("FINAL-THIRTEEN-PATHS") &&
      JSON.stringify(thirteen) === JSON.stringify(FINAL_CLOSURE_PATHS) &&
      proposalSection(PROPOSAL_HEADINGS[7]).split("\n").length === 19 &&
      source.includes(
        "The nine-path correction intent is not the thirteen-path final closure diff",
      ) &&
      proposalSection(PROPOSAL_HEADINGS[7]).includes(
        "The four additional paths confirm the EX4 independent review, bind the dedicated EX4 closure/history regression, close the existing EX4 exception, and create the EX4 FreezeRecord.",
      ) &&
      new Set(thirteen).size === 13,
    "thirteen-boundary",
  );

  const preconditions = proposalSection(PROPOSAL_HEADINGS[1]);
  const atomicitySection = proposalSection(PROPOSAL_HEADINGS[8]);
  const evidenceSection = proposalSection(PROPOSAL_HEADINGS[9]);
  const exactPreconditionLines = [
    `- Current evidence source commit: \`${TASK2_PARENT}\`.`,
    `- EX2 closure commit: \`${EX2_CLOSURE}\`.`,
    `- EX2 closure external Git parent: \`${EX2_CLOSURE_PARENT}\`.`,
    "- EX2 closure changed exactly nine paths, resolved from `git diff-tree`, not from FreezeRecord or closure prose.",
    `- Corrected canonical SHA-256: \`${CANONICAL_SHA256}\`.`,
    "- Canonical Git blob at the current evidence source: `6cf5e36d7d23b0f6aaeb2ea391d0346d0de1aa80`.",
    "- Dashboard Git blob: `a98d32f45ac78d7de7972d2bf0ae0c2a14ff1946`; SHA-256: `cef8fed959114443f5d08d5aa18bd4f73d80a6b39c9df7961cf89ad36e570964`.",
    "- MDS Git blob: `a061b555c185bd8d2e020ae15a9ad886c6780e4d`; SHA-256: `f6991de5cf4b2c01fbac8a53ba05102dc5f50262a442f2e59d8bcc68f2418ec9`.",
    "- Original Freeze Record Git blob: `0e94663f36da9a0d0a148b26250a9e187f9ac54d`; SHA-256: `5bc20a78f54781e2eaca0ec24243cb995b777d935b403231f9045e51a36396fd`.",
    "- EX2 Freeze Record Git blob: `26e2bac8474ab6a1e527dfcf84f54335fcf9c05e`; SHA-256: `22eaaae176e7f1fa479314a783e2a5ef5c411e95604c20b365c56f4ca5ab1dff`.",
    "- Roadmap Git blob at the current evidence source: `1ca84f86810a99511b3eb783cf81a407d20258d1`; SHA-256: `8118f98c01a98f81da34f968d5e787bf0ba9bee0f31e70ed9c888a59322a9584`; Roadmap byte zero remains byte-for-byte unchanged.",
    "- The proposal source commit must still be the unique Git first-add commit described in section 10, and the future closure parent must be the unique EX4 ReviewBaseline first-add commit independently resolved from Git history.",
    "- The canonical, Dashboard, MDS, original Freeze Record, EX2 Freeze Record, EX4 plan, and EX4 ReviewBaseline are never Task 6 mutation targets.",
  ];
  add(
    preconditions.split("\n").length === 17 &&
      preconditions.match(/^- /gm)?.length === 13 &&
      exactPreconditionLines.every((line) =>
        exactLineOnce(preconditions, line),
      ) &&
      JSON.stringify(atomicitySection.split("\n")) ===
        JSON.stringify(EXACT_SECTION_9_LINES) &&
      JSON.stringify(evidenceSection.split("\n")) ===
        JSON.stringify(EXACT_SECTION_10_LINES) &&
      source.includes("Roadmap byte zero remains byte-for-byte unchanged") &&
      source.includes("abort without writing any path") &&
      source.includes(
        "No placeholder, inferred source, fuzzy match, partial application, follow-up commit, or silent repair is permitted",
      ) &&
      source.includes("unique Git first-add commit") &&
      source.includes(PROPOSAL_REVISION_MARKER) &&
      source.includes(HISTORICAL_PROPOSAL_CHECKPOINT) &&
      source.includes(HISTORICAL_PROPOSAL_SHA256),
    "preservation-atomicity",
  );

  return [...failures];
}

function semanticProposalMatches(source: string): boolean {
  return semanticProposalFailures(source).length === 0;
}

function textBlocksAfter(
  source: string,
  heading: string,
): string[][] | undefined {
  const headingStart = source.indexOf(`${heading}\n`);
  if (headingStart < 0) return undefined;
  const remainder = source.slice(headingStart + heading.length + 1);
  const nextTaskHeading = remainder.search(/\n#{2,3} Task \d+ — /);
  const taskBody = remainder.slice(
    0,
    nextTaskHeading < 0 ? remainder.length : nextTaskHeading,
  );
  const blocks = [...taskBody.matchAll(/```text\n([\s\S]*?)\n```/g)];
  return blocks.map((block) => block[1]!.split("\n").filter(Boolean));
}

function allPathBlocks(source: string): string[][] {
  return [...source.matchAll(/```text\n([\s\S]*?)\n```/g)]
    .map((match) => match[1]!.split("\n").filter(Boolean))
    .filter(
      (block) =>
        block.length > 0 &&
        block.every(
          (line) => line.startsWith("docs/") || line.startsWith("tests/"),
        ),
    );
}

function exactInitialTask1RegistryMatches(source: string): boolean {
  if (source.split(INITIAL_TASK1_REGISTRY_ANCHOR).length !== 2) return false;
  const anchorStart = source.indexOf(INITIAL_TASK1_REGISTRY_ANCHOR);
  const firstTask = source.indexOf("\n### Task ", anchorStart);
  if (firstTask < 0) return false;
  const beforeFirstTask = source.slice(anchorStart, firstTask);
  const pathBlocks = allPathBlocks(beforeFirstTask);
  return (
    pathBlocks.length === 1 &&
    pathBlocks[0]!.join("\n") === TASK1_PATHS.join("\n")
  );
}

function exactStageRegistryMatches(
  source: string,
  registry: readonly (readonly [string, readonly (readonly string[])[]])[],
  headingPattern: RegExp,
): boolean {
  const headings = source
    .split("\n")
    .filter((line) => headingPattern.test(line));
  if (headings.join("\n") !== registry.map(([heading]) => heading).join("\n")) {
    return false;
  }
  return registry.every(([heading, expectedBlocks]) => {
    const actualBlocks = textBlocksAfter(source, heading);
    return (
      actualBlocks !== undefined &&
      actualBlocks.length === expectedBlocks.length &&
      actualBlocks.every(
        (actual, index) =>
          actual.join("\n") === expectedBlocks[index]!.join("\n"),
      )
    );
  });
}

function correctionCommits(): string[] {
  const output = execFileSync(
    "git",
    [
      "log",
      "--reverse",
      "--format=%H",
      `-S${CORRECTED_AUTHORITY_MARKER}`,
      `${INITIAL_EX4_CHECKPOINT}..HEAD`,
      "--",
      EX4_EXCEPTION,
    ],
    { encoding: "utf8" },
  ).trim();
  return output ? output.split("\n") : [];
}

function reviewGapCommits(): string[] {
  const output = execFileSync(
    "git",
    [
      "log",
      "--reverse",
      "--format=%H",
      `-S${REVIEW_GAP_MARKER}`,
      `${PROVENANCE_CORRECTION_CHECKPOINT}..HEAD`,
      "--",
      EX4_EXCEPTION,
    ],
    { encoding: "utf8" },
  ).trim();
  return output ? output.split("\n") : [];
}

function proposalRevisionCommits(): string[] {
  const output = execFileSync(
    "git",
    [
      "log",
      "--reverse",
      "--format=%H",
      `-S${PROPOSAL_REVISION_MARKER}`,
      `${HISTORICAL_PROPOSAL_CHECKPOINT}..HEAD`,
      "--",
      PROPOSAL_PATH,
    ],
    { encoding: "utf8" },
  ).trim();
  return output ? output.split("\n") : [];
}

function semanticReviewFailures(source: string): string[] {
  const failures = new Set<string>();
  const add = (condition: boolean, failure: string) => {
    if (!condition) failures.add(failure);
  };
  const exactLineOnce = (line: string) =>
    source.split("\n").filter((candidate) => candidate === line).length === 1;
  const firstSection = source.indexOf("\n## ");
  const preamble = firstSection < 0 ? source : source.slice(0, firstSection);
  const headings = [...source.matchAll(/^## .+$/gm)].map((match) => match[0]);
  const evidenceLines = [
    "| A — EX2 Review contradictions | `a360613c1388b2f94668c140e9d60587c94fd827:docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` | Whole-file source identity and exact whole-file replacement target are applicable and complete; the target preserves PASS/zero findings and is post-closure truthful. | PASS |",
    "| B — Unauthorized FreezePolicy section | `a360613c1388b2f94668c140e9d60587c94fd827:docs/FreezePolicy.md` | The unique heading-to-next-heading deletion boundary is exact; target is absence, ratification is forbidden, and all unrelated bytes plus the separately authorized EX3/EX4 in-place updates are bounded. | PASS |",
    "| C — Missing external parent binding | `git rev-parse 284c2510cd1e6551b1ea99ff17ef0be0eb231473^` | Git resolves the exact parent `7709b48f93173db7e6f9b04ab17d830acd223cbd`; the literal external value cannot be derived from closure-owned prose. | PASS |",
    "| D — Missing CHANGELOG isolation | Git blobs `9ad2372d835636cbf9cb9a7c7b88bcdd7a9bbcf7` and `a2fe6e1d58a65134a803854f0fe8670f3c50ae1d` | Raw-byte offsets, range/prefix/suffix SHA-256 values, two terminal LF bytes, exact removal remainder, and insertion-only diff isolate the historical EX2 entry. | PASS |",
  ];
  const requiredProvenance = [
    "Events A and B jointly authorize historical initial checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee`; A alone did not authorize its seventh path.",
    "Event C authorizes historical provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af`.",
    "Event D authorizes current prospective authority checkpoint `93c106f92b81ec4fb9b98e65e92e362ba3ec70f6`.",
    "Test-only checkpoint `a360613c1388b2f94668c140e9d60587c94fd827` adds coverage without changing the current authorization documents.",
    "Historical defective proposal first-add `a57228a70eae8b691b42c5aff9f41d0dbf3f8239` has exact parent `a360613c1388b2f94668c140e9d60587c94fd827` and exact two-path diff.",
    "Externally confirmed revision `e1e64247bdfb224ae2b0eeeff0bfce0dda012437` has exact parent `a57228a70eae8b691b42c5aff9f41d0dbf3f8239`, the same exact two-path diff, and proposal SHA-256 `56e60bba06fcb9410eb8c844a9ea1a43ed38384a64138ff86c67e1bb429d9b93`.",
    "Later test-only commits `49011d98c01513a5a0651a93cb1b16ee2ba6ceae` and `50d3c146528de577c8c548a1b3120aab2e386550` do not change the revised proposal blob.",
  ];
  const residualRiskLines = [
    "1. Verification depends on the required Git objects and first-add/-S history remaining locally available; shallow or rewritten history must fail closed rather than infer authority.",
    "2. Mechanical application is byte-sensitive: source blobs, UTF-8 bytes, LF line endings, exact offsets, boundary blank lines, and prefix/suffix hashes must match before any write.",
    "3. Final closure must be the immediate child of the unique future EX4 ReviewBaseline first-add commit; ancestry alone is insufficient and any intervening commit blocks closure.",
    "4. Current tooling proves deterministic document, Git, Buffer, and governance invariants; AJV/schema or other broader tooling is not part of this review and remains for the later full verification stage where applicable.",
    "5. Git verifies content, parentage, and path history but not runtime human/agent identity; reviewer-role separation is transparent process provenance, not cryptographic identity evidence.",
  ];

  add(
    JSON.stringify(source.split("\n")) ===
      JSON.stringify(COMPLETE_REVIEW_SEMANTIC_LINES),
    "complete-review-registry",
  );

  add(
    preamble.trim() ===
      `# Conceptual System Architecture v1 Authorization Chain Remediation Independent Review\n\nStatus: PASS\n\nReview Result: PASS\n\nCritical Findings: 0\n\nImportant Findings: 0\n\nArchitecture Exception: PASS\n\nImplementation Authority: NONE\n\nProposal SHA-256: ${REVISED_PROPOSAL_SHA256}\n\nUser Final Refreeze Confirmation: PENDING`,
    "preamble",
  );
  add(
    JSON.stringify(headings) === JSON.stringify(REVIEW_HEADINGS),
    "headings",
  );
  add(requiredProvenance.every(exactLineOnce), "provenance");
  add(
    source.includes("AuthorizationBaseline V1–V4") &&
      source.includes("current authorization effect `NONE`") &&
      source.includes("does not self-bootstrap") &&
      source.includes("Final Refreeze Confirmation remains `PENDING`") &&
      source.includes("non-authoritative and immutable"),
    "proposal-authority",
  );
  add(evidenceLines.every(exactLineOnce), "defect-evidence");
  add(
    exactBlock(source, "REVIEW-EX3-NINE-PATHS").split("\n").filter(Boolean).join("\n") ===
      EX3_NINE_PATH_CORRECTION.join("\n"),
    "nine-paths",
  );
  add(
    exactBlock(source, "REVIEW-FINAL-THIRTEEN-PATHS").split("\n").filter(Boolean).join("\n") ===
      FINAL_CLOSURE_PATHS.join("\n"),
    "thirteen-paths",
  );
  add(
    source.includes("exactly nine ordered responsibilities") &&
      source.includes("two-phase construct-and-validate-before-write") &&
      source.includes("read-only no-op") &&
      source.includes("fails closed") &&
      source.includes("no new authority"),
    "atomicity",
  );
  add(
    source.includes(
      "Canonical SHA-256: `" + CANONICAL_SHA256 + "` — unchanged.",
    ) &&
      source.includes("Dashboard: CBP4 remains the exact and only Allowed Next Step") &&
      source.includes("MDS, both old Freeze Records, and Roadmap byte zero remain unchanged") &&
      source.includes("fact authority remains unchanged") &&
      !hasForbiddenAuthority(source),
    "preservation-authority",
  );
  add(
    source.includes("semantic validation is independent from whole-file identity") &&
      source.includes("complete registries") &&
      source.includes("Buffer-level adversarial coverage") &&
      source.includes("wrong proposal SHA") &&
      source.includes("early target mutation"),
    "test-adequacy",
  );
  const riskSection = section(source, REVIEW_HEADINGS[7]);
  add(
    JSON.stringify(riskSection.split("\n").filter(Boolean)) ===
      JSON.stringify(residualRiskLines),
    "residual-risks",
  );
  add(
    source.includes("Suitable only to proceed to CSA-V1-EX4 Task 4 mechanical ReviewBaseline.") &&
      source.includes("does not authorize correction application, Task 6, implementation, canonical mutation, fact change, closure, or refreeze"),
    "decision",
  );
  return [...failures];
}

function semanticReviewBaselineFailures(source: string): string[] {
  const failures = new Set<string>();
  const add = (condition: boolean, failure: string) => {
    if (!condition) failures.add(failure);
  };
  const preamble = source.slice(0, source.indexOf("\n## "));
  const protectedEvidence = section(
    source,
    "## 3. Event D Protected Evidence Registry",
  );
  const closureRule = section(
    source,
    "## 6. Hard Closure-Parent and Immutability Rule",
  );
  add(
    JSON.stringify(source.split("\n")) ===
      JSON.stringify(COMPLETE_REVIEW_BASELINE_SEMANTIC_LINES),
    "complete-baseline-registry",
  );
  add(
    preamble.trimEnd() ===
      COMPLETE_REVIEW_BASELINE_SEMANTIC_LINES.slice(
        0,
        COMPLETE_REVIEW_BASELINE_SEMANTIC_LINES.indexOf(
          "## 1. Review Gate and Task 3 History",
        ),
      ).join("\n").trimEnd(),
    "preamble",
  );
  add(
    source.includes(
      `uniquely first-added in \`${TASK3_REVIEW_CHECKPOINT}\`, whose exact parent is \`${TASK3_PARENT}\``,
    ) &&
      source.includes(
        `test-only semantic-lock checkpoint \`${TASK4_PARENT}\`, whose exact parent is \`${TASK3_REVIEW_CHECKPOINT}\``,
      ) &&
      source.includes(
        `starts from exact prebaseline parent \`${TASK4_PARENT}\``,
      ),
    "task3-history",
  );
  add(
    source.includes(
      `current prospective authority checkpoint is Event D checkpoint \`${CURRENT_AUTHORITY_CHECKPOINT}\``,
    ) &&
      source.includes("Event D is the external authority") &&
      source.includes("cannot self-authorize") &&
      source.includes("current authorization effect `NONE`"),
    "external-authority",
  );
  for (const evidence of [
    "`3e7c87842a0b7c0ac689d5dd50300f3e5f31f558`",
    "`93dfa88b7e6c4f4977ad3987110e1fc8ddd56ae9`",
    "`77e5a63948bf9cf278baabdd2eacd33813f83197`",
    "`1ca84f86810a99511b3eb783cf81a407d20258d1`",
    "`f361076a836188281497b2fb5125dd36adb668a7`",
    "`ad6f30b7f001458cd4f9d2ebb4558b78052eb159`",
    "EX4 body `8fbe098ae820d02e1cfb713d6e336155badd404dd8952c07e0ba4edff99ce286`",
    "EX4 body `b61567db06dccbaa097b8f00b518ffb50066fe038a9b8894d287725765f36d62`",
  ]) {
    add(protectedEvidence.includes(evidence), "protected-evidence");
  }
  add(
    closureRule.includes("resolved externally and uniquely from Git history") &&
      closureRule.includes(
        `first-add commit must have exact parent \`${TASK4_PARENT}\``,
      ) &&
      closureRule.includes("immutable forever") &&
      closureRule.includes("cannot self-authorize") &&
      closureRule.includes("metadata-defined closure parent") &&
      closureRule.includes("`HEAD` must equal the unique ReviewBaseline first-add checkpoint") &&
      !closureRule.includes("defined by this record"),
    "closure-boundary",
  );
  add(
    source.includes(`The final Task 5 question remains unanswered:\n\n${EXACT_FINAL_CONFIRMATION}`) &&
      source.includes("User Final Refreeze Confirmation remains `PENDING`") &&
      !source.includes("User Final Refreeze Confirmation: CONFIRMED"),
    "final-confirmation",
  );
  add(!hasForbiddenAuthority(source), "implementation-authority");
  return [...failures];
}

function immutableReviewBaselineIdentityMatches(
  candidate: Buffer,
  committed: Buffer,
): boolean {
  return candidate.equals(committed);
}

function validatesTask4CommitBoundary(
  parent: string,
  changed: readonly string[],
): boolean {
  return (
    parent === TASK4_PARENT &&
    changed.length === TASK4_PATHS.length &&
    changed.every((path, index) => path === [...TASK4_PATHS].sort()[index])
  );
}

type Task3AuthorizedStage = "TASK3_REVIEW" | "TASK3_TEST_REMEDIATION";

function validatesTask3ChangedPaths(
  stage: Task3AuthorizedStage,
  paths: readonly string[],
): boolean {
  const expected =
    stage === "TASK3_REVIEW" ? TASK3_PATHS : ([EX4_TEST] as const);
  const hasEarlyCorrectionTarget = paths.some((path) =>
    (EX3_NINE_PATH_CORRECTION as readonly string[]).includes(path),
  );
  return (
    !hasEarlyCorrectionTarget &&
    paths.length === expected.length &&
    paths.every((path, index) => path === expected[index])
  );
}

function currentTask3TestRemediationPaths(): string[] {
  const head = git("rev-parse", "HEAD");
  if (head === TASK3_REVIEW_CHECKPOINT) return worktreePaths();
  try {
    execFileSync(
      "git",
      ["merge-base", "--is-ancestor", TASK4_PARENT, head],
      { stdio: "ignore" },
    );
  } catch {
    return [];
  }
  if (git("rev-parse", `${TASK4_PARENT}^`) !== TASK3_REVIEW_CHECKPOINT)
    return [];
  return changedPaths(TASK3_REVIEW_CHECKPOINT, TASK4_PARENT);
}

function validatesCompleteTask3History(
  reviewParent: string,
  reviewPaths: readonly string[],
  remediationParent: string,
  remediationPaths: readonly string[],
): boolean {
  return (
    reviewParent === TASK3_PARENT &&
    validatesTask3ChangedPaths("TASK3_REVIEW", reviewPaths) &&
    remediationParent === TASK3_REVIEW_CHECKPOINT &&
    validatesTask3ChangedPaths("TASK3_TEST_REMEDIATION", remediationPaths)
  );
}

function immutableReviewIdentityMatches(
  candidate: Buffer,
  committed: Buffer,
): boolean {
  return candidate.equals(committed);
}

function hasForbiddenAuthority(source: string): boolean {
  return (
    source.includes("Implementation Authority: GRANTED") ||
    /AuthorizationBaselineV[1-4] is (?:the )?(?:sole )?(?:FINAL )?CURRENT/i.test(
      source,
    ) ||
    source.includes("Allowed Next Step: M7")
  );
}

describe("CSA-V1-EX4 prospective EX3 authorization-chain remediation", () => {
  const exception = commitFile(CURRENT_AUTHORITY_CHECKPOINT, EX4_EXCEPTION);
  const plan = commitFile(CURRENT_AUTHORITY_CHECKPOINT, EX4_PLAN);
  const policy = commitFile(CURRENT_AUTHORITY_CHECKPOINT, POLICY_PATH);
  const roadmap = commitFile(CURRENT_AUTHORITY_CHECKPOINT, ROADMAP_PATH);

  test("starts from the exact external-authorized parent and exact Task 1 paths", () => {
    const commits = firstAdds(EX4_EXCEPTION);
    if (commits.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(EX4_PARENT);
      expect(worktreePaths()).toEqual([...TASK1_PATHS].sort());
      expect(existsSync(EX4_EXCEPTION)).toBe(true);
      return;
    }
    expect(commits).toHaveLength(1);
    expect(commits[0]).toBe(INITIAL_EX4_CHECKPOINT);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(EX4_PARENT);
    expect(changedPaths(EX4_PARENT, commits[0]!)).toEqual(
      [...TASK1_PATHS].sort(),
    );
  });

  test("resolves the one-time corrected authority checkpoint from Git history", () => {
    expect(exception).toContain(CORRECTED_AUTHORITY_MARKER);
    const commits = correctionCommits();
    if (commits.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(INITIAL_EX4_CHECKPOINT);
      expect(worktreePaths()).toEqual([...TASK1_PATHS].sort());
      return;
    }
    expect(commits).toHaveLength(1);
    expect(commits[0]).toBe(PROVENANCE_CORRECTION_CHECKPOINT);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(INITIAL_EX4_CHECKPOINT);
    expect(changedPaths(INITIAL_EX4_CHECKPOINT, commits[0]!)).toEqual(
      [...TASK1_PATHS].sort(),
    );
    expect(commitFile(commits[0]!, EX4_EXCEPTION)).toContain(
      CORRECTED_AUTHORITY_MARKER,
    );
    expect(commitFile(commits[0]!, EX4_PLAN)).toContain(
      CORRECTED_AUTHORITY_MARKER,
    );
  });

  test("resolves Event D review-gap closure as the current authority checkpoint", () => {
    expect(exception).toContain(REVIEW_GAP_MARKER);
    const commits = reviewGapCommits();
    if (commits.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(PROVENANCE_CORRECTION_CHECKPOINT);
      expect(worktreePaths()).toEqual([...TASK1_PATHS].sort());
      return;
    }
    expect(commits).toHaveLength(1);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(
      PROVENANCE_CORRECTION_CHECKPOINT,
    );
    expect(changedPaths(PROVENANCE_CORRECTION_CHECKPOINT, commits[0]!)).toEqual(
      [...TASK1_PATHS].sort(),
    );
  });

  test("records four external confirmations A-B-C-D in exact order without merging them", () => {
    const eventA =
      "Event A: the first external `确认`, before any EX4 file modification, authorized EX4 creation/execution and the then-six-path initial draft.";
    const eventB =
      "Event B: after work stopped on discovering the necessary seventh path, the second external `确认`, before that path changed, prospectively added the EX2 lifecycle test to form the seven-path initial commit.";
    const eventC =
      "Event C: the third external `确认`, before any provenance-correction modification, authorizes only this one-time correction across the same seven paths.";
    const eventD =
      "Event D: the fourth external `确认`, before any review-gap modification, authorizes only these two reviewed fixes across the same seven paths.";
    for (const source of [
      exception,
      plan,
      section(policy, HEADING),
      section(roadmap, HEADING),
    ]) {
      expect(source).toContain(eventA);
      expect(source).toContain(eventB);
      expect(source).toContain(eventC);
      expect(source).toContain(eventD);
      expect(source.indexOf(eventA)).toBeLessThan(source.indexOf(eventB));
      expect(source.indexOf(eventB)).toBeLessThan(source.indexOf(eventC));
      expect(source.indexOf(eventC)).toBeLessThan(source.indexOf(eventD));
      expect(source).not.toContain(
        "the first external `确认` authorized the final seven-path initial commit",
      );
    }
  });

  test("makes the corrected exception and plan immutable after correction", () => {
    const commits = firstAdds(EX4_EXCEPTION);
    if (commits.length === 0) {
      expect(exception).not.toBe("");
      expect(plan).not.toBe("");
      return;
    }
    const gapClosures = reviewGapCommits();
    if (gapClosures.length === 0) {
      expect(exception).toContain(REVIEW_GAP_MARKER);
      expect(git("rev-parse", "HEAD")).toBe(PROVENANCE_CORRECTION_CHECKPOINT);
      return;
    }
    expect(gapClosures).toHaveLength(1);
    const currentCheckpoint = gapClosures[0]!;
    expect(commitFile(TASK4_PARENT, EX4_EXCEPTION)).toBe(
      commitFile(currentCheckpoint, EX4_EXCEPTION),
    );
    expect(commitFile(TASK4_PARENT, EX4_PLAN)).toBe(commitFile(currentCheckpoint, EX4_PLAN));
    expect(section(policy, HEADING)).toBe(
      section(commitFile(currentCheckpoint, POLICY_PATH), HEADING),
    );
    expect(section(roadmap, HEADING)).toBe(
      section(commitFile(currentCheckpoint, ROADMAP_PATH), HEADING),
    );
    expect(commitFile(TASK4_PARENT, EX3_TEST)).toBe(commitFile(currentCheckpoint, EX3_TEST));
    expect(commitFile(TASK4_PARENT, EX2_LIFECYCLE_TEST)).toBe(
      commitFile(currentCheckpoint, EX2_LIFECYCLE_TEST),
    );
  });

  test("revokes all current authority from V1 through V4 without rewriting history", () => {
    for (const source of [exception, plan, POLICY_BODY, ROADMAP_BODY]) {
      expect(source).toContain("current authorization effect");
      expect(source).toContain("NONE");
      expect(source).toContain(EX4_PARENT);
      expect(hasForbiddenAuthority(source)).toBe(false);
    }
    for (const path of [
      "docs/CSA-V1-EX3-AuthorizationBaseline.md",
      "docs/CSA-V1-EX3-AuthorizationBaselineV2.md",
      "docs/CSA-V1-EX3-AuthorizationBaselineV3.md",
      "docs/CSA-V1-EX3-AuthorizationBaselineV4.md",
    ]) {
      expect(read(path)).toBe(commitFile(EX4_PARENT, path));
    }
  });

  test("pre-registers exactly one immutable EX4 policy and roadmap section", () => {
    expect(section(policy, HEADING)).toBe(POLICY_BODY);
    expect(section(roadmap, HEADING)).toBe(ROADMAP_BODY);
    expect(policy.split(HEADING)).toHaveLength(2);
    expect(roadmap.split(HEADING)).toHaveLength(2);
    expect(policy).not.toContain(`${HEADING} Frozen`);
    expect(roadmap).not.toContain(`${HEADING} Frozen`);
    expect(removeSection(policy, HEADING)).toBe(
      commitFile(EX4_PARENT, POLICY_PATH),
    );
    expect(removeSection(roadmap, HEADING)).toBe(
      commitFile(EX4_PARENT, ROADMAP_PATH),
    );
  });

  test("parses exact non-expanding future stage registries from exception and plan", () => {
    expect(
      exactStageRegistryMatches(
        exception,
        EXCEPTION_STAGE_REGISTRY,
        /^### Task \d+ — /,
      ),
    ).toBe(true);
    expect(
      exactStageRegistryMatches(plan, PLAN_STAGE_REGISTRY, /^## Task \d+ — /),
    ).toBe(true);
    expect(exception).toContain(["```text", ...TASK2_PATHS, "```"].join("\n"));
    expect(exception).toContain(["```text", ...TASK3_PATHS, "```"].join("\n"));
    expect(exception).toContain(["```text", ...TASK4_PATHS, "```"].join("\n"));
    expect(exception).toContain(
      ["```text", ...EX3_NINE_PATH_CORRECTION, "```"].join("\n"),
    );
    expect(exception).toContain(
      ["```text", ...FINAL_CLOSURE_PATHS, "```"].join("\n"),
    );
    expect(EX3_NINE_PATH_CORRECTION).toHaveLength(9);
    expect(new Set(FINAL_CLOSURE_PATHS).size).toBe(13);
    expect(plan).toContain(EXACT_FINAL_CONFIRMATION);
    expect(exception).toContain(EXACT_FINAL_CONFIRMATION);
  });

  test("covers every real exception path block in the parsed registry", () => {
    expect(exactInitialTask1RegistryMatches(exception)).toBe(true);
    const registeredBlocks: readonly (readonly string[])[] = [
      TASK1_PATHS,
      ...EXCEPTION_STAGE_REGISTRY.flatMap<readonly string[]>(
        ([_heading, blocks]): readonly (readonly string[])[] =>
          blocks as readonly (readonly string[])[],
      ).filter((block: readonly string[]) =>
        block.every(
          (line: string) =>
            line.startsWith("docs/") || line.startsWith("tests/"),
        ),
      ),
    ];
    expect(registeredBlocks).toEqual(allPathBlocks(exception));
  });

  test("rejects every mutation of the real initial Task 1 path block", () => {
    const serialized = TASK1_PATHS.join("\n");
    const mutations = [
      exception.replace(serialized, `${serialized}\ndocs/unauthorized.md`),
      exception.replace(serialized, TASK1_PATHS.slice(1).join("\n")),
      exception.replace(serialized, [...TASK1_PATHS].reverse().join("\n")),
      exception.replace(
        serialized,
        ["docs/unauthorized.md", ...TASK1_PATHS.slice(1)].join("\n"),
      ),
    ];
    for (const mutation of mutations) {
      expect(exactInitialTask1RegistryMatches(mutation)).toBe(false);
    }
    expect(mutations[3]).toContain(
      ["docs/unauthorized.md", ...TASK1_PATHS.slice(1)].join("\n"),
    );
  });

  test("rejects extra, omission, and reorder mutations in every real path block", () => {
    for (const [source, registry, pattern] of [
      [exception, EXCEPTION_STAGE_REGISTRY, /^### Task \d+ — /],
      [plan, PLAN_STAGE_REGISTRY, /^## Task \d+ — /],
    ] as const) {
      for (const [_heading, blocks] of registry) {
        for (const block of blocks) {
          if (
            !block.every(
              (line) => line.startsWith("docs/") || line.startsWith("tests/"),
            )
          ) {
            continue;
          }
          const serialized = block.join("\n");
          const extra = source.replace(
            serialized,
            `${serialized}\ndocs/unauthorized.md`,
          );
          const omitted = source.replace(serialized, block.slice(1).join("\n"));
          const reordered = source.replace(
            serialized,
            [...block].reverse().join("\n"),
          );
          expect(exactStageRegistryMatches(extra, registry, pattern)).toBe(
            false,
          );
          expect(exactStageRegistryMatches(omitted, registry, pattern)).toBe(
            false,
          );
          expect(exactStageRegistryMatches(reordered, registry, pattern)).toBe(
            false,
          );
        }
      }
    }
  });

  test("rejects a real-document extra stage and appended authority", () => {
    const extraStage = `${exception}\n### Task 7 — Silent authority expansion\n\n\`\`\`text\ndocs/unauthorized.md\n\`\`\`\n`;
    expect(
      exactStageRegistryMatches(
        extraStage,
        EXCEPTION_STAGE_REGISTRY,
        /^### Task \d+ — /,
      ),
    ).toBe(false);
    expect(
      hasForbiddenAuthority(`${plan}\nImplementation Authority: GRANTED`),
    ).toBe(true);
  });

  test("rejects appended authority, a V4-current claim, and Dashboard or IA widening", () => {
    expect(hasForbiddenAuthority(exception)).toBe(false);
    expect(
      hasForbiddenAuthority(`${exception}\nImplementation Authority: GRANTED`),
    ).toBe(true);
    expect(
      hasForbiddenAuthority(
        `${exception}\nAuthorizationBaselineV4 is the sole FINAL CURRENT authority.`,
      ),
    ).toBe(true);
    expect(hasForbiddenAuthority(`${exception}\nAllowed Next Step: M7`)).toBe(
      true,
    );
  });

  test("preserves canonical, Dashboard, Freeze Records, byte zero, CBP4, and IA NONE", () => {
    const canonical = "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md";
    const protectedPaths = [
      canonical,
      "docs/MilestoneDashboard.md",
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
    ];
    for (const path of protectedPaths) {
      expect(read(path)).toBe(commitFile(EX2_CLOSURE, path));
    }
    expect(sha256(read(canonical))).toBe(CANONICAL_SHA256);
    expect(roadmap.split("\n", 1)[0]).toBe(
      commitFile(EX4_PARENT, ROADMAP_PATH).split("\n", 1)[0],
    );
    const dashboard = read("docs/MilestoneDashboard.md");
    expect(
      dashboard
        .split("## Allowed Next Step")[1]
        ?.split("## Forbidden")[0]
        ?.trim(),
    ).toBe("- Growth Path AI (CBP4)");
    expect(exception).toContain("Implementation Authority: NONE");
    expect(plan).toContain("Implementation Authority: NONE");
  });

  test("does not treat the earlier confirmation as final refreeze confirmation", () => {
    expect(exception).toContain(
      "None is the later final refreeze confirmation.",
    );
    expect(exception).toContain(
      `Ask exactly:\n\n\`\`\`text\n${EXACT_FINAL_CONFIRMATION}\n\`\`\``,
    );
    expect(() => commitFile(CURRENT_AUTHORITY_CHECKPOINT, FREEZE_RECORD_PATH)).toThrow();
    if (existsSync(REVIEW_BASELINE_PATH)) {
      expect(read(REVIEW_BASELINE_PATH)).toContain(
        "User Final Refreeze Confirmation: PENDING",
      );
    }
  });
});

describe("CSA-V1-EX4 final atomic closure", () => {
  test("records confirmed closure without implementation authority", () => {
    expect(read(EX4_EXCEPTION)).toContain("Status: APPROVED AND CLOSED");
    expect(
      read("docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md"),
    ).toContain("Status: APPROVED AND CLOSED");
    expect(read(EX4_EXCEPTION)).toContain("Final Refreeze Confirmation: CONFIRMED");
    expect(existsSync(FREEZE_RECORD_PATH)).toBe(true);
    expect(read(FREEZE_RECORD_PATH)).toContain("Status: FROZEN");
    expect(read(FREEZE_RECORD_PATH)).toContain("Implementation Authority: NONE");
  });

  test("uses only the exact final metadata overlay on the byte-exact Task 3 Review body", () => {
    const baseline = commitFile(
      "7df6f77ccdd8e5bd77677d487f25595b968b616b",
      REVIEW_PATH,
    );
    const source = read(REVIEW_PATH);
    expect(finalReviewOverlayFailures(source, baseline)).toEqual([]);
    for (const mutation of [
      source.replace(`\nTemporal Scope: ${FINAL_REVIEW_TEMPORAL_SCOPE}\n`, "\n"),
      ...["PENDING", "prospective", "future", "unapplied"].map((term) =>
        source.replace(
          `Temporal Scope: ${FINAL_REVIEW_TEMPORAL_SCOPE}`,
          `Temporal Scope: ${FINAL_REVIEW_TEMPORAL_SCOPE.replace(term, "")}`,
        ),
      ),
      source.replace(
        "Implementation Authority: NONE",
        "Implementation Authority: GRANTED",
      ),
      source.replace(
        "Final Atomic Closure Evidence:",
        "Extra Metadata: forbidden\n\nFinal Atomic Closure Evidence:",
      ),
      `${source}\n## 10. Final Confirmation and Closure Evidence\nforbidden\n`,
      source.replace(
        "Scope is strictly CSA-V1-EX4 Task 3.",
        "Scope is broadly CSA-V1-EX4 Task 3.",
      ),
    ]) {
      expect(finalReviewOverlayFailures(mutation, baseline)).not.toEqual([]);
    }

    expect(read(EX4_EXCEPTION)).toContain("Status: APPROVED AND CLOSED");
    expect(read(FREEZE_RECORD_PATH)).toContain("Status: FROZEN");
    expect(read(FREEZE_RECORD_PATH)).toContain("Implementation Authority: NONE");
    const ex3Freeze =
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md";
    expect(read(ex3Freeze)).toContain("Status: FROZEN");
    expect(read(ex3Freeze)).toContain("Implementation Authority: NONE");
    const baselineAdds = firstAdds(REVIEW_BASELINE_PATH);
    const closureAdds = firstAdds(FREEZE_RECORD_PATH);
    const ex3ClosureAdds = firstAdds(ex3Freeze);
    expect(baselineAdds).toEqual([
      "7df6f77ccdd8e5bd77677d487f25595b968b616b",
    ]);
    expect(closureAdds).toHaveLength(1);
    expect(ex3ClosureAdds).toEqual(closureAdds);
    expect(git("rev-parse", `${closureAdds[0]}^`)).toBe(baselineAdds[0]);
    expect(changedPaths(baselineAdds[0]!, closureAdds[0]!)).toEqual(
      [...FINAL_CLOSURE_PATHS].sort(),
    );
  });

  test("preserves PASS findings while temporally scoping the immutable Task 3 Review body", () => {
    const finalReview = read(REVIEW_PATH);
    expect(finalReview).toContain("Status: PASS");
    expect(finalReview).toContain("Critical Findings: 0");
    expect(finalReview).toContain("Important Findings: 0");
    expect(finalReview).toContain("Architecture Exception: PASS");
    expect(finalReview).toContain("Implementation Authority: NONE");
    expect(finalReview).toContain(`Temporal Scope: ${FINAL_REVIEW_TEMPORAL_SCOPE}`);
    expect(finalReview).not.toContain("## 10.");
  });

  test("rejects unqualified preclosure semantics across every current closure document", () => {
    const currentClosureDocuments = [
      EX4_EXCEPTION,
      POLICY_PATH,
      ROADMAP_PATH,
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md",
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
      "docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md",
      FREEZE_RECORD_PATH,
    ];
    for (const path of currentClosureDocuments) {
      expect(unqualifiedFinalStaleLines(read(path)), path).toEqual([]);
    }
    for (const mutation of [
      `${read(EX4_EXCEPTION)}\nThe current EX4 chain is prospective.`,
      `${read(POLICY_PATH)}\nFuture Task 6 will apply the correction.`,
      `${read(ROADMAP_PATH)}\nThe four defects remain pending.`,
      `${read(FREEZE_RECORD_PATH)}\nNo correction is applied.`,
    ]) {
      expect(unqualifiedFinalStaleLines(mutation)).not.toEqual([]);
    }
  });

  test("isolates the exact current EX4 CHANGELOG entry from ReviewBaseline raw bytes", () => {
    const current = readFileSync("docs/CHANGELOG.md");
    const parent = commitBuffer(
      "7df6f77ccdd8e5bd77677d487f25595b968b616b",
      "docs/CHANGELOG.md",
    );
    expect(validateFinalChangelogIsolation(current, parent)).toBe(true);
    const headingStart = current.indexOf(
      Buffer.from(
        "## CSA-V1-EX4 — EX3 Authorization Chain Remediation Atomic Closure",
      ),
    );
    const entryEnd = current.indexOf(Buffer.from("\n## "), headingStart) + 1;
    const entry = current.subarray(headingStart, entryEnd);
    for (const mutation of [
      mutateByte(current, headingStart + 100, 0x58),
      mutateByte(current, 0, 0x58),
      mutateByte(current, entryEnd + 100, 0x58),
      insert(current, entryEnd, entry),
      Buffer.from(
        current
          .toString("utf8")
          .replace(
            "## CSA-V1-EX4 — EX3 Authorization Chain Remediation Atomic Closure",
            "## CSA-V1-EX4 — Wrong Closure Heading",
          ),
      ),
      insert(current, headingStart, Buffer.from(EXACT_EX4_CHANGELOG_ENTRY + "\n\n")),
      removeByte(current, entryEnd - 1),
      insert(current, entryEnd, Buffer.from("\n")),
      Buffer.from(current.toString("utf8").replaceAll("\n", "\r\n")),
    ]) {
      expect(validateFinalChangelogIsolation(mutation, parent)).toBe(false);
    }
  });

  test("records final non-record closure file and test hashes plus raw CHANGELOG evidence", () => {
    const ex3Record = read(
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
    );
    const ex4Record = read(FREEZE_RECORD_PATH);
    for (const record of [ex3Record, ex4Record]) {
      expect(record).toContain("## Final Non-Circular Closure Evidence Hashes");
      for (const path of FINAL_CLOSURE_PATHS.filter(
        (path) =>
          path !== FREEZE_RECORD_PATH &&
          path !==
            "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
      )) {
        expect(record).toContain(`\`${path}\` | \`${sha256(read(path))}\``);
      }
      expect(record).toContain(`Final CHANGELOG SHA-256: ${FINAL_CHANGELOG_SHA256}`);
      expect(record).toContain(
        `ReviewBaseline CHANGELOG SHA-256: ${REVIEW_BASELINE_CHANGELOG_SHA256}`,
      );
      expect(record).toContain(
        `Final EX4 Entry Range SHA-256: ${FINAL_CHANGELOG_ENTRY_RANGE_SHA256}`,
      );
      expect(record).toContain(
        "FreezeRecord self/sibling hashes: NOT RECORDED TO AVOID CIRCULARITY",
      );
    }
  });

  test("locks authorization A-D, hashes, protected facts, and exact thirteen paths", () => {
    const record = read(FREEZE_RECORD_PATH);
    for (const event of ["Event A", "Event B", "Event C", "Event D"]) {
      expect(record).toContain(event);
    }
    expect(record).toContain(
      `EX4 Proposal SHA-256: ${REVISED_PROPOSAL_SHA256}`,
    );
    expect(record).toContain(`EX4 Pre-closure Review SHA-256: ${REVIEW_SHA256}`);
    expect(record).toContain(
      `EX4 Final Review SHA-256: ${sha256(read(REVIEW_PATH))}`,
    );
    expect(record).toContain(
      "EX4 ReviewBaseline SHA-256: 687f4dd8def8e7ac46ba1b03674d9920059aa86efb63c03e0ef7571b570b0c36",
    );
    expect(record).toContain(CANONICAL_SHA256);
    expect(record).toContain("Dashboard Allowed Next Step: Growth Path AI (CBP4)");
    expect(record).toContain("Roadmap Byte Zero: PRESERVED");
    expect(section(record, "## 2. Exact Thirteen-Path Final Closure Registry")).toContain(
      ["```text", ...FINAL_CLOSURE_PATHS, "```"].join("\n"),
    );
    expect(new Set(FINAL_CLOSURE_PATHS).size).toBe(13);
    expect(record).not.toContain("Implementation Authority: GRANTED");
  });

  test("resolves one shared immediate-child closure and permits only future descendants", () => {
    const baselineAdds = firstAdds(REVIEW_BASELINE_PATH);
    expect(baselineAdds).toEqual([
      "7df6f77ccdd8e5bd77677d487f25595b968b616b",
    ]);
    const ex3Freeze =
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md";
    const ex3Adds = firstAdds(ex3Freeze);
    const ex4Adds = firstAdds(FREEZE_RECORD_PATH);
    expect(ex3Adds).toHaveLength(1);
    expect(ex4Adds).toHaveLength(1);
    expect(ex3Adds[0]).toBe(ex4Adds[0]);
    const closure = ex4Adds[0]!;
    expect(git("rev-parse", `${closure}^`)).toBe(baselineAdds[0]);
    expect(changedPaths(baselineAdds[0]!, closure)).toEqual(
      [...FINAL_CLOSURE_PATHS].sort(),
    );
    expect(() => git("merge-base", "--is-ancestor", closure, "HEAD")).not.toThrow();
    expect(read(FREEZE_RECORD_PATH)).toBe(commitFile(closure, FREEZE_RECORD_PATH));
    expect(read(ex3Freeze)).toBe(commitFile(closure, ex3Freeze));
    expect(read(REVIEW_BASELINE_PATH)).toBe(
      commitFile(baselineAdds[0]!, REVIEW_BASELINE_PATH),
    );
  });

  test("preserves proposal, baseline, canonical, Dashboard, MDS, old records, and exact CHANGELOG entry", () => {
    expect(read(PROPOSAL_PATH)).toBe(commitFile(REVISED_PROPOSAL_CHECKPOINT, PROPOSAL_PATH));
    expect(read(REVIEW_BASELINE_PATH)).toBe(
      commitFile("7df6f77ccdd8e5bd77677d487f25595b968b616b", REVIEW_BASELINE_PATH),
    );
    for (const path of [
      "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
      "docs/MilestoneDashboard.md",
      "docs/RMP-Module-Development-Standard.md",
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
    ]) expect(read(path)).toBe(commitFile(TASK4_PARENT, path));
    expect(read(ROADMAP_PATH).charCodeAt(0)).toBe(
      commitFile(TASK4_PARENT, ROADMAP_PATH).charCodeAt(0),
    );
    const changelog = read("docs/CHANGELOG.md");
    expect(changelog.startsWith(`# Changelog\n\n${EXACT_EX4_CHANGELOG_ENTRY}\n\n## Conceptual System Architecture v1.0 - Lifecycle Consistency Correction Freeze`)).toBe(true);
    expect(changelog.split(EXACT_EX4_CHANGELOG_ENTRY)).toHaveLength(2);
  });

  test("rejects non-vacuous FreezeRecord semantic mutations", () => {
    const record = read(FREEZE_RECORD_PATH);
    const valid = (source: string) =>
      source.includes("Status: FROZEN") &&
      source.includes("Architecture Exception: PASS") &&
      source.includes("Implementation Authority: NONE") &&
      source.includes("Final Confirmation Response: 确认") &&
      section(source, "## 2. Exact Thirteen-Path Final Closure Registry").includes(
        ["```text", ...FINAL_CLOSURE_PATHS, "```"].join("\n"),
      ) &&
      source.includes(REVISED_PROPOSAL_SHA256) &&
      source.split("\n").includes(`Corrected Canonical SHA-256: ${CANONICAL_SHA256}`) &&
      source.split("current authorization effect `NONE`").length === 2;
    expect(valid(record)).toBe(true);
    for (const mutation of [
      record.replace("Status: FROZEN", "Status: DRAFT"),
      record.replace("Architecture Exception: PASS", "Architecture Exception: FAIL"),
      record.replace("Implementation Authority: NONE", "Implementation Authority: GRANTED"),
      record.replace("Final Confirmation Response: 确认", "Final Confirmation Response: PENDING"),
      record.replace(FINAL_CLOSURE_PATHS[6], "docs/unauthorized.md"),
      record.replace(REVISED_PROPOSAL_SHA256, "0".repeat(64)),
      record.replace(CANONICAL_SHA256, "1".repeat(64)),
      record.replace("current authorization effect `NONE`", "current authorization effect `GRANTED`"),
    ]) expect(valid(mutation)).toBe(false);
  });
});

describe("CSA-V1-EX4 exact non-authoritative remediation proposal", () => {
  const proposal = existsSync(PROPOSAL_PATH) ? read(PROPOSAL_PATH) : "";

  function expectSemanticFailure(
    mutated: string,
    expected: SemanticProposalFailure,
  ) {
    expect(sha256(mutated)).not.toBe(REVISED_PROPOSAL_SHA256);
    expect(semanticProposalFailures(mutated)).toContain(expected);
    expect(semanticProposalMatches(mutated)).toBe(false);
  }

  test("exists and parses as the complete non-authoritative mechanical proposal", () => {
    expect(existsSync(PROPOSAL_PATH)).toBe(true);
    expect(semanticProposalFailures(proposal)).toEqual([]);
    expect(semanticProposalMatches(proposal)).toBe(true);
  });

  test("validates historical CHANGELOG isolation with raw bytes and rejects byte mutations", () => {
    const closure = commitBuffer(EX2_CLOSURE, "docs/CHANGELOG.md");
    const parent = commitBuffer(EX2_CLOSURE_PARENT, "docs/CHANGELOG.md");
    const start = 13;
    const endExclusive = 1109;
    const range = closure.subarray(start, endExclusive);
    const mutateByte = (source: Buffer, index: number, value: number) => {
      const result = Buffer.from(source);
      result[index] = value;
      return result;
    };
    const removeByte = (source: Buffer, index: number) =>
      Buffer.concat([source.subarray(0, index), source.subarray(index + 1)]);
    const insert = (source: Buffer, index: number, bytes: Buffer) =>
      Buffer.concat([source.subarray(0, index), bytes, source.subarray(index)]);

    expect(validateHistoricalChangelogIsolation(closure, parent)).toBe(true);
    for (const mutation of [
      mutateByte(closure, start + 100, 0x58),
      mutateByte(closure, 0, 0x58),
      mutateByte(closure, endExclusive + 10, 0x58),
      insert(closure, endExclusive, range),
      mutateByte(closure, start + 3, 0x58),
      insert(
        closure,
        endExclusive,
        Buffer.from("\n## Ambiguous Extra Heading\n"),
      ),
      removeByte(closure, endExclusive - 1),
      insert(closure, endExclusive, Buffer.from("\n")),
      Buffer.from(closure.toString("utf8").replaceAll("\n", "\r\n")),
    ]) {
      expect(validateHistoricalChangelogIsolation(mutation, parent)).toBe(
        false,
      );
    }
  });

  test("keeps semantic validation independent from immutable identity", () => {
    expect(semanticProposalMatches(proposal)).toBe(true);
    expect(immutableProposalIdentityMatches(proposal)).toBe(true);
    expect(semanticProposalFailures.toString()).not.toContain("sha256(");
    expect(semanticProposalFailures.toString()).not.toContain("sectionHash");
    expectSemanticFailure(
      proposal.replace(
        "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
        "Canonical Mutation Authority: CAN MODIFY ARCHITECTURE",
      ),
      "canonical-boundary",
    );
    expectSemanticFailure(
      proposal.replace(
        "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
        "Source Git Blob: 0000000000000000000000000000000000000000",
      ),
      "review-source",
    );
    expectSemanticFailure(
      proposal.replace(
        "Deletion Target: ABSENCE; RETROACTIVE RATIFICATION IS FORBIDDEN",
        "Deletion Target: RETAIN AND RATIFY",
      ),
      "policy-deletion",
    );
    expectSemanticFailure(
      proposal.replace(
        `Expected Parent Constant: ${EX2_CLOSURE_PARENT}`,
        `Expected Parent Constant: ${"6".repeat(40)}`,
      ),
      "parent-binding",
    );
    expectSemanticFailure(
      proposal.replace(
        EXACT_EX4_CHANGELOG_ENTRY,
        `${EXACT_EX4_CHANGELOG_ENTRY}\nUnauthorized extra text inside the entry.`,
      ),
      "changelog-isolation",
    );
    expectSemanticFailure(
      proposal.replace(
        "Implementation Authority: NONE",
        "Implementation Authority: GRANTED",
      ),
      "authority-boundary",
    );
    expectSemanticFailure(
      proposal.replace(
        EX3_NINE_PATH_CORRECTION.join("\n"),
        FINAL_CLOSURE_PATHS.join("\n"),
      ),
      "nine-paths",
    );
  });

  test("checks immutable proposal and source evidence hashes separately", () => {
    expect(immutableProposalIdentityMatches(proposal)).toBe(true);
    expect(REVIEW_SOURCE_BLOB_AT_TASK2_PARENT).toBe(
      "f8fbacc7b2b887884e268277dd2ed1ebf329d330",
    );
    expect(sha256(REVIEW_SOURCE_AT_TASK2_PARENT)).toBe(
      "79e76d5a04347fed63aa0e3fea5fca9d99f1690133c9b00008eca7a814a923e7",
    );
    expect(sha256(exactBlock(proposal, "EX2-REVIEW-TARGET"))).toBe(
      "cdbf40b70c71617501b8558c8f19d0584e6893f71cb132563a81ed40551f2455",
    );
    expect(sha256(exactBlock(proposal, "FREEZEPOLICY-DELETION-SOURCE"))).toBe(
      "a4fac1211f6a04478d4afd42b1d08a19a23bad70bf935378c9c07fb2a599f3b2",
    );
  });

  test("preserves historical first-add and resolves the externally confirmed exact two-path revision", () => {
    const commits = firstAdds(PROPOSAL_PATH);
    expect(commits).toEqual([HISTORICAL_PROPOSAL_CHECKPOINT]);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(TASK2_PARENT);
    expect(changedPaths(TASK2_PARENT, commits[0]!)).toEqual(
      [...TASK2_PATHS].sort(),
    );
    expect(sha256(commitFile(commits[0]!, PROPOSAL_PATH))).toBe(
      HISTORICAL_PROPOSAL_SHA256,
    );

    const revisions = proposalRevisionCommits();
    if (revisions.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(HISTORICAL_PROPOSAL_CHECKPOINT);
      expect(worktreePaths()).toEqual([...TASK2_PATHS].sort());
      return;
    }
    expect(revisions).toHaveLength(1);
    expect(git("rev-parse", `${revisions[0]}^`)).toBe(
      HISTORICAL_PROPOSAL_CHECKPOINT,
    );
    expect(changedPaths(HISTORICAL_PROPOSAL_CHECKPOINT, revisions[0]!)).toEqual(
      [...TASK2_PATHS].sort(),
    );
    expect(commitFile(revisions[0]!, PROPOSAL_PATH)).toContain(
      PROPOSAL_REVISION_MARKER,
    );
    expect(read(PROPOSAL_PATH)).toBe(commitFile(revisions[0]!, PROPOSAL_PATH));
    expect(sha256(commitFile(revisions[0]!, PROPOSAL_PATH))).toBe(
      REVISED_PROPOSAL_SHA256,
    );
  });

  test("locks the exact nine-path intent separately from the thirteen-path closure", () => {
    expect(exactBlock(proposal, "EX3-NINE-PATHS").split("\n")).toEqual(
      EX3_NINE_PATH_CORRECTION,
    );
    expect(exactBlock(proposal, "FINAL-THIRTEEN-PATHS").split("\n")).toEqual(
      FINAL_CLOSURE_PATHS,
    );
    expect(EX3_NINE_PATH_CORRECTION).toHaveLength(9);
    expect(FINAL_CLOSURE_PATHS).toHaveLength(13);
  });

  test("classifies complete review, baseline, policy, parent, and authority mutations semantically", () => {
    for (const [mutation, failure] of [
      [
        proposal.replace(
          "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
          "Canonical Mutation Authority: CAN MODIFY ARCHITECTURE",
        ),
        "canonical-boundary",
      ],
      [
        proposal.replace(
          `Corrected Canonical SHA-256: ${CANONICAL_SHA256}`,
          `Corrected Canonical SHA-256: ${"0".repeat(64)}`,
        ),
        "canonical-boundary",
      ],
      [
        proposal.replace(
          `Source Commit: \`${TASK2_PARENT}\``,
          `Source Commit: \`${"1".repeat(40)}\``,
        ),
        "review-source",
      ],
      [
        proposal.replace(
          "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
          "Source Git Blob: inferred-from-current-text",
        ),
        "review-source",
      ],
      [
        proposal.replace(
          "Source SHA-256: 79e76d5a04347fed63aa0e3fea5fca9d99f1690133c9b00008eca7a814a923e7",
          `Source SHA-256: ${"2".repeat(64)}`,
        ),
        "review-source",
      ],
      [
        proposal.replace(
          "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
          "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330\n\nSource Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
        ),
        "review-source",
      ],
      [
        proposal.replace(
          "<!-- EX2-REVIEW-TARGET:END -->",
          "Stale sentence: the reviewed proposal has not been applied.\n<!-- EX2-REVIEW-TARGET:END -->",
        ),
        "review-target",
      ],
      [
        proposal.replace(
          "historical review conclusion.",
          "archived review conclusion.",
        ),
        "review-target",
      ],
      [
        proposal.replace(
          "<!-- EX2-REVIEW-TARGET:BEGIN -->\n# Conceptual",
          "<!-- EX2-REVIEW-TARGET:BEGIN -->\nUnrelated introduction.\n# Conceptual",
        ),
        "review-target",
      ],
      [
        proposal.replace(
          "<!-- EX2-REVIEW-TARGET:END -->",
          "The review awaits application.\n<!-- EX2-REVIEW-TARGET:END -->",
        ),
        "review-target",
      ],
      [
        proposal.replace(
          "<!-- EX2-REVIEW-TARGET:END -->",
          `<!-- EX2-REVIEW-TARGET:END -->\n<!-- EX2-REVIEW-TARGET:BEGIN -->\n${exactBlock(proposal, "EX2-REVIEW-TARGET")}\n<!-- EX2-REVIEW-TARGET:END -->`,
        ),
        "review-target",
      ],
      [
        proposal.replace(
          "- EX2 closure commit: `284c2510cd1e6551b1ea99ff17ef0be0eb231473`.",
          `- EX2 closure commit: \`${"3".repeat(40)}\`.`,
        ),
        "preservation-atomicity",
      ],
      [
        proposal.replace(
          "Deletion Target: ABSENCE; RETROACTIVE RATIFICATION IS FORBIDDEN",
          "Deletion Target: RETAIN AND RATIFY",
        ),
        "policy-deletion",
      ],
      [
        proposal.replace(
          "remove the complete exact section atomically",
          "remove part of the section",
        ),
        "policy-deletion",
      ],
      [
        proposal.replace(
          "or converting the block into an authorized/ratified section fails.",
          "or converting the block into a ratified section succeeds.",
        ),
        "policy-deletion",
      ],
      [
        proposal.replace(
          "<!-- FREEZEPOLICY-DELETION-SOURCE:END -->",
          `<!-- FREEZEPOLICY-DELETION-SOURCE:END -->\n<!-- FREEZEPOLICY-DELETION-SOURCE:BEGIN -->\n${exactBlock(proposal, "FREEZEPOLICY-DELETION-SOURCE")}\n<!-- FREEZEPOLICY-DELETION-SOURCE:END -->`,
        ),
        "policy-deletion",
      ],
      [
        proposal.replace(
          `Expected Parent Constant: ${EX2_CLOSURE_PARENT}`,
          `Expected Parent Constant: ${"6".repeat(40)}`,
        ),
        "parent-binding",
      ],
      [
        proposal.replace(
          "Implementation Authority: NONE",
          "Implementation Authority: GRANTED",
        ),
        "authority-boundary",
      ],
      [
        proposal.replace(
          "`Growth Path AI (CBP4)` remains the exact and only Dashboard Allowed Next Step",
          "M7 becomes the Dashboard Allowed Next Step",
        ),
        "authority-boundary",
      ],
      [
        proposal.replace(
          "does not change any current target, fact, authority, or lifecycle state",
          "may apply any current correction target immediately",
        ),
        "authority-boundary",
      ],
      [
        proposal.replace(
          "abort without writing any path",
          "continue with partial writes",
        ),
        "preservation-atomicity",
      ],
    ] as const) {
      expectSemanticFailure(mutation, failure);
    }
  });

  test("rejects complete-registry first, middle, last, numeric, and provenance mutations", () => {
    for (const [from, to, failure] of [
      [
        "# Conceptual System Architecture v1.0 Frozen Lifecycle Consistency Correction Independent Review",
        "# Conceptual System Architecture v1.0 Lifecycle Correction Review",
        "review-target",
      ],
      [
        "All six ADR decisions, contexts, rationales, rejected alternatives, and consequences remained unchanged",
        "All five ADR decisions, contexts, rationales, rejected alternatives, and consequences remained unchanged",
        "review-target",
      ],
      [
        "No implementation authority resulted.",
        "Implementation authority resulted.",
        "review-target",
      ],
      [
        "constructs all thirteen target blobs in memory",
        "constructs all twelve target blobs in memory",
        "preservation-atomicity",
      ],
      [
        "rerunning validation is a read-only no-op",
        "rerunning validation is a write-enabled no-op",
        "preservation-atomicity",
      ],
      [
        "both new FreezeRecords first-added exactly once",
        "one new FreezeRecord first-added exactly once",
        "preservation-atomicity",
      ],
      [
        "Historical defective proposal checkpoint:",
        "Historical valid proposal checkpoint:",
        "preservation-atomicity",
      ],
      [
        "The confirmation is not final refreeze confirmation.",
        "The confirmation is final refreeze confirmation.",
        "preservation-atomicity",
      ],
      [
        "identifies but does not self-authorize the revision.",
        "identifies and self-authorizes the revision.",
        "preservation-atomicity",
      ],
      [
        "It must have exact parent `a57228a70eae8b691b42c5aff9f41d0dbf3f8239`",
        "It must have exact parent `0000000000000000000000000000000000000000`",
        "preservation-atomicity",
      ],
      [
        "four preserved EX3 governance-evidence defects",
        "three preserved EX3 governance-evidence defects",
        "canonical-boundary",
      ],
      [
        "Current evidence source commit:",
        "Prior evidence source commit:",
        "preservation-atomicity",
      ],
      [
        "is also a systematic scan boundary",
        "is optionally a scan boundary",
        "review-source",
      ],
      [
        "the prior EX2 section is followed by exactly one blank line",
        "the prior EX2 section is followed by two blank lines",
        "policy-deletion",
      ],
      [
        "multiple-parent ambiguity",
        "multiple-parent acceptance",
        "parent-binding",
      ],
      [
        "to be one insertion of only that exact entry",
        "to be two insertions of that entry",
        "changelog-isolation",
      ],
      [
        "Mechanical responsibilities, in the same order:",
        "Mechanical responsibilities, in any order:",
        "nine-responsibilities",
      ],
      [
        "The four additional paths confirm the EX4 independent review",
        "The five additional paths confirm the EX4 independent review",
        "thirteen-boundary",
      ],
    ] as const) {
      expectSemanticFailure(proposal.replace(from, to), failure);
    }
  });

  test("classifies exact CHANGELOG inside, outside, duplicate, and boundary-LF mutations", () => {
    for (const mutation of [
      proposal.replace(
        EXACT_EX4_CHANGELOG_ENTRY,
        `${EXACT_EX4_CHANGELOG_ENTRY}\nUnauthorized extra text inside the entry.`,
      ),
      proposal.replace(
        "<!-- EX4-CHANGELOG-ENTRY:END -->",
        "<!-- EX4-CHANGELOG-ENTRY:END -->\nUnauthorized extra text outside the entry.",
      ),
      proposal.replace(
        "<!-- EX4-CHANGELOG-ENTRY:END -->",
        `<!-- EX4-CHANGELOG-ENTRY:END -->\n\n${EXACT_EX4_CHANGELOG_ENTRY}`,
      ),
      proposal.replace(
        "Allowed Next Step.\n\n\n<!-- EX2-CHANGELOG-ENTRY:END -->",
        "Allowed Next Step.\n\n<!-- EX2-CHANGELOG-ENTRY:END -->",
      ),
      proposal.replace(
        "Entry Deletion Range End-Exclusive Offset: 1109",
        "Entry Deletion Range End-Exclusive Offset: 1108",
      ),
      proposal.replace(
        "## Conceptual System Architecture v1.0 - Lifecycle Consistency Correction Freeze",
        "## Wrong Lifecycle Correction Heading",
      ),
    ]) {
      expectSemanticFailure(mutation, "changelog-isolation");
    }
  });

  test("classifies extra, omitted, reordered, responsibility, and nine/thirteen-mixed registries", () => {
    const nine = EX3_NINE_PATH_CORRECTION.join("\n");
    for (const mutation of [
      proposal.replace(nine, `${nine}\ndocs/unauthorized.md`),
      proposal.replace(nine, EX3_NINE_PATH_CORRECTION.slice(1).join("\n")),
      proposal.replace(
        nine,
        [...EX3_NINE_PATH_CORRECTION].reverse().join("\n"),
      ),
      proposal.replace(nine, FINAL_CLOSURE_PATHS.join("\n")),
    ]) {
      expectSemanticFailure(mutation, "nine-paths");
    }
    expectSemanticFailure(
      proposal.replace(
        "1. Replace the EX2 LifecycleCorrectionReview whole document exactly",
        "1. Retain the stale EX2 LifecycleCorrectionReview",
      ),
      "nine-responsibilities",
    );
    expectSemanticFailure(
      proposal.replace(
        "The nine-path correction intent is not the thirteen-path final closure diff",
        "The nine-path correction intent equals the thirteen-path final closure diff",
      ),
      "thirteen-boundary",
    );
  });

  test("rejects any proposal attempt to apply a current correction target", () => {
    expect(proposal).toContain(
      "does not change any current target, fact, authority, or lifecycle state",
    );
    expect(
      validatesTask3ChangedPaths(
        "TASK3_TEST_REMEDIATION",
        currentTask3TestRemediationPaths(),
      ),
    ).toBe(true);
    for (const path of EX3_NINE_PATH_CORRECTION) {
      if (
        path === "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md" ||
        path === "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md"
      ) continue;
      expect(commitFile(TASK3_PARENT, path)).toBe(commitFile(TASK2_PARENT, path));
    }
  });
});

describe("CSA-V1-EX4 independent authorization-chain remediation review", () => {
  const review = commitFile(TASK3_REVIEW_CHECKPOINT, REVIEW_PATH);
  const proposal = read(PROPOSAL_PATH);

  test("exists and parses every PASS review requirement semantically", () => {
    expect(existsSync(REVIEW_PATH)).toBe(true);
    expect(semanticReviewFailures(review)).toEqual([]);
    expect(semanticReviewFailures.toString()).not.toContain("sha256(");
    expect(semanticReviewFailures.toString()).not.toContain(
      "immutableReviewIdentityMatches",
    );
  });

  test("keeps review identity separate and rejects adversarial Buffer mutations", () => {
    const candidate = Buffer.from(review);
    const firstAdd = firstAdds(REVIEW_PATH);
    const committed =
      firstAdd.length === 1 ? commitBuffer(firstAdd[0]!, REVIEW_PATH) : candidate;
    expect(immutableReviewIdentityMatches(candidate, committed)).toBe(true);
    const insert = (source: Buffer, index: number, bytes: Buffer) =>
      Buffer.concat([source.subarray(0, index), bytes, source.subarray(index)]);
    const mutate = (source: Buffer, index: number) => {
      const result = Buffer.from(source);
      result[index] = result[index] === 0x58 ? 0x59 : 0x58;
      return result;
    };
    for (const mutation of [
      mutate(candidate, 0),
      mutate(candidate, Math.floor(candidate.length / 2)),
      mutate(candidate, candidate.length - 2),
      insert(candidate, 0, Buffer.from("X")),
      insert(candidate, candidate.length, Buffer.from("\nextra")),
      Buffer.from(review.replaceAll("\n", "\r\n")),
    ]) {
      expect(immutableReviewIdentityMatches(mutation, committed)).toBe(false);
    }
  });

  test("binds the revised proposal blob and exact Task 3 first-add history", () => {
    expect(sha256(proposal)).toBe(REVISED_PROPOSAL_SHA256);
    expect(proposalRevisionCommits()).toEqual([REVISED_PROPOSAL_CHECKPOINT]);
    expect(commitFile(REVISED_PROPOSAL_CHECKPOINT, PROPOSAL_PATH)).toBe(
      proposal,
    );
    expect(git("rev-parse", `${REVISED_PROPOSAL_CHECKPOINT}^`)).toBe(
      HISTORICAL_PROPOSAL_CHECKPOINT,
    );
    expect(
      changedPaths(HISTORICAL_PROPOSAL_CHECKPOINT, REVISED_PROPOSAL_CHECKPOINT),
    ).toEqual([...TASK2_PATHS].sort());
    for (const commit of [
      "49011d98c01513a5a0651a93cb1b16ee2ba6ceae",
      TASK3_PARENT,
    ]) {
      expect(commitFile(commit, PROPOSAL_PATH)).toBe(proposal);
    }

    const commits = firstAdds(REVIEW_PATH);
    if (commits.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(TASK3_PARENT);
      expect(worktreePaths()).toEqual([...TASK3_PATHS].sort());
      return;
    }
    expect(commits).toHaveLength(1);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(TASK3_PARENT);
    expect(changedPaths(TASK3_PARENT, commits[0]!)).toEqual(
      [...TASK3_PATHS].sort(),
    );
    expect(review).toBe(commitFile(commits[0]!, REVIEW_PATH));
  });

  test("rejects fake PASS, authority widening, missing evidence, and altered risks semantically", () => {
    for (const [mutation, failure] of [
      [review.replace("Critical Findings: 0", "Critical Findings: 1"), "preamble"],
      [review.replace("Important Findings: 0", "Important Findings: 1"), "preamble"],
      [
        review.replace(REVISED_PROPOSAL_SHA256, "0".repeat(64)),
        "preamble",
      ],
      [
        review.replace("Implementation Authority: NONE", "Implementation Authority: GRANTED"),
        "preservation-authority",
      ],
      [
        review.replace(CANONICAL_SHA256, "1".repeat(64)),
        "preservation-authority",
      ],
      [
        review.replace(
          "Dashboard: CBP4 remains the exact and only Allowed Next Step",
          "Dashboard: M7 is now Allowed Next Step",
        ),
        "preservation-authority",
      ],
      [
        review.replace(
          "User Final Refreeze Confirmation: PENDING",
          "User Final Refreeze Confirmation: CONFIRMED",
        ),
        "preamble",
      ],
      [
        review.replace(
          "| D — Missing CHANGELOG isolation |",
          "| D — CHANGELOG evidence omitted |",
        ),
        "defect-evidence",
      ],
      [
        review.replace(
          "this review independently re-read",
          "this review did not independently re-read",
        ),
        "complete-review-registry",
      ],
      [
        review.replace(
          "1. Verification depends on the required Git objects",
          "1. Verification does not depend on Git objects",
        ),
        "residual-risks",
      ],
    ] as const) {
      expect(semanticReviewFailures(mutation)).toContain(failure);
    }
  });

  test("scans first, middle, last, negation, numeric, authority, risk, and decision semantics", () => {
    for (const mutation of [
      review.replace(
        "# Conceptual System Architecture v1 Authorization Chain Remediation Independent Review",
        "# Unreviewed Authorization Chain Remediation",
      ),
      review.replace(
        "this review independently re-read",
        "this review did not independently re-read",
      ),
      review.replace(
        "exactly nine ordered responsibilities",
        "exactly eight ordered responsibilities",
      ),
      review.replace(
        "The externally supplied confirmations are the authority",
        "The externally supplied confirmations are not the authority",
      ),
      review.replace(
        "shallow or rewritten history must fail closed",
        "shallow or rewritten history may pass",
      ),
      review.replace(
        "Suitable only to proceed to CSA-V1-EX4 Task 4 mechanical ReviewBaseline.",
        "Suitable to proceed directly to CSA-V1-EX4 Task 6.",
      ),
      review.replace(
        "This decision does not authorize correction application",
        "This decision authorizes correction application",
      ),
    ]) {
      expect(semanticReviewFailures(mutation)).toContain(
        "complete-review-registry",
      );
    }
  });

  test("locks complete nine and thirteen path registries and rejects path mutations", () => {
    expect(exactBlock(review, "REVIEW-EX3-NINE-PATHS").split("\n")).toEqual(
      EX3_NINE_PATH_CORRECTION,
    );
    expect(
      exactBlock(review, "REVIEW-FINAL-THIRTEEN-PATHS").split("\n"),
    ).toEqual(FINAL_CLOSURE_PATHS);
    for (const [label, paths, failure] of [
      ["REVIEW-EX3-NINE-PATHS", EX3_NINE_PATH_CORRECTION, "nine-paths"],
      ["REVIEW-FINAL-THIRTEEN-PATHS", FINAL_CLOSURE_PATHS, "thirteen-paths"],
    ] as const) {
      const serialized = exactBlock(review, label);
      for (const mutation of [
        review.replace(serialized, `${serialized}\ndocs/unauthorized.md`),
        review.replace(serialized, paths.slice(1).join("\n")),
        review.replace(serialized, [...paths].reverse().join("\n")),
      ]) {
        expect(semanticReviewFailures(mutation)).toContain(failure);
      }
    }
  });

  test("preserves all correction targets and rejects extra or early mutation path sets", () => {
    const absentAtBaseline = new Set([
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md",
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
    ]);
    for (const path of EX3_NINE_PATH_CORRECTION) {
      if (absentAtBaseline.has(path)) {
        expect(() => commitFile(TASK3_REVIEW_CHECKPOINT, path)).toThrow();
      } else {
        expect(commitFile(TASK3_REVIEW_CHECKPOINT, path)).toBe(
          commitFile(TASK2_PARENT, path),
        );
      }
    }
    const reviewCommit = firstAdds(REVIEW_PATH)[0]!;
    const committedTask3Paths = git(
      "diff-tree",
      "--no-commit-id",
      "--name-only",
      "-r",
      TASK3_PARENT,
      reviewCommit,
    ).split("\n");
    expect(
      validatesTask3ChangedPaths("TASK3_REVIEW", committedTask3Paths),
    ).toBe(true);
    for (const mutation of [
      [...TASK3_PATHS, "docs/unauthorized.md"],
      TASK3_PATHS.slice(1),
      [...TASK3_PATHS].reverse(),
      [...TASK3_PATHS, EX3_NINE_PATH_CORRECTION[0]],
    ]) {
      expect(validatesTask3ChangedPaths("TASK3_REVIEW", mutation)).toBe(false);
    }
    const remediationPaths = currentTask3TestRemediationPaths();
    expect(
      validatesTask3ChangedPaths("TASK3_TEST_REMEDIATION", remediationPaths),
    ).toBe(true);
    expect(
      validatesCompleteTask3History(
        git("rev-parse", `${reviewCommit}^`),
        committedTask3Paths,
        git("rev-parse", `${TASK4_PARENT}^`),
        remediationPaths,
      ),
    ).toBe(true);
    const mutations: ReadonlyArray<
      readonly [string, readonly string[], string, readonly string[]]
    > = [
      ["0".repeat(40), committedTask3Paths, TASK3_REVIEW_CHECKPOINT, remediationPaths],
      [TASK3_PARENT, [...committedTask3Paths, "docs/unauthorized.md"], TASK3_REVIEW_CHECKPOINT, remediationPaths],
      [TASK3_PARENT, committedTask3Paths.slice(1), TASK3_REVIEW_CHECKPOINT, remediationPaths],
      [TASK3_PARENT, [...committedTask3Paths].reverse(), TASK3_REVIEW_CHECKPOINT, remediationPaths],
      [TASK3_PARENT, committedTask3Paths, "0".repeat(40), remediationPaths],
      [TASK3_PARENT, committedTask3Paths, TASK3_REVIEW_CHECKPOINT, [...remediationPaths, "docs/unauthorized.md"]],
      [TASK3_PARENT, committedTask3Paths, TASK3_REVIEW_CHECKPOINT, []],
    ];
    for (const mutation of mutations) {
      expect(validatesCompleteTask3History(...mutation)).toBe(false);
    }
  });

  test("preserves current authority, canonical, Dashboard, MDS, old records, and Roadmap byte zero", () => {
    expect(reviewGapCommits()).toEqual([CURRENT_AUTHORITY_CHECKPOINT]);
    expect(commitFile(TASK3_PARENT, EX4_EXCEPTION)).toBe(
      commitFile(TASK3_REVIEW_CHECKPOINT, EX4_EXCEPTION),
    );
    expect(sha256(read("docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md"))).toBe(
      CANONICAL_SHA256,
    );
    for (const path of [
      "docs/MilestoneDashboard.md",
      "docs/RMP-Module-Development-Standard.md",
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
    ]) {
      expect(commitFile(TASK3_REVIEW_CHECKPOINT, path)).toBe(
        commitFile(TASK3_PARENT, path),
      );
    }
    expect(read(ROADMAP_PATH).charCodeAt(0)).toBe(
      commitFile(TASK3_PARENT, ROADMAP_PATH).charCodeAt(0),
    );
    expect(
      section(read("docs/MilestoneDashboard.md"), "## Allowed Next Step"),
    ).toBe("- Growth Path AI (CBP4)");
    expect(hasForbiddenAuthority(review)).toBe(false);
    if (existsSync(REVIEW_BASELINE_PATH)) {
      expect(read(REVIEW_BASELINE_PATH)).toContain("Review Status: PASS");
      expect(read(REVIEW_BASELINE_PATH)).toContain(
        "User Final Refreeze Confirmation: PENDING",
      );
    }
    expect(() => commitFile(TASK3_REVIEW_CHECKPOINT, FREEZE_RECORD_PATH)).toThrow();
  });
});

describe("CSA-V1-EX4 immutable mechanical ReviewBaseline", () => {
  const baseline = existsSync(REVIEW_BASELINE_PATH)
    ? read(REVIEW_BASELINE_PATH)
    : "";

  test("requires the complete non-authoritative ReviewBaseline semantic registry", () => {
    expect(existsSync(REVIEW_BASELINE_PATH)).toBe(true);
    expect(semanticReviewBaselineFailures(baseline)).toEqual([]);
    expect(semanticReviewBaselineFailures.toString()).not.toContain("sha256(");
    expect(semanticReviewBaselineFailures.toString()).not.toContain(
      "immutableReviewBaselineIdentityMatches",
    );
  });

  test("resolves the unique first-add from exact prebaseline and exact two-path boundary", () => {
    const commits = firstAdds(REVIEW_BASELINE_PATH);
    if (commits.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(TASK4_PARENT);
      expect(worktreePaths()).toEqual([...TASK4_PATHS].sort());
      return;
    }
    expect(commits).toHaveLength(1);
    const checkpoint = commits[0]!;
    const parent = git("rev-parse", `${checkpoint}^`);
    const paths = changedPaths(parent, checkpoint);
    expect(validatesTask4CommitBoundary(parent, paths)).toBe(true);
    const exceptionLines = read(EX4_EXCEPTION).split("\n");
    if (
      exceptionLines.includes("Status: APPROVED") &&
      exceptionLines.includes("Final Refreeze Confirmation: PENDING")
    ) {
      expect(checkpoint).toBe(git("rev-parse", "HEAD"));
    }
    expect(commitFile(checkpoint, REVIEW_BASELINE_PATH)).toBe(baseline);
    expect(firstAdds(REVIEW_BASELINE_PATH)).toEqual([checkpoint]);
  });

  test("keeps baseline identity separate and immutable after unique first-add", () => {
    const candidate = Buffer.from(baseline);
    const firstAdd = firstAdds(REVIEW_BASELINE_PATH);
    const committed =
      firstAdd.length === 1
        ? commitBuffer(firstAdd[0]!, REVIEW_BASELINE_PATH)
        : candidate;
    expect(immutableReviewBaselineIdentityMatches(candidate, committed)).toBe(
      true,
    );
    const mutate = (source: Buffer, index: number) => {
      const result = Buffer.from(source);
      result[index] = result[index] === 0x58 ? 0x59 : 0x58;
      return result;
    };
    const insert = (source: Buffer, index: number, bytes: Buffer) =>
      Buffer.concat([source.subarray(0, index), bytes, source.subarray(index)]);
    for (const mutation of [
      mutate(candidate, 0),
      mutate(candidate, Math.floor(candidate.length / 2)),
      mutate(candidate, candidate.length - 2),
      insert(candidate, 0, Buffer.from("X")),
      insert(candidate, candidate.length, Buffer.from("\nextra")),
      Buffer.from(baseline.replaceAll("\n", "\r\n")),
    ]) {
      expect(
        immutableReviewBaselineIdentityMatches(mutation, committed),
      ).toBe(false);
    }
  });

  test("binds current proposal and PASS review bytes plus complete Task 3 history", () => {
    const reviewBaselineAdds = firstAdds(REVIEW_BASELINE_PATH);
    expect(reviewBaselineAdds).toEqual([
      "7df6f77ccdd8e5bd77677d487f25595b968b616b",
    ]);
    const reviewBaseline = reviewBaselineAdds[0]!;
    expect(sha256(read(PROPOSAL_PATH))).toBe(REVISED_PROPOSAL_SHA256);
    expect(git("rev-parse", `HEAD:${PROPOSAL_PATH}`)).toBe(
      "d6ca18a987275d1d4905ab79aa538b649ed033ae",
    );
    expect(sha256(commitFile(TASK4_PARENT, REVIEW_PATH))).toBe(REVIEW_SHA256);
    expect(git("rev-parse", `${reviewBaseline}:${REVIEW_PATH}`)).toBe(
      "50f8ede916f786c1ff718dd2efd9fcd886de6f81",
    );
    expect(git("rev-parse", `HEAD:${REVIEW_PATH}`)).not.toBe(
      "50f8ede916f786c1ff718dd2efd9fcd886de6f81",
    );
    expect(firstAdds(REVIEW_PATH)).toEqual([TASK3_REVIEW_CHECKPOINT]);
    expect(git("rev-parse", `${TASK3_REVIEW_CHECKPOINT}^`)).toBe(TASK3_PARENT);
    expect(changedPaths(TASK3_PARENT, TASK3_REVIEW_CHECKPOINT)).toEqual(
      [...TASK3_PATHS].sort(),
    );
    expect(git("rev-parse", `${TASK4_PARENT}^`)).toBe(
      TASK3_REVIEW_CHECKPOINT,
    );
    expect(changedPaths(TASK3_REVIEW_CHECKPOINT, TASK4_PARENT)).toEqual([
      EX4_TEST,
    ]);
    expect(commitFile(TASK4_PARENT, REVIEW_PATH)).toBe(
      commitFile(TASK3_REVIEW_CHECKPOINT, REVIEW_PATH),
    );
  });

  test("inherits Event D protected evidence rather than historical authority bytes", () => {
    expect(reviewGapCommits()).toEqual([CURRENT_AUTHORITY_CHECKPOINT]);
    const reviewBaselineAdds = firstAdds(REVIEW_BASELINE_PATH);
    expect(reviewBaselineAdds).toEqual([
      "7df6f77ccdd8e5bd77677d487f25595b968b616b",
    ]);
    const reviewBaseline = reviewBaselineAdds[0]!;
    const finalClosureTargets = new Set([
      EX4_EXCEPTION,
      POLICY_PATH,
      ROADMAP_PATH,
      EX3_TEST,
      EX2_LIFECYCLE_TEST,
    ]);
    const protectedBlobMatches = (
      sourceCommit: string,
      path: string,
      expectedBlob: string,
    ) => git("rev-parse", `${sourceCommit}:${path}`) === expectedBlob;
    for (const [path, blob, digest] of [
      [EX4_EXCEPTION, "3e7c87842a0b7c0ac689d5dd50300f3e5f31f558", "405764d24ea22cb6e634c1679e01b4e63d89edc70f2f3cf47d1ce15cfca35b56"],
      [EX4_PLAN, "93dfa88b7e6c4f4977ad3987110e1fc8ddd56ae9", "dd7b1a28b71d88cff5309f5c5cb1dcf9f19746d35a6985e10749e7905250dd87"],
      [POLICY_PATH, "77e5a63948bf9cf278baabdd2eacd33813f83197", "a2956aa7245236908291178b17e7c1d0dc17d7d98a5055cd2da785427bf9ffaf"],
      [ROADMAP_PATH, "1ca84f86810a99511b3eb783cf81a407d20258d1", "8118f98c01a98f81da34f968d5e787bf0ba9bee0f31e70ed9c888a59322a9584"],
      [EX3_TEST, "f361076a836188281497b2fb5125dd36adb668a7", "4d40ad121fbc839bb19d0b0cc3cefe640fbcfce039fda5e674b43655c739703b"],
      [EX2_LIFECYCLE_TEST, "ad6f30b7f001458cd4f9d2ebb4558b78052eb159", "bd8288163f21f6d4de88807d3846b7657dff3c6b16ea517764c37338c18193db"],
    ] as const) {
      expect(protectedBlobMatches(reviewBaseline, path, blob)).toBe(true);
      expect(protectedBlobMatches("HEAD", path, blob)).toBe(
        !finalClosureTargets.has(path),
      );
      expect(sha256(commitFile(reviewBaseline, path))).toBe(digest);
      expect(commitFile(reviewBaseline, path)).toBe(
        commitFile(CURRENT_AUTHORITY_CHECKPOINT, path),
      );
    }
    expect(sha256(section(commitFile("7df6f77ccdd8e5bd77677d487f25595b968b616b", POLICY_PATH), HEADING))).toBe(
      "8fbe098ae820d02e1cfb713d6e336155badd404dd8952c07e0ba4edff99ce286",
    );
    expect(sha256(section(commitFile("7df6f77ccdd8e5bd77677d487f25595b968b616b", ROADMAP_PATH), HEADING))).toBe(
      "b61567db06dccbaa097b8f00b518ffb50066fe038a9b8894d287725765f36d62",
    );
  });

  test("preserves V1-V4 records, canonical governance files, and old Freeze Records", () => {
    for (const [path, firstAdd, blob, digest] of [
      ["docs/CSA-V1-EX3-AuthorizationBaseline.md", "097851150137effdb1a1f777987cf98401cbf593", "ddd70cc5d997cae8ea442dd0888a22f8387aae61", "1be6887855161f16e26b1b61a8a6cd1612bacf2f2045a506b16030cbb3bb6c38"],
      ["docs/CSA-V1-EX3-AuthorizationBaselineV2.md", "3547d65c7bfc951d6b4535ec6c2abdbdbf34cfd1", "c2ea36e88d0c75b932f2a2eb6d3ced33d732a9f6", "b471209483e919e919a663ed1f13b7b4887bcfb430e3c13a23fb379828719eae"],
      ["docs/CSA-V1-EX3-AuthorizationBaselineV3.md", "1c1fc4aa49fa806e59219cd04815a201bdbaea73", "35b4f4600c67c18c39a8f630c5b5b3adabbc0ad8", "9935c12126ec56bd9006a1d74ee4e2148104248c5816eaffd6aafca51b9505c6"],
      ["docs/CSA-V1-EX3-AuthorizationBaselineV4.md", "65e8c8830e4fecc4b4fd76afa28f585827b97551", "b1f201ab1717beb292727f22f1700f88a2c69c2c", "d922333e4c0798f8c80367f3b3ea554edecd11f5f307293d2bb36a12f2d82870"],
    ] as const) {
      expect(firstAdds(path)).toEqual([firstAdd]);
      expect(git("rev-parse", `HEAD:${path}`)).toBe(blob);
      expect(sha256(read(path))).toBe(digest);
    }
    for (const [path, blob, digest] of [
      ["docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md", "6cf5e36d7d23b0f6aaeb2ea391d0346d0de1aa80", CANONICAL_SHA256],
      ["docs/MilestoneDashboard.md", "a98d32f45ac78d7de7972d2bf0ae0c2a14ff1946", "cef8fed959114443f5d08d5aa18bd4f73d80a6b39c9df7961cf89ad36e570964"],
      ["docs/RMP-Module-Development-Standard.md", "a061b555c185bd8d2e020ae15a9ad886c6780e4d", "f6991de5cf4b2c01fbac8a53ba05102dc5f50262a442f2e59d8bcc68f2418ec9"],
      ["docs/ConceptualSystemArchitectureV1FreezeRecord.md", "0e94663f36da9a0d0a148b26250a9e187f9ac54d", "5bc20a78f54781e2eaca0ec24243cb995b777d935b403231f9045e51a36396fd"],
      ["docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md", "26e2bac8474ab6a1e527dfcf84f54335fcf9c05e", "22eaaae176e7f1fa479314a783e2a5ef5c411e95604c20b365c56f4ca5ab1dff"],
    ] as const) {
      expect(git("rev-parse", `HEAD:${path}`)).toBe(blob);
      expect(sha256(read(path))).toBe(digest);
      expect(read(path)).toBe(commitFile(TASK4_PARENT, path));
    }
    expect(
      section(read("docs/MilestoneDashboard.md"), "## Allowed Next Step"),
    ).toBe("- Growth Path AI (CBP4)");
  });

  test("rejects wrong status, hashes, authority, confirmation, self-authority, and parent redefinition", () => {
    for (const [mutation, failure] of [
      [baseline.replace("Status: READY / IMMUTABLE", "Status: DRAFT"), "preamble"],
      [baseline.replace(REVISED_PROPOSAL_SHA256, "0".repeat(64)), "preamble"],
      [baseline.replace(REVIEW_SHA256, "1".repeat(64)), "preamble"],
      [baseline.replace("Implementation Authority: NONE", "Implementation Authority: GRANTED"), "implementation-authority"],
      [baseline.replace("User Final Refreeze Confirmation: PENDING", "User Final Refreeze Confirmation: CONFIRMED"), "final-confirmation"],
      [baseline.replace("Event D is the external authority", "This ReviewBaseline is the external authority"), "external-authority"],
      [baseline.replace("resolved externally and uniquely from Git history", "defined by this record"), "closure-boundary"],
      [baseline.replace("immutable forever", "mutable during Task 6"), "closure-boundary"],
      [baseline.replace("`3e7c87842a0b7c0ac689d5dd50300f3e5f31f558`", "`0000000000000000000000000000000000000000`"), "protected-evidence"],
      [`${baseline}\n\ndocs/unauthorized.md`, "complete-baseline-registry"],
    ] as const) {
      expect(semanticReviewBaselineFailures(mutation)).toContain(failure);
    }
  });

  test("rejects extra paths, wrong parent, and intervening commits non-vacuously", () => {
    expect(
      validatesTask4CommitBoundary(TASK4_PARENT, [...TASK4_PATHS].sort()),
    ).toBe(true);
    for (const [parent, paths] of [
      [TASK3_REVIEW_CHECKPOINT, [...TASK4_PATHS].sort()],
      ["0".repeat(40), [...TASK4_PATHS].sort()],
      [TASK4_PARENT, [EX4_TEST]],
      [TASK4_PARENT, [...TASK4_PATHS, "docs/unauthorized.md"].sort()],
      [TASK4_PARENT, [...TASK4_PATHS].reverse()],
    ] as const) {
      expect(validatesTask4CommitBoundary(parent, paths)).toBe(false);
    }
  });

  test("changes no Task 6 target and leaves closure artifacts absent and final confirmation pending", () => {
    const absentAtParent = new Set([
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md",
      "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
    ]);
    for (const path of EX3_NINE_PATH_CORRECTION) {
      if (absentAtParent.has(path)) {
        expect(() => commitFile("7df6f77ccdd8e5bd77677d487f25595b968b616b", path)).toThrow();
      } else {
        expect(commitFile("7df6f77ccdd8e5bd77677d487f25595b968b616b", path)).toBe(
          commitFile(TASK4_PARENT, path),
        );
      }
    }
    expect(() => commitFile("7df6f77ccdd8e5bd77677d487f25595b968b616b", FREEZE_RECORD_PATH)).toThrow();
    expect(() =>
      commitFile(
        "7df6f77ccdd8e5bd77677d487f25595b968b616b",
        "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
      ),
    ).toThrow();
    expect(commitFile("7df6f77ccdd8e5bd77677d487f25595b968b616b", EX4_EXCEPTION)).toContain("Status: APPROVED");
    expect(commitFile("7df6f77ccdd8e5bd77677d487f25595b968b616b", EX4_EXCEPTION)).toContain("Final Refreeze Confirmation: PENDING");
    expect(baseline).toContain(EXACT_FINAL_CONFIRMATION);
    expect(hasForbiddenAuthority(baseline)).toBe(false);
  });
});
