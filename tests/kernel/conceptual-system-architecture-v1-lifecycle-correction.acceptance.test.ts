import { readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { describe, expect, test } from "vitest";

const FROZEN_BASELINE = "282f02fccef0cb9541b10d14e83895c59a8f9302";
const EXCEPTION_PATH =
  "docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md";
const POLICY_HEADING = "## CSA-V1-EX2 Frozen Lifecycle Consistency Correction";
const ROADMAP_HEADING = "## CSA-V1-EX2 Frozen Lifecycle Consistency Correction";
const EX3_HEADING = "## CSA-V1-EX3 Refreeze Governance Evidence Correction";
const EX4_HEADING = "## CSA-V1-EX4 — EX3 Authorization Chain Remediation";
const EX2_UNAUTHORIZED_FROZEN_HEADING =
  "## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen";

const AUTHORIZED_SCOPE_ENTRIES = [
  "`docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md` — this authorization record and, only after renewed confirmation, its atomic transition to `APPROVED AND CLOSED`.",
  "`docs/superpowers/plans/2026-07-29-csa-v1-ex2-frozen-lifecycle-correction.md` — execution plan only.",
  "`docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md` — exact non-authoritative correction proposal before renewed confirmation.",
  "`docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` — independent correction review before renewed confirmation, then confirmation metadata only in the atomic correction freeze.",
  "`docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md` — new correction freeze evidence only after renewed confirmation and only in the atomic correction freeze.",
  "`docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` — lifecycle-only correction exactly as independently reviewed, only after renewed confirmation and only in the atomic correction freeze.",
  "`tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` — dedicated EX2 lifecycle protection.",
  "`tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts` — exact-protection changes only after renewed confirmation.",
  "`docs/FreezePolicy.md` — only the `CSA-V1-EX2 Frozen Lifecycle Consistency Correction` section and, after renewed confirmation, the `Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen` section.",
  "`docs/RMP-Roadmap.md` — only the `CSA-V1-EX2 Frozen Lifecycle Consistency Correction` section; the byte-zero marker must never change.",
  "`docs/CHANGELOG.md` — only the lifecycle correction freeze entry after renewed confirmation and only in the atomic correction freeze.",
] as const;

const ATOMIC_CORRECTION_RULE =
  "After renewed explicit user correction freeze confirmation, the corrected canonical architecture and tests, review confirmation, new correction Freeze Record, exception closure, and named governance entries must occur in one atomic commit, transitioning `Status: APPROVED` to `Status: APPROVED AND CLOSED`.";

const AUTHORIZED_SCOPE_BODY = [
  "Only the following paths and named responsibilities are authorized:",
  "",
  ...AUTHORIZED_SCOPE_ENTRIES.map((entry) => `- ${entry}`),
  "",
  "Shared governance files grant authority only for the named EX2 sections or correction entry, never the whole file. No path, section, entry, or responsibility outside this exact list is authorized.",
].join("\n");

const POLICY_BODY = `Implementation Authority: NONE

\`CSA-V1-EX2\` authorizes only a lifecycle-consistency proposal and independent correction review before renewed explicit user correction freeze confirmation. The user's earlier \`可以\` authorizes creation and execution of the exception but is not that renewed confirmation. The frozen canonical architecture and original Freeze Record remain byte-for-byte unchanged at baseline \`282f02fccef0cb9541b10d14e83895c59a8f9302\` during this stage.

The existing Conceptual System Architecture v1.0 freeze and change rule remains in force and is not weakened or replaced. Architecture semantics, twenty acceptance criteria, twenty freeze invariants, ADR decisions, and all existing frozen upstream authority remain unchanged.

${ATOMIC_CORRECTION_RULE}

Only the exact paths and named responsibilities in \`docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md\` are authorized. No Product, Theory, Runtime, Kernel, Technical Architecture, source, schema, dependency, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, M7, or implementation change is authorized. Dashboard and MDS remain authoritative, and \`Growth Path AI (CBP4)\` remains the only Allowed Next Step.`;

const ROADMAP_BODY = `Implementation Authority: NONE

\`CSA-V1-EX2\` is a lifecycle-consistency correction exception only. The Roadmap byte-zero marker remains exactly unchanged, and \`Growth Path AI (CBP4)\` remains the Dashboard's exact and only Allowed Next Step. The exception grants no delivery or implementation authority.

Before renewed explicit user correction freeze confirmation, only the exact non-authoritative proposal and independent correction review may proceed; the frozen canonical architecture and original Freeze Record remain byte-for-byte unchanged at baseline \`282f02fccef0cb9541b10d14e83895c59a8f9302\`.

${ATOMIC_CORRECTION_RULE}

The existing Conceptual System Architecture v1.0 freeze/change rule and all frozen authority boundaries remain in force. No Product, Theory, Runtime, Kernel, Technical Architecture, source, schema, dependency, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, or M7 change is authorized.`;

const EX3_POLICY_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

\`CSA-V1-EX3\` is a governance-evidence-only correction. The user's authorization to create and execute EX3 is not the later User Governance Evidence Freeze Confirmation. Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation.

Frozen facts remain: EX2 closure \`284c2510cd1e6551b1ea99ff17ef0be0eb231473\`; required EX2 closure parent \`7709b48f93173db7e6f9b04ab17d830acd223cbd\`; corrected canonical SHA-256 \`1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e\`; original canonical freeze commit \`282f02fccef0cb9541b10d14e83895c59a8f9302\`. The canonical architecture path is forbidden and remains byte-for-byte and blob-identical to EX2 closure.

The exact four defects are: stale contradictory post-closure EX2 Review prose; the unpreauthorized second \`## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen\` section; missing exact EX2 closure-parent binding; and missing exact CHANGELOG-entry isolation. The unpreauthorized section must remain unchanged before confirmation and be removed, not ratified, after confirmation.

Before final confirmation, the canonical architecture, existing EX2 Review, original and EX2 correction Freeze Records, Dashboard, and unpreauthorized FreezePolicy section remain at their \`284c2510cd1e6551b1ea99ff17ef0be0eb231473\` blobs. The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority. After confirmation, exactly the nine Task 5 paths authorized by the exception change in one atomic commit, all nine changes occur together, and \`Status: APPROVED\` transitions atomically to \`Status: APPROVED AND CLOSED\`. The canonical path is never authorized.

This is the only EX3 FreezePolicy section. It is pre-registered now and may only be updated in place after confirmation; no second EX3 frozen section may be added. Dashboard and MDS remain authoritative, the Roadmap byte-zero marker remains immutable, \`Growth Path AI (CBP4)\` remains the only Allowed Next Step, and no Product, Theory, Runtime, Kernel, Technical Architecture, source, dependency, schema, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, M7, CBP4 implementation, or other implementation authority is granted.`;

const EX3_ROADMAP_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

\`CSA-V1-EX3\` corrects governance evidence only. The user's authorization to create and execute EX3 is not the later User Governance Evidence Freeze Confirmation. Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation.

Frozen facts remain: EX2 closure \`284c2510cd1e6551b1ea99ff17ef0be0eb231473\`; required EX2 closure parent \`7709b48f93173db7e6f9b04ab17d830acd223cbd\`; corrected canonical SHA-256 \`1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e\`; original canonical freeze commit \`282f02fccef0cb9541b10d14e83895c59a8f9302\`. The exact four defects are stale contradictory post-closure EX2 Review prose, the unpreauthorized second FreezePolicy section, missing exact EX2 closure-parent binding, and missing exact CHANGELOG-entry isolation.

Before final confirmation, the canonical architecture, existing EX2 Review, original and EX2 correction Freeze Records, Dashboard, and unpreauthorized FreezePolicy section remain at their \`284c2510cd1e6551b1ea99ff17ef0be0eb231473\` blobs. The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority. After confirmation, exactly the nine Task 5 paths authorized by \`docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md\` change in one atomic commit, all nine changes occur together, and \`Status: APPROVED\` transitions atomically to \`Status: APPROVED AND CLOSED\`. The canonical path is never authorized.

This single pre-registered EX3 Roadmap section may only be updated in place after confirmation. The Roadmap byte-zero marker remains exactly unchanged, \`Growth Path AI (CBP4)\` remains the Dashboard's exact and only Allowed Next Step, Implementation Authority remains \`NONE\`, and no product or implementation work is authorized.`;

const EX4_POLICY_BODY = `Status: APPROVED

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

Historical first-add checkpoint \`b8318acd47bf11cca7c2576c008f883063baa8ee\` has exact parent \`65e8c8830e4fecc4b4fd76afa28f585827b97551\` and exact seven-path diff. Provenance-correction checkpoint \`e14d911a90719bc73c3e7244c75d89779adaf2af\` has exact parent \`b8318acd47bf11cca7c2576c008f883063baa8ee\` and the same seven-path diff. Both are historical. The current prospective authority checkpoint is the unique first commit after \`e14d911a90719bc73c3e7244c75d89779adaf2af\` that introduces the exact review-gap marker in the EX4 exception, has \`e14d911a90719bc73c3e7244c75d89779adaf2af\` as parent, and changes those same seven paths. Event D authorizes it; markers, text, tests, and commits do not authorize themselves.

After the one-time review-gap closure checkpoint and before one final confirmed atomic closure, the complete EX4 exception and plan and this complete EX4 section are immutable. Proposal, independent review, and mechanical ReviewBaseline stages may change only their pre-authorized stage paths and the dedicated EX4 test. This closure opens no V2, V3, V4, V5, replacement baseline, second correction, or self-expanding authorization record. A new defect requires stopping for new user authorization.

EX4 preserves the four EX3 governance-evidence defects and the exact nine-path correction intent. It authorizes no correction application before the exact final confirmation. The canonical architecture, Dashboard, MDS, original Freeze Record, and EX2 Freeze Record remain unchanged; the Roadmap byte-zero marker remains immutable; \`Growth Path AI (CBP4)\` remains the only Allowed Next Step; Implementation Authority remains \`NONE\`.

This is the only EX4 FreezePolicy section. It may change only in the final confirmed atomic closure; no second EX4 frozen section may be added.`;

const EX4_ROADMAP_BODY = `Status: APPROVED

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

const APPROVED_STATE_PLAN_RULE =
  "While `Status: APPROVED`, assert that the canonical architecture and original `docs/ConceptualSystemArchitectureV1FreezeRecord.md` are byte-for-byte equal to, and resolve to the same Git blobs as, frozen baseline `282f02fccef0cb9541b10d14e83895c59a8f9302`; assert that `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md` does not exist; assert that confirmation remains pending and no closed-state metadata or correction-freeze authority is present.";

const CLOSED_STATE_PLAN_RULE =
  "After `Status: APPROVED AND CLOSED`, assert that the original `docs/ConceptualSystemArchitectureV1FreezeRecord.md` remains byte-for-byte equal to, and resolves to the same Git blob as, `282f02fccef0cb9541b10d14e83895c59a8f9302`; require the exact full proposal baseline commit SHA captured in Task 2 and the exact full independent correction-review commit/baseline captured in Task 3 to be mutually bound by the review and new correction Freeze Record; require the corrected canonical document's computed SHA-256 to exactly match the new correction Freeze Record; require the exact Task 4 confirmation question and exact affirmative user response, explicitly excluding the earlier `可以`; require exact `Status: APPROVED AND CLOSED`, `Implementation Authority: NONE`, and `Architecture Exception: PASS` metadata with no open-state contradiction.";

const ATOMIC_TASK5_PATHS = [
  "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
  "tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts",
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts",
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
  "docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md",
  "docs/FreezePolicy.md",
  "docs/RMP-Roadmap.md",
  "docs/CHANGELOG.md",
] as const;

const EXACT_TASK6_COMMANDS = `\`\`\`bash
npx tsc --noEmit
npx tsc --noEmit -p tsconfig.planning.json
npm run gate:planning:swiftdata
npm run gate
\`\`\``;

const EXACT_FOUR_FILE_WORDING =
  "the dedicated lifecycle test plus three architecture regressions (four files total)";

const CORRECTION_FREEZE_RECORD_PATH =
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md";

const PROPOSAL_PATH =
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md";
const REVIEW_PATH =
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md";
const PROPOSAL_BASELINE = "0db357b2d95873b016878c698c277fe4a4d70a9a";
const CORRECTION_REVIEW_BASELINE =
  "7709b48f93173db7e6f9b04ab17d830acd223cbd";
const REVIEWED_CANDIDATE_BASELINE = "f347f070cdf0acccd67ec9565fc1fd35675a51d1";
const ORIGINAL_CANONICAL_FREEZE_COMMIT =
  "282f02fccef0cb9541b10d14e83895c59a8f9302";
const EXACT_CONFIRMATION_QUESTION =
  "是否确认应用 CSA-V1-EX2 已评审的生命周期一致性纠正，并将修正后的《RMP Life OS Conceptual System Architecture v1.0》重新冻结为 Canonical Conceptual System Architecture？";
const EXACT_CONFIRMATION_RESPONSE = "CONFIRM";

const ACCEPTANCE_CRITERIA = [
  "只有一个 Personal Intelligence Kernel。",
  "CSE 是唯一语义提交权威。",
  "Runtime 不保存或直接修改规范事实。",
  "Engine 无状态，不保存结果或产生已提交 Event。",
  "AI 只形成受权限、验证和审计的 Candidate / Proposal。",
  "Projection 不成为 Entity、事实权威或 Model Update Target。",
  "Personal Evolution Model 保持 versioned projection，不成为 Digital Twin 事实源。",
  "Memory 与向量索引不直接更新用户模型，检索索引可删除重建。",
  "Game 不成为成长事实，奖励不降低高影响确认门槛。",
  "Database 不拥有业务规则、状态转换或冲突裁决权。",
  "Event Consumer 不直接提交新事实，变化只能经过新的合法 Command。",
  "PlanningCoordinator 继续是规划链路唯一编排入口。",
  "SwiftUI 继续是唯一正式产品交付端。",
  "Next.js 只用于测试、预览和 Mock，不成为第二产品入口或状态权威。",
  "不锁定数据库、AI Provider、运行时、微服务、消息系统或 Vector Store 产品。",
  "不修改 M1–M6 Frozen 模块。",
  "不开放 M7，不改变 Dashboard 的 Allowed Next Step。",
  "不授权 CBP4、Database、API、Runtime、Engine、AI、UI、Sync 或 Agent 实现。",
  "Dashboard 与 MDS 的执行权威不变。",
  "与 Product Architecture、Personal Evolution Theory、Runtime v2.0、Kernel v2.0 / v1.1 和 Technical Architecture v1.1 无冲突，且不静默覆盖下游规则。",
] as const;

const SECTION_25_FROM = `本文当前只是 \`PROPOSED / CANDIDATE\` 架构。它必须按以下顺序前进：

\`\`\`text
Candidate Architecture
→ Independent Architecture Review
→ User Final Confirmation
→ Atomic Freeze Registration
→ FROZEN / CANONICAL
\`\`\`

候选文档、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现还必须：

1. 得到当时 Dashboard \`Allowed Next Step\` 明确授权；
2. 完整执行 MDS：Knowledge Library → Contract → Engine / Runtime → Unit Test → Integration Test → Architecture Review → Freeze；
3. 通过适用的类型检查、测试、iOS Debug Build 和架构验收；
4. 不触碰 M1–M6 Frozen 模块，除非获得独立 Exception Rule 授权。`;

const SECTION_25_TO = `原始候选架构已经按以下顺序完成并冻结：

\`\`\`text
Candidate Architecture
→ Independent Architecture Review
→ User Final Confirmation
→ Atomic Freeze Registration
→ FROZEN / CANONICAL
\`\`\`

上述原始冻结序列已经完成。此后对冻结规范架构的任何修改必须按以下顺序进行：

\`\`\`text
Dashboard-authorized Exception Rule
→ Independent Architecture Review
→ Explicit User Confirmation
→ Atomic Freeze Registration
\`\`\`

提案、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现仍必须：

1. 得到当时 Dashboard \`Allowed Next Step\` 明确授权；
2. 完整执行 MDS：Knowledge Library → Contract → Engine / Runtime → Unit Test → Integration Test → Architecture Review → Freeze；
3. 通过适用的类型检查、测试、iOS Debug Build 和架构验收；
4. 不触碰 M1–M6 Frozen 模块，除非获得独立 Exception Rule 授权。`;

const SECTION_26_FROM =
  "`CSA-V1-EX1` 只允许本候选架构和独立 Architecture Review；用户最终冻结确认前，不允许任何 Freeze Registration 变更。";
const SECTION_26_TO =
  "`CSA-V1-EX1` 与 `CSA-V1-EX2` 均已 `APPROVED AND CLOSED`，`CSA-V1-EX2` 的 Frozen Lifecycle Consistency Correction 已在同一原子提交中完成注册。`CSA-V1-EX2` 只纠正生命周期措辞与测试保护；Implementation Authority 仍为 `NONE`。Dashboard 的唯一 Allowed Next Step 仍是 `Growth Path AI (CBP4)`。";
const SECTION_28_FROM =
  "本文仅提出该概念系统模型的候选权威。在独立评审、用户最终确认和原子冻结注册完成前，它不是 Frozen Canonical Authority，也不产生任何实现授权。";
const SECTION_28_TO =
  "本文是 Frozen Canonical Authority。它只冻结概念系统模型，不产生任何实现授权；任何实现仍须由 Dashboard 的 Allowed Next Step 与 MDS 独立授权。";

type Replacement = {
  id: string;
  location: string;
  from: string;
  to: string;
  occurrenceCount: number;
};

const EXPECTED_REPLACEMENTS: readonly Replacement[] = [
  ...[
    "Conceptual System Architecture 独立成文",
    "一个 Kernel，而不是多个 Kernel",
    "Personal Evolution Model 是 Projection",
    "Game 是 Evolution Environment",
    "Memory 是受治理能力",
    "逻辑边界稳定，物理部署延后",
  ].map((title, index) => ({
    id: `ADR-${String(index + 1).padStart(3, "0")}-STATUS`,
    location: `Section 21 / ADR-${String(index + 1).padStart(3, "0")} / Status`,
    from: `### ADR-${String(index + 1).padStart(3, "0")}：${title}\n\n- **Status:** Proposed for candidate review.`,
    to: `### ADR-${String(index + 1).padStart(3, "0")}：${title}\n\n- **Status:** Accepted and frozen.`,
    occurrenceCount: 1,
  })),
  {
    id: "SECTION-23-INTRO",
    location: "Section 23 / introductory sentence only",
    from: "候选概念系统架构必须同时满足以下 20 项：",
    to: "冻结的规范概念系统架构必须持续同时满足以下 20 项：",
    occurrenceCount: 1,
  },
  {
    id: "SECTION-24-INTRO",
    location: "Section 24 / introductory sentence only",
    from: "本候选文档不包含：",
    to: "本冻结规范文档不包含：",
    occurrenceCount: 1,
  },
  {
    id: "SECTION-25-BODY",
    location: "Section 25 / entire body",
    from: SECTION_25_FROM,
    to: SECTION_25_TO,
    occurrenceCount: 1,
  },
  {
    id: "SECTION-26-EX1-PARAGRAPH",
    location: "Section 26 / stale EX1 paragraph only",
    from: SECTION_26_FROM,
    to: SECTION_26_TO,
    occurrenceCount: 1,
  },
  {
    id: "SECTION-27-INTRO",
    location: "Section 27 / introductory sentence only",
    from: "本候选架构的任何未来修改必须：",
    to: "本冻结规范架构的任何未来修改必须：",
    occurrenceCount: 1,
  },
  {
    id: "SECTION-28-HEADING",
    location: "Section 28 / heading only",
    from: "## 28. 候选结论",
    to: "## 28. 冻结结论",
    occurrenceCount: 1,
  },
  {
    id: "SECTION-28-FINAL-PARAGRAPH",
    location: "Section 28 / final current-state paragraph only",
    from: SECTION_28_FROM,
    to: SECTION_28_TO,
    occurrenceCount: 1,
  },
];

const STALE_CURRENT_STATE_PHRASES = [
  "Proposed for candidate review.",
  "候选概念系统架构必须同时满足以下 20 项：",
  "本候选文档不包含：",
  "本文当前只是 `PROPOSED / CANDIDATE` 架构。",
  "它必须按以下顺序前进：",
  "候选文档、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现还必须：",
  SECTION_26_FROM,
  "本候选架构的任何未来修改必须：",
  "## 28. 候选结论",
  "本文仅提出该概念系统模型的候选权威。",
  "在独立评审、用户最终确认和原子冻结注册完成前，它不是 Frozen Canonical Authority，也不产生任何实现授权。",
] as const;

const POST_APPLICATION_LIFECYCLE_TEXTS = [
  "Accepted and frozen.",
  "冻结的规范概念系统架构必须持续同时满足以下 20 项：",
  "本冻结规范文档不包含：",
  SECTION_25_TO,
  SECTION_26_TO,
  "本冻结规范架构的任何未来修改必须：",
  "## 28. 冻结结论",
  SECTION_28_TO,
] as const;

const EXACT_PROPOSAL_SCOPE = `This proposal is limited to frozen lifecycle wording and exact test protection only.

It makes no architecture semantic change and changes no authority, invariant, diagram, capability, contract, ADR decision, acceptance-criterion text, or implementation.

It grants no implementation authority and no canonical mutation authority before renewed confirmation.`;

const EXACT_AUTHORITY_BOUNDARY =
  "This proposal is non-authoritative evidence under `docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md`. It does not modify the frozen canonical architecture before renewed explicit user correction freeze confirmation.";

const EXACT_PROPOSAL_PREAMBLE = `# Conceptual System Architecture v1.0 Frozen Lifecycle Consistency Correction Proposal

Status: PROPOSED

Type: Frozen lifecycle consistency correction proposal

Architecture Exception: docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md

Original Reviewed Candidate Baseline: f347f070cdf0acccd67ec9565fc1fd35675a51d1

Canonical Freeze Baseline: 282f02fccef0cb9541b10d14e83895c59a8f9302

Implementation Authority: NONE

Canonical Mutation Authority: NONE BEFORE RENEWED CONFIRMATION`;

const EXACT_PROPOSAL_HEADINGS = [
  "## Scope",
  "## Exact Ordered Replacement Registry",
  "## Exact Ordered Acceptance Criteria Registry",
  "## Exact Stale Current-State Phrase Registry",
  "## Exact Post-Application Lifecycle Text Registry",
  "## Authority Boundary",
] as const;

const EXACT_REVIEW_PREAMBLE = `# Conceptual System Architecture v1.0 Frozen Lifecycle Consistency Correction Independent Review

Status: PASS

Review Type: Independent frozen lifecycle consistency correction review

Review Date: 2026-07-29

Reviewed Proposal: docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md

Reviewer Role: Independent Task 3 correction reviewer

Review Separation: Proposal authored under csa_ex2_task2_impl; review executed under csa_ex2_task3_review

Provenance Limitation: Git proves parent/baseline/content, not runtime agent identity; renewed user confirmation and final independent branch review remain required.

Architecture Review Result: PASS

Critical Findings: 0

Important Findings: 0

Implementation Authority: NONE

User Correction Freeze Confirmation: CONFIRMED

Canonical Mutation Authority: NONE BEFORE RENEWED CONFIRMATION

Proposal Baseline: 0db357b2d95873b016878c698c277fe4a4d70a9a

Correction Review Baseline: 7709b48f93173db7e6f9b04ab17d830acd223cbd

Original Reviewed Candidate Baseline: f347f070cdf0acccd67ec9565fc1fd35675a51d1

Canonical Freeze Baseline: 282f02fccef0cb9541b10d14e83895c59a8f9302

Atomic Application Evidence: docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md

Dashboard Allowed Next Step: Growth Path AI (CBP4)`;

const EXACT_REVIEW_SECTIONS = [
  "## 1. Review Scope and Authority Boundary",
  "## 2. Review Coverage",
  "## 3. Findings",
  "## 4. Evidence",
  "## 5. Residual Risks",
  "## 6. Review Decision",
] as const;

const EXACT_REVIEW_BODIES = {
  "## 1. Review Scope and Authority Boundary": `This independent review evaluates only the non-authoritative correction proposal at exact commit \`0db357b2d95873b016878c698c277fe4a4d70a9a\` under \`CSA-V1-EX2\` against the original reviewed candidate \`f347f070cdf0acccd67ec9565fc1fd35675a51d1\` and canonical freeze baseline \`282f02fccef0cb9541b10d14e83895c59a8f9302\`.

The proposal is review evidence only. This review grants no canonical mutation, correction freeze, exception closure, product delivery, or implementation authority. Dashboard and MDS remain authoritative, \`Growth Path AI (CBP4)\` remains the exact and only Allowed Next Step, and Implementation Authority remains \`NONE\`.`,
  "## 2. Review Coverage": `The independent review covered all of the following dimensions:

1. Lifecycle accuracy and final-state truth of all thirteen ordered replacements.
2. Mechanical exact applicability with uniform occurrence semantics: every registered source occurs exactly once in the frozen canonical baseline.
3. All six ADR decisions, contexts, rationales, rejected alternatives, and consequences remain unchanged; only their lifecycle status changes from \`Proposed for candidate review.\` to \`Accepted and frozen.\`.
4. The exact ordered twenty architecture acceptance criteria remain unchanged.
5. The complete stale-current-state registry is removed by the proposed application, and mutation protection rejects reintroduction, duplicate sources, generic ADR matching, criteria removal, criteria reordering, criteria mutation, a seventh ADR, and authority widening.
6. No architecture semantic, authority, invariant, diagram, capability, contract, implementation, source, dependency, Product, Theory, Runtime, Kernel, Technical Architecture, M1–M6, or M7 change is introduced.
7. The proposal remains non-authoritative; the canonical architecture, original Freeze Record, and Dashboard remain unchanged before renewed confirmation.
8. EX2 preserves an atomic correction refreeze, durable unique first-add closure history after later commits, original Freeze Record immutability, corrected-canonical SHA-256 binding, the exact authorized path set, CBP4, MDS, and Implementation Authority \`NONE\`.
9. Section 25 preserves the completed original freeze sequence and a durable future lifecycle requiring a Dashboard-authorized Exception Rule, independent Architecture Review, explicit user confirmation, and atomic freeze registration.
10. Section 26 is final-state accurate only after the atomic closure commit: both EX1 and EX2 are closed, EX2 is correction-only, and CBP4 remains the sole delivery gate.`,
  "## 3. Findings": `- Critical Findings: 0
- Important Findings: 0
- Minor Findings: 0`,
  "## 4. Evidence": `- The exact proposal commit \`0db357b2d95873b016878c698c277fe4a4d70a9a\` exists and contains the final reviewed proposal at \`docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md\`.
- The registry contains exactly thirteen unique ordered replacements: six ADR statuses and seven lifecycle corrections across sections 23–28. Every \`from\` value occurs exactly once under the same occurrence rule.
- Applying only the registry removes all eleven registered stale current-state phrases, produces exactly six \`Accepted and frozen.\` statuses, preserves the exact ordered twenty acceptance criteria, and introduces every exact post-application lifecycle text.
- The frozen canonical architecture, original \`docs/ConceptualSystemArchitectureV1FreezeRecord.md\`, and \`docs/MilestoneDashboard.md\` are byte-for-byte and Git-blob identical to \`282f02fccef0cb9541b10d14e83895c59a8f9302\`.
- The original Freeze Record remains immutable; the future correction Freeze Record must bind the corrected canonical SHA-256, proposal baseline, independent review baseline, exact renewed-confirmation evidence, and unique atomic closure commit.
- EX2 authorizes the review path and exact correction path set, requires \`Status: APPROVED\` before confirmation and \`Status: APPROVED AND CLOSED\` only in the atomic refreeze, and grants no implementation authority.
- The current dedicated lifecycle suite protects exact proposal structure, occurrence, stale-text, criteria-order, authority-widening, immutable open-state baselines, and exclusive-state planning. It defines and mutation-tests the planned first-add resolver semantics; actual Git ancestry, a unique first-add closure commit, its parent transition, the exact atomic path set, and corrected-canonical SHA-256 binding remain unprovable until the post-confirmation closure commit.`,
  "## 5. Residual Risks": `1. The reviewed proposal has not been applied. Renewed explicit user correction freeze confirmation remains pending, so the frozen canonical architecture intentionally retains stale candidate lifecycle wording at this stage.
2. Natural-language regression protection cannot prove every future semantic interpretation. The atomic refreeze and any later exception still require independent human architecture review.
3. Closure-commit ancestry, exact parent transition, unique first-add history, exact atomic path set, and corrected-document SHA-256 evidence can be proven only after the explicitly confirmed atomic refreeze commit; the dedicated test must keep that closed-state evidence mandatory.
4. Git proves commit parentage, baseline identity, and file content, but does not prove runtime agent identity. The recorded task-role separation is transparent process provenance, not cryptographic identity evidence; renewed user confirmation and final independent branch review remain required.`,
  "## 6. Review Decision": `Independent frozen lifecycle consistency correction review result: PASS.

Critical Findings are \`0\` and Important Findings are \`0\`. The exact proposal baseline is suitable to be presented for renewed explicit user correction freeze confirmation.

This review does not apply the proposal, mutate the canonical architecture, freeze the correction, close \`CSA-V1-EX2\`, advance the Dashboard, or authorize any implementation.`,
} as const;

type HistoryCommit = {
  sha: string;
  parent?: string;
  addedPaths: readonly string[];
};

function resolveUniqueClosureCommit(
  history: readonly HistoryCommit[],
  head: string,
) {
  const closureCommits = history.filter((commit) =>
    commit.addedPaths.includes(CORRECTION_FREEZE_RECORD_PATH),
  );
  if (closureCommits.length !== 1) {
    throw new Error("expected exactly one closure commit");
  }

  const closure = closureCommits[0]!;
  const commitsBySha = new Map(history.map((commit) => [commit.sha, commit]));
  let cursor: string | undefined = head;
  while (cursor) {
    if (cursor === closure.sha) return closure.sha;
    cursor = commitsBySha.get(cursor)?.parent;
  }

  throw new Error("closure commit is not an ancestor of HEAD");
}

function read(path: string) {
  try {
    return readFileSync(path, "utf8");
  } catch {
    return "";
  }
}

function baseline(path: string) {
  return execFileSync("git", ["show", `${FROZEN_BASELINE}:${path}`], {
    encoding: "utf8",
  });
}

function currentBlob(path: string) {
  return execFileSync("git", ["hash-object", path], {
    encoding: "utf8",
  }).trim();
}

function baselineBlob(path: string) {
  return execFileSync("git", ["rev-parse", `${FROZEN_BASELINE}:${path}`], {
    encoding: "utf8",
  }).trim();
}

function escapeRegExp(value: string) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
}

