# RMP Life OS Product Positioning Freeze Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Review and freeze the approved RMP Life OS Product Positioning Specification v1.0 without changing implementation scope, Kernel semantics, or the Milestone Dashboard gate.

**Architecture:** Treat the positioning specification as a strategic product-positioning authority beneath the product paradigm and above the canonical product architecture. Protect the boundary with a document acceptance test, an explicit review record, a freeze record, and central governance registration; every artifact must state that it provides no implementation authority.

**Tech Stack:** Markdown governance documents, Vitest document acceptance tests, TypeScript file assertions, existing RMP Freeze Policy and Milestone gate scripts.

---

## File Structure

- Modify: `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md` — change review status to `FROZEN` only after the acceptance test and review pass.
- Create: `tests/kernel/product-positioning-v1.acceptance.test.ts` — protect category, user-sovereignty, growth, identity, MVP and governance boundaries.
- Create: `docs/ProductPositioningV1Review.md` — record the positioning, authority, Kernel compatibility and scope review.
- Create: `docs/ProductPositioningV1FreezeRecord.md` — record the authorized frozen scope and future change rule.
- Modify: `docs/FreezePolicy.md` — register the new frozen strategic positioning document without changing existing frozen scopes.
- Modify: `docs/RMP-Roadmap.md` — register the positioning freeze as governance-only and keep Closed Beta Preparation current.
- Modify: `docs/CHANGELOG.md` — record the documentation freeze without implying product implementation.
- Verify only: `docs/MilestoneDashboard.md` — prove `Allowed Next Step` remains Closed Beta Preparation and M7 remains locked.

### Task 1: Add the positioning acceptance contract

**Files:**
- Create: `tests/kernel/product-positioning-v1.acceptance.test.ts`
- Test: `tests/kernel/product-positioning-v1.acceptance.test.ts`

- [ ] **Step 1: Write the failing acceptance test**

```ts
import { readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

function read(path: string) {
  return readFileSync(path, "utf8");
}

describe("RMP Life OS Product Positioning Specification v1.0 freeze", () => {
  const positioningPath =
    "docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md";

  test("freezes Personal Evolution System as strategic positioning without implementation authority", () => {
    const positioning = read(positioningPath);

    expect(positioning).toContain("Status: FROZEN");
    expect(positioning).toContain("Authority: STRATEGIC PRODUCT POSITIONING");
    expect(positioning).toContain("Implementation Authority: NONE");
    expect(positioning).toContain("Personal Evolution System｜个人进化系统");
  });

  test("protects user sovereignty and separates product feedback from real growth", () => {
    const positioning = read(positioningPath);

    expect(positioning).toContain("用户拥有最终选择权");
    expect(positioning).toContain(
      "游戏数值不定义真实能力、身份或人的价值",
    );
    expect(positioning).toContain(
      "Identity Change 不是每次循环的必然结果",
    );
    expect(positioning).toContain(
      "AI 不保存规范事实，不直接提交 Model Update",
    );
  });

  test("defines a complete strategic loop while keeping the current implementation claim honest", () => {
    const positioning = read(positioningPath);

    expect(positioning).toContain("理解自我 Self");
    expect(positioning).toContain("现实行动 Action");
    expect(positioning).toContain("复盘与学习 Reflection / Learning Proposal");
    expect(positioning).toContain(
      "用户确认的模型更新 Governed Model Update",
    );
    expect(positioning).toContain(
      "Closed Beta 只验证已有 M1–M6 能否帮助用户从模糊意图走到清晰、可执行的当前行动",
    );
  });

  test("has a passing review, freeze record, and unchanged delivery gate", () => {
    const review = read("docs/ProductPositioningV1Review.md");
    const freezeRecord = read("docs/ProductPositioningV1FreezeRecord.md");
    const dashboard = read("docs/MilestoneDashboard.md");

    expect(review).toContain("Status: PASS");
    expect(review).toContain("Implementation Authority: NONE");
    expect(freezeRecord).toContain("Status: FROZEN");
    expect(freezeRecord).toContain("User Confirmation: CONFIRMED");
    expect(freezeRecord).toContain("Implementation Authority: NONE");
    expect(dashboard).toContain("- Closed Beta Preparation");
    expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
  });

  test("registers the freeze in central governance without opening implementation", () => {
    const freezePolicy = read("docs/FreezePolicy.md");
    const roadmap = read("docs/RMP-Roadmap.md");
    const changelog = read("docs/CHANGELOG.md");

    expect(freezePolicy).toContain("## Product Positioning Specification v1.0 Frozen");
    expect(freezePolicy).toContain(
      "tests/kernel/product-positioning-v1.acceptance.test.ts",
    );
    expect(roadmap).toContain("## Product Positioning Specification v1.0");
    expect(roadmap).toContain("Status: Frozen Strategic Positioning");
    expect(changelog).toContain(
      "## Product Positioning Specification v1.0 - Strategic Freeze",
    );
    expect(roadmap).toContain("Closed Beta Preparation");
  });
});
```

