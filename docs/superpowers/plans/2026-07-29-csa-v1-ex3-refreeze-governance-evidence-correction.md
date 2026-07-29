# CSA v1 Refreeze Governance Evidence Correction Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Correct four governance-evidence defects found after the EX2 refreeze without changing the canonical architecture, its SHA-256, its semantics, or any implementation authority.

**Architecture:** `CSA-V1-EX3` is a governance-evidence-only Architecture Exception. Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation. After confirmation it atomically corrects the EX2 Review, removes the unpreauthorized second FreezePolicy section, hardens closure-parent and CHANGELOG isolation checks, registers one EX3 freeze record, and closes the pre-registered EX3 sections.

**Tech Stack:** Markdown governance records, Vitest acceptance tests, Git history and SHA-256 evidence.

---

## Frozen facts

- Corrected canonical commit: `284c2510cd1e6551b1ea99ff17ef0be0eb231473`.
- Required EX2 closure parent: `7709b48f93173db7e6f9b04ab17d830acd223cbd`.
- Corrected canonical SHA-256: `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e`.
- Proposal baseline: `0db357b2d95873b016878c698c277fe4a4d70a9a`.
- Original canonical freeze commit: `282f02fccef0cb9541b10d14e83895c59a8f9302`.
- Initial EX3 authorization commit: `5bfc4e2d3138a0274056ed935bdfbc66f8e49bed`; exact parent `284c2510cd1e6551b1ea99ff17ef0be0eb231473`.
- Final Task 1 EX2 lifecycle-test blob: `d46faa6c7b0f073779e788dc850a4afc4bf5f60f` at the initial EX3 authorization commit, after compatibility recognition was added.
- Original Freeze Record remains immutable.
- Dashboard remains `Growth Path AI (CBP4)`; Implementation Authority remains `NONE`.

## Exact defects

1. `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` contains post-closure contradictions: confirmed metadata with pending/future/not-applied body text.
2. EX2 closure commit added `## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen`, but its parent exception authorized only modification of the existing EX2 FreezePolicy section; the extra section must be removed, not retroactively ratified.
3. EX2 atomic-history regression must require the closure parent to equal exact review baseline `7709b48f93173db7e6f9b04ab17d830acd223cbd`.
4. CHANGELOG protection must prove the EX2 closure changed only the exact lifecycle correction entry and left the remainder byte-identical to its parent.

## File map

- `docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md` — narrow authorization and closure.
- `docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md` — this plan.
- `docs/CSA-V1-EX3-AuthorizationBaseline.md` — immutable external checkpoint for complete authorization files and the final Task 1 compatibility-test blob.
- `docs/CSA-V1-EX3-AuthorizationBaselineV2.md` — immutable superseding checkpoint for the corrected three-stage preconfirmation wording only.
- `docs/CSA-V1-EX3-AuthorizationBaselineV3.md` — immutable historical checkpoint for the V3 correction only.
- `docs/CSA-V1-EX3-AuthorizationBaselineV4.md` — sole FINAL CURRENT immutable preconfirmation authorization checkpoint.
- `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionProposal.md` — exact non-authoritative correction registry.
- `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md` — independent EX3 review.
- `docs/ConceptualSystemArchitectureV1GovernanceEvidenceReviewBaseline.md` — immutable external review checkpoint and hard closure-parent authority.
- `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md` — post-confirmation evidence.
- `tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts` — EX3 lifecycle protection.
- `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` — exact post-closure truth correction after confirmation.
- `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` — exact EX2 parent and CHANGELOG isolation after confirmation.
- `docs/FreezePolicy.md` — pre-register then close only one EX3 section; remove the unpreauthorized EX2 second section after confirmation.
- `docs/RMP-Roadmap.md` — pre-register then close only one EX3 section; byte-zero marker immutable.
- `docs/CHANGELOG.md` — one exact EX3 governance-evidence correction freeze entry after confirmation.

## Non-negotiable boundaries

