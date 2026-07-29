import { readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { describe, expect, test } from "vitest";

const FROZEN_BASELINE = "282f02fccef0cb9541b10d14e83895c59a8f9302";
const EXCEPTION_PATH =
  "docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md";
const POLICY_HEADING = "## CSA-V1-EX2 Frozen Lifecycle Consistency Correction";
const ROADMAP_HEADING = "## CSA-V1-EX2 Frozen Lifecycle Consistency Correction";

const AUTHORIZED_SCOPE_ENTRIES = [
  "`docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md` — this authorization record and, only after renewed confirmation, its atomic transition to `APPROVED AND CLOSED`.",
  "`docs/superpowers/plans/2026-07-29-csa-v1-ex2-frozen-lifecycle-correction.md` — execution plan only.",
  "`docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md` — exact non-authoritative correction proposal before renewed confirmation.",
  "`docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` — independent correction review before renewed confirmation, then confirmation metadata only in the atomic correction freeze.",
  "`docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md` — new correction freeze evidence only after renewed confirmation and only in the atomic correction freeze.",
  "`docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md` — lifecycle-only correction exactly as independently reviewed, only after renewed confirmation and only in the atomic correction freeze.",
  "`tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` — dedicated EX2 lifecycle protection.",
  "`tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts` — exact-protection changes only after renewed confirmation.",
  "`docs/FreezePolicy.md` — only the `CSA-V1-EX2 Frozen Lifecycle Consistency Correction` section.",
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

const CORRECTION_FREEZE_RECORD_PATH =
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md";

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

function normalizeBody(source: string) {
  return source.replace(/\r\n/g, "\n").trim();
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

describe("CSA-V1-EX2 frozen lifecycle correction authorization", () => {
  const exception = read(EXCEPTION_PATH);
  const freezePolicy = read("docs/FreezePolicy.md");
  const roadmap = read("docs/RMP-Roadmap.md");
  const dashboard = read("docs/MilestoneDashboard.md");
  const plan = read(
    "docs/superpowers/plans/2026-07-29-csa-v1-ex2-frozen-lifecycle-correction.md",
  );

  test("registers exact approval metadata without implementation authority", () => {
    expect(metadataValue(exception, "Status")).toBe("APPROVED");
    expect(metadataValue(exception, "Implementation Authority")).toBe("NONE");
    expect(metadataValue(exception, "Architecture Exception")).toBe("PASS");
  });

  test("treats 可以 as EX2 execution authorization but not renewed freeze confirmation", () => {
    expect(exception).toContain(
      "The user's `可以` authorizes creation and execution of `CSA-V1-EX2`; it is not renewed correction freeze confirmation.",
    );
    expect(exception).toContain(
      "Before renewed explicit user correction freeze confirmation, the only authorized correction work after this registration is the exact proposal and independent correction review; the canonical architecture remains unchanged.",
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

  test("adds only the named Roadmap section and preserves its byte-zero baseline", () => {
    const roadmapBaseline = baseline("docs/RMP-Roadmap.md");
    expect(roadmap.split("\n", 1)[0]).toBe(roadmapBaseline.split("\n", 1)[0]);
    expect(removeSection(roadmap, ROADMAP_HEADING)).toBe(roadmapBaseline);

    const registration = section(roadmap, ROADMAP_HEADING);
    expect(roadmapRegistrationMatches(registration)).toBe(true);
  });

  test("keeps frozen canonical evidence byte-identical before renewed confirmation", () => {
    expect(metadataValue(exception, "Status")).toBe("APPROVED");
    for (const path of [
      "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
    ]) {
      expect(read(path)).toBe(baseline(path));
      expect(currentBlob(path)).toBe(baselineBlob(path));
    }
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

  test("preserves the frozen CSA rule while registering atomic closure", () => {
    expect(removeSection(freezePolicy, POLICY_HEADING)).toBe(
      baseline("docs/FreezePolicy.md"),
    );

    const policy = section(freezePolicy, POLICY_HEADING);
    const roadmapRegistration = section(roadmap, ROADMAP_HEADING);
    expect(policyRegistrationMatches(policy)).toBe(true);
    expect(roadmapRegistrationMatches(roadmapRegistration)).toBe(true);
    expect(exception).toContain(ATOMIC_CORRECTION_RULE);
    expect(exception).toContain("Implementation Authority: NONE");
  });

  test("self-validates that changed path responsibilities are rejected", () => {
    const scope = section(exception, "## Authorized Paths");
    const mutated = scope.replace(
      "execution plan only.",
      "execution plan and implementation authority.",
    );

    expect(authorizedScopeMatches(mutated)).toBe(false);
  });

  test("self-validates that contradictory policy authorization is rejected", () => {
    const policy = section(freezePolicy, POLICY_HEADING);
    const mutated = `${policy.trim()}\n\nImplementation Authority: GRANTED\n`;

    expect(policyRegistrationMatches(mutated)).toBe(false);
  });

  test("self-validates that extra Roadmap progression is rejected", () => {
    const registration = section(roadmap, ROADMAP_HEADING);
    const mutated = `${registration.trim()}\n\nAllowed Next Step: Database Design\n`;

    expect(roadmapRegistrationMatches(mutated)).toBe(false);
  });

  test("plans two exclusive lifecycle states and post-commit atomic proof", () => {
    const task5 = section(
      plan,
      "### Task 5: Apply and atomically refreeze after explicit confirmation",
    );

    expect(task5).toContain(
      "exactly two mutually exclusive governance states",
    );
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
      "Immediately after the single atomic commit, the full dedicated test plus the four architecture tests must all be GREEN",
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
    expect(task5).toContain(
      "sort both lists and require exact set equality",
    );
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
});
