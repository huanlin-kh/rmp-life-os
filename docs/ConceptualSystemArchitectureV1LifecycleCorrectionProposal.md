# Conceptual System Architecture v1.0 Frozen Lifecycle Consistency Correction Proposal

Status: PROPOSED

Type: Frozen lifecycle consistency correction proposal

Architecture Exception: docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md

Original Reviewed Candidate Baseline: f347f070cdf0acccd67ec9565fc1fd35675a51d1

Canonical Freeze Baseline: 282f02fccef0cb9541b10d14e83895c59a8f9302

Implementation Authority: NONE

Canonical Mutation Authority: NONE BEFORE RENEWED CONFIRMATION

## Scope

This proposal is limited to frozen lifecycle wording and exact test protection only.

It makes no architecture semantic change and changes no authority, invariant, diagram, capability, contract, ADR decision, acceptance-criterion text, or implementation.

It grants no implementation authority and no canonical mutation authority before renewed confirmation.

## Exact Ordered Replacement Registry

````json
[
  {
    "id": "ADR-001-STATUS",
    "location": "Section 21 / ADR-001 / Status",
    "from": "### ADR-001：Conceptual System Architecture 独立成文\n\n- **Status:** Proposed for candidate review.",
    "to": "### ADR-001：Conceptual System Architecture 独立成文\n\n- **Status:** Accepted and frozen.",
    "occurrenceCount": 1
  },
  {
    "id": "ADR-002-STATUS",
    "location": "Section 21 / ADR-002 / Status",
    "from": "### ADR-002：一个 Kernel，而不是多个 Kernel\n\n- **Status:** Proposed for candidate review.",
    "to": "### ADR-002：一个 Kernel，而不是多个 Kernel\n\n- **Status:** Accepted and frozen.",
    "occurrenceCount": 1
  },
  {
    "id": "ADR-003-STATUS",
    "location": "Section 21 / ADR-003 / Status",
    "from": "### ADR-003：Personal Evolution Model 是 Projection\n\n- **Status:** Proposed for candidate review.",
    "to": "### ADR-003：Personal Evolution Model 是 Projection\n\n- **Status:** Accepted and frozen.",
    "occurrenceCount": 1
  },
  {
    "id": "ADR-004-STATUS",
    "location": "Section 21 / ADR-004 / Status",
    "from": "### ADR-004：Game 是 Evolution Environment\n\n- **Status:** Proposed for candidate review.",
    "to": "### ADR-004：Game 是 Evolution Environment\n\n- **Status:** Accepted and frozen.",
    "occurrenceCount": 1
  },
  {
    "id": "ADR-005-STATUS",
    "location": "Section 21 / ADR-005 / Status",
    "from": "### ADR-005：Memory 是受治理能力\n\n- **Status:** Proposed for candidate review.",
    "to": "### ADR-005：Memory 是受治理能力\n\n- **Status:** Accepted and frozen.",
    "occurrenceCount": 1
  },
  {
    "id": "ADR-006-STATUS",
    "location": "Section 21 / ADR-006 / Status",
    "from": "### ADR-006：逻辑边界稳定，物理部署延后\n\n- **Status:** Proposed for candidate review.",
    "to": "### ADR-006：逻辑边界稳定，物理部署延后\n\n- **Status:** Accepted and frozen.",
    "occurrenceCount": 1
  },
  {
    "id": "SECTION-23-INTRO",
    "location": "Section 23 / introductory sentence only",
    "from": "候选概念系统架构必须同时满足以下 20 项：",
    "to": "冻结的规范概念系统架构必须持续同时满足以下 20 项：",
    "occurrenceCount": 1
  },
  {
    "id": "SECTION-24-INTRO",
    "location": "Section 24 / introductory sentence only",
    "from": "本候选文档不包含：",
    "to": "本冻结规范文档不包含：",
    "occurrenceCount": 1
  },
  {
    "id": "SECTION-25-BODY",
    "location": "Section 25 / entire body",
    "from": "本文当前只是 `PROPOSED / CANDIDATE` 架构。它必须按以下顺序前进：\n\n```text\nCandidate Architecture\n→ Independent Architecture Review\n→ User Final Confirmation\n→ Atomic Freeze Registration\n→ FROZEN / CANONICAL\n```\n\n候选文档、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现还必须：\n\n1. 得到当时 Dashboard `Allowed Next Step` 明确授权；\n2. 完整执行 MDS：Knowledge Library → Contract → Engine / Runtime → Unit Test → Integration Test → Architecture Review → Freeze；\n3. 通过适用的类型检查、测试、iOS Debug Build 和架构验收；\n4. 不触碰 M1–M6 Frozen 模块，除非获得独立 Exception Rule 授权。",
    "to": "原始候选架构已经按以下顺序完成并冻结：\n\n```text\nCandidate Architecture\n→ Independent Architecture Review\n→ User Final Confirmation\n→ Atomic Freeze Registration\n→ FROZEN / CANONICAL\n```\n\n上述原始冻结序列已经完成。此后对冻结规范架构的任何修改必须按以下顺序进行：\n\n```text\nDashboard-authorized Exception Rule\n→ Independent Architecture Review\n→ Explicit User Confirmation\n→ Atomic Freeze Registration\n```\n\n提案、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现仍必须：\n\n1. 得到当时 Dashboard `Allowed Next Step` 明确授权；\n2. 完整执行 MDS：Knowledge Library → Contract → Engine / Runtime → Unit Test → Integration Test → Architecture Review → Freeze；\n3. 通过适用的类型检查、测试、iOS Debug Build 和架构验收；\n4. 不触碰 M1–M6 Frozen 模块，除非获得独立 Exception Rule 授权。",
    "occurrenceCount": 1
  },
  {
    "id": "SECTION-26-EX1-PARAGRAPH",
    "location": "Section 26 / stale EX1 paragraph only",
    "from": "`CSA-V1-EX1` 只允许本候选架构和独立 Architecture Review；用户最终冻结确认前，不允许任何 Freeze Registration 变更。",
    "to": "`CSA-V1-EX1` 与 `CSA-V1-EX2` 均已 `APPROVED AND CLOSED`，`CSA-V1-EX2` 的 Frozen Lifecycle Consistency Correction 已在同一原子提交中完成注册。`CSA-V1-EX2` 只纠正生命周期措辞与测试保护；Implementation Authority 仍为 `NONE`。Dashboard 的唯一 Allowed Next Step 仍是 `Growth Path AI (CBP4)`。",
    "occurrenceCount": 1
  },
  {
    "id": "SECTION-27-INTRO",
    "location": "Section 27 / introductory sentence only",
    "from": "本候选架构的任何未来修改必须：",
    "to": "本冻结规范架构的任何未来修改必须：",
    "occurrenceCount": 1
  },
  {
    "id": "SECTION-28-HEADING",
    "location": "Section 28 / heading only",
    "from": "## 28. 候选结论",
    "to": "## 28. 冻结结论",
    "occurrenceCount": 1
  },
  {
    "id": "SECTION-28-FINAL-PARAGRAPH",
    "location": "Section 28 / final current-state paragraph only",
    "from": "本文仅提出该概念系统模型的候选权威。在独立评审、用户最终确认和原子冻结注册完成前，它不是 Frozen Canonical Authority，也不产生任何实现授权。",
    "to": "本文是 Frozen Canonical Authority。它只冻结概念系统模型，不产生任何实现授权；任何实现仍须由 Dashboard 的 Allowed Next Step 与 MDS 独立授权。",
    "occurrenceCount": 1
  }
]
````

