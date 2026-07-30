import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const ROADMAP_BYTE_ZERO_MARKER =
  'RMP-Freeze-Exception-V1: {"id":"CBP2-EX1","parent":"CBP2","status":"Frozen","trigger":"Failed Architecture Review","baseline":"18587768ebc0a9805ee8af4941de72523ad1b720","scopeHash":"d96ebe7cfe2af9b33cf3313540d0433be05708a2e7efde45a03ae595a30f57a9","restrictionsHash":"834a94c9c4be2ce9b58b4eb85d2b2ed7d5ec4e6304d74aa26965e33de96dab8f"}';

const PRE_FREEZE_RULE =
  "Before explicit user freeze confirmation, `Status: APPROVED` authorizes only the candidate conceptual architecture and independent Architecture Review; it does not authorize any freeze-registration change.";

const POST_FREEZE_RULE =
  "After explicit user freeze confirmation, authorization is limited to the precisely enumerated freeze-registration changes: candidate metadata, review confirmation, Freeze Record, exception closure, the named FreezePolicy, Roadmap, and CHANGELOG sections or entries, and the dedicated acceptance test.";

const ATOMIC_FREEZE_RULE =
  "All freeze-registration changes and the Exception transition from `APPROVED` to `APPROVED AND CLOSED` must be completed in the same atomic commit; no intermediate open state is permitted, and Implementation Authority remains `NONE`.";

const EXPECTED_SCOPE = [
  "docs/CHANGELOG.md",
  "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
  "docs/ConceptualSystemArchitectureV1Review.md",
  "docs/Exceptions/CSA-V1-EX1-CBP4-Progression.md",
  "docs/FreezePolicy.md",
  "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
  "docs/RMP-Roadmap.md",
  "tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts",
].sort();

const APPROVED_CANDIDATE_BASELINE =
  "f347f070cdf0acccd67ec9565fc1fd35675a51d1";