function sectionBounds(source: string, heading: string) {
  const level = heading.match(/^#+/)?.[0].length;
  if (!level) throw new Error(`invalid heading: ${heading}`);

  const matches = [
    ...source.matchAll(new RegExp(`^${escapeRegExp(heading)}\\r?$`, "gm")),
  ];
  expect(matches).toHaveLength(1);

  const headingStart = matches[0]?.index ?? -1;
  const newline = source.indexOf("\n", headingStart);
  const bodyStart = newline === -1 ? source.length : newline + 1;
  const nextHeading = source
    .slice(bodyStart)
    .search(new RegExp(`^#{1,${level}} `, "m"));

  return {
    headingStart,
    bodyStart,
    end: nextHeading === -1 ? source.length : bodyStart + nextHeading,
  };
}

function section(source: string, heading: string) {
  const bounds = sectionBounds(source, heading);
  return source.slice(bounds.bodyStart, bounds.end);
}

function removeSection(source: string, heading: string) {
  const bounds = sectionBounds(source, heading);
  const start =
    source.slice(Math.max(0, bounds.headingStart - 2), bounds.headingStart) ===
    "\n\n"
      ? bounds.headingStart - 1
      : bounds.headingStart;
  return source.slice(0, start) + source.slice(bounds.end);
}

function metadataValue(source: string, key: string) {
  const matches = [...source.matchAll(new RegExp(`^${key}: (.+)$`, "gm"))];
  expect(matches).toHaveLength(1);
  return matches[0]?.[1];
}

function hasExactMetadata(source: string, key: string, value: string) {
  const matches = [...source.matchAll(new RegExp(`^${key}: (.+)$`, "gm"))];
  return matches.length === 1 && matches[0]?.[1] === value;
}

function normalizeBody(source: string) {
  return source.replace(/\r\n/g, "\n").trim();
}

function exactHeadingCount(source: string, heading: string) {
  return source.split("\n").filter((line) => line === heading).length;
}

function ex3PolicyCompatibilityMatches(source: string) {
  if (
    exactHeadingCount(source, EX3_HEADING) !== 1 ||
    exactHeadingCount(source, EX4_HEADING) !== 1 ||
    source.includes("## CSA-V1-EX3 Refreeze Governance Evidence Correction Frozen")
  ) {
    return false;
  }
  return (
    normalizeBody(section(source, EX3_HEADING)) === EX3_POLICY_BODY &&
    normalizeBody(section(source, EX4_HEADING)) === EX4_POLICY_BODY &&
    removeSection(
      removeSection(
        removeSection(
          removeSection(source, POLICY_HEADING),
          EX2_UNAUTHORIZED_FROZEN_HEADING,
        ),
        EX3_HEADING,
      ),
      EX4_HEADING,
    ) === baseline("docs/FreezePolicy.md")
  );
}

function ex3RoadmapCompatibilityMatches(source: string) {
  if (
    exactHeadingCount(source, EX3_HEADING) !== 1 ||
    exactHeadingCount(source, EX4_HEADING) !== 1 ||
    source.includes("## CSA-V1-EX3 Refreeze Governance Evidence Correction Frozen")
  ) {
    return false;
  }
  return (
    normalizeBody(section(source, EX3_HEADING)) === EX3_ROADMAP_BODY &&
    normalizeBody(section(source, EX4_HEADING)) === EX4_ROADMAP_BODY &&
    removeSection(
      removeSection(removeSection(source, ROADMAP_HEADING), EX3_HEADING),
      EX4_HEADING,
    ) ===
      baseline("docs/RMP-Roadmap.md")
  );
}

function scopeEntries(source: string) {
  return [...source.matchAll(/^- (.+)$/gm)].map((match) => match[1]);
}

function authorizedScopeMatches(source: string) {
  return normalizeBody(source) === AUTHORIZED_SCOPE_BODY;
}

function policyRegistrationMatches(source: string) {
  return normalizeBody(source) === POLICY_BODY;
}

function roadmapRegistrationMatches(source: string) {
  return normalizeBody(source) === ROADMAP_BODY;
}

function jsonRegistry<T>(source: string, heading: string): T {
  const body = normalizeBody(section(source, heading));
  const match = body.match(/^(`{3,})json\n([\s\S]+)\n\1$/);
  if (!match?.[2]) throw new Error(`invalid JSON registry: ${heading}`);
  return JSON.parse(match[2]) as T;
}

type ProposalData = {
  scope: string;
  replacements: readonly Replacement[];
  criteria: readonly string[];
  stalePhrases: readonly string[];
  postApplicationTexts: readonly string[];
  authorityBoundary: string;
};

function proposalDataMatches(data: ProposalData) {
  const uniqueIds = new Set(data.replacements.map(({ id }) => id));
  return (
    normalizeBody(data.scope) === EXACT_PROPOSAL_SCOPE &&
    JSON.stringify(data.replacements) ===
      JSON.stringify(EXPECTED_REPLACEMENTS) &&
    uniqueIds.size === EXPECTED_REPLACEMENTS.length &&
    JSON.stringify(data.criteria) === JSON.stringify(ACCEPTANCE_CRITERIA) &&
    JSON.stringify(data.stalePhrases) ===
      JSON.stringify(STALE_CURRENT_STATE_PHRASES) &&
    JSON.stringify(data.postApplicationTexts) ===
      JSON.stringify(POST_APPLICATION_LIFECYCLE_TEXTS) &&
    normalizeBody(data.authorityBoundary) === EXACT_AUTHORITY_BOUNDARY
  );
}

function proposalData(source: string): ProposalData {
  return {
    scope: section(source, "## Scope"),
    replacements: jsonRegistry<Replacement[]>(
      source,
      "## Exact Ordered Replacement Registry",
    ),
    criteria: jsonRegistry<string[]>(
      source,
      "## Exact Ordered Acceptance Criteria Registry",
    ),
    stalePhrases: jsonRegistry<string[]>(
      source,
      "## Exact Stale Current-State Phrase Registry",
    ),
    postApplicationTexts: jsonRegistry<string[]>(
      source,
      "## Exact Post-Application Lifecycle Text Registry",
    ),
    authorityBoundary: section(source, "## Authority Boundary"),
  };
}

function proposalSourceMatches(source: string) {
  try {
    const firstSection = source.indexOf("\n## ");
    const headings = [...source.matchAll(/^## .+$/gm)].map((match) => match[0]);
    return (
      firstSection !== -1 &&
      normalizeBody(source.slice(0, firstSection)) ===
        EXACT_PROPOSAL_PREAMBLE &&
      JSON.stringify(headings) === JSON.stringify(EXACT_PROPOSAL_HEADINGS) &&
      proposalDataMatches(proposalData(source))
    );
  } catch {
    return false;
  }
}

function reviewSourceMatches(source: string) {
  try {
    const proposal = read(
      "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationProposal.md",
    );
    const begin = "<!-- EX2-REVIEW-TARGET:BEGIN -->\n";
    const end = "<!-- EX2-REVIEW-TARGET:END -->";
    const start = proposal.indexOf(begin);
    const finish = proposal.indexOf(end, start + begin.length);
    return start >= 0 && finish > start && source === proposal.slice(start + begin.length, finish);
  } catch {
    return false;
  }
}

function commitFile(commit: string, path: string) {
  return execFileSync("git", ["show", `${commit}:${path}`], {
    encoding: "utf8",
  });
}

function sha256(source: string) {
  return createHash("sha256").update(source).digest("hex");
}

function freezeInvariantRows(source: string) {
  return [
    ...section(source, "## 3. Twenty Frozen Authority Invariants").matchAll(
      /^\| (CSA-FR-\d{2}) \| ([^\n]+) \|$/gm,
    ),
  ].map((match) => [match[1], match[2]]);
}

function applyReplacementRegistry(
  source: string,
  replacements: readonly Replacement[],
) {
  return replacements.reduce((result, replacement) => {
    const matches = result.split(replacement.from).length - 1;
    if (matches !== replacement.occurrenceCount) {
      throw new Error(
        `${replacement.id}: expected ${replacement.occurrenceCount} occurrence, received ${matches}`,
      );
    }
    return result.replace(replacement.from, replacement.to);
  }, source);
}

function applicationResultMatches(source: string) {
  return (
    EXPECTED_REPLACEMENTS.every(
      ({ from, to }) => !source.includes(from) && source.includes(to),
    ) &&
    STALE_CURRENT_STATE_PHRASES.every((phrase) => !source.includes(phrase)) &&
    POST_APPLICATION_LIFECYCLE_TEXTS.every((text) => source.includes(text)) &&
    (source.match(/\*\*Status:\*\* Accepted and frozen\./g)?.length ?? 0) ===
      6 &&
    JSON.stringify(
      [
        ...section(source, "## 23. 架构验收标准").matchAll(/^\d+\. (.+)$/gm),
      ].map((match) => match[1]),
    ) === JSON.stringify(ACCEPTANCE_CRITERIA)
  );
}

function correctionFreezeRecordMatches(source: string, canonical: string) {
  return (
    hasExactMetadata(source, "Status", "FROZEN") &&
    hasExactMetadata(
      source,
      "Authority",
      "CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE",
    ) &&
    hasExactMetadata(
      source,
      "User Correction Freeze Confirmation",
      "CONFIRMED",
    ) &&
    hasExactMetadata(source, "Implementation Authority", "NONE") &&
    hasExactMetadata(source, "Architecture Exception", "PASS") &&
    hasExactMetadata(source, "Proposal Baseline", PROPOSAL_BASELINE) &&
    hasExactMetadata(
      source,
      "Correction Review Baseline",
      CORRECTION_REVIEW_BASELINE,
    ) &&
    hasExactMetadata(
      source,
      "Original Reviewed Candidate",
      REVIEWED_CANDIDATE_BASELINE,
    ) &&
    hasExactMetadata(
      source,
      "Original Canonical Freeze Commit",
      ORIGINAL_CANONICAL_FREEZE_COMMIT,
    ) &&
    hasExactMetadata(source, "Final Correction Review", REVIEW_PATH) &&
    hasExactMetadata(source, "Corrected Canonical SHA-256", sha256(canonical)) &&
    hasExactMetadata(
      source,
      "Renewed Correction Freeze Question",
      EXACT_CONFIRMATION_QUESTION,
    ) &&
    hasExactMetadata(
      source,
      "Renewed Correction Freeze Response",
      EXACT_CONFIRMATION_RESPONSE,
    ) &&
    !source.includes("Implementation Authority: GRANTED")
  );
}

describe("CSA-V1-EX2 frozen lifecycle correction authorization", () => {
  const exception = read(EXCEPTION_PATH);
  const freezePolicy = commitFile(
    "7df6f77ccdd8e5bd77677d487f25595b968b616b",
    "docs/FreezePolicy.md",
  );
  const roadmap = commitFile(
    "7df6f77ccdd8e5bd77677d487f25595b968b616b",
    "docs/RMP-Roadmap.md",
  );
  const dashboard = read("docs/MilestoneDashboard.md");
  const plan = read(
    "docs/superpowers/plans/2026-07-29-csa-v1-ex2-frozen-lifecycle-correction.md",
  );

  test("registers exact closed metadata without implementation authority", () => {
    expect(metadataValue(exception, "Status")).toBe("APPROVED AND CLOSED");
    expect(metadataValue(exception, "Implementation Authority")).toBe("NONE");
    expect(metadataValue(exception, "Architecture Exception")).toBe("PASS");
    expect(metadataValue(exception, "User Correction Freeze Confirmation")).toBe(
      "CONFIRMED",
    );
  });

  test("binds the renewed confirmation and excludes the earlier 可以", () => {
    expect(exception).toContain(
      "The user's `可以` authorizes creation and execution of `CSA-V1-EX2`; it is not renewed correction freeze confirmation.",
    );
    expect(exception).toContain(
      `Renewed Correction Freeze Question: ${EXACT_CONFIRMATION_QUESTION}`,
    );
    expect(exception).toContain(
      `Renewed Correction Freeze Response: ${EXACT_CONFIRMATION_RESPONSE}`,
    );
    expect(exception).toContain(
      "The earlier `可以` is explicitly excluded from correction freeze confirmation evidence.",
    );
  });

  test("keeps the Dashboard byte-identical with CBP4 as its only next step", () => {
    expect(dashboard).toBe(baseline("docs/MilestoneDashboard.md"));
    expect(currentBlob("docs/MilestoneDashboard.md")).toBe(
      baselineBlob("docs/MilestoneDashboard.md"),
    );
    const allowedNextStep = dashboard
      .split("## Allowed Next Step")[1]
      ?.split("## Forbidden")[0]
      ?.trim();
    expect(allowedNextStep).toBe("- Growth Path AI (CBP4)");
  });

  test("updates only the named Roadmap section and preserves its byte-zero baseline", () => {
    const roadmapBaseline = baseline("docs/RMP-Roadmap.md");
    expect(roadmap.split("\n", 1)[0]).toBe(roadmapBaseline.split("\n", 1)[0]);
    expect(ex3RoadmapCompatibilityMatches(roadmap)).toBe(true);

    const registration = section(roadmap, ROADMAP_HEADING);
    expect(registration).toContain("Status: APPROVED AND CLOSED / FROZEN");
    expect(registration).toContain("Implementation Authority: NONE");
    expect(registration).toContain(PROPOSAL_BASELINE);
    expect(registration).toContain(CORRECTION_REVIEW_BASELINE);
    expect(registration).toContain("Growth Path AI (CBP4)");
  });

  test("keeps the original FreezeRecord immutable and applies exactly the reviewed canonical correction", () => {
    const originalFreezeRecord = "docs/ConceptualSystemArchitectureV1FreezeRecord.md";
    expect(read(originalFreezeRecord)).toBe(baseline(originalFreezeRecord));
    expect(currentBlob(originalFreezeRecord)).toBe(baselineBlob(originalFreezeRecord));
    const canonicalPath = "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md";
    expect(read(canonicalPath)).toBe(
      applyReplacementRegistry(baseline(canonicalPath), EXPECTED_REPLACEMENTS),
    );
  });

  test("limits authorization to the exact correction path set", () => {
    const scope = section(exception, "## Authorized Paths");

    expect(scopeEntries(scope)).toEqual(AUTHORIZED_SCOPE_ENTRIES);
    expect(authorizedScopeMatches(scope)).toBe(true);
  });

  test("forbids every product and implementation surface", () => {
    const forbidden = section(exception, "## Forbidden Scope");
    for (const boundary of [
      "Product",
      "Theory",
      "Runtime",
      "Kernel",
      "Technical Architecture",
      "source",
      "schema",
      "dependency",
      "API",
      "UI",
      "Prompt",
      "persistence",
      "deployment",
      "M1–M6",
      "M7",
    ]) {
      expect(forbidden).toContain(boundary);
    }
    expect(forbidden).toContain("no implementation authority");
  });

  test("preserves unrelated FreezePolicy content while registering the closed correction freeze", () => {
    const correctionHeading = EX2_UNAUTHORIZED_FROZEN_HEADING;
    expect(ex3PolicyCompatibilityMatches(freezePolicy)).toBe(true);

    const policy = section(freezePolicy, POLICY_HEADING);
    const frozen = section(freezePolicy, correctionHeading);
    expect(policy).toContain("Status: APPROVED AND CLOSED");
    expect(policy).toContain("User Correction Freeze Confirmation: CONFIRMED");
    expect(policy).toContain("Implementation Authority: NONE");
    expect(frozen).toContain("Status: FROZEN");
    expect(frozen).toContain("Implementation Authority: NONE");
    expect(frozen).toContain(PROPOSAL_BASELINE);
    expect(frozen).toContain(CORRECTION_REVIEW_BASELINE);
    expect(exception).toContain(ATOMIC_CORRECTION_RULE);
    expect(exception).toContain("Implementation Authority: NONE");
  });

  test("rejects any EX3 or EX4 pre-registration mutation or unrelated governance section", () => {
    expect(ex3PolicyCompatibilityMatches(freezePolicy)).toBe(true);
    expect(ex3RoadmapCompatibilityMatches(roadmap)).toBe(true);

    expect(
      ex3PolicyCompatibilityMatches(
        freezePolicy.replace(EX3_HEADING, "## CSA-V1-EX3 Changed Heading"),
      ),
    ).toBe(false);
    expect(
      ex3PolicyCompatibilityMatches(
        freezePolicy.replace(
          EX3_POLICY_BODY,
          EX3_POLICY_BODY.replace(
            "Implementation Authority: NONE",
            "Implementation Authority: GRANTED",
          ),
        ),
      ),
    ).toBe(false);
    expect(
      ex3RoadmapCompatibilityMatches(
        roadmap.replace(
          EX3_ROADMAP_BODY,
          `${EX3_ROADMAP_BODY}\n\nContradictory extra prose.`,
        ),
      ),
    ).toBe(false);
    expect(
      ex3PolicyCompatibilityMatches(
        freezePolicy.replace(EX4_HEADING, "## CSA-V1-EX4 Changed Heading"),
      ),
    ).toBe(false);
    expect(
      ex3PolicyCompatibilityMatches(
        freezePolicy.replace(
          EX4_POLICY_BODY,
          EX4_POLICY_BODY.replace(
            "Implementation Authority: NONE",
            "Implementation Authority: GRANTED",
          ),
        ),
      ),
    ).toBe(false);
    expect(
      ex3RoadmapCompatibilityMatches(
        roadmap.replace(
          EX4_ROADMAP_BODY,
          `${EX4_ROADMAP_BODY}\n\nContradictory extra prose.`,
        ),
      ),
    ).toBe(false);
    expect(
      ex3PolicyCompatibilityMatches(
        freezePolicy.replace(
          "then the mechanical ReviewBaseline checkpoint",
          "then an unauthorized governance-correction application",
        ),
      ),
    ).toBe(false);
    expect(
      ex3RoadmapCompatibilityMatches(
        roadmap.replace(
          ", then the mechanical ReviewBaseline checkpoint",
          "",
        ),
      ),
    ).toBe(false);
    for (const source of [freezePolicy, roadmap]) {
      const matcher =
        source === freezePolicy
          ? ex3PolicyCompatibilityMatches
          : ex3RoadmapCompatibilityMatches;
      expect(
        matcher(
          `${source}\n## CSA-V1-EX3 Refreeze Governance Evidence Correction Frozen\n\nStatus: FROZEN\n`,
        ),
      ).toBe(false);
      expect(
        matcher(`${source}\n${EX4_HEADING}\n\nStatus: FROZEN\n`),
      ).toBe(false);
      expect(
        matcher(`${source}\n## Unrelated Governance Section\n\nUnauthorized.\n`),
      ).toBe(false);
    }
  });

  test("self-validates that changed path responsibilities are rejected", () => {
    const scope = section(exception, "## Authorized Paths");
    const mutated = scope.replace(
      "execution plan only.",
      "execution plan and implementation authority.",
    );

    expect(authorizedScopeMatches(mutated)).toBe(false);
  });

  test("rejects authority widening and extra Roadmap progression", () => {
    expect(section(freezePolicy, POLICY_HEADING)).not.toContain(
      "Implementation Authority: GRANTED",
    );
    expect(section(roadmap, ROADMAP_HEADING)).not.toContain(
      "Allowed Next Step: Database Design",
    );
  });

  test("plans two exclusive lifecycle states and post-commit atomic proof", () => {
    const task5 = section(
      plan,
      "### Task 5: Apply and atomically refreeze after explicit confirmation",
    );

    expect(task5).toContain("exactly two mutually exclusive governance states");
    expect(task5).toContain(APPROVED_STATE_PLAN_RULE);
    expect(task5).toContain(CLOSED_STATE_PLAN_RULE);
    expect(task5).toContain(
      "the exact ordered texts of all twenty acceptance criteria",
    );
    expect(task5).toContain(
      "all six exact `Accepted and frozen.` ADR statuses",
    );
    expect(task5).toContain("absence of every stale candidate phrase");
    expect(task5).toContain(
      "the dedicated atomic-history assertion is the single expected RED because no first-add closure commit exists yet",
    );
    expect(task5).toContain(
      `Immediately after the single atomic commit, ${EXACT_FOUR_FILE_WORDING} must be GREEN`,
    );
    expect(task5).not.toContain(
      "require the current `HEAD` to be the atomic closure commit",
    );
    expect(task5).toContain(
      "git log --diff-filter=A --format=%H -- docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
    );
    expect(task5).toContain(
      "require exactly one first-add commit and record its full SHA",
    );
    expect(task5).toContain(
      "require the resolved closure commit to be an ancestor of the current `HEAD`",
    );
    expect(task5).toContain(
      "Future legitimate commits after the closure commit must not break this regression",
    );
    expect(task5).toContain(
      "Inspect the closure commit's first parent and require exact `Status: APPROVED`; inspect the closure commit and require exact `Status: APPROVED AND CLOSED`.",
    );
    expect(task5).toContain(
      "At the resolved closure commit, inspect and validate the new correction Freeze Record, correction review, corrected canonical architecture, both acceptance tests, exception closure, named FreezePolicy/Roadmap sections, and CHANGELOG correction entry.",
    );
    expect(task5).toContain(
      "Require the original Freeze Record to remain byte-for-byte and blob-identical",
    );
    expect(task5).toContain(
      "Require the Dashboard blob and exact Allowed Next Step, plus the Roadmap byte-zero line/blob, to remain unchanged.",
    );
    expect(task5).toContain(
      ["```text", ...ATOMIC_TASK5_PATHS, "```"].join("\n"),
    );
    expect(task5).toContain("sort both lists and require exact set equality");
    expect(task5).toContain(
      "reject every extra governance, source, dependency, or implementation path",
    );
    expect(task5).not.toContain("Expected: all tests PASS");
  });

  test("resolves the immutable closure commit after HEAD advances", () => {
    const history: readonly HistoryCommit[] = [
      { sha: "approved", addedPaths: [] },
      {
        sha: "closure",
        parent: "approved",
        addedPaths: [CORRECTION_FREEZE_RECORD_PATH],
      },
      { sha: "later", parent: "closure", addedPaths: [] },
    ];

    expect(resolveUniqueClosureCommit(history, "later")).toBe("closure");
    expect(() =>
      resolveUniqueClosureCommit(
        [
          ...history,
          {
            sha: "duplicate",
            parent: "later",
            addedPaths: [CORRECTION_FREEZE_RECORD_PATH],
          },
        ],
        "duplicate",
      ),
    ).toThrow("expected exactly one closure commit");
    expect(() =>
      resolveUniqueClosureCommit(
        [
          history[0]!,
          history[1]!,
          { sha: "unrelated", parent: "approved", addedPaths: [] },
        ],
        "unrelated",
      ),
    ).toThrow("closure commit is not an ancestor of HEAD");
  });

  test("names every exact Task 6 static and gate command", () => {
    const task6 = section(
      plan,
      "### Task 6: Final verification and final independent review",
    );

    expect(task6).toContain(EXACT_TASK6_COMMANDS);
  });

  test("uses one exact four-file regression count throughout Tasks 3, 5, and 6", () => {
    for (const heading of [
      "### Task 3: Perform independent correction review",
      "### Task 5: Apply and atomically refreeze after explicit confirmation",
      "### Task 6: Final verification and final independent review",
    ]) {
      expect(section(plan, heading)).toContain(EXACT_FOUR_FILE_WORDING);
    }
    for (const inaccurate of [
      "dedicated test plus the four architecture tests",
      "full dedicated test plus all four architecture tests",
      "all content assertions and the other four architecture tests",
      "Run the four architecture tests",
    ]) {
      expect(plan).not.toContain(inaccurate);
    }
  });
});