- [ ] **Step 2: Run the test and verify the pre-freeze failure**

Run:

```bash
npx vitest run tests/kernel/product-positioning-v1.acceptance.test.ts
```

Expected: FAIL because the specification is still `PROPOSED` and the review, freeze record and governance registrations do not exist yet.

- [ ] **Step 3: Commit the acceptance contract**

```bash
git add tests/kernel/product-positioning-v1.acceptance.test.ts
git commit -m "test: define product positioning freeze contract"
```

### Task 2: Record the formal positioning review

**Files:**
- Create: `docs/ProductPositioningV1Review.md`

- [ ] **Step 1: Create the review record**

Write the following required structure:

```markdown
# RMP Life OS Product Positioning Specification v1.0 Review

Status: PASS

Date: 2026-07-29

Reviewed Document: `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md`

Review Type: Strategic positioning, category, user-sovereignty, Kernel compatibility and MVP-boundary review

Implementation Authority: NONE

## 1. Review Question

验证定位规范是否能够定义 RMP 的产品类别、用户、核心问题、价值与差异化，同时不覆盖 Frozen 架构、不新增事实权威、不授权未来实现。

## 2. Product Category Review

PASS。Personal Evolution System 被限定为战略产品类别，不是新的 Kernel、Engine、Runtime 或状态系统。

## 3. User and Problem Review

PASS。长期用户与 Closed Beta 核心用户已分离；Closed Beta 只验证从模糊意图到当前行动，不宣称完整 Personal Evolution Loop 已实现。

## 4. User Sovereignty and Identity Safety

PASS。AI 不替用户选择；一次行为不自动改变 Capability 或 Identity；Identity Change 需要重复证据与用户确认。

## 5. Growth and Gamification Review

PASS。晶石、经验、等级、装备与段位属于产品反馈和 Projection，不定义真实能力、身份或人的价值。

## 6. Architecture Compatibility

PASS。文档不覆盖 Canonical Product Architecture、Kernel、Runtime 或 Technical Architecture；所有规范变化仍受 Kernel/CSE、Coordinator、Dashboard 与 MDS 约束。

## 7. MVP and Delivery Scope

PASS。M1–M6 保持 Frozen，M7 保持锁定，Allowed Next Step 保持 Closed Beta Preparation。

## 8. Residual Risks

- 市场类别与目标用户仍需真实用户验证；
- 战略语言不能被误读为功能已实现；
- Character 和游戏数值不能反向成为 Identity 或 Capability 权威；
- AI 长期理解必须持续受 Purpose、Permission、Version 和用户确认约束。

## 9. Review Decision

Product Positioning Review Result: PASS。

允许冻结为 RMP Life OS 的 Strategic Product Positioning Authority；本次冻结不构成任何实施授权。
```

- [ ] **Step 2: Check the review for placeholders and authority drift**

Run:

```bash
rg -n "TO[D]O|T[B]D|PLACEHOLD[E]R|Implementation Authority" docs/ProductPositioningV1Review.md
```

Expected: only `Implementation Authority: NONE`; no incomplete-marker matches.

- [ ] **Step 3: Commit the review record**

```bash
git add docs/ProductPositioningV1Review.md
git commit -m "docs: pass product positioning review"
```

### Task 3: Freeze the approved positioning scope

**Files:**
- Modify: `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md:6`
- Create: `docs/ProductPositioningV1FreezeRecord.md`

- [ ] **Step 1: Change only the positioning status**

Replace:

```text
Status: PROPOSED — READY FOR POSITIONING REVIEW
```

with:

```text
Status: FROZEN
```

- [ ] **Step 2: Create the freeze record**

The record must contain:

```markdown
# RMP Life OS Product Positioning Specification v1.0 Freeze Record

Status: FROZEN

Date: 2026-07-29

Frozen Document: `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md`

Positioning Review: `docs/ProductPositioningV1Review.md`

User Confirmation: CONFIRMED — “确认”

Authority: STRATEGIC PRODUCT POSITIONING

Implementation Authority: NONE

## 1. Freeze Decision

RMP Life OS Product Positioning Specification v1.0 正式冻结，定义 RMP 的产品身份、Personal Evolution System 类别、目标用户、核心问题、价值主张、差异化和长期愿景。

## 2. Frozen Scope

- AI 驱动的个人进化操作系统定位；
- Personal Evolution System 产品类别；
- 五类用户深层问题；
- 五项核心产品价值；
- Personal Evolution Loop 的战略表达；
- 六大产品系统的价值与边界；
- 长期目标用户与 Closed Beta 核心用户；
- 产品差异化与长期愿景；
- 产品设计审查问题。

## 3. Domain Authority Preservation

本文件不覆盖 Product Paradigm、Canonical Product Architecture、Personal Evolution Theory、Kernel、Runtime、Technical Architecture、Dashboard 或 MDS 的领域权威。

## 4. Explicitly Unauthorized

- 修改 M1–M6 Frozen 模块；
- 开放 M7；
- 新增 Engine、Entity、状态系统、Database、API、Schema、Prompt 或 UI；
- 开发 Earth Online、八岛、AI Companion、完整 Character Economy 或未来模块；
- 自动修改 Identity、Capability、Value、Meaning 或长期 Memory；
- 将战略定位描述为已经实现的产品能力。

## 5. Change Rule

修改 Frozen Scope 必须重新审查产品类别、用户主权、成长定义、Identity Safety、领域权威和当前交付边界，并形成新的 Review 与 Freeze Decision。

## 6. Current Delivery Gate

`Milestone Dashboard → Allowed Next Step: Closed Beta Preparation`。
```

