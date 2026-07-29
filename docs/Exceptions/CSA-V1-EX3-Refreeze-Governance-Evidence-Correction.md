# CSA-V1-EX3 — Refreeze Governance Evidence Correction

Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

## 1. Authorization Boundary

The user's authorization to create and execute `CSA-V1-EX3` is not final `User Governance Evidence Freeze Confirmation`.

Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation.

The later confirmation question is exact:

```text
是否确认应用 CSA-V1-EX3 已评审的重新冻结治理证据纠正，并将纠正后的治理证据重新冻结？
```

`continue`, `继续`, an earlier confirmation, and the authorization to create or execute EX3 are not affirmative evidence for that question.

## 2. Frozen Facts

- EX2 closure commit: `284c2510cd1e6551b1ea99ff17ef0be0eb231473`.
- Required exact EX2 closure parent and independent-review baseline: `7709b48f93173db7e6f9b04ab17d830acd223cbd`.
- Corrected canonical SHA-256: `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e`.
- Original canonical freeze commit: `282f02fccef0cb9541b10d14e83895c59a8f9302`.
- `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` is forbidden under EX3.
- The canonical architecture, its semantics and SHA-256 remain unchanged. The original Freeze Record and EX2 correction Freeze Record remain immutable.
- Dashboard remains exact `Growth Path AI (CBP4)` and Implementation Authority remains `NONE`.

## 3. Exact Four Defects

1. The EX2 Review contains post-closure contradictions: confirmed metadata coexists with pending, future, and not-applied prose.
2. EX2 closure added the unpreauthorized second FreezePolicy section `## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen`; it must be removed, not retroactively ratified.
3. The EX2 lifecycle regression does not require closure commit `284c2510cd1e6551b1ea99ff17ef0be0eb231473` to have exact parent `7709b48f93173db7e6f9b04ab17d830acd223cbd`.
4. The EX2 CHANGELOG regression does not isolate the exact lifecycle-correction entry and prove that removing only that entry leaves its parent byte-for-byte unchanged.

These are governance-evidence defects only. They do not reopen or alter the corrected canonical content.

## 4. Exact Ordered Path Authorization

Only these paths and named responsibilities are authorized, in this order:

1. `docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md` — EX3 execution plan; finalized and pinned by the authorization-baseline fix, then immutable.
1. `docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md` — narrow EX3 authorization and, only in the confirmed atomic correction, transition from `APPROVED` to `APPROVED AND CLOSED`.
1. `docs/CSA-V1-EX3-AuthorizationBaseline.md` — immutable external checkpoint for the complete Task 1 authorization files and compatibility-test blob; first-added only in the exact four-path authorization-baseline fix commit.
1. `docs/CSA-V1-EX3-AuthorizationBaselineV2.md` — immutable superseding checkpoint that corrects only stale preconfirmation exclusivity wording without adding authority beyond the already planned ReviewBaseline stage.
1. `docs/CSA-V1-EX3-AuthorizationBaselineV3.md` — immutable historical checkpoint for the V3 correction; it is not current authority.
1. `docs/CSA-V1-EX3-AuthorizationBaselineV4.md` — sole FINAL CURRENT immutable preconfirmation authorization checkpoint.
1. `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionProposal.md` — exact non-authoritative correction proposal before final confirmation; immutable in the confirmed atomic correction.
1. `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md` — independent EX3 review before final confirmation, then confirmation metadata only in the confirmed atomic correction.
1. `docs/ConceptualSystemArchitectureV1GovernanceEvidenceReviewBaseline.md` — immutable external checkpoint first-added after independent review and spec/quality approval, before the user question; it is the hard closure-parent authority.
1. `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md` — new EX3 freeze evidence only after final confirmation and only in the confirmed atomic correction.
1. `tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts` — dedicated EX3 lifecycle protection; proposal/review protection before confirmation and exact closure protection in the confirmed atomic correction.
1. `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` — replace only the exact stale post-closure EX2 Review prose after final confirmation.
1. `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` — in Task 1 and V2 recognize only the exact pre-registered EX3 FreezePolicy/Roadmap bodies without weakening any EX2 invariant; after final confirmation add only exact EX2 closure-parent binding and exact CHANGELOG-entry isolation.
1. `docs/FreezePolicy.md` — pre-register and later update only this `## CSA-V1-EX3 Refreeze Governance Evidence Correction` section; after final confirmation remove the exact complete `## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen` section; no second EX3 frozen section.
1. `docs/RMP-Roadmap.md` — pre-register and later update only this `## CSA-V1-EX3 Refreeze Governance Evidence Correction` section; byte-zero remains immutable.
1. `docs/CHANGELOG.md` — add one exact EX3 governance-evidence correction freeze entry only in the confirmed atomic correction.

## 5. Pre-confirmation Preservation Rule

No other path, section, entry, or responsibility is authorized. Shared governance-file authorization is section- or entry-specific, never file-wide. No Product, Theory, Runtime, Kernel, Technical Architecture, Dashboard, MDS, source, dependency, schema, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, M7, CBP4 implementation, or other implementation work is authorized.

At `Status: APPROVED`, the canonical architecture, existing EX2 Review, original Freeze Record, EX2 correction Freeze Record, Dashboard, and exact unpreauthorized FreezePolicy section must remain byte-for-byte and Git-blob identical to closure `284c2510cd1e6551b1ea99ff17ef0be0eb231473`. The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority.

