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

function read(path: string) {
  return readFileSync(path, "utf8");
}

function section(source: string, heading: string) {
  const start = source.indexOf(`${heading}\n`);
  expect(start).toBeGreaterThanOrEqual(0);
  const bodyStart = start + heading.length + 1;
  const nextHeading = source.slice(bodyStart).search(/^## /m);
  return nextHeading === -1
    ? source.slice(bodyStart)
    : source.slice(bodyStart, bodyStart + nextHeading);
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
    ] as const;

    for (const [key, value] of expectedMetadata) {
      const exactLine = `${key}: ${value}`;
      expect(metadataValue(architecture, key)).toBe(value);
      expect(
        architecture.split(/\r?\n/).filter((line) => line === exactLine),
      ).toHaveLength(1);
    }
    expect(architecture).toContain(
      "Dashboard > MDS > Conceptual System Architecture",
    );
  });

  test("keeps Runtime outside canonical fact storage and mutation", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain(
      "| 3 | Personal Evolution Runtime | 组织 Prediction、Experiment、Feedback、Learning 与 Next Context | 不是新 Kernel；Runtime 不保存或直接修改规范事实 |",
    );
  });

  test("requires event consumers to request fact changes through a new legal Command", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain(
      "11. Event Consumer 不直接提交新事实，变化只能经过新的合法 Command。",
    );
  });

  test("preserves user sovereignty over high-impact model changes", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain(
      "高影响 Meaning、Goal、Decision 和 Identity 变化保留用户确认主权。AI 置信度、游戏结果、单次 Outcome、系统便利性或部署位置均不能降低该确认等级。",
    );
  });

  test("keeps CBP4 implementation and downstream design gates closed", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain(
      "Dashboard 仍只开放 CBP4，其精确 Allowed Next Step 是 `Growth Path AI (CBP4)`。本文不授权 CBP4 实现，也不授权 Database Design、API Design、M7、Runtime、Kernel、Engine、AI、UI、Prompt、Provider、Persistence、Deployment 或任何产品开发。",
    );
  });

  test("protects the single Kernel and governed capability-system boundaries", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain(
      "一个事实核心、多个受治理能力系统、一个持续现实闭环",
    );
    expect(architecture).toContain(
      "系统只有一个 Personal Intelligence Kernel",
    );
    expect(architecture).toContain("CSE 是唯一语义提交权威");
    expect(architecture).toContain("Engine 无状态");
    expect(architecture).toContain("PlanningCoordinator 唯一规划入口");
  });

  test("keeps AI, memory, game, data and projections outside fact authority", () => {
    const architecture = read(architecturePath);

    for (const capability of [
      "AI Intelligence",
      "Memory Capability",
      "Evolution Environment",
      "Data Infrastructure",
      "Evolution Model Projections",
    ]) {
      expect(architecture).toContain(capability);
    }
    expect(architecture).toContain("不是 Digital Twin Entity");
    expect(architecture).toContain(
      "向量索引是可删除、可重建的检索派生物",
    );
    expect(architecture).toContain(
      "游戏状态不得反向证明用户已经成长",
    );
    expect(architecture).toMatch(
      /AI、Memory、Game、Data(?:base)? 与 Projection 均不是事实权威/,
    );
  });

  test("defines the governed reality-to-learning main loop", () => {
    const architecture = read(architecturePath);

    for (const stage of [
      "Reality Contact",
      "Prediction / Assumption",
      "Reality Experiment Candidate",
      "Learning / Memory Candidate",
      "Model Update Proposal",
      "Human Governance",
      "Needs More Evidence",
    ]) {
      expect(architecture).toContain(stage);
    }
  });

  test("keeps deployment local-first, single-surface and product-neutral", () => {
    const architecture = read(architecturePath);

    expect(architecture).toContain("Closed Beta Local-first");
    expect(architecture).toContain("SwiftUI 唯一正式产品交付端");
    expect(architecture).toContain("Next.js 仅测试/预览/Mock");
    expect(architecture).toContain("拆分不能产生第二 CSE");
    expect(architecture).toContain("本概念架构不锁定产品选型");
  });
});