describe("CSA-V1-EX2 exact non-authoritative correction proposal", () => {
  const proposal = read(PROPOSAL_PATH);
  const canonical = read(
    "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
  );
  const canonicalBaseline = baseline(
    "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
  );

  test("exists with exact proposal metadata and no authority", () => {
    expect(proposal).not.toBe("");
    expect(metadataValue(proposal, "Status")).toBe("PROPOSED");
    expect(metadataValue(proposal, "Type")).toBe(
      "Frozen lifecycle consistency correction proposal",
    );
    expect(metadataValue(proposal, "Architecture Exception")).toBe(
      EXCEPTION_PATH,
    );
    expect(
      metadataValue(proposal, "Original Reviewed Candidate Baseline"),
    ).toBe(REVIEWED_CANDIDATE_BASELINE);
    expect(metadataValue(proposal, "Canonical Freeze Baseline")).toBe(
      FROZEN_BASELINE,
    );
    expect(metadataValue(proposal, "Implementation Authority")).toBe("NONE");
    expect(metadataValue(proposal, "Canonical Mutation Authority")).toBe(
      "NONE BEFORE RENEWED CONFIRMATION",
    );
  });

  test("is authorized by EX2 and preserves exact non-authoritative scope", () => {
    const exception = read(EXCEPTION_PATH);
    expect(exception).toContain(
      `\`${PROPOSAL_PATH}\` — exact non-authoritative correction proposal before renewed confirmation.`,
    );
    expect(normalizeBody(section(proposal, "## Scope"))).toBe(
      EXACT_PROPOSAL_SCOPE,
    );
    expect(normalizeBody(section(proposal, "## Authority Boundary"))).toBe(
      EXACT_AUTHORITY_BOUNDARY,
    );
    expect(proposalSourceMatches(proposal)).toBe(true);
  });

  test("registers the exact unique ordered replacements without judgment", () => {
    const registry = jsonRegistry<Replacement[]>(
      proposal,
      "## Exact Ordered Replacement Registry",
    );

    expect(registry).toEqual(EXPECTED_REPLACEMENTS);
    expect(registry).toHaveLength(13);
    expect(new Set(registry.map(({ id }) => id)).size).toBe(13);
    expect(registry.filter(({ id }) => id.startsWith("ADR-"))).toHaveLength(6);
    expect(
      canonicalBaseline.match(/\*\*Status:\*\* Proposed for candidate review\./g),
    ).toHaveLength(6);
  });

  test("preserves all twenty acceptance criteria as an exact ordered text array", () => {
    const canonicalCriteria = [
      ...section(canonicalBaseline, "## 23. 架构验收标准").matchAll(/^\d+\. (.+)$/gm),
    ].map((match) => match[1]);
    const proposalCriteria = jsonRegistry<string[]>(
      proposal,
      "## Exact Ordered Acceptance Criteria Registry",
    );

    expect(canonicalCriteria).toEqual(ACCEPTANCE_CRITERIA);
    expect(proposalCriteria).toEqual(ACCEPTANCE_CRITERIA);
    expect(proposalCriteria).toHaveLength(20);
  });

  test("records exact stale phrases and exact post-application lifecycle text", () => {
    const staleRegistry = jsonRegistry<string[]>(
      proposal,
      "## Exact Stale Current-State Phrase Registry",
    );
    expect(staleRegistry).toEqual(STALE_CURRENT_STATE_PHRASES);
    expect(staleRegistry).toHaveLength(11);
    expect(new Set(staleRegistry).size).toBe(11);
    expect(
      jsonRegistry<string[]>(
        proposal,
        "## Exact Post-Application Lifecycle Text Registry",
      ),
    ).toEqual(POST_APPLICATION_LIFECYCLE_TEXTS);

    const applied = applyReplacementRegistry(
      canonicalBaseline,
      EXPECTED_REPLACEMENTS,
    );
    expect(canonical).toBe(applied);
    expect(applicationResultMatches(applied)).toBe(true);
    for (const replacement of EXPECTED_REPLACEMENTS) {
      expect(applied).not.toContain(replacement.from);
      expect(applied).toContain(replacement.to);
    }
    for (const phrase of STALE_CURRENT_STATE_PHRASES) {
      expect(applied).not.toContain(phrase);
    }
    for (const text of POST_APPLICATION_LIFECYCLE_TEXTS) {
      expect(applied).toContain(text);
    }
    expect(applied).not.toContain("Proposed for candidate review.");
    expect(
      applied.match(/\*\*Status:\*\* Accepted and frozen\./g),
    ).toHaveLength(6);
    expect(
      [
        ...section(applied, "## 23. 架构验收标准").matchAll(/^\d+\. (.+)$/gm),
      ].map((match) => match[1]),
    ).toEqual(ACCEPTANCE_CRITERIA);
  });

  test("rejects dropped, reordered, or changed acceptance criteria", () => {
    const data = proposalData(proposal);
    expect(proposalDataMatches(data)).toBe(true);
    expect(
      proposalDataMatches({ ...data, criteria: data.criteria.slice(1) }),
    ).toBe(false);
    expect(
      proposalDataMatches({
        ...data,
        criteria: [
          data.criteria[1]!,
          data.criteria[0]!,
          ...data.criteria.slice(2),
        ],
      }),
    ).toBe(false);
    expect(
      proposalDataMatches({
        ...data,
        criteria: [
          "只有两个 Personal Intelligence Kernel。",
          ...data.criteria.slice(1),
        ],
      }),
    ).toBe(false);
  });

  test("rejects a seventh ADR status or semantic scope expansion", () => {
    const data = proposalData(proposal);
    expect(
      proposalDataMatches({
        ...data,
        replacements: [
          ...data.replacements,
          {
            id: "ADR-007-STATUS",
            location: "Section 21 / ADR-007 / Status",
            from: "Proposed for candidate review.",
            to: "Accepted and frozen.",
            occurrenceCount: 1,
          },
        ],
      }),
    ).toBe(false);
    expect(
      proposalDataMatches({
        ...data,
        scope: `${data.scope.trim()}\n\nIt may also change one architecture capability.`,
      }),
    ).toBe(false);
    expect(
      proposalSourceMatches(
        proposal.replace(
          "\n## Authority Boundary",
          "\n## Additional Authority\n\nImplementation and canonical mutation are authorized.\n\n## Authority Boundary",
        ),
      ),
    ).toBe(false);
  });

  test("rejects generic or duplicate ADR sources and reintroduced stale text", () => {
    const data = proposalData(proposal);
    const genericAdrRegistry = [
      {
        ...data.replacements[0]!,
        from: "Proposed for candidate review.",
        to: "Accepted and frozen.",
      },
      ...data.replacements.slice(1),
    ];

    expect(
      proposalDataMatches({ ...data, replacements: genericAdrRegistry }),
    ).toBe(false);
    expect(() =>
      applyReplacementRegistry(canonicalBaseline, genericAdrRegistry),
    ).toThrow("expected 1 occurrence, received 6");
    expect(() =>
      applyReplacementRegistry(
        `${canonicalBaseline}\n\n${EXPECTED_REPLACEMENTS[0]!.from}`,
        EXPECTED_REPLACEMENTS,
      ),
    ).toThrow("expected 1 occurrence, received 2");

    const applied = applyReplacementRegistry(
      canonicalBaseline,
      EXPECTED_REPLACEMENTS,
    );
    for (const staleText of [
      "Proposed for candidate review.",
      "本候选文档不包含：",
      "## 28. 候选结论",
      "它必须按以下顺序前进：",
      "候选文档、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现还必须：",
    ]) {
      expect(applicationResultMatches(`${applied}\n${staleText}`)).toBe(false);
    }
  });

  test("keeps original FreezeRecord, Dashboard, and Roadmap byte-zero frozen while applying exactly the proposal", () => {
    expect(canonical).toBe(
      applyReplacementRegistry(canonicalBaseline, EXPECTED_REPLACEMENTS),
    );
    for (const path of [
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
      "docs/MilestoneDashboard.md",
    ]) {
      expect(read(path)).toBe(baseline(path));
      expect(currentBlob(path)).toBe(baselineBlob(path));
    }
    expect(read("docs/RMP-Roadmap.md").split("\n", 1)[0]).toBe(
      baseline("docs/RMP-Roadmap.md").split("\n", 1)[0],
    );
  });
});