## Exact Ordered Acceptance Criteria Registry

```json
[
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
  "与 Product Architecture、Personal Evolution Theory、Runtime v2.0、Kernel v2.0 / v1.1 和 Technical Architecture v1.1 无冲突，且不静默覆盖下游规则。"
]
```

## Exact Stale Current-State Phrase Registry

```json
[
  "Proposed for candidate review.",
  "候选概念系统架构必须同时满足以下 20 项：",
  "本候选文档不包含：",
  "本文当前只是 `PROPOSED / CANDIDATE` 架构。",
  "它必须按以下顺序前进：",
  "候选文档、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现还必须：",
  "`CSA-V1-EX1` 只允许本候选架构和独立 Architecture Review；用户最终冻结确认前，不允许任何 Freeze Registration 变更。",
  "本候选架构的任何未来修改必须：",
  "## 28. 候选结论",
  "本文仅提出该概念系统模型的候选权威。",
  "在独立评审、用户最终确认和原子冻结注册完成前，它不是 Frozen Canonical Authority，也不产生任何实现授权。"
]
```

## Exact Post-Application Lifecycle Text Registry

````json
[
  "Accepted and frozen.",
  "冻结的规范概念系统架构必须持续同时满足以下 20 项：",
  "本冻结规范文档不包含：",
  "原始候选架构已经按以下顺序完成并冻结：\n\n```text\nCandidate Architecture\n→ Independent Architecture Review\n→ User Final Confirmation\n→ Atomic Freeze Registration\n→ FROZEN / CANONICAL\n```\n\n上述原始冻结序列已经完成。此后对冻结规范架构的任何修改必须按以下顺序进行：\n\n```text\nDashboard-authorized Exception Rule\n→ Independent Architecture Review\n→ Explicit User Confirmation\n→ Atomic Freeze Registration\n```\n\n提案、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现仍必须：\n\n1. 得到当时 Dashboard `Allowed Next Step` 明确授权；\n2. 完整执行 MDS：Knowledge Library → Contract → Engine / Runtime → Unit Test → Integration Test → Architecture Review → Freeze；\n3. 通过适用的类型检查、测试、iOS Debug Build 和架构验收；\n4. 不触碰 M1–M6 Frozen 模块，除非获得独立 Exception Rule 授权。",
  "`CSA-V1-EX1` 与 `CSA-V1-EX2` 均已 `APPROVED AND CLOSED`，`CSA-V1-EX2` 的 Frozen Lifecycle Consistency Correction 已在同一原子提交中完成注册。`CSA-V1-EX2` 只纠正生命周期措辞与测试保护；Implementation Authority 仍为 `NONE`。Dashboard 的唯一 Allowed Next Step 仍是 `Growth Path AI (CBP4)`。",
  "本冻结规范架构的任何未来修改必须：",
  "## 28. 冻结结论",
  "本文是 Frozen Canonical Authority。它只冻结概念系统模型，不产生任何实现授权；任何实现仍须由 Dashboard 的 Allowed Next Step 与 MDS 独立授权。"
]
````

## Authority Boundary

This proposal is non-authoritative evidence under `docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md`. It does not modify the frozen canonical architecture before renewed explicit user correction freeze confirmation.