const EXACT_ACCEPTANCE_CRITERIA = [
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

const EXACT_ADR_HEADINGS = [
  "### ADR-001：Conceptual System Architecture 独立成文",
  "### ADR-002：一个 Kernel，而不是多个 Kernel",
  "### ADR-003：Personal Evolution Model 是 Projection",
  "### ADR-004：Game 是 Evolution Environment",
  "### ADR-005：Memory 是受治理能力",
  "### ADR-006：逻辑边界稳定，物理部署延后",
] as const;

const STALE_LIFECYCLE_PHRASES = [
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
  "在独立评审、用户最终确认和原子冻结注册完成前，它不是 Frozen Canonical Authority，也不产生任何实现授权。",
] as const;

const EXPECTED_FROZEN_AUTHORITY_INVARIANTS = [
  ["CSA-FR-01", "Dashboard 与 MDS 仍是开发顺序最高执行规则，CBP4 仍是唯一 Allowed Next Step。"],
  ["CSA-FR-02", "系统只有一个 Personal Intelligence Kernel。"],
  ["CSA-FR-03", "CSE 是唯一语义提交权威。"],
  ["CSA-FR-04", "Runtime 不保存或直接修改规范事实。"],
  ["CSA-FR-05", "Engine 无状态，只输出 Candidate、Proposal、Patch 或 Explanation。"],
  ["CSA-FR-06", "AI 不是事实权威，不得直接调用 CSE。"],
  ["CSA-FR-07", "Memory 不是事实权威，不得自动修改用户模型。"],
  ["CSA-FR-08", "Game 不是事实权威，游戏状态不得证明现实成长。"],
  ["CSA-FR-09", "Data Infrastructure 不拥有业务语义、状态转换或冲突裁决权。"],
  ["CSA-FR-10", "Projection 是可失效、可删除、可重建的非事实读模型，不是 Entity。"],
  ["CSA-FR-11", "PlanningCoordinator 是规划链路唯一编排入口。"],
  ["CSA-FR-12", "SwiftUI 是唯一正式产品交付端；Next.js 仅用于测试、预览和 Mock。"],
  ["CSA-FR-13", "UI 只提交 Intent，不得直接写入规范事实。"],
  ["CSA-FR-14", "Reality Experiment Candidate 经用户选择、Application Command 与 CSE 后才成为 Accepted Action。"],
  ["CSA-FR-15", "Action Completed、Outcome、Goal Completed、Capability Change 与用户成长互不等同。"],
  ["CSA-FR-16", "高影响 Meaning、Goal、Decision 和 Identity 变化保留用户确认主权。"],
  ["CSA-FR-17", "Event consumer 改变事实时必须产生新的合法 Command，不得在消费流程直接改写状态。"],
  ["CSA-FR-18", "Local-first 是 Closed Beta 交付基线，后续拆分不得产生第二 CSE。"],
  ["CSA-FR-19", "删除与抹除属于 Application / Data Governance 与 Infrastructure，不创造新事实权威。"],
  ["CSA-FR-20", "本冻结仅建立概念架构权威，Implementation Authority 始终为 NONE。"],
] as const;

const MAIN_LOOP_SEQUENCE = [
  "1. Reality Contact",
  "2. Observation / Evidence Candidate",
  "3. Application Validation / Observation Command",
  "4. CSE Commit",
  "5. Accepted Reality Record",
  "6. Current Self / World Understanding",
  "7. Prediction / Assumption",
  "8. Reality Experiment Candidate",
  "9. User Choice / Commitment",
  "10. Action Command",
  "11. CSE Commit",
  "12. Accepted Action",
  "13. Reality Execution",
  "14. Outcome / Observation Candidate",
  "15. Application Validation / Outcome Command",
  "16. CSE Commit",
  "17. Accepted Outcome / Observation",
  "18. Reality Feedback Proposal",
  "19. Feedback Disposition Command",
  "20. CSE Commit",
  "21. Accepted Feedback",
  "22. Model Alignment Projection",
  "23. Learning / Memory Candidate",
  "24. Model Update Proposal or No-update",
  "25. Human Governance",
  "26. Governance Admission / Validation",
  "27. Kernel-governed Proposal: Frozen target-specific Command + CSE / Pre-admission: Process Audit",
  "28. Target Version when changed / Proposal Governance State + Frozen Event / Receipt",
  "29. Projection and Context Rebuild",
  "30. Next Reality Interaction",
] as const;

const EXPECTED_AUTHORITY_INVARIANTS = [
  ["AUTH-CSE", "CSE", "唯一语义提交权威"],
  [
    "AUTH-EVENT",
    "Event",
    "记录 CSE 已接受的 canonical 变化或 Kernel governance decision；Reject / Defer / Withdraw 不改模型 Target/version，但必须产生 Frozen Governance Event",
  ],
  ["AUTH-RUNTIME", "Runtime", "不保存或直接修改规范事实"],
  [
    "AUTH-ENGINE",
    "Engine",
    "无状态；只输出 Candidate / Proposal / Patch / Explanation",
  ],
  ["AUTH-AI", "AI", "非事实权威；不得直接调用 CSE"],
  ["AUTH-MEMORY", "Memory", "非事实权威；不自动修改用户模型"],
  ["AUTH-GAME", "Game", "非事实权威；游戏状态不证明现实成长"],
  [
    "AUTH-DATA",
    "Data",
    "非事实权威；物理持久化不产生 Kernel 语义",
  ],
  ["AUTH-PROJECTION", "Projection", "非事实读模型；可失效、删除、重建"],
  [
    "AUTH-PLANNING",
    "Planning",
    "PlanningCoordinator 是规划链路唯一编排入口",
  ],
  ["AUTH-UI", "UI", "不直接写入规范事实；写 Intent 必须进入 Application"],
] as const;

const FORBIDDEN_CANDIDATE_TYPES = [
  "RecordGovernanceConflictCommand",
  "DeletePersonalDataCommand",
  "Kernel Deletion Event",
  "DeletionPendingEvent",
  "DeletionRetryScheduledEvent",
  "DeletionPartialFailureEvent",
  "DeletionCompletedEvent",
] as const;

const REQUIRED_NORMATIVE_HEADINGS = [
  "### 4.3 Authority Invariant Registry",
  "## 5. Personal Evolution 主循环",
  "## 14. 九类跨系统 Contract",
  "## 15. Human Governance 与 Event Consumer 边界",
  "### 18.1 删除、抹除与不可变历史",
] as const;

const KNOWN_AFFIRMATIVE_AUTHORITY_VIOLATIONS = [
  ["AUTH-RUNTIME", /Runtime 可以直接保存规范事实/u],
  ["AUTH-AI", /AI (?:拥有规范事实权威|是事实权威)/u],
] as const;

const AUTHORITY_NEGATION_MARKERS = [
  "禁止",
  "不要",
  "不得",
  "不能",
  "不是",
  "不拥有",
  "不可",
  "勿",
] as const;

const AUTHORITY_CLAUSE_SEPARATOR = /[；;。.!！?？,，\r\n]+/u;

function read(path: string) {
  return readFileSync(path, "utf8");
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
  if (matches.length !== 1) {
    throw new Error(
      `expected one heading ${heading}, found ${matches.length}`,
    );
  }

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
  return source.slice(0, bounds.headingStart) + source.slice(bounds.end);
}

function assertInOrder(source: string, markers: readonly string[]) {
  let cursor = -1;
  for (const marker of markers) {
    const next = source.indexOf(marker, cursor + 1);
    if (next === -1) {
      throw new Error(`missing or out-of-order marker: ${marker}`);
    }
    cursor = next;
  }
}

function findKnownAffirmativeAuthorityViolations(source: string) {
  return source.split(AUTHORITY_CLAUSE_SEPARATOR).flatMap((clause) => {
    if (
      AUTHORITY_NEGATION_MARKERS.some((marker) => clause.includes(marker))
    ) {
      return [];
    }
    return KNOWN_AFFIRMATIVE_AUTHORITY_VIOLATIONS.filter(([, pattern]) =>
      pattern.test(clause),
    ).map(([id]) => id);
  });
}

function validateConceptualArchitecture(source: string) {
  for (const heading of REQUIRED_NORMATIVE_HEADINGS) {
    section(source, heading);
  }
  assertInOrder(
    section(source, "## 5. Personal Evolution 主循环"),
    MAIN_LOOP_SEQUENCE,
  );
  const violations = findKnownAffirmativeAuthorityViolations(source);
  if (violations.length > 0) {
    throw new Error(
      `known affirmative authority violation: ${violations.join(", ")}`,
    );
  }
}

function metadataValue(source: string, key: string) {
  const matches = [...source.matchAll(new RegExp(`^${key}: (.+)$`, "gm"))];
  expect(matches).toHaveLength(1);
  return matches[0]?.[1];
}

describe("Conceptual System Architecture v1 governance", () => {
  const architecturePath =
    "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md";
  const exception = read(
    "docs/Exceptions/CSA-V1-EX1-CBP4-Progression.md",
  );
  const freezePolicy = read("docs/FreezePolicy.md");
  const roadmap = read("docs/RMP-Roadmap.md");

  test("preserves the exact byte-zero authorization marker once", () => {
    expect(roadmap.startsWith(`${ROADMAP_BYTE_ZERO_MARKER}\n`)).toBe(true);
    expect(roadmap.split(ROADMAP_BYTE_ZERO_MARKER)).toHaveLength(2);
  });

  test("uses exact exception metadata and closes without gaining implementation authority", () => {
    expect(metadataValue(exception, "Status")).toBe("APPROVED AND CLOSED");
    expect(metadataValue(exception, "Implementation Authority")).toBe("NONE");
    expect(metadataValue(exception, "Architecture Exception")).toBe("PASS");
    expect(exception).toContain(PRE_FREEZE_RULE);
    expect(exception).toContain(POST_FREEZE_RULE);
    expect(exception).toContain(ATOMIC_FREEZE_RULE);
  });

  test("uses one two-stage atomic freeze rule in all governance records", () => {
    const governanceRecords = [
      section(exception, "## Decision"),
      section(freezePolicy, "## CSA-V1-EX1 Conceptual Architecture Documentation"),
      section(roadmap, "## Conceptual System Architecture v1.0"),
    ];

    for (const record of governanceRecords) {
      expect(record).toContain(PRE_FREEZE_RULE);
      expect(record).toContain(POST_FREEZE_RULE);
      expect(record).toContain(ATOMIC_FREEZE_RULE);
    }
  });

  test("limits the exception to an exact path set and named responsibilities", () => {
    const scope = section(exception, "## Scope");
    const scopePaths = [...scope.matchAll(/^- `([^`]+)`/gm)]
      .map((match) => match[1])
      .sort();

    expect(scopePaths).toEqual(EXPECTED_SCOPE);
    expect(scope).toContain(
      "`docs/FreezePolicy.md` — only the `CSA-V1-EX1 Conceptual Architecture Documentation` section and, after explicit user freeze confirmation, the `Conceptual System Architecture v1.0 Frozen` section.",
    );
    expect(scope).toContain(
      "`docs/RMP-Roadmap.md` — only the `Conceptual System Architecture v1.0` section; the byte-zero marker must never change.",
    );
    expect(scope).toContain(
      "`docs/CHANGELOG.md` — only a `Conceptual System Architecture v1.0 - Canonical Freeze` entry after explicit user freeze confirmation.",
    );
    expect(scope).toContain(
      "`tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts` — only CSA governance and architecture invariants.",
    );
    expect(scope).toContain(
      "`docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` — candidate conceptual architecture only.",
    );
    expect(scope).toContain(
      "`docs/ConceptualSystemArchitectureV1Review.md` — independent architecture review only.",
    );
    expect(scope).toContain(
      "`docs/ConceptualSystemArchitectureV1FreezeRecord.md` — freeze evidence only after explicit user confirmation.",
    );
  });

  test("registers independent policy governance with both required checks", () => {
    const policy = section(
      freezePolicy,
      "## CSA-V1-EX1 Conceptual Architecture Documentation",
    );

    expect(policy).toContain("Implementation Authority: NONE");
    expect(policy).toContain(
      "CBP4 remains the only Dashboard-authorized delivery milestone",
    );
    expect(policy).toContain(
      "Database Design, API Design, and M7 remain unauthorized",
    );
    expect(policy).toContain(
      "Only the named sections and entries listed in the exception scope may change",
    );
    expect(policy).toContain(
      "npx vitest run tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts",
    );
    expect(policy).toContain("npm run gate");
  });

  test("keeps the Roadmap record non-implementing and CBP4 as the unique next step", () => {
    const dashboard = read("docs/MilestoneDashboard.md");
    const allowedNextStep = dashboard
      .split("## Allowed Next Step")[1]
      ?.split("## Forbidden")[0]
      .trim();

    expect(section(roadmap, "## Conceptual System Architecture v1.0")).toContain(
      "Implementation Authority: NONE",
    );
    expect(roadmap).toContain(
      "Database Design, API Design, and M7 remain unauthorized",
    );
    expect(roadmap).toContain(
      "Only the named `Conceptual System Architecture v1.0` section is authorized to change; the byte-zero marker remains immutable.",
    );
    expect(allowedNextStep).toBe("- Growth Path AI (CBP4)");
    expect(allowedNextStep).not.toMatch(
      /Conceptual System Architecture|Database Design|API Design|M7/,
    );
  });

  test("preserves authority and implementation prohibitions in the exception", () => {
    expect(exception).toContain(
      "CBP4 remains the only Dashboard-authorized delivery milestone",
    );
    expect(exception).toContain(
      "Database Design, API Design, and M7 remain unauthorized",
    );
    expect(exception).toContain(
      "CSE remains the single semantic commit authority",
    );
    expect(exception).toContain(
      "`PlanningCoordinator` remains the unique Planning orchestration entry",
    );
    expect(exception).toContain(
      "SwiftUI remains the only formal product delivery surface",
    );
    expect(exception).toContain(
      "Projection remains a rebuildable non-fact read model",
    );
    expect(exception).toContain("Engine remains stateless");
  });

  test("freezes the reviewed conceptual authority without authorizing implementation", () => {
    const architecture = read(architecturePath);

    const expectedMetadata = [
      ["Status", "FROZEN"],
      ["Authority", "CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE"],
      ["Date", "2026-07-29"],
      ["Freeze Date", "2026-07-29"],
      ["User Confirmation", "CONFIRMED"],
      ["Architecture Review", "docs/ConceptualSystemArchitectureV1Review.md"],
      ["Freeze Record", "docs/ConceptualSystemArchitectureV1FreezeRecord.md"],
      ["Approved Candidate Baseline", APPROVED_CANDIDATE_BASELINE],
      [
        "Implementation Status",
        "Architecture only; this document does not authorize implementation",
      ],
      [
        "Upstream Theory Authority",
        "`docs/superpowers/specs/2026-07-27-personal-evolution-theory-design.md`",
      ],
      [
        "Upstream Theory Freeze Record",
        "`docs/PersonalEvolutionTheoryFreezeRecord.md`",
      ],
    ] as const;

    for (const [key, value] of expectedMetadata) {
      const exactLine = `${key}: ${value}`;
      expect(metadataValue(architecture, key)).toBe(value);
      expect(
        architecture.split(/\r?\n/).filter((line) => line === exactLine),
      ).toHaveLength(1);
    }
    expect(section(architecture, "## 0. 定位与权威")).toContain(
      "Dashboard > MDS > Conceptual System Architecture",
    );
  });

  test("keeps Runtime outside canonical fact storage and mutation", () => {
    const architecture = read(architecturePath);
    const systems = section(architecture, "## 3. 十大概念能力系统");

    expect(systems).toContain(
      "| 3 | Personal Evolution Runtime | 组织 Prediction、Experiment、Feedback、Learning 与 Next Context | 不是新 Kernel；Runtime 不保存或直接修改规范事实 |",
    );
  });

  test("requires event consumers to request fact changes through a new legal Command", () => {
    const architecture = read(architecturePath);
    const governance = section(
      architecture,
      "## 15. Human Governance 与 Event Consumer 边界",
    );

    expect(governance).toContain(
      "Event consumer 如需改变事实只能生成新的合法 Command",
    );
    expect(governance).toContain(
      "不得在 handler、projection rebuild、replay、retry 或 sync 流程中直接修改规范状态",
    );
  });

  test("preserves user sovereignty over high-impact model changes", () => {
    const architecture = read(architecturePath);
    const authority = section(architecture, "## 4. 系统权威模型");

    expect(authority).toContain(
      "高影响 Meaning、Goal、Decision 和 Identity 变化保留用户确认主权。AI 置信度、游戏结果、单次 Outcome、系统便利性或部署位置均不能降低该确认等级。",
    );
  });

  test("keeps CBP4 implementation and downstream design gates closed", () => {
    const architecture = read(architecturePath);
    const gate = section(architecture, "## 26. 当前交付门禁");

    expect(gate).toContain(
      "Dashboard 仍只开放 CBP4，其精确 Allowed Next Step 是 `Growth Path AI (CBP4)`。本文不授权 CBP4 实现，也不授权 Database Design、API Design、M7、Runtime、Kernel、Engine、AI、UI、Prompt、Provider、Persistence、Deployment 或任何产品开发。",
    );
  });

  test("protects the single Kernel and governed capability-system boundaries", () => {
    const architecture = read(architecturePath);
    const definition = section(architecture, "## 1. 第一性系统定义");
    const kernel = section(
      architecture,
      "## 6. Personal Intelligence Kernel 与 CSE",
    );
    const runtime = section(
      architecture,
      "## 7. Experience System 与 Personal Evolution Runtime",
    );

    expect(definition).toContain(
      "一个事实核心、多个受治理能力系统、一个持续现实闭环",
    );
    expect(kernel).toContain(
      "系统只有一个 Personal Intelligence Kernel",
    );
    expect(kernel).toContain("CSE 是唯一语义提交权威");
    expect(kernel).toContain("Engine 无状态");
    expect(runtime).toContain("PlanningCoordinator 唯一规划入口");
  });

  test("keeps AI, memory, game, data and projections outside fact authority", () => {
    const architecture = read(architecturePath);
    const systems = section(architecture, "## 3. 十大概念能力系统");

    for (const capability of [
      "AI Intelligence",
      "Memory Capability",
      "Evolution Environment",
      "Data Infrastructure",
      "Evolution Model Projections",
    ]) {
      expect(systems).toContain(capability);
    }
    expect(
      section(architecture, "## 13. Evolution Model Projections"),
    ).toContain("不是 Digital Twin Entity");
    expect(section(architecture, "## 10. Memory Capability")).toContain(
      "向量索引是可删除、可重建的检索派生物",
    );
    expect(
      section(architecture, "## 11. Evolution Environment / Game"),
    ).toContain(
      "游戏状态不得反向证明用户已经成长",
    );
    expect(section(architecture, "## 4. 系统权威模型")).toMatch(
      /AI、Memory、Game、Data 与 Projection 均不是事实权威/,
    );
  });

  test("routes Reality and accepted feedback through Application commands and CSE", () => {
    const architecture = read(architecturePath);
    const overview = section(architecture, "## 2. 总体概念架构");

    expect(overview).not.toContain("REALITY --> KERNEL");
    expect(overview).toContain(
      "REALITY --> OBS_CANDIDATE --> OBS_APPLICATION --> CSE --> ACCEPTED_REALITY --> RUNTIME",
    );
    expect(overview).toContain(
      "REALITY --> OUTCOME_CANDIDATE --> OUTCOME_APPLICATION --> CSE --> ACCEPTED_OUTCOME",
    );
    expect(overview).toContain(
      "ACCEPTED_OUTCOME --> FEEDBACK_PROPOSAL --> FEEDBACK_COMMAND --> CSE --> ACCEPTED_FEEDBACK",
    );
    expect(overview).toContain("ACCEPTED_FEEDBACK --> PROJECTION");
    expect(overview).toContain("ACCEPTED_FEEDBACK --> LEARNING");
  });

  test("keeps AI in the Runtime candidate loop without a CSE edge", () => {
    const architecture = read(architecturePath);
    const overview = section(architecture, "## 2. 总体概念架构");
    const aiEdges = overview
      .split(/\r?\n/)
      .map((line) => line.trim())
      .filter((line) => line.includes("AI") && /-->|\.->/u.test(line));

    expect(overview).toContain(
      'AI["AI Intelligence<br/>受权限分析、预测与提案"]',
    );
    expect(aiEdges).toEqual([
      "RUNTIME --> AI",
      'AI -. "Candidate / Proposal" .-> RUNTIME',
    ]);
  });

  test("defines the strictly ordered governed reality-to-learning main loop", () => {
    const architecture = read(architecturePath);
    const loop = section(architecture, "## 5. Personal Evolution 主循环");

    expect(() => assertInOrder(loop, MAIN_LOOP_SEQUENCE)).not.toThrow();
    expect(loop).toContain(
      "Projection 与 Learning 只能消费已接受的事实、Entity Version 与 Kernel Event",
    );
  });

  test("separates pre-admission audit from Frozen Kernel proposal governance", () => {
    const architecture = read(architecturePath);
    const overview = section(architecture, "## 2. 总体概念架构");
    const governance = section(
      architecture,
      "## 15. Human Governance 与 Event Consumer 边界",
    );
    const contracts = section(
      architecture,
      "## 14. 九类跨系统 Contract",
    );

    for (const disposition of [
      "Accept",
      "Reject",
      "Defer",
      "Withdraw",
      "Needs More Evidence",
      "No Change",
      "Conflict",
    ]) {
      expect(governance).toContain(disposition);
    }
    expect(governance).toContain(
      "pre-admission、纯校验失败与 No-update",
    );
    expect(governance).toContain(
      "Application process audit / receipt",
    );
    expect(governance).toContain(
      "Model Update Proposal 一旦进入 Kernel governance",
    );
    expect(governance).toContain(
      "Accept、Reject、Defer 与 Withdraw 都必须使用 Frozen Kernel 已定义的 target-specific Command 并经过 CSE",
    );
    expect(governance).toContain(
      "Reject / Defer / Withdraw 不改变模型 Target/version",
    );
    expect(governance).toContain("改变 Proposal governance state");
    for (const frozenEvent of [
      "ProposalAcceptedEvent",
      "ProposalRejectedEvent",
      "ProposalDeferredEvent",
      "ProposalWithdrawnEvent",
    ]) {
      expect(governance).toContain(frozenEvent);
    }
    expect(overview).toContain(
      'ADMISSION["Admitted to Kernel Governance?"]',
    );
    expect(overview).toContain("GOVERNANCE --> ADMISSION");
    expect(overview).toContain(
      'ADMISSION -- "yes: Frozen target-specific Command" --> CSE',
    );
    expect(overview).toContain(
      'ADMISSION -- "no: pre-admission / validation" --> PROCESS_AUDIT',
    );
    expect(overview).toContain("CSE --> GOVERNANCE_RESULT");
    expect(overview).toContain("PROCESS_AUDIT --> EXPERIENCE");
    expect(overview).not.toContain("PROCESS_AUDIT --> PROJECTION");
    expect(overview).not.toContain("Canonical Kernel Fact Change?");
    expect(governance).toContain(
      "具体新 Contract / Event 类型留给未来 Dashboard-authorized 专项设计",
    );
    expect(contracts).toContain(
      "| Event Contract | 描述 CSE 已接受的 canonical 变化或 Kernel governance decision |",
    );
  });

  test("makes erasure orthogonal to correction and immutable event topology", () => {
    const architecture = read(architecturePath);
    const deletion = section(
      architecture,
      "### 18.1 删除、抹除与不可变历史",
    );

    expect(deletion).toContain(
      "Correction、Withdraw 和 Supersede 保留历史",
    );
    expect(deletion).toContain(
      "Deletion / Erasure 删除 payload 或执行 cryptographic erasure",
    );
    expect(deletion).toContain(
      "Event Ledger 的顺序与因果拓扑不可变，不等于个人 payload 永久保留",
    );
    expect(deletion).toContain("最小非敏感审计拓扑 / 删除证明");
    expect(deletion).toContain(
      "canonical payload、AI raw / output、Memory、Projection、Vector index、cache、sync replica 与 backup retention",
    );
    expect(deletion).toContain(
      "Deletion Pending → Retry / Partial Failure → Deletion Completed",
    );
    expect(deletion).toContain("Deletion Completion Receipt");
    expect(deletion).toContain("Application / Data Governance process");
    expect(deletion).toContain(
      "future Dashboard-authorized Data Governance Contract",
    );
    expect(deletion).toContain("物理 payload erase");
    expect(deletion).toContain("既有合法 domain Command + CSE");
    expect(deletion).toContain("不得新造 Kernel Event");
    for (const retentionField of [
      "purpose",
      "scope",
      "legal basis",
      "deadline",
      "user visibility",
    ]) {
      expect(deletion).toContain(retentionField);
    }
  });

  test("does not invent downstream Command or Event types", () => {
    const architecture = read(architecturePath);

    for (const forbiddenType of FORBIDDEN_CANDIDATE_TYPES) {
      expect(architecture).not.toContain(forbiddenType);
    }
  });

  test("registers the exact structured authority invariant set", () => {
    const architecture = read(architecturePath);
    const registry = section(
      architecture,
      "### 4.3 Authority Invariant Registry",
    );
    const rows = [
      ...registry.matchAll(
        /^\| (AUTH-[A-Z]+) \| ([^|]+) \| ([^|]+) \|$/gmu,
      ),
    ].map((match) => [
      match[1]?.trim(),
      match[2]?.trim(),
      match[3]?.trim(),
    ]);

    expect(rows).toEqual(EXPECTED_AUTHORITY_INVARIANTS);
    expect(new Set(rows.map(([id]) => id)).size).toBe(rows.length);
    expect(registry).toContain(
      "本 Registry 是本文 authority 的规范摘要；任何 prose 与其冲突都必须在 Architecture Review 中判定失败。",
    );
  });

  test("flags targeted affirmative authority clauses", () => {
    expect(
      findKnownAffirmativeAuthorityViolations(
        "Runtime 可以直接保存规范事实",
      ),
    ).toEqual(["AUTH-RUNTIME"]);
    expect(
      findKnownAffirmativeAuthorityViolations("AI 拥有规范事实权威"),
    ).toEqual(["AUTH-AI"]);
  });

  test("limits authority negation to its predicate clause", () => {
    expect(
      findKnownAffirmativeAuthorityViolations(
        "Runtime 可以直接保存规范事实；AI 不是事实权威",
      ),
    ).toEqual(["AUTH-RUNTIME"]);
  });

  test("does not flag directive negations as affirmative authority", () => {
    expect(
      findKnownAffirmativeAuthorityViolations("禁止：AI 是事实权威"),
    ).toEqual([]);
    expect(
      findKnownAffirmativeAuthorityViolations("不要声称 AI 是事实权威"),
    ).toEqual([]);
  });

  test("keeps the capability, contract, ADR and acceptance sets exact", () => {
    const architecture = read(architecturePath);
    const systems = [
      ...section(architecture, "## 3. 十大概念能力系统").matchAll(
        /^\| (\d+) \| ([^|]+) \|/gm,
      ),
    ].map((match) => [Number(match[1]), match[2]?.trim()]);
    const contracts = [
      ...section(architecture, "## 14. 九类跨系统 Contract").matchAll(
        /^\| ([A-Za-z]+ Contract) \|/gm,
      ),
    ].map((match) => match[1]);
    const adrIds = [
      ...section(architecture, "## 21. Architecture Decision Records").matchAll(
        /^### (ADR-\d{3})/gm,
      ),
    ].map((match) => match[1]);
    const acceptanceNumbers = [
      ...section(architecture, "## 23. 架构验收标准").matchAll(
        /^(\d+)\. /gm,
      ),
    ].map((match) => Number(match[1]));
    const acceptanceCriteria = [
      ...section(architecture, "## 23. 架构验收标准").matchAll(
        /^\d+\. (.+)$/gm,
      ),
    ].map((match) => match[1]);

    expect(systems).toEqual([
      [1, "User Reality"],
      [2, "RMP Experience System"],
      [3, "Personal Evolution Runtime"],
      [4, "Kernel Governance"],
      [5, "AI Intelligence"],
      [6, "Action Execution"],
      [7, "Memory Capability"],
      [8, "Evolution Environment"],
      [9, "Data Infrastructure"],
      [10, "Evolution Model Projections"],
    ]);
    expect(contracts).toEqual([
      "Command Contract",
      "Query Contract",
      "Proposal Contract",
      "Event Contract",
      "Projection Contract",
      "Context Contract",
      "Experiment Contract",
      "Feedback Contract",
      "Memory Contract",
    ]);
    expect(adrIds).toEqual([
      "ADR-001",
      "ADR-002",
      "ADR-003",
      "ADR-004",
      "ADR-005",
      "ADR-006",
    ]);
    expect(acceptanceNumbers).toEqual(
      Array.from({ length: 20 }, (_, index) => index + 1),
    );
    expect(acceptanceCriteria).toEqual(EXACT_ACCEPTANCE_CRITERIA);
  });

  test("gives every ADR a complete decision record", () => {
    const architecture = read(architecturePath);
    const adrHeadings = [
      ...section(architecture, "## 21. Architecture Decision Records").matchAll(
        /^(### ADR-\d{3}[^\n]*)$/gm,
      ),
    ].map((match) => match[1] ?? "");

    expect(adrHeadings).toHaveLength(6);
    expect(adrHeadings).toEqual(EXACT_ADR_HEADINGS);
    for (const heading of adrHeadings) {
      const adr = section(architecture, heading);
      for (const field of [
        "Status",
        "Context",
        "Decision",
        "Why",
        "Rejected Alternative",
        "Consequence",
      ]) {
        expect(adr).toContain(`- **${field}:**`);
      }
      expect(adr.match(/^- \*\*Status:\*\* (.+)$/gm)).toEqual([
        "- **Status:** Accepted and frozen.",
      ]);
    }
    expect(
      architecture.match(/\*\*Status:\*\* Accepted and frozen\./g),
    ).toHaveLength(6);
  });

  test("records the exact corrected frozen lifecycle and rejects all stale current-state prose", () => {
    const architecture = read(architecturePath);

    expect(section(architecture, "## 23. 架构验收标准")).toMatch(
      /^\n?冻结的规范概念系统架构必须持续同时满足以下 20 项：$/m,
    );
    expect(section(architecture, "## 24. 非目标")).toMatch(
      /^\n?本冻结规范文档不包含：$/m,
    );
    const lifecycle = section(architecture, "## 25. Downstream Gate");
    expect(lifecycle).toContain(
      "原始候选架构已经按以下顺序完成并冻结：",
    );
    expect(lifecycle).toContain(
      "上述原始冻结序列已经完成。此后对冻结规范架构的任何修改必须按以下顺序进行：",
    );
    expect(lifecycle).toContain(
      "Dashboard-authorized Exception Rule\n→ Independent Architecture Review\n→ Explicit User Confirmation\n→ Atomic Freeze Registration",
    );
    expect(lifecycle).toContain(
      "提案、Review 或未来 Freeze Record 都不会自动开放产品实现。任何下游专项架构或实现仍必须：",
    );
    expect(section(architecture, "## 26. 当前交付门禁")).toContain(
      "`CSA-V1-EX1` 与 `CSA-V1-EX2` 均已 `APPROVED AND CLOSED`，`CSA-V1-EX2` 的 Frozen Lifecycle Consistency Correction 已在同一原子提交中完成注册。`CSA-V1-EX2` 只纠正生命周期措辞与测试保护；Implementation Authority 仍为 `NONE`。Dashboard 的唯一 Allowed Next Step 仍是 `Growth Path AI (CBP4)`。",
    );
    expect(section(architecture, "## 27. Change Rule")).toMatch(
      /^\n?本冻结规范架构的任何未来修改必须：$/m,
    );
    expect(architecture).toContain("## 28. 冻结结论");
    expect(section(architecture, "## 28. 冻结结论")).toContain(
      "本文是 Frozen Canonical Authority。它只冻结概念系统模型，不产生任何实现授权；任何实现仍须由 Dashboard 的 Allowed Next Step 与 MDS 独立授权。",
    );

    for (const stalePhrase of STALE_LIFECYCLE_PHRASES) {
      expect(architecture).not.toContain(stalePhrase);
    }
  });

  test("rejects in-memory removal, reordering and known affirmative authority violations", () => {
    const architecture = read(architecturePath);
    expect(() => validateConceptualArchitecture(architecture)).not.toThrow();

    for (const heading of [
      "## 14. 九类跨系统 Contract",
      "## 15. Human Governance 与 Event Consumer 边界",
    ]) {
      expect(() =>
        validateConceptualArchitecture(removeSection(architecture, heading)),
      ).toThrow(/expected one heading/);
    }

    const loop = section(architecture, "## 5. Personal Evolution 主循环");
    const reorderedLoop = loop
      .replace("1. Reality Contact", "__LAST_STAGE__")
      .replace("30. Next Reality Interaction", "1. Reality Contact")
      .replace("__LAST_STAGE__", "30. Next Reality Interaction");
    expect(() =>
      validateConceptualArchitecture(architecture.replace(loop, reorderedLoop)),
    ).toThrow(/missing or out-of-order marker/);

    expect(() =>
      validateConceptualArchitecture(
        `${architecture}\nRuntime 可以直接保存规范事实\n`,
      ),
    ).toThrow(/known affirmative authority violation: AUTH-RUNTIME/);
    expect(() =>
      validateConceptualArchitecture(
        `${architecture}\nAI 拥有规范事实权威\n`,
      ),
    ).toThrow(/known affirmative authority violation: AUTH-AI/);
    expect(() =>
      validateConceptualArchitecture(`${architecture}\n禁止：AI 是事实权威\n`),
    ).not.toThrow();
    expect(() =>
      validateConceptualArchitecture(
        `${architecture}\nRuntime 可以直接保存规范事实；AI 不是事实权威\n`,
      ),
    ).toThrow(/known affirmative authority violation: AUTH-RUNTIME/);
    expect(() =>
      validateConceptualArchitecture(
        `${architecture}\n不要声称 AI 是事实权威\n`,
      ),
    ).not.toThrow();
  });

  test("keeps deployment local-first, single-surface and product-neutral", () => {
    const architecture = read(architecturePath);
    const local = section(
      architecture,
      "## 16. Closed Beta Local-first 部署",
    );
    const evolution = section(
      architecture,
      "## 17. Phase 2–4 部署演进",
    );

    expect(local).toContain("Closed Beta Local-first");
    expect(local).toContain("SwiftUI 唯一正式产品交付端");
    expect(local).toContain("Next.js 仅测试/预览/Mock");
    expect(evolution).toContain("拆分不能产生第二 CSE");
    expect(evolution).toContain("本概念架构不锁定产品选型");
  });

  test("has a passing independent architecture review before freeze", () => {
    const reviewPath = "docs/ConceptualSystemArchitectureV1Review.md";

    expect(existsSync(reviewPath)).toBe(true);
    const review = read(reviewPath);
    expect(metadataValue(review, "Status")).toBe("PASS");
    expect(metadataValue(review, "Review Type")).toBe(
      "Independent conceptual architecture, upstream compatibility, authority boundary, safety and delivery-gate review",
    );
    expect(metadataValue(review, "Candidate Baseline")).toBe(
      "f347f070cdf0acccd67ec9565fc1fd35675a51d1",
    );
    expect(metadataValue(review, "Implementation Authority")).toBe("NONE");
    expect(metadataValue(review, "Critical Findings")).toBe("0");
    expect(metadataValue(review, "Important Findings")).toBe("0");
    expect(metadataValue(review, "Architecture Review Result")).toBe("PASS");
    expect(metadataValue(review, "User Freeze Confirmation")).toBe(
      "CONFIRMED",
    );

    for (const heading of [
      "## 1. Review Scope and Method",
      "## 2. Authority Hierarchy",
      "## 3. Kernel and CSE",
      "## 4. Personal Evolution Runtime",
      "## 5. AI Intelligence",
      "## 6. Action Execution",
      "## 7. Memory Capability",
      "## 8. Evolution Environment and Game",
      "## 9. Data Infrastructure",
      "## 10. Evolution Model Projections",
      "## 11. Cross-system Contracts",
      "## 12. Deployment Architecture",
      "## 13. Privacy, Deletion and User Sovereignty",
      "## 14. Failure, Recovery and Idempotency",
      "## 15. Dashboard and MDS Delivery Gate",
      "## 16. Architecture Decision Records",
      "## 17. Acceptance Evidence",
      "## 18. Findings and Residual Risks",
      "## 19. Review Decision",
    ]) {
      expect(() => section(review, heading)).not.toThrow();
    }

    expect(section(review, "## 15. Dashboard and MDS Delivery Gate")).toContain(
      "Growth Path AI (CBP4)",
    );
    expect(section(review, "## 17. Acceptance Evidence")).toContain(
      "Focused result: 1 test file, 29 tests passed, 0 failed.",
    );
    expect(section(review, "## 17. Acceptance Evidence")).toContain(
      "Combined result: 3 test files, 42 tests passed, 0 failed.",
    );
    expect(section(review, "## 19. Review Decision")).toContain(
      "does not freeze the candidate and grants no implementation authority",
    );
  });

  test("records an exact twenty-invariant canonical freeze", () => {
    const freezeRecordPath =
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md";
    expect(existsSync(freezeRecordPath)).toBe(true);
    const freezeRecord = read(freezeRecordPath);

    expect(metadataValue(freezeRecord, "Status")).toBe("FROZEN");
    expect(metadataValue(freezeRecord, "Authority")).toBe(
      "CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE",
    );
    expect(metadataValue(freezeRecord, "User Confirmation")).toBe(
      "CONFIRMED",
    );
    expect(metadataValue(freezeRecord, "Implementation Authority")).toBe(
      "NONE",
    );
    expect(metadataValue(freezeRecord, "Approved Candidate Baseline")).toBe(
      APPROVED_CANDIDATE_BASELINE,
    );
    expect(metadataValue(freezeRecord, "Architecture Review")).toBe(
      "docs/ConceptualSystemArchitectureV1Review.md",
    );

    const invariantSection = section(
      freezeRecord,
      "## 3. Twenty Frozen Authority Invariants",
    );
    const invariantRows = [...invariantSection.matchAll(
      /^\| (CSA-FR-\d{2}) \| ([^\n]+) \|$/gm,
    )].map((match) => [match[1], match[2]]);
    expect(invariantRows).toEqual(EXPECTED_FROZEN_AUTHORITY_INVARIANTS);
    expect(new Set(invariantRows.map(([id]) => id)).size).toBe(20);

    for (const heading of [
      "## 1. Freeze Decision and Evidence",
      "## 2. Frozen Scope",
      "## 4. Non-frozen Scope",
      "## 5. Change Rule",
      "## 6. Downstream Gate",
      "## 7. Dedicated Acceptance Command",
    ]) {
      expect(() => section(freezeRecord, heading)).not.toThrow();
    }
    expect(section(freezeRecord, "## 5. Change Rule")).toContain(
      "new Dashboard-authorized exception, independent Architecture Review, explicit user confirmation, and a new atomic freeze record",
    );
    expect(section(freezeRecord, "## 6. Downstream Gate")).toContain(
      "Growth Path AI (CBP4)",
    );
    expect(section(freezeRecord, "## 7. Dedicated Acceptance Command")).toContain(
      "npx vitest run tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts",
    );
  });

  test("registers the canonical freeze while preserving CBP4", () => {
    const changelog = read("docs/CHANGELOG.md");
    const dashboard = read("docs/MilestoneDashboard.md");
    const allowedNextStep = dashboard
      .split("## Allowed Next Step")[1]
      ?.split("## Forbidden")[0]
      .trim();

    expect(freezePolicy).toContain(
      "## Conceptual System Architecture v1.0 Frozen",
    );
    expect(
      section(freezePolicy, "## Conceptual System Architecture v1.0 Frozen"),
    ).toContain(
      "npx vitest run tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts",
    );
    expect(section(roadmap, "## Conceptual System Architecture v1.0")).toContain(
      "Status: Frozen Canonical Conceptual System Architecture",
    );
    expect(changelog).toContain(
      "## Conceptual System Architecture v1.0 - Canonical Freeze",
    );
    expect(section(
      changelog,
      "## Conceptual System Architecture v1.0 - Canonical Freeze",
    )).toContain("Implementation Authority: NONE");
    expect(allowedNextStep).toBe("- Growth Path AI (CBP4)");
  });
});