The unique first-add commit of this exception is exact initial authorization commit `5bfc4e2d3138a0274056ed935bdfbc66f8e49bed`; its parent is `284c2510cd1e6551b1ea99ff17ef0be0eb231473` and its diff equals the six Task 1 paths. The unique first-add commit of `docs/CSA-V1-EX3-AuthorizationBaseline.md` is its immediate child and changed exactly the AuthorizationBaseline, exception, plan, and dedicated EX3 test paths. That V1 checkpoint and its recorded equality evidence are immutable history only; no current file is required to equal the V1 checkpoint.

`docs/CSA-V1-EX3-AuthorizationBaselineV2.md` superseded only the stale two-stage exclusivity wording in the original AuthorizationBaseline checkpoint. It added no authority beyond the ReviewBaseline stage already authorized and planned before V2. Its unique first-add commit has parent `097851150137effdb1a1f777987cf98401cbf593` and changed exactly the seven V2 paths. The Task 1 and V2 compatibility blobs and the V1/V2 records remain immutable historical evidence only.

`docs/CSA-V1-EX3-AuthorizationBaselineV3.md` remains an immutable historical checkpoint. Its unique first-add commit has exact parent `3547d65c7bfc951d6b4535ec6c2abdbdbf34cfd1` and changed exactly the seven V3 checkpoint paths recorded there. Its former final/current claims are superseded by V4 and do not command any current file to equal V3.

`docs/CSA-V1-EX3-AuthorizationBaselineV4.md` is the sole current checkpoint. Its unique first-add commit must have exact parent `1c1fc4aa49fa806e59219cd04815a201bdbaea73` and change exactly the seven V4 checkpoint paths recorded in that immutable record. While EX3 remains `APPROVED`, the complete current exception and plan, exact EX3 FreezePolicy and Roadmap bodies, existing EX2 lifecycle test, and immutable V1/V2/V3/V4 record blobs and hashes must match the V4 evidence. AuthorizationBaselineV4 is the sole FINAL CURRENT preconfirmation authorization baseline. Any future V5 requires fresh explicit user authorization; no V5 may be created silently.

Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation. Current Freeze Records cannot change, no EX3 Freeze Record may exist, and the unpreauthorized section must remain present and unchanged until the confirmed atomic correction removes it.

## 6. Confirmed Atomic Closure Rule

Only after exact affirmative final confirmation may these exact nine Task 5 paths change:

```text
docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md
tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts
docs/FreezePolicy.md
docs/RMP-Roadmap.md
docs/CHANGELOG.md
docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md
tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts
docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md
docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md
```

All nine changes and the `APPROVED` to `APPROVED AND CLOSED` transition must occur together in one atomic commit. No subset, extra path, second closure commit, or canonical mutation is allowed.

Only the already pre-registered EX3 FreezePolicy and Roadmap sections may be updated; no second EX3 frozen section may be added. The exact complete unpreauthorized EX2 FreezePolicy section must be removed rather than ratified. CHANGELOG receives one exact isolated EX3 entry. The existing EX2 Review becomes post-closure truthful, and the existing EX2 lifecycle regression binds exact parent `7709b48f93173db7e6f9b04ab17d830acd223cbd` and exact CHANGELOG-entry isolation.

## 7. Durable External Checkpoints and Closure Evidence Rule

AuthorizationBaselineV4 is the sole current authorization checkpoint for every future Task 3 ReviewBaseline and Task 5 closure assertion; the V1, V2, and V3 records remain immutable historical evidence only. After the independent EX3 review and explicit spec/quality approval, but before asking the user, one mechanical checkpoint commit must first-add `docs/ConceptualSystemArchitectureV1GovernanceEvidenceReviewBaseline.md` and update only the dedicated EX3 test. That commit must inherit every V4-protected blob and cannot alter the exception, plan, EX3 Policy/Roadmap bodies, old EX2 test, or V1/V2/V3/V4 records. The immutable ReviewBaseline records the proposal SHA-256, final review SHA-256, `Review Status: PASS`, `Architecture Exception: PASS`, and `Implementation Authority: NONE`. Its unique Git first-add commit is the hard external review checkpoint. While EX3 remains `APPROVED` after that checkpoint, `HEAD` must equal the checkpoint; no intervening commit is allowed before closure. The closure parent is resolved from that ReviewBaseline checkpoint, never from an authorization record.

The dedicated EX3 regression must resolve exactly one Git first-add commit for `docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md`, allow legitimate future `HEAD` commits only after closure, require that closure commit to be an ancestor of current `HEAD`, require its exact parent to equal the unique first-add ReviewBaseline commit resolved from Git history, and require its changed paths to equal the exact nine-path Task 5 set. FreezeRecord metadata may cross-check that parent but cannot define or replace the expected parent. The ReviewBaseline file remains blob-immutable after its first-add commit, and closure must be its immediate child.

The closure evidence must bind all nine atomic changes, exact `APPROVED` to `APPROVED AND CLOSED` transition, corrected canonical SHA-256 `1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e`, unchanged canonical blob, unchanged Dashboard blob and CBP4 marker, Roadmap byte-zero, immutable original and EX2 Freeze Records, removal of the exact unpreauthorized section, one EX3 policy section, and Implementation Authority `NONE`.

## 8. Change Rule

EX3 grants governance-evidence correction authority only. It grants no implementation authority and does not alter Dashboard progression. Any change outside this exact exception requires a new Dashboard-authorized exception, independent review, explicit confirmation, regression protection, and atomic freeze evidence.
