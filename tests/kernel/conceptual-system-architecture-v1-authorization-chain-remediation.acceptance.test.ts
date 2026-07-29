import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const EX4_PARENT = "65e8c8830e4fecc4b4fd76afa28f585827b97551";
const EX2_CLOSURE = "284c2510cd1e6551b1ea99ff17ef0be0eb231473";
const CANONICAL_SHA256 =
  "1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e";
const EX4_EXCEPTION =
  "docs/Exceptions/CSA-V1-EX4-EX3-Authorization-Chain-Remediation.md";
const EX4_PLAN =
  "docs/superpowers/plans/2026-07-29-csa-v1-ex4-ex3-authorization-chain-remediation.md";
const EX4_TEST =
  "tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts";
const EX3_TEST =
  "tests/kernel/conceptual-system-architecture-v1-governance-evidence-correction.acceptance.test.ts";
const EX2_LIFECYCLE_TEST =
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts";
const POLICY_PATH = "docs/FreezePolicy.md";
const ROADMAP_PATH = "docs/RMP-Roadmap.md";
const HEADING = "## CSA-V1-EX4 — EX3 Authorization Chain Remediation";

const TASK1_PATHS = [
  EX4_EXCEPTION,
  POLICY_PATH,
  ROADMAP_PATH,
  EX4_PLAN,
  EX4_TEST,
  EX3_TEST,
  EX2_LIFECYCLE_TEST,
] as const;

const PROPOSAL_PATH =
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationProposal.md";
const REVIEW_PATH =
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReview.md";
const REVIEW_BASELINE_PATH =
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReviewBaseline.md";
const FREEZE_RECORD_PATH =
  "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationFreezeRecord.md";

const TASK2_PATHS = [PROPOSAL_PATH, EX4_TEST] as const;
const TASK3_PATHS = [REVIEW_PATH, EX4_TEST] as const;
const TASK4_PATHS = [REVIEW_BASELINE_PATH, EX4_TEST] as const;
const EX3_NINE_PATH_CORRECTION = [
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts",
  POLICY_PATH,
  ROADMAP_PATH,
  "docs/CHANGELOG.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md",
  EX3_TEST,
  "docs/Exceptions/CSA-V1-EX3-Refreeze-Governance-Evidence-Correction.md",
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md",
] as const;
const FINAL_CLOSURE_PATHS = [
  ...EX3_NINE_PATH_CORRECTION,
  REVIEW_PATH,
  EX4_TEST,
  EX4_EXCEPTION,
  FREEZE_RECORD_PATH,
] as const;

const EXACT_FINAL_CONFIRMATION =
  "是否确认应用 CSA-V1-EX4 已独立评审的 EX3 授权链修复与九路径治理证据纠正，并一次性原子关闭和重新冻结 CSA-V1-EX3 / CSA-V1-EX4？";

const POLICY_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

Final Refreeze Confirmation: PENDING

The user's external \`确认\` given before any EX4 file modification authorizes creation and execution of this prospective remediation only. It is not the final refreeze confirmation.

EX3 AuthorizationBaseline V1–V4 and commits \`5bfc4e2d3138a0274056ed935bdfbc66f8e49bed\`, \`097851150137effdb1a1f777987cf98401cbf593\`, \`3547d65c7bfc951d6b4535ec6c2abdbdbf34cfd1\`, \`1c1fc4aa49fa806e59219cd04815a201bdbaea73\`, and \`65e8c8830e4fecc4b4fd76afa28f585827b97551\` are immutable historical evidence only. Their current authorization effect is \`NONE\`; no statement inside them supplies present authority.

The unique Git first-add commit of the EX4 exception is the prospective initial authorization checkpoint. Its exact parent is \`${EX4_PARENT}\` and its exact diff is the seven Task 1 paths registered by the EX4 exception. The user's prior external confirmation is the authorization source; the commit does not authorize itself.

After that first-add commit and before one final confirmed atomic closure, the complete EX4 exception and plan and this complete EX4 section are immutable. Proposal, independent review, and mechanical ReviewBaseline stages may change only their pre-authorized stage paths and the dedicated EX4 test. No V2, V3, V4, V5, replacement baseline, or self-expanding authorization record may be created. A defect in this authorization text requires stopping for new user authorization.

EX4 preserves the four EX3 governance-evidence defects and the exact nine-path correction intent. It authorizes no correction application before the exact final confirmation. The canonical architecture, Dashboard, MDS, original Freeze Record, and EX2 Freeze Record remain unchanged; the Roadmap byte-zero marker remains immutable; \`Growth Path AI (CBP4)\` remains the only Allowed Next Step; Implementation Authority remains \`NONE\`.

This is the only EX4 FreezePolicy section. It may change only in the final confirmed atomic closure; no second EX4 frozen section may be added.`;

const ROADMAP_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

Final Refreeze Confirmation: PENDING

