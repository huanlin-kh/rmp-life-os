# CSA v1 Frozen Lifecycle Consistency Correction Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Correct stale candidate lifecycle prose in the frozen Conceptual System Architecture v1.0 and strengthen acceptance protection without changing architecture semantics or granting implementation authority.

**Architecture:** `CSA-V1-EX2` is a documentation-only Architecture Exception compatible with the Dashboard's unchanged `Growth Path AI (CBP4)` delivery gate. Before renewed user freeze confirmation, work is limited to an exception record, an exact correction proposal and an independent correction review; the frozen canonical document remains unchanged. After explicit confirmation, the reviewed corrections, exact acceptance assertions, exception closure and new correction freeze evidence are registered in one atomic commit.

**Tech Stack:** Markdown governance records, Vitest acceptance tests, Git atomic freeze history.

---

## File map

- `docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md` — narrow authorization and lifecycle.
- `docs/superpowers/plans/2026-07-29-csa-v1-ex2-frozen-lifecycle-correction.md` — this execution plan.
- `docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md` — exact reviewed replacement set; it does not alter canonical authority.
- `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` — independent review evidence.
- `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md` — post-confirmation correction freeze evidence.
- `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` — canonical lifecycle-only correction after renewed confirmation.
- `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` — exception/proposal/review/freeze lifecycle protection.
- `tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts` — exact twenty criteria, ADR status and stale-current-state regression protection after renewed confirmation.
- `docs/FreezePolicy.md` — only named EX2 authorization and correction-freeze sections.
- `docs/RMP-Roadmap.md` — only named EX2 section; byte-zero marker is immutable.
- `docs/CHANGELOG.md` — only the correction freeze entry after renewed confirmation.

## Non-negotiable boundaries

- Dashboard and MDS remain the highest execution rules; `Growth Path AI (CBP4)` remains the only Allowed Next Step.
- Implementation Authority is always `NONE`.
- No Product, Theory, Runtime, Kernel, Technical Architecture, source, schema, dependency, API, UI, Prompt, persistence, deployment, M1–M6 or M7 change is authorized.
- The architecture semantics, twenty criteria text, twenty freeze invariants, ADR decisions and candidate baseline history must not change.
- Before renewed freeze confirmation, the frozen canonical architecture and existing freeze record remain byte-for-byte unchanged.
- The correction application, new freeze evidence and exception closure occur in one atomic commit.

### Task 1: Authorize the narrow correction exception

**Files:**
- Create: `docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md`
- Create: `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/RMP-Roadmap.md`
- Include: `docs/superpowers/plans/2026-07-29-csa-v1-ex2-frozen-lifecycle-correction.md`

- [ ] **Step 1: Write the exception acceptance test**

Assert exact `Status: APPROVED`, `Implementation Authority: NONE`, unchanged CBP4, immutable Roadmap byte-zero marker, pre-confirmation prohibition on canonical/freeze-record changes, exact authorized paths and a required atomic `APPROVED` to `APPROVED AND CLOSED` transition after renewed confirmation.

- [ ] **Step 2: Run the new test and verify RED**

Run:

```bash
npx vitest run tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts
```

Expected: FAIL because the EX2 record and named governance sections do not exist.

- [ ] **Step 3: Create the exception and named registrations**

The exception must authorize only the file map above, preserve the original frozen architecture before confirmation, reject all implementation authority, and state that the user's `可以` authorizes EX2 creation/execution but is not the renewed correction freeze confirmation.

- [ ] **Step 4: Run the test and verify GREEN**

Expected: all EX2 authorization tests PASS; `docs/MilestoneDashboard.md` is unchanged.

- [ ] **Step 5: Commit the authorization**

```bash
git commit -m "docs: authorize frozen lifecycle correction review"
```

### Task 2: Produce an exact non-authoritative correction proposal

**Files:**
- Create: `docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md`
- Modify: `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts`

- [ ] **Step 1: Add proposal assertions and verify RED**

Assert that the proposal:

- references frozen baseline commit `282f02fccef0cb9541b10d14e83895c59a8f9302` and original reviewed candidate baseline `f347f070cdf0acccd67ec9565fc1fd35675a51d1`;
- contains exactly six ADR status replacements from `Proposed for candidate review.` to `Accepted and frozen.`;
- contains exact replacements for sections 23, 24, 25, 26, 27 and 28;
- preserves the exact twenty acceptance criteria text;
- declares `Implementation Authority: NONE` and `Canonical Mutation Authority: NONE BEFORE RENEWED CONFIRMATION`.

Run the dedicated test and expect RED because the proposal is missing.

- [ ] **Step 2: Create the exact proposal**

Specify these lifecycle outcomes without changing architecture meaning:

- all six ADRs become `Accepted and frozen.`;
- section 23 describes criteria the frozen architecture must continue to satisfy;
- section 24 describes non-goals of the frozen document;
- section 25 records the completed original freeze and the future exception/review/confirmation/atomic-freeze sequence;
- section 26 records `CSA-V1-EX1` as closed and `CSA-V1-EX2` as correction-only;
- section 27 refers to the frozen architecture, not a candidate;
- section 28 becomes `冻结结论` and states canonical frozen authority with no implementation authority.

- [ ] **Step 3: Verify GREEN and unchanged canonical files**

Run the dedicated test and verify the canonical architecture, original freeze record and Dashboard are byte-for-byte unchanged from `282f02fc...`.

