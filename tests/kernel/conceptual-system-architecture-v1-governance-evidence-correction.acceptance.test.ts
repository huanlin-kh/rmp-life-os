import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const EX2_CLOSURE = "284c2510cd1e6551b1ea99ff17ef0be0eb231473";
const REQUIRED_EX2_PARENT = "7709b48f93173db7e6f9b04ab17d830acd223cbd";
const ORIGINAL_CANONICAL_FREEZE =
  "282f02fccef0cb9541b10d14e83895c59a8f9302";
const CANONICAL_SHA256 =
  "1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e";
const EXCEPTION_PATH =
  "docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md";
const PLAN_PATH =
  "docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md";
const EX3_TEST_PATH =
  "tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts";
const EX3_FREEZE_RECORD =
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md";
const HEADING = "## CSA-V1-EX3 Refreeze Governance Evidence Correction";
const UNAUTHORIZED_EX2_HEADING =
  "## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen";

const FOUR_DEFECTS = [
  `1. The EX2 Review contains post-closure contradictions: confirmed metadata coexists with pending, future, and not-applied prose.`,
  `2. EX2 closure added the unpreauthorized second FreezePolicy section \`${UNAUTHORIZED_EX2_HEADING}\`; it must be removed, not retroactively ratified.`,
  `3. The EX2 lifecycle regression does not require closure commit \`${EX2_CLOSURE}\` to have exact parent \`${REQUIRED_EX2_PARENT}\`.`,
  `4. The EX2 CHANGELOG regression does not isolate the exact lifecycle-correction entry and prove that removing only that entry leaves its parent byte-for-byte unchanged.`,
] as const;

const AUTHORIZED_SCOPE = [
  `\`${PLAN_PATH}\` — Task 1 execution plan only; immutable after the authorization commit.`,
  `\`${EXCEPTION_PATH}\` — narrow EX3 authorization and, only in the confirmed atomic correction, transition from \`APPROVED\` to \`APPROVED AND CLOSED\`.`,
  "`docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionProposal.md` — exact non-authoritative correction proposal before final confirmation; immutable in the confirmed atomic correction.",
  "`docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md` — independent EX3 review before final confirmation, then confirmation metadata only in the confirmed atomic correction.",
  `\`${EX3_FREEZE_RECORD}\` — new EX3 freeze evidence only after final confirmation and only in the confirmed atomic correction.`,
  `\`${EX3_TEST_PATH}\` — dedicated EX3 lifecycle protection; proposal/review protection before confirmation and exact closure protection in the confirmed atomic correction.`,
  "`docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` — replace only the exact stale post-closure EX2 Review prose after final confirmation.",
  "`tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` — in Task 1 recognize only the exact pre-registered EX3 FreezePolicy/Roadmap sections without weakening any EX2 invariant; after final confirmation add only exact EX2 closure-parent binding and exact CHANGELOG-entry isolation.",
  `\`docs/FreezePolicy.md\` — pre-register and later update only this \`${HEADING}\` section; after final confirmation remove the exact complete \`${UNAUTHORIZED_EX2_HEADING}\` section; no second EX3 frozen section.`,
  `\`docs/RMP-Roadmap.md\` — pre-register and later update only this \`${HEADING}\` section; byte-zero remains immutable.`,
  "`docs/CHANGELOG.md` — add one exact EX3 governance-evidence correction freeze entry only in the confirmed atomic correction.",
] as const;

const TASK5_PATHS = [
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts",
  "docs/FreezePolicy.md",
  "docs/RMP-Roadmap.md",
  "docs/CHANGELOG.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md",
  EX3_TEST_PATH,
  EXCEPTION_PATH,
  EX3_FREEZE_RECORD,
] as const;

const POLICY_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