describe("CSA-V1-EX2 correction freeze evidence", () => {
  const freezeRecord = read(CORRECTION_FREEZE_RECORD_PATH);
  const canonicalPath =
    "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md";
  const canonical = read(canonicalPath);
  const originalFreezeRecordPath =
    "docs/ConceptualSystemArchitectureV1FreezeRecord.md";

  test("binds exact frozen authority, confirmation, baselines, review, and corrected SHA-256", () => {
    expect(correctionFreezeRecordMatches(freezeRecord, canonical)).toBe(true);
    expect(metadataValue(freezeRecord, "Status")).toBe("FROZEN");
    expect(metadataValue(freezeRecord, "Authority")).toBe(
      "CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE",
    );
    expect(
      metadataValue(freezeRecord, "User Correction Freeze Confirmation"),
    ).toBe("CONFIRMED");
    expect(metadataValue(freezeRecord, "Implementation Authority")).toBe(
      "NONE",
    );
    expect(metadataValue(freezeRecord, "Architecture Exception")).toBe(
      "PASS",
    );
    expect(metadataValue(freezeRecord, "Proposal Baseline")).toBe(
      PROPOSAL_BASELINE,
    );
    expect(metadataValue(freezeRecord, "Correction Review Baseline")).toBe(
      CORRECTION_REVIEW_BASELINE,
    );
    expect(metadataValue(freezeRecord, "Original Reviewed Candidate")).toBe(
      REVIEWED_CANDIDATE_BASELINE,
    );
    expect(
      metadataValue(freezeRecord, "Original Canonical Freeze Commit"),
    ).toBe(ORIGINAL_CANONICAL_FREEZE_COMMIT);
    expect(metadataValue(freezeRecord, "Final Correction Review")).toBe(
      REVIEW_PATH,
    );
    expect(metadataValue(freezeRecord, "Corrected Canonical SHA-256")).toBe(
      sha256(canonical),
    );
    expect(metadataValue(freezeRecord, "Renewed Correction Freeze Question")).toBe(
      EXACT_CONFIRMATION_QUESTION,
    );
    expect(metadataValue(freezeRecord, "Renewed Correction Freeze Response")).toBe(
      EXACT_CONFIRMATION_RESPONSE,
    );
    expect(freezeRecord).toContain(
      "The earlier `可以` is not correction freeze confirmation evidence.",
    );
  });

  test("freezes only lifecycle consistency and test protection while preserving all twenty original invariants", () => {
    expect(section(freezeRecord, "## 2. Frozen Correction Scope")).toContain(
      "lifecycle consistency wording and exact acceptance-test protection only",
    );
    expect(section(freezeRecord, "## 2. Frozen Correction Scope")).toContain(
      "Architecture semantics are unchanged",
    );
    const originalRows = freezeInvariantRows(read(originalFreezeRecordPath));
    const correctionRows = freezeInvariantRows(freezeRecord);
    expect(originalRows).toHaveLength(20);
    expect(correctionRows).toEqual(originalRows);
    expect(correctionRows).toHaveLength(20);
    expect(new Set(correctionRows.map(([id]) => id)).size).toBe(20);
    expect(read(originalFreezeRecordPath)).toBe(baseline(originalFreezeRecordPath));
    expect(currentBlob(originalFreezeRecordPath)).toBe(
      baselineBlob(originalFreezeRecordPath),
    );
  });

  test("preserves CBP4, downstream gates, immutable original freeze evidence, and the future change rule", () => {
    expect(section(freezeRecord, "## 4. Downstream Gate")).toContain(
      "Growth Path AI (CBP4)",
    );
    expect(section(freezeRecord, "## 4. Downstream Gate")).toContain(
      "Database Design, API Design, and M7 remain unauthorized",
    );
    expect(section(freezeRecord, "## 5. Change Rule")).toContain(
      "new Dashboard-authorized exception, independent Architecture Review, explicit user confirmation, and a new atomic freeze record",
    );
    expect(section(freezeRecord, "## 5. Change Rule")).toContain(
      "original Freeze Record remains immutable",
    );
  });

  test("rejects stale prose, changed criteria, a seventh ADR, false confirmation, and authority widening", () => {
    expect(applicationResultMatches(canonical)).toBe(true);
    expect(
      applicationResultMatches(
        canonical.replace(
          `1. ${ACCEPTANCE_CRITERIA[0]}`,
          "1. 只有两个 Personal Intelligence Kernel。",
        ),
      ),
    ).toBe(false);
    expect(
      applicationResultMatches(
        `${canonical}\n### ADR-007：Unauthorized\n\n- **Status:** Accepted and frozen.`,
      ),
    ).toBe(false);
    expect(applicationResultMatches(`${canonical}\n${STALE_CURRENT_STATE_PHRASES[0]}`)).toBe(
      false,
    );
    expect(
      correctionFreezeRecordMatches(
        freezeRecord.replace(
        "User Correction Freeze Confirmation: CONFIRMED",
        "User Correction Freeze Confirmation: PENDING",
        ),
        canonical,
      ),
    ).toBe(false);
    expect(
      correctionFreezeRecordMatches(
        freezeRecord.replace(
          "Implementation Authority: NONE",
          "Implementation Authority: GRANTED",
        ),
        canonical,
      ),
    ).toBe(false);
  });

  test("resolves and validates the unique atomic closure commit from durable first-add history", () => {
    const closureCommits = execFileSync(
      "git",
      [
        "log",
        "--diff-filter=A",
        "--format=%H",
        "--",
        CORRECTION_FREEZE_RECORD_PATH,
      ],
      { encoding: "utf8" },
    )
      .trim()
      .split("\n")
      .filter(Boolean);

    expect(closureCommits).toHaveLength(1);
    const closureCommit = closureCommits[0]!;
    expect(() =>
      execFileSync("git", ["merge-base", "--is-ancestor", closureCommit, "HEAD"]),
    ).not.toThrow();

    const parent = execFileSync("git", ["rev-parse", `${closureCommit}^`], {
      encoding: "utf8",
    }).trim();
    expect(metadataValue(commitFile(parent, EXCEPTION_PATH), "Status")).toBe(
      "APPROVED",
    );
    expect(metadataValue(commitFile(closureCommit, EXCEPTION_PATH), "Status")).toBe(
      "APPROVED AND CLOSED",
    );

    const changedPaths = execFileSync(
      "git",
      ["diff-tree", "--no-commit-id", "--name-only", "-r", parent, closureCommit],
      { encoding: "utf8" },
    )
      .trim()
      .split("\n")
      .filter(Boolean)
      .sort();
    expect(changedPaths).toEqual([...ATOMIC_TASK5_PATHS].sort());

    const closureFreezeRecord = commitFile(
      closureCommit,
      CORRECTION_FREEZE_RECORD_PATH,
    );
    const closureCanonical = commitFile(closureCommit, canonicalPath);
    expect(metadataValue(closureFreezeRecord, "Corrected Canonical SHA-256")).toBe(
      sha256(closureCanonical),
    );
    expect(metadataValue(closureFreezeRecord, "Proposal Baseline")).toBe(
      PROPOSAL_BASELINE,
    );
    expect(metadataValue(closureFreezeRecord, "Correction Review Baseline")).toBe(
      CORRECTION_REVIEW_BASELINE,
    );
    expect(commitFile(closureCommit, REVIEW_PATH)).toContain(
      "User Correction Freeze Confirmation: CONFIRMED",
    );
    expect(applicationResultMatches(closureCanonical)).toBe(true);
    expect(commitFile(closureCommit, "docs/FreezePolicy.md")).toContain(
      "## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen",
    );
    expect(commitFile(closureCommit, "docs/RMP-Roadmap.md")).toContain(
      "Status: APPROVED AND CLOSED / FROZEN",
    );
    expect(commitFile(closureCommit, "docs/CHANGELOG.md")).toContain(
      "## Conceptual System Architecture v1.0 - Lifecycle Consistency Correction Freeze",
    );
    for (const testPath of [
      "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts",
      "tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts",
    ]) {
      expect(commitFile(closureCommit, testPath)).not.toBe("");
    }

    expect(
      execFileSync("git", [
        "rev-parse",
        `${closureCommit}:${originalFreezeRecordPath}`,
      ], { encoding: "utf8" }).trim(),
    ).toBe(baselineBlob(originalFreezeRecordPath));
    expect(
      execFileSync("git", [
        "rev-parse",
        `${closureCommit}:docs/MilestoneDashboard.md`,
      ], { encoding: "utf8" }).trim(),
    ).toBe(baselineBlob("docs/MilestoneDashboard.md"));
    expect(
      commitFile(closureCommit, "docs/MilestoneDashboard.md")
        .split("## Allowed Next Step")[1]
        ?.split("## Forbidden")[0]
        ?.trim(),
    ).toBe("- Growth Path AI (CBP4)");
    const baselineByteZero = baseline("docs/RMP-Roadmap.md").split("\n", 1)[0]!;
    const closureByteZero = commitFile(closureCommit, "docs/RMP-Roadmap.md").split(
      "\n",
      1,
    )[0]!;
    expect(closureByteZero).toBe(baselineByteZero);
    expect(sha256(closureByteZero)).toBe(sha256(baselineByteZero));
  });
});

