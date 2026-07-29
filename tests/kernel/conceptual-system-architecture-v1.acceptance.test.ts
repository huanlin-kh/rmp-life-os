import { readFileSync } from "node:fs";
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
  "26. Governance Disposition Command",
  "27. CSE Commit",
  "28. Target Version / Governance Event / Audit Receipt",
  "29. Projection and Context Rebuild",
  "30. Next Reality Interaction",
] as const;

const REQUIRED_NORMATIVE_HEADINGS = [
  "## 5. Personal Evolution 主循环",
  "## 14. 九类跨系统 Contract",
  "## 15. Human Governance 与 Event Consumer 边界",
  "### 18.1 删除、抹除与不可变历史",
] as const;

const CONTRADICTIONS = [
  "Runtime 可以直接保存事实",
  "Runtime 可以保存并直接修改规范事实",
  "AI 是事实权威",
  "AI Intelligence 是事实权威",
  "Event consumer 可以直接写事实",
  "Projection 是事实权威",
] as const;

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

function validateNoContradictions(source: string) {
  for (const contradiction of CONTRADICTIONS) {
    if (source.includes(contradiction)) {
      throw new Error(`contradictory authority statement: ${contradiction}`);
    }
  }
}

function validateConceptualArchitecture(source: string) {
  for (const heading of REQUIRED_NORMATIVE_HEADINGS) {
    section(source, heading);
  }
  assertInOrder(
    section(source, "## 5. Personal Evolution 主循环"),
    MAIN_LOOP_SEQUENCE,
  );
  validateNoContradictions(source);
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
    expect(metadataValue(exception, "Status")).toBe("APPROVED");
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

  test("proposes a candidate conceptual authority without authorizing implementation", () => {
    const architecture = read(architecturePath);

    const expectedMetadata = [
      ["Status", "PROPOSED"],
      ["Authority", "CANDIDATE CANONICAL CONCEPTUAL SYSTEM ARCHITECTURE"],
      ["Date", "2026-07-29"],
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

  test("defines the strictly ordered governed reality-to-learning main loop", () => {
    const architecture = read(architecturePath);
    const loop = section(architecture, "## 5. Personal Evolution 主循环");

    expect(() => assertInOrder(loop, MAIN_LOOP_SEQUENCE)).not.toThrow();
    expect(loop).toContain(
      "Projection 与 Learning 只能消费已接受的事实、Entity Version 与 Kernel Event",
    );
  });

  test("closes every human-governance disposition through a Command and CSE", () => {
    const architecture = read(architecturePath);
    const governance = section(
      architecture,
      "## 15. Human Governance 与 Event Consumer 边界",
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
      "target-specific Governance Disposition Command → CSE",
    );
    expect(governance).toContain(
      "只有 Accept 可以形成目标 Entity 新版本",
    );
    expect(governance).toContain(
      "Reject、Defer、Withdraw 和 Needs More Evidence 保持 Target version 不变",
    );
    expect(governance).toContain("Governance Event + Audit + Receipt");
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
  });

  test("gives every ADR a complete decision record", () => {
    const architecture = read(architecturePath);
    const adrHeadings = [
      ...section(architecture, "## 21. Architecture Decision Records").matchAll(
        /^(### ADR-\d{3}[^\n]*)$/gm,
      ),
    ].map((match) => match[1] ?? "");

    expect(adrHeadings).toHaveLength(6);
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
    }
  });

  test("rejects in-memory removal, reordering and authority contradictions", () => {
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

    for (const contradiction of [
      "Runtime 可以直接保存事实",
      "AI 是事实权威",
    ]) {
      expect(() =>
        validateConceptualArchitecture(`${architecture}\n${contradiction}\n`),
      ).toThrow(/contradictory authority statement/);
    }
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
});