\`CSA-V1-EX3\` is a governance-evidence-only correction. The user's authorization to create and execute EX3 is not the later User Governance Evidence Freeze Confirmation. Before that final confirmation, only the exact non-authoritative proposal and independent EX3 review may proceed under the ordered path responsibilities in \`${EXCEPTION_PATH}\`.

Frozen facts remain: EX2 closure \`${EX2_CLOSURE}\`; required EX2 closure parent \`${REQUIRED_EX2_PARENT}\`; corrected canonical SHA-256 \`${CANONICAL_SHA256}\`; original canonical freeze commit \`${ORIGINAL_CANONICAL_FREEZE}\`. The canonical architecture path is forbidden and remains byte-for-byte and blob-identical to EX2 closure.

The exact four defects are: stale contradictory post-closure EX2 Review prose; the unpreauthorized second \`${UNAUTHORIZED_EX2_HEADING}\` section; missing exact EX2 closure-parent binding; and missing exact CHANGELOG-entry isolation. The unpreauthorized section must remain unchanged before confirmation and be removed, not ratified, after confirmation.

Before final confirmation, the canonical architecture, existing EX2 Review, original and EX2 correction Freeze Records, Dashboard, and unpreauthorized FreezePolicy section remain at their \`${EX2_CLOSURE}\` blobs. The existing EX2 lifecycle test may differ only by exact Task 1 compatibility recognition of the complete pre-registered EX3 policy/roadmap bodies and is then immutable until confirmation. After confirmation, exactly the nine Task 5 paths authorized by the exception change in one atomic commit, all nine changes occur together, and \`Status: APPROVED\` transitions atomically to \`Status: APPROVED AND CLOSED\`. The canonical path is never authorized.

This is the only EX3 FreezePolicy section. It is pre-registered now and may only be updated in place after confirmation; no second EX3 frozen section may be added. Dashboard and MDS remain authoritative, the Roadmap byte-zero marker remains immutable, \`Growth Path AI (CBP4)\` remains the only Allowed Next Step, and no Product, Theory, Runtime, Kernel, Technical Architecture, source, dependency, schema, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, M7, CBP4 implementation, or other implementation authority is granted.`;

const ROADMAP_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

\`CSA-V1-EX3\` corrects governance evidence only. The user's authorization to create and execute EX3 is not the later User Governance Evidence Freeze Confirmation. Before that final confirmation, only the exact non-authoritative proposal and independent EX3 review may proceed; the canonical architecture path is forbidden.

Frozen facts remain: EX2 closure \`${EX2_CLOSURE}\`; required EX2 closure parent \`${REQUIRED_EX2_PARENT}\`; corrected canonical SHA-256 \`${CANONICAL_SHA256}\`; original canonical freeze commit \`${ORIGINAL_CANONICAL_FREEZE}\`. The exact four defects are stale contradictory post-closure EX2 Review prose, the unpreauthorized second FreezePolicy section, missing exact EX2 closure-parent binding, and missing exact CHANGELOG-entry isolation.

Before final confirmation, the canonical architecture, existing EX2 Review, original and EX2 correction Freeze Records, Dashboard, and unpreauthorized FreezePolicy section remain at their \`${EX2_CLOSURE}\` blobs. The existing EX2 lifecycle test may differ only by exact Task 1 compatibility recognition of the complete pre-registered EX3 policy/roadmap bodies and is then immutable until confirmation. After confirmation, exactly the nine Task 5 paths authorized by \`${EXCEPTION_PATH}\` change in one atomic commit, all nine changes occur together, and \`Status: APPROVED\` transitions atomically to \`Status: APPROVED AND CLOSED\`. The canonical path is never authorized.

This single pre-registered EX3 Roadmap section may only be updated in place after confirmation. The Roadmap byte-zero marker remains exactly unchanged, \`Growth Path AI (CBP4)\` remains the Dashboard's exact and only Allowed Next Step, Implementation Authority remains \`NONE\`, and no product or implementation work is authorized.`;

function read(path: string): string {
  return readFileSync(path, "utf8");
}

function readOptional(path: string): string {
  return existsSync(path) ? read(path) : "";
}

function commitFile(commit: string, path: string): string {
  return execFileSync("git", ["show", `${commit}:${path}`], {
    encoding: "utf8",
  });
}

function blob(commit: string, path: string): string {
  return execFileSync("git", ["rev-parse", `${commit}:${path}`], {
    encoding: "utf8",
  }).trim();
}

function currentBlob(path: string): string {
  return execFileSync("git", ["hash-object", path], { encoding: "utf8" }).trim();
}

function sha256(source: string): string {
  return createHash("sha256").update(source).digest("hex");
}

function metadata(source: string, label: string): string | undefined {
  return source
    .split("\n")
    .find((line) => line.startsWith(`${label}: `))
    ?.slice(label.length + 2)
    .trim();
}

function section(source: string, heading: string): string {
  const start = source.indexOf(`${heading}\n`);
  if (start < 0) return "";
  const bodyStart = start + heading.length + 1;
  const next = source.indexOf("\n## ", bodyStart);
  return source.slice(bodyStart, next < 0 ? source.length : next).trim();
}

function removeSection(source: string, heading: string): string {
  const start = source.indexOf(`\n${heading}\n`);
  if (start < 0) return source;
  const next = source.indexOf("\n## ", start + heading.length + 2);
  return next < 0 ? source.slice(0, start) : source.slice(0, start) + source.slice(next);
}

type HistoryCommit = { sha: string; parent?: string; addedPaths: readonly string[] };