- `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` is outside EX3 and must remain byte-for-byte unchanged.
- The corrected canonical SHA-256 remains exactly `1c2648d2...`.
- EX3 does not modify the EX2 proposal, EX2 correction Freeze Record, original Freeze Record, Product, Theory, Runtime, Kernel, Technical Architecture, Dashboard, MDS, source, dependencies, schema, API, UI, Prompt, persistence, deployment, M1–M6 or M7.
- EX3 never authorizes CBP4 implementation or any product implementation.
- The user's EX3 authorization is not the later governance-evidence correction freeze confirmation.
- AuthorizationBaseline and ReviewBaseline are external Git-history checkpoints. Closure metadata may only cross-check them and cannot define the expected closure parent.
- AuthorizationBaselineV2 supersedes only stale exclusivity wording and adds no authority beyond the already planned ReviewBaseline checkpoint.
- V1, V2, and V3 are immutable historical checkpoints only and have no present authority effect.
- AuthorizationBaselineV4 is the sole FINAL CURRENT preconfirmation authorization baseline; any future V5 requires fresh explicit user authorization.
- Final evidence correction, EX3 freeze record, confirmation and EX3 closure occur in one atomic commit.

### Task 1: Pre-authorize the exact EX3 correction scope

**Files:**
- Create: `docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md`
- Create: `tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts`
- Modify: `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/RMP-Roadmap.md`
- Include: `docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md`

- [ ] Write the dedicated test and verify RED because the EX3 record and named sections do not exist.
- [ ] Register exactly one pre-existing `## CSA-V1-EX3 Refreeze Governance Evidence Correction` section in FreezePolicy and Roadmap with `Status: APPROVED`, `Implementation Authority: NONE`, exact four defects, exact future paths, and no authority for a second frozen section.
- [ ] Narrowly update the existing EX2 lifecycle test to recognize only the exact pre-registered EX3 FreezePolicy/Roadmap sections, require their full exact bodies, and reject a changed heading/body, a second EX3 frozen section, an unrelated section, or widened authority without weakening any EX2 closure, history, SHA-256, CHANGELOG, or canonical invariant.
- [ ] Require before final confirmation: canonical, EX2 Review, both EX2 Freeze Records, Dashboard and the unpreauthorized FreezePolicy section remain unchanged from EX2 closure. The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority.
- [ ] Require after confirmation: only the exact Task 5 atomic paths may change and EX3 transitions to `APPROVED AND CLOSED`.
- [ ] Run the new test plus four existing architecture files; verify all five files GREEN, Dashboard and Roadmap byte-zero unchanged, and exactly the six Task 1 paths changed.
- [ ] Commit `docs: authorize refreeze governance evidence review`.

#### Task 1 quality checkpoint: Pin complete authorization files externally

**Exact files:**

```text
docs/CSA-V1-EX3-AuthorizationBaseline.md
docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md
docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md
tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts
```

- [ ] Resolve the unique first-add commit of the EX3 exception as exact initial authorization `5bfc4e2d3138a0274056ed935bdfbc66f8e49bed`; require parent `284c2510cd1e6551b1ea99ff17ef0be0eb231473` and exact six-path Task 1 diff.
- [ ] First-add AuthorizationBaseline in its immediate child and change exactly the four paths above.
- [ ] Historically record the initial authorization commit and six paths, the then-current exception and plan SHA-256 values, and EX2 lifecycle-test blob `d46faa6c7b0f073779e788dc850a4afc4bf5f60f` from the Task 1 checkpoint.
- [ ] Preserve the V1 record and its equality evidence as immutable history only. V1 has no present authority effect; selected historical metadata cannot define current authority.
- [ ] Commit `test: pin ex3 authorization and review baselines`.

#### Task 1 quality checkpoint V2: Supersede stale exclusivity wording

**Exact files:**

```text
docs/CSA-V1-EX3-AuthorizationBaselineV2.md
docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md
docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md
tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts
docs/FreezePolicy.md
docs/RMP-Roadmap.md
tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts
```

- [ ] Require the V2 first-add commit parent to equal `097851150137effdb1a1f777987cf98401cbf593` and its diff to equal the exact seven paths above.
- [ ] Preserve the original AuthorizationBaseline file and first-add blob as immutable historical evidence.
- [ ] Record final revised exception and plan SHA-256 values, exact revised EX3 FreezePolicy/Roadmap section and body SHA-256 values, the historical final Task 1 EX2 lifecycle-test blob, and the new final V2 compatibility-test blob.
- [ ] Correct preconfirmation to exactly three ordered stages: proposal, independent review, then mechanical ReviewBaseline checkpoint; dedicated-test changes may only lock those three stages. Reject a fourth artifact or omission of ReviewBaseline.
- [ ] State explicitly that V2 adds no authority beyond the ReviewBaseline stage already present in the V1 plan.
- [ ] Commit `docs: supersede ex3 authorization baseline wording`.

#### Task 1 quality checkpoint V3: Historical V3 authority correction

**Exact files:**