describe("CSA-V1-EX2 confirmed frozen lifecycle correction review", () => {
  const review = read(REVIEW_PATH);
  const proposal = read(PROPOSAL_PATH);
  const exception = read(EXCEPTION_PATH);

  test("records exact PASS metadata with confirmed correction and no implementation authority", () => {
    expect(review).not.toBe("");
    expect(metadataValue(review, "Status")).toBe("PASS");
    expect(metadataValue(review, "Review Type")).toBe(
      "Independent frozen lifecycle consistency correction review",
    );
    expect(metadataValue(review, "Reviewer Role")).toBe(
      "Independent Task 3 correction reviewer",
    );
    expect(metadataValue(review, "Review Separation")).toBe(
      "Proposal authored under csa_ex2_task2_impl; review executed under csa_ex2_task3_review",
    );
    expect(metadataValue(review, "Provenance Limitation")).toBe(
      "Git proves commit parentage, baselines, and content; the recorded task-role separation is transparent historical process provenance, not cryptographic identity evidence.",
    );
    expect(metadataValue(review, "Architecture Review Result")).toBe("PASS");
    expect(metadataValue(review, "Critical Findings")).toBe("0");
    expect(metadataValue(review, "Important Findings")).toBe("0");
    expect(metadataValue(review, "Implementation Authority")).toBe("NONE");
    expect(metadataValue(review, "User Correction Freeze Confirmation")).toBe(
      "CONFIRMED",
    );
    expect(metadataValue(review, "Canonical Mutation Authority")).toBe(
      "EXHAUSTED BY EX2 CLOSURE",
    );
    expect(metadataValue(review, "Proposal Baseline")).toBe(PROPOSAL_BASELINE);
    expect(metadataValue(review, "Correction Review Baseline")).toBe(
      CORRECTION_REVIEW_BASELINE,
    );
    expect(metadataValue(review, "Original Reviewed Candidate Baseline")).toBe(
      REVIEWED_CANDIDATE_BASELINE,
    );
    expect(metadataValue(review, "Canonical Freeze Baseline")).toBe(
      FROZEN_BASELINE,
    );
    expect(metadataValue(review, "Atomic Application Evidence")).toBe(
      CORRECTION_FREEZE_RECORD_PATH,
    );
    expect(metadataValue(review, "Dashboard Allowed Next Step")).toBe(
      "Growth Path AI (CBP4)",
    );
  });

  test("locks the exact section set and complete reviewed evidence", () => {
    expect(reviewSourceMatches(review)).toBe(true);
    expect(exception).toContain(
      `\`${REVIEW_PATH}\` — independent correction review before renewed confirmation, then confirmation metadata only in the atomic correction freeze.`,
    );
  });

  test("binds the review to the exact proposal and final correction-review baselines", () => {
    expect(
      execFileSync("git", ["cat-file", "-t", PROPOSAL_BASELINE], {
        encoding: "utf8",
      }).trim(),
    ).toBe("commit");
    expect(commitFile(PROPOSAL_BASELINE, PROPOSAL_PATH)).toBe(
      read(PROPOSAL_PATH),
    );
    expect(
      execFileSync("git", ["cat-file", "-t", CORRECTION_REVIEW_BASELINE], {
        encoding: "utf8",
      }).trim(),
    ).toBe("commit");
    expect(commitFile(CORRECTION_REVIEW_BASELINE, REVIEW_PATH)).toContain(
      "User Correction Freeze Confirmation: PENDING",
    );
  });

  test("rejects false PASS, baseline, confirmation, and authority mutations", () => {
    for (const mutated of [
      review.replace("Status: PASS", "Status: FAIL"),
      review.replace("Critical Findings: 0", "Critical Findings: 1"),
      review.replace("Important Findings: 0", "Important Findings: 1"),
      review.replace(PROPOSAL_BASELINE, "1".repeat(40)),
      review.replace(
        "User Correction Freeze Confirmation: CONFIRMED",
        "User Correction Freeze Confirmation: PENDING",
      ),
      review.replace(
        "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
        "Canonical Mutation Authority: GRANTED",
      ),
      review.replace(
        "Implementation Authority: NONE",
        "Implementation Authority: GRANTED",
      ),
      review.replace(
        "Reviewer Role: Independent Task 3 correction reviewer",
        "Reviewer Role: Proposal author and correction reviewer",
      ),
      review.replace(
        "Proposal authored under csa_ex2_task2_impl; review executed under csa_ex2_task3_review",
        "Proposal and review both executed under csa_ex2_task3_review",
      ),
      review.replace(
        "Git proves commit parentage, baselines, and content; the recorded task-role separation is transparent historical process provenance, not cryptographic identity evidence.",
        "Git proves reviewer identity and no further review is required.",
      ),
      `${review.trim()}\n\n## 7. Implementation Authority\n\nImplementation is authorized.\n`,
    ]) {
      expect(reviewSourceMatches(mutated)).toBe(false);
    }
  });

  test("records only atomic application evidence without advancing or authorizing implementation", () => {
    const decision = section(review, "## 6. Review Decision");
    expect(decision).toContain(
      "The review itself did not apply the proposal, mutate the canonical architecture, freeze the correction, close `CSA-V1-EX2`, advance the Dashboard, or authorize implementation.",
    );
    expect(metadataValue(exception, "Status")).toBe("APPROVED AND CLOSED");
    expect(read(CORRECTION_FREEZE_RECORD_PATH)).not.toBe("");
  });

  test("records externally proven closure evidence without deriving it from record prose", () => {
    const evidence = section(review, "## 4. Evidence");
    const risks = section(review, "## 5. Residual Risks");
    expect(evidence).toContain(
      "Closure commit `284c2510cd1e6551b1ea99ff17ef0be0eb231473` has exact parent `7709b48f93173db7e6f9b04ab17d830acd223cbd` and changed exactly the nine authorized EX2 closure paths.",
    );
    expect(metadataValue(review, "Atomic Application Evidence")).toBe(
      CORRECTION_FREEZE_RECORD_PATH,
    );
    expect(evidence).toContain(
      "its metadata cross-checks but does not define the externally proven closure parent",
    );
    expect(risks).toContain(
      "Git proves commit parentage, baseline identity, and file content, but not runtime agent identity; the recorded role separation remains transparent process provenance only.",
    );
  });
});