- [ ] **Step 4: Commit the proposal**

```bash
git commit -m "docs: propose frozen lifecycle consistency correction"
```

Capture the full proposal baseline commit SHA for the independent review and correction freeze record.

### Task 3: Perform independent correction review

**Files:**
- Create: `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md`
- Modify: `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts`

- [ ] **Step 1: Independently review the proposal against all frozen authorities**

Review lifecycle accuracy, unchanged architecture semantics, exact twenty criteria, exact six ADR decisions, no implementation authority, unchanged Dashboard/MDS, canonical non-mutation before confirmation and atomic correction-freeze design.

If any Critical or Important finding exists, revise only the proposal under EX2, commit the revision and repeat the independent review.

- [ ] **Step 2: Add review-record assertions and verify RED**

Require `Status: PASS`, `Critical Findings: 0`, `Important Findings: 0`, `Implementation Authority: NONE`, the full proposal baseline SHA, `User Correction Freeze Confirmation: PENDING`, and `Architecture Review Result: PASS`.

- [ ] **Step 3: Create the review record and verify GREEN**

The review record must cover every review dimension above and list residual risks. Run the dedicated test plus the three architecture regression files.

- [ ] **Step 4: Commit the independent review**

```bash
git commit -m "docs: review frozen lifecycle consistency correction"
```

### Task 4: Present evidence and stop for renewed confirmation

**Files:** No changes.

- [ ] **Step 1: Present evidence**

Present the exception commit, proposal baseline, independent review commit, exact test counts, zero Critical/Important findings, unchanged canonical architecture, unchanged Dashboard and `Implementation Authority: NONE`.

- [ ] **Step 2: Ask the exact question and stop**

Ask:

```text
是否确认应用 CSA-V1-EX2 已评审的生命周期一致性纠正，并将修正后的《RMP Life OS Conceptual System Architecture v1.0》重新冻结为 Canonical Conceptual System Architecture？
```

Do not treat `继续`, `可以` or the earlier EX2 authorization as renewed freeze confirmation.

### Task 5: Apply and atomically refreeze after explicit confirmation

**Prerequisite:** Explicit affirmative answer to the exact Task 4 question.

**Files:**
- Modify: `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md`
- Modify: `tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts`
- Modify: `tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts`
- Modify: `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md`
- Create: `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md`
- Modify: `docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/CHANGELOG.md`

- [ ] **Step 1: Add exact canonical assertions and verify RED**

In the original architecture test, assert the exact ordered array of all twenty acceptance criteria texts, six exact `Accepted and frozen.` ADR statuses, corrected lifecycle section text, and absence of these stale current-state assertions:

```text
候选概念系统架构必须同时满足以下 20 项
本文当前只是 `PROPOSED / CANDIDATE` 架构
`CSA-V1-EX1` 只允许本候选架构和独立 Architecture Review
本候选架构的任何未来修改必须
本文仅提出该概念系统模型的候选权威
在独立评审、用户最终确认和原子冻结注册完成前，它不是 Frozen Canonical Authority
```

Expected: RED against the unchanged frozen canonical document.

- [ ] **Step 2: Apply only the reviewed replacements**

Apply the proposal exactly. Do not alter any architecture decision, criterion, invariant, diagram, capability, contract or authority relationship.

- [ ] **Step 3: Create correction freeze evidence and close EX2**

The new freeze record must contain the proposal baseline commit, independent review path, explicit renewed confirmation, SHA-256 of the corrected canonical document, exact preserved scope, unchanged twenty freeze invariants, downstream gate and change rule. Update the correction review to `User Correction Freeze Confirmation: CONFIRMED`, close EX2 as `APPROVED AND CLOSED`, add only named FreezePolicy/Roadmap/CHANGELOG correction entries, and keep `Implementation Authority: NONE`.

- [ ] **Step 4: Run correction regressions**

Run:

```bash
npx vitest run \
  tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts \
  tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts \
  tests/kernel/technical-architecture-v1.1.acceptance.test.ts \
  tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts
```

Expected: all tests PASS; Dashboard remains CBP4; `git diff --check` passes.

- [ ] **Step 5: Commit one atomic correction freeze**

```bash
git commit -m "docs: correct and refreeze conceptual architecture lifecycle"
```

No intermediate content or exception-closure commit is allowed.

### Task 6: Final verification and final independent review

**Files:** No planned changes.

- [ ] **Step 1: Run fresh architecture, static and build verification**

Run the four architecture tests, lint, both TypeScript checks, both milestone gates, full repository suite and mandatory iOS Debug Build. If the pre-existing shared AJV mismatch remains, report it as an external verification blocker without changing dependencies under EX2.

- [ ] **Step 2: Request independent complete-branch review**

Require zero Critical and zero Important findings for lifecycle consistency, exact criteria protection, scope, authority, freeze evidence and atomicity.

- [ ] **Step 3: Verify clean handoff**

Confirm clean status, exact commits, unchanged Dashboard, unchanged byte-zero Roadmap marker and no source/dependency changes. Publication remains a separate user-authorized action; never merge automatically.

## Self-review result

- Spec coverage: the two final-review Important findings are mapped to Tasks 2, 3 and 5.
- Governance coverage: new exception, independent review, renewed explicit confirmation and atomic correction freeze are all mandatory.
- Scope coverage: no implementation, dependency or frozen upstream change is permitted.
- Placeholder scan: no TBD, TODO or unspecified implementation step remains.