function resolveUniqueClosureCommit(
  history: readonly HistoryCommit[],
  head: string,
): string {
  const firstAdds = history.filter((entry) =>
    entry.addedPaths.includes(EX3_FREEZE_RECORD),
  );
  if (firstAdds.length !== 1) {
    throw new Error("expected exactly one EX3 FreezeRecord first-add commit");
  }
  const bySha = new Map(history.map((entry) => [entry.sha, entry]));
  let cursor: string | undefined = head;
  while (cursor) {
    if (cursor === firstAdds[0]!.sha) return cursor;
    cursor = bySha.get(cursor)?.parent;
  }
  throw new Error("EX3 closure commit is not an ancestor of HEAD");
}

describe("CSA-V1-EX3 refreeze governance-evidence authorization", () => {
  const exception = readOptional(EXCEPTION_PATH);
  const plan = read(PLAN_PATH);
  const policy = read("docs/FreezePolicy.md");
  const roadmap = read("docs/RMP-Roadmap.md");

  test("registers exact approved governance-only metadata", () => {
    expect(metadata(exception, "Status")).toBe("APPROVED");
    expect(metadata(exception, "Architecture Exception")).toBe("PASS");
    expect(metadata(exception, "Implementation Authority")).toBe("NONE");
    expect(metadata(exception, "User Governance Evidence Freeze Confirmation")).toBe(
      "PENDING",
    );
    expect(exception).toContain(
      "The user's authorization to create and execute `CSA-V1-EX3` is not final `User Governance Evidence Freeze Confirmation`.",
    );
  });

  test("locks the four defects and immutable frozen facts", () => {
    for (const defect of FOUR_DEFECTS) expect(exception).toContain(defect);
    for (const fact of [
      EX2_CLOSURE,
      REQUIRED_EX2_PARENT,
      CANONICAL_SHA256,
      ORIGINAL_CANONICAL_FREEZE,
    ]) {
      expect(exception).toContain(fact);
      expect(plan).toContain(fact);
    }
  });

  test("locks the exact six-path Task 1 authorization baseline", () => {
    expect(section(plan, "### Task 1: Pre-authorize the exact EX3 correction scope")).toContain(
      `**Files:**
- Create: \`docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md\`
- Create: \`tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts\`
- Modify: \`tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts\`
- Modify: \`docs/FreezePolicy.md\`
- Modify: \`docs/RMP-Roadmap.md\`
- Include: \`docs/superpowers/plans/2026-07-29-csa-v1-ex3-refreeze-governance-evidence-correction.md\``,
    );
  });

  test("authorizes only the exact ordered path responsibilities", () => {
    const scope = section(exception, "## 4. Exact Ordered Path Authorization");
    expect(scope).toBe(
      ["Only these paths and named responsibilities are authorized, in this order:", "", ...AUTHORIZED_SCOPE.map((entry) => `1. ${entry}`)].join("\n"),
    );
    expect(exception).toContain(
      "`docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` is forbidden under EX3.",
    );
  });

  test("limits pre-confirmation work and preserves every EX2 protected blob", () => {
    expect(exception).toContain(
      "Before final confirmation, only the exact proposal and independent EX3 review may proceed beyond this Task 1 authorization baseline.",
    );
    const protectedPaths = [
      "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
      "docs/MilestoneDashboard.md",
    ];
    for (const path of protectedPaths) {
      expect(read(path)).toBe(commitFile(EX2_CLOSURE, path));
      expect(currentBlob(path)).toBe(blob(EX2_CLOSURE, path));
    }
    expect(sha256(read(protectedPaths[0]!))).toBe(CANONICAL_SHA256);
    expect(section(policy, UNAUTHORIZED_EX2_HEADING)).toBe(
      section(commitFile(EX2_CLOSURE, "docs/FreezePolicy.md"), UNAUTHORIZED_EX2_HEADING),
    );
  });

  test("pre-registers exactly one full normalized FreezePolicy section", () => {
    expect(section(policy, HEADING)).toBe(POLICY_BODY);
    expect(policy.split(HEADING)).toHaveLength(2);
    expect(policy).not.toContain(
      "## CSA-V1-EX3 Refreeze Governance Evidence Correction Frozen",
    );
    expect(removeSection(policy, HEADING)).toBe(
      commitFile(EX2_CLOSURE, "docs/FreezePolicy.md"),
    );
  });

  test("pre-registers exactly one full normalized Roadmap section and preserves byte zero", () => {
    expect(section(roadmap, HEADING)).toBe(ROADMAP_BODY);
    expect(roadmap.split(HEADING)).toHaveLength(2);
    const baseline = commitFile(EX2_CLOSURE, "docs/RMP-Roadmap.md");
    expect(removeSection(roadmap, HEADING)).toBe(baseline);
    expect(roadmap.split("\n", 1)[0]).toBe(baseline.split("\n", 1)[0]);
  });

  test("requires exactly nine atomic closure paths with no canonical mutation", () => {
    const closure = section(exception, "## 6. Confirmed Atomic Closure Rule");
    expect(closure).toContain(
      "All nine changes and the `APPROVED` to `APPROVED AND CLOSED` transition must occur together in one atomic commit.",
    );
    expect(closure).toContain(
      ["```text", ...TASK5_PATHS, "```"].join("\n"),
    );
    expect(TASK5_PATHS).toHaveLength(9);
    expect(TASK5_PATHS).not.toContain(
      "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
    );
    expect(closure).toContain(
      "Only the already pre-registered EX3 FreezePolicy and Roadmap sections may be updated; no second EX3 frozen section may be added.",
    );
  });

  test("keeps Dashboard at exact CBP4 and records IA NONE throughout", () => {
    const dashboard = read("docs/MilestoneDashboard.md");
    expect(dashboard).toBe(commitFile(EX2_CLOSURE, "docs/MilestoneDashboard.md"));
    expect(currentBlob("docs/MilestoneDashboard.md")).toBe(
      blob(EX2_CLOSURE, "docs/MilestoneDashboard.md"),
    );
    expect(
      dashboard.split("## Allowed Next Step")[1]?.split("## Forbidden")[0]?.trim(),
    ).toBe("- Growth Path AI (CBP4)");
    expect(exception).not.toContain("Implementation Authority: GRANTED");
  });

  test("defines a durable unique first-add closure lookup that permits future HEAD", () => {
    const history: readonly HistoryCommit[] = [
      { sha: "review-baseline", addedPaths: [] },
      { sha: "closure", parent: "review-baseline", addedPaths: [EX3_FREEZE_RECORD] },
      { sha: "future-head", parent: "closure", addedPaths: [] },
    ];
    expect(resolveUniqueClosureCommit(history, "future-head")).toBe("closure");
    expect(() =>
      resolveUniqueClosureCommit(
        [...history, { sha: "duplicate", parent: "future-head", addedPaths: [EX3_FREEZE_RECORD] }],
        "duplicate",
      ),
    ).toThrow("expected exactly one EX3 FreezeRecord first-add commit");

    if (metadata(exception, "Status") === "APPROVED AND CLOSED") {
      const commits = execFileSync(
        "git",
        ["log", "--diff-filter=A", "--format=%H", "--", EX3_FREEZE_RECORD],
        { encoding: "utf8" },
      )
        .trim()
        .split("\n")
        .filter(Boolean);
      expect(commits).toHaveLength(1);
      const closure = commits[0]!;
      expect(() =>
        execFileSync("git", ["merge-base", "--is-ancestor", closure, "HEAD"]),
      ).not.toThrow();
      const parent = execFileSync("git", ["rev-parse", `${closure}^`], {
        encoding: "utf8",
      }).trim();
      const freezeRecord = commitFile(closure, EX3_FREEZE_RECORD);
      expect(parent).toBe(metadata(freezeRecord, "Final EX3 Review Baseline"));
      const changedPaths = execFileSync(
        "git",
        ["diff-tree", "--no-commit-id", "--name-only", "-r", parent, closure],
        { encoding: "utf8" },
      )
        .trim()
        .split("\n")
        .filter(Boolean)
        .sort();
      expect(changedPaths).toEqual([...TASK5_PATHS].sort());
      expect(blob(closure, "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md")).toBe(
        blob(EX2_CLOSURE, "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md"),
      );
      expect(sha256(commitFile(closure, "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md"))).toBe(
        CANONICAL_SHA256,
      );
      for (const protectedPath of [
        "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
        "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
        "docs/MilestoneDashboard.md",
      ]) {
        expect(blob(closure, protectedPath)).toBe(blob(EX2_CLOSURE, protectedPath));
      }
      const closurePolicy = commitFile(closure, "docs/FreezePolicy.md");
      expect(closurePolicy.split(HEADING)).toHaveLength(2);
      expect(closurePolicy).not.toContain(
        "## CSA-V1-EX3 Refreeze Governance Evidence Correction Frozen",
      );
      expect(closurePolicy).not.toContain(UNAUTHORIZED_EX2_HEADING);
      const closureRoadmap = commitFile(closure, "docs/RMP-Roadmap.md");
      expect(closureRoadmap.split("\n", 1)[0]).toBe(
        commitFile(EX2_CLOSURE, "docs/RMP-Roadmap.md").split("\n", 1)[0],
      );
      expect(metadata(commitFile(closure, EXCEPTION_PATH), "Implementation Authority")).toBe(
        "NONE",
      );
      expect(
        commitFile(closure, "docs/MilestoneDashboard.md")
          .split("## Allowed Next Step")[1]
          ?.split("## Forbidden")[0]
          ?.trim(),
      ).toBe("- Growth Path AI (CBP4)");
    } else {
      expect(metadata(exception, "Status")).toBe("APPROVED");
      expect(existsSync(EX3_FREEZE_RECORD)).toBe(false);
    }
  });
});
