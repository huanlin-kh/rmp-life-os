import { readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { describe, expect, test } from "vitest";

const FROZEN_BASELINE = "282f02fccef0cb9541b10d14e83895c59a8f9302";
const EXCEPTION_PATH =
  "docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md";
const POLICY_HEADING = "## CSA-V1-EX2 Frozen Lifecycle Consistency Correction";
const ROADMAP_HEADING = "## CSA-V1-EX2 Frozen Lifecycle Consistency Correction";

const AUTHORIZED_PATHS = [
  "docs/CHANGELOG.md",
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionProposal.md",
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
  "docs/Exceptions/CSA-V1-EX2-Frozen-Lifecycle-Correction.md",
  "docs/FreezePolicy.md",
  "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
  "docs/RMP-Roadmap.md",
  "docs/superpowers/plans/2026-07-29-csa-v1-ex2-frozen-lifecycle-correction.md",
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts",
  "tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts",
].sort();

const ATOMIC_CORRECTION_RULE =
  "After renewed explicit user correction freeze confirmation, the corrected canonical architecture and tests, review confirmation, new correction Freeze Record, exception closure, and named governance entries must occur in one atomic commit, transitioning `Status: APPROVED` to `Status: APPROVED AND CLOSED`.";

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

describe("CSA-V1-EX2 frozen lifecycle correction authorization", () => {
  const exception = read(EXCEPTION_PATH);
  const freezePolicy = read("docs/FreezePolicy.md");
  const roadmap = read("docs/RMP-Roadmap.md");
  const dashboard = read("docs/MilestoneDashboard.md");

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
    expect(registration).toContain("Implementation Authority: NONE");
    expect(registration).toContain("Growth Path AI (CBP4)");
    expect(registration).toContain("byte-zero marker remains exactly unchanged");
  });

  test("keeps frozen canonical evidence byte-identical before renewed confirmation", () => {
    expect(metadataValue(exception, "Status")).toBe("APPROVED");
    expect(read("docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md")).toBe(
      baseline("docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md"),
    );
    expect(read("docs/ConceptualSystemArchitectureV1FreezeRecord.md")).toBe(
      baseline("docs/ConceptualSystemArchitectureV1FreezeRecord.md"),
    );
  });

  test("limits authorization to the exact correction path set", () => {
    const scope = section(exception, "## Authorized Paths");
    const paths = [...scope.matchAll(/^- `([^`]+)`/gm)]
      .map((match) => match[1])
      .sort();

    expect(paths).toEqual(AUTHORIZED_PATHS);
    expect(scope).toContain(
      "`tests/kernel/conceptual-system-architecture-v1.acceptance.test.ts` — exact-protection changes only after renewed confirmation.",
    );
    expect(scope).toContain(
      "Shared governance files grant authority only for the named EX2 sections or correction entry, never the whole file.",
    );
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
    for (const registration of [exception, policy, roadmapRegistration]) {
      expect(registration).toContain(ATOMIC_CORRECTION_RULE);
      expect(registration).toContain("Implementation Authority: NONE");
    }
    expect(policy).toContain(
      "The existing Conceptual System Architecture v1.0 freeze and change rule remains in force and is not weakened or replaced.",
    );
  });
});