- [ ] **Step 3: Commit the frozen document and record**

```bash
git add docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md docs/ProductPositioningV1FreezeRecord.md
git commit -m "docs: freeze RMP product positioning v1"
```

### Task 4: Register the freeze in central governance

**Files:**
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/CHANGELOG.md`
- Verify: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Add the Freeze Policy registration**

Add this complete section:

```markdown
## Product Positioning Specification v1.0 Frozen

Status: FROZEN

Frozen Document: `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md`

Review: `docs/ProductPositioningV1Review.md`

Freeze Record: `docs/ProductPositioningV1FreezeRecord.md`

Acceptance Test: `tests/kernel/product-positioning-v1.acceptance.test.ts`

Authority: STRATEGIC PRODUCT POSITIONING

Implementation Authority: NONE

The freeze defines product category, target user, value proposition and strategic positioning only. It does not modify Kernel semantics, open M7, or authorize product implementation.
```

- [ ] **Step 2: Add the Roadmap governance entry**

Add this complete section:

```markdown
## Product Positioning Specification v1.0

Status: Frozen Strategic Positioning

Scope:

- Product category: Personal Evolution System;
- target users and Closed Beta core user;
- core problems, product values and differentiation;
- strategic Personal Evolution Loop;
- six product systems and their authority boundaries.

Governance:

- Authority: Strategic Product Positioning;
- Implementation Authority: NONE;
- M1–M6 remain Frozen;
- M7 remains locked;
- Closed Beta Preparation remains current.
```

- [ ] **Step 3: Add the changelog entry**

Add this complete section:

```markdown
## Product Positioning Specification v1.0 - Strategic Freeze

- Added `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md`;
- added `docs/ProductPositioningV1Review.md`;
- added `docs/ProductPositioningV1FreezeRecord.md`;
- added `tests/kernel/product-positioning-v1.acceptance.test.ts`;
- froze Personal Evolution System as strategic positioning;
- preserved Kernel/CSE, user sovereignty, identity safety and gamification boundaries;
- retained Closed Beta Preparation with no runtime or milestone scope change.
```

- [ ] **Step 4: Verify the Dashboard remains unchanged**

Run:

```bash
git diff --exit-code -- docs/MilestoneDashboard.md
```

Expected: exit code 0.

- [ ] **Step 5: Commit only the governance registrations**

```bash
git add docs/FreezePolicy.md docs/RMP-Roadmap.md docs/CHANGELOG.md
git commit -m "docs: register product positioning freeze"
```

### Task 5: Verify the complete positioning freeze

**Files:**
- Test: `tests/kernel/product-positioning-v1.acceptance.test.ts`
- Test: `tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts`
- Test: `tests/kernel/technical-architecture-v1.1.acceptance.test.ts`
- Verify: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Run the new acceptance test**

Run:

```bash
npx vitest run tests/kernel/product-positioning-v1.acceptance.test.ts
```

Expected: 1 test file passed, 5 tests passed.

- [ ] **Step 2: Run adjacent architecture regression tests**

Run:

```bash
npx vitest run \
  tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts \
  tests/kernel/technical-architecture-v1.1.acceptance.test.ts
```

Expected: both test files pass.

- [ ] **Step 3: Run whitespace and placeholder checks**

Run:

```bash
git diff --check 3bb6dc63720187a287e9c3ba6d72c679f68458c3^..HEAD
rg -n "TO[D]O|T[B]D|PLACEHOLD[E]R" \
  docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md \
  docs/ProductPositioningV1Review.md \
  docs/ProductPositioningV1FreezeRecord.md
```

Expected: no whitespace errors and no placeholder matches.

- [ ] **Step 4: Run the milestone gate**

Run:

```bash
npm run gate
```

Expected: gate remains green, M1–M6 remain frozen, M7 remains locked, and Allowed Next Step remains Closed Beta Preparation.

- [ ] **Step 5: Record final evidence without changing scope**

Run:

```bash
git status --short
git log -5 --oneline
```

Expected: the planned scoped positioning-freeze commits, plus any reviewed corrective commits, are visible. Pre-existing unrelated working-tree changes may remain, but none may be included in the positioning commits.