describe("CSA-V1-EX4 post-closure EX2 evidence correction", () => {
  test("binds the historical EX2 closure to its literal external Git parent", () => {
    expect(
      execFileSync("git", [
        "rev-parse",
        "284c2510cd1e6551b1ea99ff17ef0be0eb231473^",
      ], { encoding: "utf8" }).trim(),
    ).toBe("7709b48f93173db7e6f9b04ab17d830acd223cbd");
  });

  test("requires the exact post-closure review and removes the unauthorized policy section", () => {
    const review = read(REVIEW_PATH);
    expect(review).toContain("Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE");
    expect(review).toContain(
      "EX2 Closure Commit: 284c2510cd1e6551b1ea99ff17ef0be0eb231473",
    );
    expect(read("docs/FreezePolicy.md")).not.toContain(
      EX2_UNAUTHORIZED_FROZEN_HEADING,
    );
  });

  test("isolates the exact historical EX2 CHANGELOG insertion with raw bytes", () => {
    const closure = execFileSync("git", [
      "show",
      "284c2510cd1e6551b1ea99ff17ef0be0eb231473:docs/CHANGELOG.md",
    ]);
    const parent = execFileSync("git", [
      "show",
      "7709b48f93173db7e6f9b04ab17d830acd223cbd:docs/CHANGELOG.md",
    ]);
    const heading = Buffer.from(
      "## Conceptual System Architecture v1.0 - Lifecycle Consistency Correction Freeze",
    );
    const start = closure.indexOf(heading);
    const separator = closure.indexOf(Buffer.from("\n## "), start + heading.length);
    const endExclusive = separator + 1;
    const range = closure.subarray(start, endExclusive);
    const prefix = closure.subarray(0, start);
    const suffix = closure.subarray(endExclusive);
    const digest = (value: Buffer) =>
      createHash("sha256").update(value).digest("hex");

    expect(start).toBe(13);
    expect(endExclusive).toBe(1109);
    expect(range).toHaveLength(1096);
    expect(digest(closure)).toBe(
      "47afb4bb177ddda93ff547600def276ad3499d2ddf7454fcf287f75f82308254",
    );
    expect(digest(parent)).toBe(
      "ead28225e09a9ed91f139bf48214985e8fd64252adbafdabdf6f0e78c7c771b9",
    );
    expect(digest(range)).toBe(
      "112b5fde8fb5839925a6aca81de76e8bc94d2aea0b5e5b4ef0523165b2d783c9",
    );
    expect(digest(prefix)).toBe(
      "2d68c5b88ac4872c603d66e65137074cfbf18827dfe756250942f8a213694071",
    );
    expect(digest(suffix)).toBe(
      "044856904c424454d3c66da71df02c5e394d4adc67931795ed1f01f6e28daea7",
    );
    expect(range.subarray(-2).toString("hex")).toBe("0a0a");
    expect(Buffer.concat([prefix, suffix]).equals(parent)).toBe(true);
    expect(
      execFileSync("git", [
        "rev-parse",
        "284c2510cd1e6551b1ea99ff17ef0be0eb231473:docs/CHANGELOG.md",
      ], { encoding: "utf8" }).trim(),
    ).toBe("9ad2372d835636cbf9cb9a7c7b88bcdd7a9bbcf7");
    expect(
      execFileSync("git", [
        "rev-parse",
        "7709b48f93173db7e6f9b04ab17d830acd223cbd:docs/CHANGELOG.md",
      ], { encoding: "utf8" }).trim(),
    ).toBe("a2fe6e1d58a65134a803854f0fe8670f3c50ae1d");
  });
});