\`CSA-V1-EX4\` prospectively replaces every current-authority claim made by EX3 AuthorizationBaseline V1–V4. Those records and their commits, including \`65e8c8830e4fecc4b4fd76afa28f585827b97551\`, remain immutable historical evidence with current authorization effect \`NONE\`.

The unique first-add EX4 exception commit, with exact parent \`${EX4_PARENT}\` and exact seven-path Task 1 diff, is the initial authorization checkpoint backed by the user's external pre-modification confirmation. It cannot bootstrap or expand itself.

The complete EX4 exception, plan, and this section are immutable after Task 1 until one final confirmed atomic closure. The only preconfirmation stages are the exact proposal, independent review, and mechanical ReviewBaseline commits registered in the exception. Any authorization defect stops work and requires new user authorization; no successor authorization baseline may be created.

The four EX3 defects and exact nine-path correction intent remain pending. No correction is applied in Task 1. The canonical architecture, Dashboard, MDS, original Freeze Record, and EX2 Freeze Record remain unchanged. The Roadmap byte-zero marker remains exactly unchanged, \`Growth Path AI (CBP4)\` remains the exact and only Allowed Next Step, and Implementation Authority remains \`NONE\`.

This is the only EX4 Roadmap section. It may change only in the final confirmed atomic closure; no second EX4 frozen section may be added.`;

function read(path: string): string {
  return readFileSync(path, "utf8");
}

function git(...args: string[]): string {
  return execFileSync("git", args, { encoding: "utf8" }).trim();
}

function commitFile(commit: string, path: string): string {
  return execFileSync("git", ["show", `${commit}:${path}`], {
    encoding: "utf8",
  });
}

function firstAdds(path: string): string[] {
  const output = git("log", "--diff-filter=A", "--format=%H", "--", path);
  return output ? output.split("\n") : [];
}

function changedPaths(parent: string, commit: string): string[] {
  const output = git(
    "diff-tree",
    "--no-commit-id",
    "--name-only",
    "-r",
    parent,
    commit,
  );
  return output ? output.split("\n").sort() : [];
}

