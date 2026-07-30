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

The review record must cover every review dimension above and list residual risks. Run the dedicated lifecycle test plus three architecture regressions (four files total).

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

**Mandatory dedicated-test lifecycle model:**

The dedicated lifecycle test must recognize exactly two mutually exclusive governance states and must reject every other status or contradictory mixture. It must not use permissive conditionals that allow either state to skip the other state's prohibited-content assertions.

- While `Status: APPROVED`, assert that the canonical architecture and original `docs/ConceptualSystemArchitectureV1FreezeRecord.md` are byte-for-byte equal to, and resolve to the same Git blobs as, frozen baseline `282f02fccef0cb9541b10d14e83895c59a8f9302`; assert that `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md` does not exist; assert that confirmation remains pending and no closed-state metadata or correction-freeze authority is present.
- After `Status: APPROVED AND CLOSED`, assert that the original `docs/ConceptualSystemArchitectureV1FreezeRecord.md` remains byte-for-byte equal to, and resolves to the same Git blob as, `282f02fccef0cb9541b10d14e83895c59a8f9302`; require the exact full proposal baseline commit SHA captured in Task 2 and the exact full independent correction-review commit/baseline captured in Task 3 to be mutually bound by the review and new correction Freeze Record; require the corrected canonical document's computed SHA-256 to exactly match the new correction Freeze Record; require the exact Task 4 confirmation question and exact affirmative user response, explicitly excluding the earlier `可以`; require exact `Status: APPROVED AND CLOSED`, `Implementation Authority: NONE`, and `Architecture Exception: PASS` metadata with no open-state contradiction.
- In the closed state, resolve the immutable closure commit from Git history with `git log --diff-filter=A --format=%H -- docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md`; require exactly one first-add commit and record its full SHA; require the resolved closure commit to be an ancestor of the current `HEAD` with `git merge-base --is-ancestor`. Inspect the closure commit's first parent and require exact `Status: APPROVED`; inspect the closure commit and require exact `Status: APPROVED AND CLOSED`. Future legitimate commits after the closure commit must not break this regression.
- At the resolved closure commit, inspect and validate the new correction Freeze Record, correction review, corrected canonical architecture, both acceptance tests, exception closure, named FreezePolicy/Roadmap sections, and CHANGELOG correction entry. Require the original Freeze Record to remain byte-for-byte and blob-identical to frozen baseline `282f02fccef0cb9541b10d14e83895c59a8f9302`. Require the Dashboard blob and exact Allowed Next Step, plus the Roadmap byte-zero line/blob, to remain unchanged.
- The closed-state architecture assertions must continue to protect the exact ordered texts of all twenty acceptance criteria, all six exact `Accepted and frozen.` ADR statuses, and absence of every stale candidate phrase listed in Step 1.

The exact atomic Task 5 path set is:

```text
docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md
tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts
tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts
docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md
docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md
docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md
docs/FreezePolicy.md
docs/RMP-Roadmap.md
docs/CHANGELOG.md
```

The closed-state test must compare `git diff-tree` for the resolved closure commit's exact parent transition against this path set, sort both lists and require exact set equality, and reject every extra governance, source, dependency, or implementation path.

Because atomic-history evidence exists only after commit, validation has two mandatory phases. Before the atomic commit, all content assertions in the dedicated lifecycle test plus three architecture regressions (four files total) must pass except for one condition: the dedicated atomic-history assertion is the single expected RED because no first-add closure commit exists yet. Do not claim all tests are GREEN before commit, and do not add a skip, environment flag, fallback state, or conditional that makes this expected pre-commit RED pass. Perform one atomic commit. Immediately after the single atomic commit, the dedicated lifecycle test plus three architecture regressions (four files total) must be GREEN against the resolved immutable closure commit and its real parent transition.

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

The new freeze record must contain the exact full proposal baseline commit SHA, exact full independent correction-review commit/baseline, independent review path, exact renewed-confirmation question and affirmative response, SHA-256 of the corrected canonical document, exact preserved scope, unchanged twenty freeze invariants, downstream gate and change rule. Update the correction review to `User Correction Freeze Confirmation: CONFIRMED`, close EX2 as `APPROVED AND CLOSED`, add only named FreezePolicy/Roadmap/CHANGELOG correction entries, and keep `Implementation Authority: NONE`.

- [ ] **Step 4: Run correction regressions**

Run:

```bash
npx vitest run \
  tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts \
  tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts \
  tests/kernel/technical-architecture-v1.1.acceptance.test.ts \
  tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts
```

Expected before commit: all content assertions in the dedicated lifecycle test plus three architecture regressions (four files total) PASS except that the dedicated lifecycle test has exactly one expected RED, its atomic-history assertion, because no first-add closure commit exists yet. Dashboard remains CBP4 and `git diff --check` passes. Do not report the four-file suite as fully GREEN at this stage.

- [ ] **Step 5: Commit one atomic correction freeze**

```bash
git commit -m "docs: correct and refreeze conceptual architecture lifecycle"
```

No intermediate content or exception-closure commit is allowed.

- [ ] **Step 6: Verify the durable closure history after commit**

Immediately rerun the exact correction-regression command from Step 4. Expected after commit: the dedicated lifecycle test plus three architecture regressions (four files total) are GREEN. Resolve the unique first-add correction-freeze commit, record its full SHA, prove it is an ancestor of the now-current `HEAD`, and validate its parent transition and exact Task 5 path set without requiring `HEAD` itself to remain the closure commit.

### Task 6: Final verification and final independent review

**Files:** No planned changes.

- [ ] **Step 1: Run fresh architecture, static and build verification**

Run the dedicated lifecycle test plus three architecture regressions (four files total), lint, both exact TypeScript checks, both exact milestone gates, full repository suite and mandatory iOS Debug Build. The static and gate commands are:

```bash
npx tsc --noEmit
npx tsc --noEmit -p tsconfig.planning.json
npm run gate:planning:swiftdata
npm run gate
```

If the pre-existing shared AJV mismatch remains, report it as an external verification blocker without changing dependencies under EX2.

- [ ] **Step 2: Request independent complete-branch review**

Require zero Critical and zero Important findings for lifecycle consistency, exact criteria protection, scope, authority, freeze evidence and atomicity.

- [ ] **Step 3: Verify clean handoff**

Confirm clean status, exact commits, unchanged Dashboard, unchanged byte-zero Roadmap marker and no source/dependency changes. Publication remains a separate user-authorized action; never merge automatically.

## Self-review result

- Spec coverage: the two final-review Important findings are mapped to Tasks 2, 3 and 5.
- Governance coverage: new exception, independent review, renewed explicit confirmation and atomic correction freeze are all mandatory.
- Scope coverage: no implementation, dependency or frozen upstream change is permitted.
- Placeholder scan: no TBD, TODO or unspecified implementation step remains.
