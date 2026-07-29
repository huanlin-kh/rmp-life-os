# CSA-V1-EX4 EX3 Authorization Chain Remediation Plan

**Goal:** Replace the retroactive/self-bootstrap EX3 V1–V4 authorization chain with one prospective, externally authorized, non-self-expanding chain, then independently review and—only after exact final confirmation—atomically apply the already intended nine-path governance-evidence correction.

**Architecture Exception:** `CSA-V1-EX4`

Implementation Authority: NONE

Authorization Provenance Correction: CONFIRMED BEFORE CORRECTION

Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION

## Frozen boundary

- Event A: the first external `确认`, before any EX4 file modification, authorized EX4 creation/execution and the then-six-path initial draft.
- Event B: after work stopped on discovering the necessary seventh path, the second external `确认`, before that path changed, prospectively added the EX2 lifecycle test to form the seven-path initial commit.
- Event C: the third external `确认`, before any provenance-correction modification, authorizes only this one-time correction across the same seven paths.
- Event D: the fourth external `确认`, before any review-gap modification, authorizes only these two reviewed fixes across the same seven paths.
- Event A did not alone authorize the final seven paths. Events A and B together authorized historical initial checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee`; Event C authorized provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af`; Event D authorizes only this review-gap closure. None is final refreeze confirmation.
- Historical initial checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee` has parent `65e8c8830e4fecc4b4fd76afa28f585827b97551` and the exact seven Task 1 paths. Its provenance wording has the reviewed defect and has no current authority effect.
- Resolve historical provenance-correction checkpoint `e14d911a90719bc73c3e7244c75d89779adaf2af` from its unique marker after `b8318acd47bf11cca7c2576c008f883063baa8ee`. Its Event C text is valid historical evidence, but its bytes are not final current authority after Event D.
- Resolve the current prospective authority checkpoint from Git history as the unique first commit after `e14d911a90719bc73c3e7244c75d89779adaf2af` that introduces `Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION` in the EX4 exception, has exact parent `e14d911a90719bc73c3e7244c75d89779adaf2af`, and changes the same seven paths. Event D authorizes it; marker/prose/test/commit do not self-authorize.
- EX3 AuthorizationBaseline V1–V4, including commit `65e8c8830e4fecc4b4fd76afa28f585827b97551`, are immutable historical evidence with current authorization effect `NONE`.
- After the one-time review-gap closure checkpoint, the complete exception, this plan, and exact EX4 Policy/Roadmap sections are immutable until one final confirmed atomic closure. This plan never changes again.
- This correction opens no V2/V3/V4/V5, successor authorization baseline, second correction, or self-expanding checkpoint. If the corrected authorization is defective, stop and obtain new user authorization.
- Canonical, Dashboard, MDS, original Freeze Record, EX2 Freeze Record, Roadmap byte zero, CBP4, and Implementation Authority `NONE` remain unchanged.
- EX3 Task 2 remains prohibited during this Task 1.

## Task 1 — Establish prospective authorization and regression boundary

Exact paths:

```text
docs/Exceptions/CSA-V1-EX4-EX3-Authorization-Chain-Remediation.md
docs/FreezePolicy.md
docs/RMP-Roadmap.md
docs/superpowers/plans/2026-07-29-csa-v1-ex4-ex3-authorization-chain-remediation.md
tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts
tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts
tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts
```

- Write the EX4 acceptance test first and observe meaningful RED.
- Create the complete exception and plan, pre-register exactly one EX4 section in FreezePolicy and Roadmap, and make the minimal EX3-test compatibility adjustment that treats V1–V4 as historical while preserving all canonical/history invariants.
- Narrowly update the EX2 lifecycle test to recognize only the complete exact EX4 Policy/Roadmap bodies by removing those sections before baseline comparison, and reject heading/body changes, duplicate EX4 sections, unrelated sections, and authority widening without weakening any existing invariant.
- Do not create any proposal, review, ReviewBaseline, or Freeze Record and do not apply any of the four corrections.
- Run the required targeted regressions, inspect the exact diff, verify hashes/byte zero/CBP4/IA, and commit once as `docs: authorize ex3 authorization chain remediation`.

## Task 2 — Create the non-authoritative proposal

Exact paths:

```text
docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationProposal.md
tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts
```

Define the mechanical four-defect and exact nine-path correction. The proposal is non-authoritative and immutable after commit. Do not change any target evidence.

## Task 3 — Independently review

Exact paths:

```text
docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReview.md
tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts
```

Require independent PASS review with zero Critical/Important findings. Verify prospective authorization, exact paths, proposal applicability, no canonical or fact-authority change, CBP4, and Implementation Authority `NONE`. Stop for new user authorization if the Task 1 authorization is defective; never repair it under itself.

## Task 4 — Create the mechanical ReviewBaseline

Exact paths:

```text
docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReviewBaseline.md
tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts
```

First-add one immutable baseline after PASS review. Resolve it from Git unique first-add history. Record proposal/review SHA-256, PASS status, Architecture Exception PASS, and Implementation Authority NONE. Its commit must inherit the complete exception, complete plan, exact Policy EX4 body, exact Roadmap EX4 body, EX3 and EX2 compatibility tests, historical V1–V4 records, canonical, Dashboard, and both Freeze Records from the current review-gap closure checkpoint resolved by the Event D marker—not from historical `b8318acd47bf11cca7c2576c008f883063baa8ee` or `e14d911a90719bc73c3e7244c75d89779adaf2af`. It becomes the only hard final-closure parent. No later record may redefine it.

## Task 5 — Stop for exact final confirmation

Present the full ReviewBaseline first-add SHA. No file changes are allowed. Ask exactly:

```text
是否确认应用 CSA-V1-EX4 已独立评审的 EX3 授权链修复与九路径治理证据纠正，并一次性原子关闭和重新冻结 CSA-V1-EX3 / CSA-V1-EX4？
```

The earlier `确认` is not an answer to this question.

## Task 6 — One final confirmed atomic closure

Preserve the exact nine-path correction intent:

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

Exact final atomic closure paths:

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
docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReview.md
tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts
docs/Exceptions/CSA-V1-EX4-EX3-Authorization-Chain-Remediation.md
docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationFreezeRecord.md
```

The unique ReviewBaseline first-add commit must be the exact immediate parent. Apply all thirteen changes together, close EX3/EX4, create both pre-authorized Freeze Records, update only existing Policy/Roadmap sections, and preserve canonical/Dashboard/old Freeze Records/byte zero/CBP4/IA invariants. No extra path or follow-up closure commit is allowed.

## Verification

At every stage run the dedicated EX4 test plus EX3, EX2 lifecycle, conceptual v1, technical v1.1, and PEI v3 regressions. Never run a gate that rewrites Dashboard during EX4. Do not install dependencies. Before every commit verify exact paths, `git diff --check`, canonical SHA-256, Dashboard identity, Roadmap byte zero, CBP4, and Implementation Authority `NONE`.