function worktreePaths(): string[] {
  const output = execFileSync(
    "git",
    ["status", "--porcelain=v1", "--untracked-files=all"],
    { encoding: "utf8" },
  ).trimEnd();
  return output
    ? output
        .split("\n")
        .map((line) => line.slice(3))
        .sort()
    : [];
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

function sha256(source: string): string {
  return createHash("sha256").update(source).digest("hex");
}

function exactSet(actual: readonly string[], expected: readonly string[]): boolean {
  return (
    [...actual].sort().join("\n") === [...expected].sort().join("\n") &&
    new Set(actual).size === actual.length
  );
}

function hasForbiddenAuthority(source: string): boolean {
  return (
    source.includes("Implementation Authority: GRANTED") ||
    /AuthorizationBaselineV[1-4] is (?:the )?(?:sole )?(?:FINAL )?CURRENT/i.test(
      source,
    ) ||
    source.includes("Allowed Next Step: M7")
  );
}

describe("CSA-V1-EX4 prospective EX3 authorization-chain remediation", () => {
  const exception = existsSync(EX4_EXCEPTION) ? read(EX4_EXCEPTION) : "";
  const plan = existsSync(EX4_PLAN) ? read(EX4_PLAN) : "";
  const policy = read(POLICY_PATH);
  const roadmap = read(ROADMAP_PATH);

  test("starts from the exact external-authorized parent and exact Task 1 paths", () => {
    const commits = firstAdds(EX4_EXCEPTION);
    if (commits.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(EX4_PARENT);
      expect(worktreePaths()).toEqual([...TASK1_PATHS].sort());
      expect(existsSync(EX4_EXCEPTION)).toBe(true);
      return;
    }
    expect(commits).toHaveLength(1);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(EX4_PARENT);
    expect(changedPaths(EX4_PARENT, commits[0]!)).toEqual(
      [...TASK1_PATHS].sort(),
    );
  });

  test("makes the initial exception and plan immutable after first-add", () => {
    const commits = firstAdds(EX4_EXCEPTION);
    if (commits.length === 0) {
      expect(exception).not.toBe("");
      expect(plan).not.toBe("");
      return;
    }
    expect(read(EX4_EXCEPTION)).toBe(commitFile(commits[0]!, EX4_EXCEPTION));
    expect(read(EX4_PLAN)).toBe(commitFile(commits[0]!, EX4_PLAN));
  });

  test("revokes all current authority from V1 through V4 without rewriting history", () => {
    for (const source of [exception, plan, POLICY_BODY, ROADMAP_BODY]) {
      expect(source).toContain("current authorization effect");
      expect(source).toContain("NONE");
      expect(source).toContain(EX4_PARENT);
      expect(hasForbiddenAuthority(source)).toBe(false);
    }
    for (const path of [
      "docs/CSA-V1-EX3-AuthorizationBaseline.md",
      "docs/CSA-V1-EX3-AuthorizationBaselineV2.md",
      "docs/CSA-V1-EX3-AuthorizationBaselineV3.md",
      "docs/CSA-V1-EX3-AuthorizationBaselineV4.md",
    ]) {
      expect(read(path)).toBe(commitFile(EX4_PARENT, path));
    }
  });

  test("pre-registers exactly one immutable EX4 policy and roadmap section", () => {
    expect(section(policy, HEADING)).toBe(POLICY_BODY);
    expect(section(roadmap, HEADING)).toBe(ROADMAP_BODY);
    expect(policy.split(HEADING)).toHaveLength(2);
    expect(roadmap.split(HEADING)).toHaveLength(2);
    expect(policy).not.toContain(`${HEADING} Frozen`);
    expect(roadmap).not.toContain(`${HEADING} Frozen`);
    expect(removeSection(policy, HEADING)).toBe(commitFile(EX4_PARENT, POLICY_PATH));
    expect(removeSection(roadmap, HEADING)).toBe(
      commitFile(EX4_PARENT, ROADMAP_PATH),
    );
  });

  test("pre-authorizes every future stage with exact non-expanding path sets", () => {
    expect(exception).toContain(
      ["```text", ...TASK2_PATHS, "```"].join("\n"),
    );
    expect(exception).toContain(
      ["```text", ...TASK3_PATHS, "```"].join("\n"),
    );
    expect(exception).toContain(
      ["```text", ...TASK4_PATHS, "```"].join("\n"),
    );
    expect(exception).toContain(
      ["```text", ...EX3_NINE_PATH_CORRECTION, "```"].join("\n"),
    );
    expect(exception).toContain(
      ["```text", ...FINAL_CLOSURE_PATHS, "```"].join("\n"),
    );
    expect(EX3_NINE_PATH_CORRECTION).toHaveLength(9);
    expect(new Set(FINAL_CLOSURE_PATHS).size).toBe(13);
    expect(plan).toContain(EXACT_FINAL_CONFIRMATION);
    expect(exception).toContain(EXACT_FINAL_CONFIRMATION);
  });

  test("rejects an extra future path and an incomplete correction set", () => {
    expect(exactSet(TASK2_PATHS, TASK2_PATHS)).toBe(true);
    expect(exactSet([...TASK2_PATHS, "docs/unauthorized.md"], TASK2_PATHS)).toBe(
      false,
    );
    expect(
      exactSet(EX3_NINE_PATH_CORRECTION.slice(1), EX3_NINE_PATH_CORRECTION),
    ).toBe(false);
  });

  test("rejects appended authority, a V4-current claim, and Dashboard or IA widening", () => {
    expect(hasForbiddenAuthority(exception)).toBe(false);
    expect(
      hasForbiddenAuthority(`${exception}\nImplementation Authority: GRANTED`),
    ).toBe(true);
    expect(
      hasForbiddenAuthority(
        `${exception}\nAuthorizationBaselineV4 is the sole FINAL CURRENT authority.`,
      ),
    ).toBe(true);
    expect(hasForbiddenAuthority(`${exception}\nAllowed Next Step: M7`)).toBe(
      true,
    );
  });

  test("preserves canonical, Dashboard, Freeze Records, byte zero, CBP4, and IA NONE", () => {
    const canonical =
      "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md";
    const protectedPaths = [
      canonical,
      "docs/MilestoneDashboard.md",
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
    ];
    for (const path of protectedPaths) {
      expect(read(path)).toBe(commitFile(EX2_CLOSURE, path));
    }
    expect(sha256(read(canonical))).toBe(CANONICAL_SHA256);
    expect(roadmap.split("\n", 1)[0]).toBe(
      commitFile(EX4_PARENT, ROADMAP_PATH).split("\n", 1)[0],
    );
    const dashboard = read("docs/MilestoneDashboard.md");
    expect(
      dashboard.split("## Allowed Next Step")[1]?.split("## Forbidden")[0]?.trim(),
    ).toBe("- Growth Path AI (CBP4)");
    expect(exception).toContain("Implementation Authority: NONE");
    expect(plan).toContain("Implementation Authority: NONE");
  });

  test("does not treat the earlier confirmation as final refreeze confirmation", () => {
    expect(exception).toContain(
      "The user's earlier `确认` authorizes EX4 creation and execution only; it is not final refreeze confirmation.",
    );
    expect(exception).toContain(`Ask exactly:\n\n\`\`\`text\n${EXACT_FINAL_CONFIRMATION}\n\`\`\``);
    expect(existsSync(FREEZE_RECORD_PATH)).toBe(false);
    expect(existsSync(PROPOSAL_PATH)).toBe(false);
    expect(existsSync(REVIEW_PATH)).toBe(false);
    expect(existsSync(REVIEW_BASELINE_PATH)).toBe(false);
  });
});