```text
docs/CSA-V1-EX3-AuthorizationBaselineV3.md
docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md
docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md
tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts
docs/FreezePolicy.md
docs/RMP-Roadmap.md
tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts
```

- [ ] Require the unique V3 first-add commit parent to equal `3547d65c7bfc951d6b4535ec6c2abdbdbf34cfd1` and its diff to equal the exact seven paths above.
- [ ] Preserve the V1 and V2 records and their Task 1/V2 compatibility blobs as immutable historical evidence only.
- [ ] Record the then-final exception and plan SHA-256 values, exact EX3 FreezePolicy/Roadmap section and body SHA-256 values, and the V3 EX2 lifecycle-test Git blob and SHA-256 as historical evidence.
- [ ] Preserve the V3 record and all seven V3 checkpoint blobs as immutable history. V3 governs no present authority bytes.
- [ ] Record that V3 permitted only the proposal, independent review, dedicated-test locking for those stages, and the later mechanical ReviewBaseline commit.
- [ ] Treat every former V3 final/current claim as superseded historical text, not a command over current files.
- [ ] Commit `docs: finalize ex3 authorization baseline`.

#### Task 1 quality checkpoint V4: Establish sole current authority

**Exact files:**

```text
docs/CSA-V1-EX3-AuthorizationBaselineV4.md
docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md
docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md
tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts
docs/FreezePolicy.md
docs/RMP-Roadmap.md
tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts
```

- [ ] Require the unique V4 first-add commit parent to equal `1c1fc4aa49fa806e59219cd04815a201bdbaea73` and its diff to equal the exact seven paths above.
- [ ] Record immutable V1/V2/V3 record SHA-256 values and Git blobs as historical evidence, plus final V4 exception/plan hashes, Policy/Roadmap EX3 section and body hashes, and old EX2 test blob/SHA-256.
- [ ] While `APPROVED`, bind the complete current exception and plan, exact Policy/Roadmap EX3 bodies, old EX2 test, and V1/V2/V3/V4 record blobs and hashes only to V4 evidence.
- [ ] Require the later ReviewBaseline commit to inherit every V4-protected blob and change only its record plus the dedicated EX3 test. Closure still resolves its parent from the unique ReviewBaseline first-add commit.
- [ ] AuthorizationBaselineV4 is the sole FINAL CURRENT preconfirmation authorization baseline. Any future V5 requires fresh explicit user authorization; no V5 may be created silently.
- [ ] Commit `docs: establish final ex3 authorization baseline`.

### Task 2: Create an exact non-authoritative evidence-correction proposal

**Files:**
- Create: `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionProposal.md`
- Modify: `tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts`

- [ ] Add exact proposal assertions and verify RED because the proposal is missing.
- [ ] Define a machine-applicable registry with exact unique sources and targets for every stale EX2 Review paragraph/field, including post-closure scope, evidence, residual risks and decision text.
- [ ] Define exact deletion of the complete unpreauthorized FreezePolicy section from its heading through the line before the next `##` heading; target is absence, not ratification.
- [ ] Define exact EX2 lifecycle-test additions: closure parent equals `7709b48...`; CHANGELOG entry extraction is exact; removing that exact entry from closure content yields parent CHANGELOG byte-for-byte; extra text inside or outside the entry fails.
- [ ] State no canonical mutation and no implementation authority.
- [ ] Add mutations for one stale Review sentence, a retained unauthorized section, a different approved parent, extra CHANGELOG content and widened authority.
- [ ] Run tests and commit `docs: propose refreeze governance evidence correction`.

Capture the full proposal baseline SHA.

### Task 3: Independently review EX3

**Files:**
- Create: `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md`
- Modify: `tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts`

- [ ] Independently verify all four defects, exact replacement/deletion applicability, no canonical change, exact parent binding, CHANGELOG isolation, pre-registered policy authority and atomic closure design.
- [ ] If Critical or Important findings exist, stop and return to Task 2.
- [ ] Add review assertions and verify RED because the record is missing.
- [ ] Create a PASS record with zero Critical/Important, proposal baseline, `User Governance Evidence Freeze Confirmation: PENDING`, `Implementation Authority: NONE`, transparent provenance and residual risks.
- [ ] Run the dedicated EX3 test plus the EX2 lifecycle, conceptual, technical v1.1 and PEI v3 tests.
- [ ] Commit `docs: review refreeze governance evidence correction`.

AuthorizationBaselineV4 is the sole current authorization checkpoint for every future Task 3 ReviewBaseline and Task 5 closure assertion; V1, V2, and V3 remain immutable historical evidence only.

After the independent review and explicit spec/quality approval, and before asking the user, create one mechanical checkpoint commit that first-adds the ReviewBaseline record and updates only the dedicated EX3 test.

```text
docs/ConceptualSystemArchitectureV1GovernanceEvidenceReviewBaseline.md
tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts
```

The ReviewBaseline records the proposal SHA-256, final review SHA-256, `Review Status: PASS`, `Architecture Exception: PASS`, and `Implementation Authority: NONE`.

- [ ] Require the checkpoint parent to contain the final independently reviewed PASS record and approved proposal.
- [ ] Resolve the unique ReviewBaseline first-add commit from Git history, require the exact two-path diff, and keep the ReviewBaseline blob immutable forever.
- [ ] While EX3 remains `APPROVED` after this checkpoint, require `HEAD` to equal the checkpoint so closure can only be its immediate child.

### Task 4: Present evidence and stop for explicit confirmation

Present the full forty-character SHA of the unique ReviewBaseline first-add checkpoint resolved from Git history. This external SHA, not review or FreezeRecord self-declaration, is the only authorized immediate parent for Task 5.

Ask exactly:

```text
是否确认应用 CSA-V1-EX3 已评审的重新冻结治理证据纠正，并将纠正后的治理证据重新冻结？
```

`继续`、此前的 `确认` 或 EX3 创建授权都不是本次冻结确认。

### Task 5: Atomically apply and freeze EX3 after explicit confirmation

**Prerequisite:** explicit affirmative answer to Task 4, with AuthorizationBaselineV4 as the sole current authorization checkpoint and the presented unique ReviewBaseline checkpoint still at `HEAD`.

**Exact files:**
- Modify: `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md`
- Modify: `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/CHANGELOG.md`
- Modify: `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md`
- Modify: `tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts`
- Modify: `docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md`
- Create: `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md`

- [ ] Add post-closure tests first. Verify content RED before applying the proposal.
- [ ] Apply the exact Review replacements, remove the exact unpreauthorized FreezePolicy section, bind EX2 closure parent to `7709b48...`, and prove exact CHANGELOG isolation.
- [ ] Create the EX3 freeze record with exact proposal/review baselines, corrected evidence-file SHA-256 values, the unchanged canonical SHA-256, four closed findings, CBP4, no implementation authority and a unique first-add atomic-history rule.
- [ ] Resolve the unique first-add ReviewBaseline commit directly from Git history and require the closure commit parent to equal it exactly. The FreezeRecord's review-baseline metadata is a cross-check only and must not define the expected parent.
- [ ] Change EX3 review confirmation to CONFIRMED, close EX3, update only its already pre-registered FreezePolicy/Roadmap sections, and add one exact CHANGELOG entry.
- [ ] Before commit, require every content assertion GREEN and exactly one expected RED for missing EX3 first-add history.
- [ ] Commit all nine exact paths once with `docs: correct and freeze refreeze governance evidence`.
- [ ] After commit, require all five architecture/governance test files GREEN; resolve the unique first-add EX3 Freeze Record commit and unique first-add ReviewBaseline commit independently, require the former's parent to equal the latter, verify exact paths, immediate-child and ancestor relationships, immutable ReviewBaseline blob, and all recorded SHA-256 values. Future `HEAD` may advance only after this closure.

### Task 6: Final verification and independent branch review

- [ ] Run `npm run lint`.
- [ ] Run `npx tsc --noEmit` and `npx tsc --noEmit -p tsconfig.planning.json`.
- [ ] Run the EX3, EX2 lifecycle, conceptual, technical v1.1 and PEI v3 tests.
- [ ] Run `npm run gate:planning:swiftdata` and `npm run gate`, restoring Dashboard to committed state if the generated gate rewrites it.
- [ ] Run `npm test` and the mandatory iOS Debug Build.
- [ ] If the known shared AJV mismatch remains, report it as an external blocker; do not change dependencies under EX3.
- [ ] Request final independent complete-branch review; require zero Critical and Important findings.
- [ ] Verify clean status, unchanged canonical SHA-256, unchanged Dashboard/byte-zero/original Freeze Records, and no source/dependency changes.
- [ ] Publication requires separate user authorization; never merge automatically.

## Self-review result

- Each of the four quality findings maps to an exact proposal and executable assertion.
- The unpreauthorized section is removed rather than retroactively authorized.
- EX3 pre-registers one mutable policy section before closure and forbids adding a second section.
- The canonical architecture is explicitly outside scope.
- No placeholder or unspecified implementation decision remains.
