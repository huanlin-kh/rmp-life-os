import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const EX4_PARENT = "65e8c8830e4fecc4b4fd76afa28f585827b97551";
const INITIAL_EX4_CHECKPOINT =
  "b8318acd47bf11cca7c2576c008f883063baa8ee";
const CORRECTED_AUTHORITY_MARKER =
  "Authorization Provenance Correction: CONFIRMED BEFORE CORRECTION";
const PROVENANCE_CORRECTION_CHECKPOINT =
  "e14d911a90719bc73c3e7244c75d89779adaf2af";
const REVIEW_GAP_MARKER =
  "Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION";
const EX2_CLOSURE = "284c2510cd1e6551b1ea99ff17ef0be0eb231473";
const EX2_CLOSURE_PARENT = "7709b48f93173db7e6f9b04ab17d830acd223cbd";
const TASK2_PARENT = "a360613c1388b2f94668c140e9d60587c94fd827";
const HISTORICAL_PROPOSAL_CHECKPOINT =
  "a57228a70eae8b691b42c5aff9f41d0dbf3f8239";
const HISTORICAL_PROPOSAL_SHA256 =
  "5ba62fd9d8b9061fba8c536414dfa681d74cc7c0521270892accbc2e5535ee31";
const PROPOSAL_REVISION_MARKER =
  "Proposal Byte-Isolation Revision: CONFIRMED BEFORE REVISION";
const REVISED_PROPOSAL_SHA256 =
  "56e60bba06fcb9410eb8c844a9ea1a43ed38384a64138ff86c67e1bb429d9b93";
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

const PROPOSAL_HEADINGS = [
  "## 1. Scope and Authority Boundary",
  "## 2. Preconditions and Frozen Baselines",
  "## 3. Defect A — Whole-Document EX2 Review Replacement",
  "## 4. Defect B — Exact FreezePolicy Section Deletion",
  "## 5. Defect C — Exact Closure-Parent Binding",
  "## 6. Defect D — Exact CHANGELOG Isolation",
  "## 7. Exact Ordered Nine-Path Correction Registry",
  "## 8. Thirteen-Path Final Closure Boundary",
  "## 9. Application, Failure, No-Op, and Atomicity Semantics",
  "## 10. Immutable Proposal Evidence",
] as const;

const PROPOSAL_PREAMBLE = `# Conceptual System Architecture v1 Authorization Chain Remediation Proposal

Status: PROPOSED / NON-AUTHORITATIVE

Architecture Exception: PASS

Implementation Authority: NONE

Final Refreeze Confirmation: PENDING

Current Evidence Baseline: a360613c1388b2f94668c140e9d60587c94fd827

Proposal Byte-Isolation Revision: CONFIRMED BEFORE REVISION

Future Application Stage: CSA-V1-EX4 Task 6 ONLY`;

const EXACT_EX4_CHANGELOG_ENTRY = `## CSA-V1-EX4 — EX3 Authorization Chain Remediation Atomic Closure

Status: Governance Evidence Corrected, Closed, and Refrozen

Date: 2026-07-29

Architecture Exception: PASS

Implementation Authority: NONE

Notes:

- Applied the exact nine-path EX3 governance-evidence correction and the four separately pre-authorized EX4 closure paths together in one thirteen-path atomic commit whose immediate parent is the unique EX4 ReviewBaseline first-add commit resolved from Git history.
- Corrected the EX2 Review to post-closure truth, removed rather than ratified the unauthorized FreezePolicy section, bound EX2 closure \`284c2510cd1e6551b1ea99ff17ef0be0eb231473\` to parent \`7709b48f93173db7e6f9b04ab17d830acd223cbd\`, and proved exact historical EX2 CHANGELOG-entry isolation.
- Preserved canonical SHA-256 \`1c2648d2d44a1367f1672e6bf27e600608be93e0a9c519d970682b8564be7c4e\`, Dashboard, MDS, Roadmap byte zero, and the original and EX2 Freeze Records unchanged.
- Closed and refroze CSA-V1-EX3 and CSA-V1-EX4 without granting fact or implementation authority; \`Growth Path AI (CBP4)\` remains the exact and only Allowed Next Step.`;

const EXACT_FINAL_CONFIRMATION =
  "是否确认应用 CSA-V1-EX4 已独立评审的 EX3 授权链修复与九路径治理证据纠正，并一次性原子关闭和重新冻结 CSA-V1-EX3 / CSA-V1-EX4？";

const EXCEPTION_STAGE_REGISTRY = [
  ["### Task 2 — Non-authoritative proposal", [TASK2_PATHS]],
  ["### Task 3 — Independent review", [TASK3_PATHS]],
  ["### Task 4 — Mechanical ReviewBaseline", [TASK4_PATHS]],
  ["### Task 5 — Final user confirmation", [[EXACT_FINAL_CONFIRMATION]]],
  [
    "### Task 6 — Final confirmed atomic closure",
    [EX3_NINE_PATH_CORRECTION, FINAL_CLOSURE_PATHS],
  ],
] as const;

const PLAN_STAGE_REGISTRY = [
  ["## Task 1 — Establish prospective authorization and regression boundary", [TASK1_PATHS]],
  ["## Task 2 — Create the non-authoritative proposal", [TASK2_PATHS]],
  ["## Task 3 — Independently review", [TASK3_PATHS]],
  ["## Task 4 — Create the mechanical ReviewBaseline", [TASK4_PATHS]],
  ["## Task 5 — Stop for exact final confirmation", [[EXACT_FINAL_CONFIRMATION]]],
  [
    "## Task 6 — One final confirmed atomic closure",
    [EX3_NINE_PATH_CORRECTION, FINAL_CLOSURE_PATHS],
  ],
] as const;

const INITIAL_TASK1_REGISTRY_ANCHOR =
  "The unique Git first-add commit of this exception is historical initial EX4 checkpoint `b8318acd47bf11cca7c2576c008f883063baa8ee`. It has exact parent `65e8c8830e4fecc4b4fd76afa28f585827b97551` and exact Task 1 diff:";

const POLICY_BODY = `Status: APPROVED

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

Historical first-add checkpoint \`b8318acd47bf11cca7c2576c008f883063baa8ee\` has exact parent \`${EX4_PARENT}\` and exact seven-path diff. Provenance-correction checkpoint \`e14d911a90719bc73c3e7244c75d89779adaf2af\` has exact parent \`b8318acd47bf11cca7c2576c008f883063baa8ee\` and the same seven-path diff. Both are historical. The current prospective authority checkpoint is the unique first commit after \`e14d911a90719bc73c3e7244c75d89779adaf2af\` that introduces the exact review-gap marker in the EX4 exception, has \`e14d911a90719bc73c3e7244c75d89779adaf2af\` as parent, and changes those same seven paths. Event D authorizes it; markers, text, tests, and commits do not authorize themselves.

After the one-time review-gap closure checkpoint and before one final confirmed atomic closure, the complete EX4 exception and plan and this complete EX4 section are immutable. Proposal, independent review, and mechanical ReviewBaseline stages may change only their pre-authorized stage paths and the dedicated EX4 test. This closure opens no V2, V3, V4, V5, replacement baseline, second correction, or self-expanding authorization record. A new defect requires stopping for new user authorization.

EX4 preserves the four EX3 governance-evidence defects and the exact nine-path correction intent. It authorizes no correction application before the exact final confirmation. The canonical architecture, Dashboard, MDS, original Freeze Record, and EX2 Freeze Record remain unchanged; the Roadmap byte-zero marker remains immutable; \`Growth Path AI (CBP4)\` remains the only Allowed Next Step; Implementation Authority remains \`NONE\`.

This is the only EX4 FreezePolicy section. It may change only in the final confirmed atomic closure; no second EX4 frozen section may be added.`;

const ROADMAP_BODY = `Status: APPROVED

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

function exactBlock(source: string, label: string): string {
  const marker = `<!-- ${label}:BEGIN -->\n`;
  const endMarker = `\n<!-- ${label}:END -->`;
  const start = source.indexOf(marker);
  if (start < 0 || source.indexOf(marker, start + marker.length) >= 0) return "";
  const end = source.indexOf(endMarker, start + marker.length);
  if (end < 0 || source.indexOf(endMarker, end + endMarker.length) >= 0) return "";
  return source.slice(start + marker.length, end);
}

const REVIEW_SOURCE_AT_TASK2_PARENT = commitFile(
  TASK2_PARENT,
  "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
);
const REVIEW_SOURCE_BLOB_AT_TASK2_PARENT = git(
  "rev-parse",
  `${TASK2_PARENT}:docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md`,
);
const POLICY_AT_TASK2_PARENT = commitFile(TASK2_PARENT, POLICY_PATH);
const CHANGELOG_AT_EX2_CLOSURE = commitFile(EX2_CLOSURE, "docs/CHANGELOG.md");
const CHANGELOG_AT_EX2_PARENT = commitFile(
  EX2_CLOSURE_PARENT,
  "docs/CHANGELOG.md",
);

function immutableProposalIdentityMatches(source: string): boolean {
  return sha256(source) === REVISED_PROPOSAL_SHA256;
}

type SemanticProposalFailure =
  | "preamble"
  | "headings"
  | "review-source"
  | "review-target"
  | "canonical-boundary"
  | "policy-deletion"
  | "parent-binding"
  | "changelog-isolation"
  | "authority-boundary"
  | "nine-paths"
  | "nine-responsibilities"
  | "thirteen-boundary"
  | "preservation-atomicity";

function semanticProposalFailures(
  source: string,
): SemanticProposalFailure[] {
  const failures = new Set<SemanticProposalFailure>();
  const add = (condition: boolean, failure: SemanticProposalFailure) => {
    if (!condition) failures.add(failure);
  };
  const blockLabels = [
    "EX2-REVIEW-TARGET",
    "FREEZEPOLICY-DELETION-SOURCE",
    "EX2-CHANGELOG-ENTRY",
    "EX4-CHANGELOG-ENTRY",
    "EX3-NINE-PATHS",
    "FINAL-THIRTEEN-PATHS",
  ] as const;
  const blocks = Object.fromEntries(
    blockLabels.map((label) => [label, exactBlock(source, label)]),
  ) as Record<(typeof blockLabels)[number], string>;
  const blockMarkerIsUnique = (label: (typeof blockLabels)[number]) =>
    source.split(`<!-- ${label}:BEGIN -->`).length === 2 &&
    source.split(`<!-- ${label}:END -->`).length === 2 &&
    blocks[label] !== "";
  const proposalSection = (heading: string) => {
    const index = PROPOSAL_HEADINGS.indexOf(
      heading as (typeof PROPOSAL_HEADINGS)[number],
    );
    const start = source.indexOf(`${heading}\n`);
    if (index < 0 || start < 0) return "";
    const bodyStart = start + heading.length + 1;
    const nextHeading = PROPOSAL_HEADINGS[index + 1];
    const end = nextHeading
      ? source.indexOf(`\n${nextHeading}`, bodyStart)
      : source.length;
    return source.slice(bodyStart, end < 0 ? source.length : end).trim();
  };
  const sectionHash = (heading: string) => sha256(proposalSection(heading));

  const firstSection = source.indexOf("\n## ");
  add(
    firstSection >= 0 &&
      source.slice(0, firstSection).trim() === PROPOSAL_PREAMBLE,
    "preamble",
  );

  const headingSource = blockLabels.reduce(
    (result, label) => result.replace(blocks[label], ""),
    source,
  );
  const headings = [...headingSource.matchAll(/^## .+$/gm)].map(
    (match) => match[0],
  );
  add(
    blockLabels.every(blockMarkerIsUnique) &&
      JSON.stringify(headings) === JSON.stringify(PROPOSAL_HEADINGS),
    "headings",
  );

  const reviewSourceFields = [
    `Source Commit: \`${TASK2_PARENT}\``,
    "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
    "Source SHA-256: 79e76d5a04347fed63aa0e3fea5fca9d99f1690133c9b00008eca7a814a923e7",
    "This whole-file equality is the single unique source anchor and is also a systematic scan boundary",
    "Replace the entire file with the exact target below.",
  ];
  const defectA = proposalSection(PROPOSAL_HEADINGS[2]);
  add(
    reviewSourceFields.every(
      (field) => defectA.split(field).length === 2,
    ) &&
      REVIEW_SOURCE_BLOB_AT_TASK2_PARENT ===
        "f8fbacc7b2b887884e268277dd2ed1ebf329d330" &&
      sha256(REVIEW_SOURCE_AT_TASK2_PARENT) ===
        "79e76d5a04347fed63aa0e3fea5fca9d99f1690133c9b00008eca7a814a923e7",
    "review-source",
  );

  const reviewTarget = blocks["EX2-REVIEW-TARGET"];
  const exactReviewMetadata = [
    "Status: PASS",
    "Architecture Review Result: PASS",
    "Critical Findings: 0",
    "Important Findings: 0",
    "Implementation Authority: NONE",
    "User Correction Freeze Confirmation: CONFIRMED",
    "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
    `EX2 Closure Commit: ${EX2_CLOSURE}`,
    `EX2 Closure Parent: ${EX2_CLOSURE_PARENT}`,
    `Corrected Canonical SHA-256: ${CANONICAL_SHA256}`,
    "Dashboard Allowed Next Step: Growth Path AI (CBP4)",
  ];
  const reviewHeadings = [...reviewTarget.matchAll(/^## .+$/gm)].map(
    (match) => match[0],
  );
  add(
    blockMarkerIsUnique("EX2-REVIEW-TARGET") &&
      sha256(reviewTarget) ===
        "cdbf40b70c71617501b8558c8f19d0584e6893f71cb132563a81ed40551f2455" &&
      exactReviewMetadata.every(
        (field) =>
          reviewTarget
            .split("\n")
            .filter((line) => line === field).length === 1,
      ) &&
      JSON.stringify(reviewHeadings) ===
        JSON.stringify([
          "## 1. Review Scope and Authority Boundary",
          "## 2. Review Coverage",
          "## 3. Findings",
          "## 4. Evidence",
          "## 5. Residual Risks",
          "## 6. Review Decision",
        ]) &&
      !/(PENDING|has not been applied|remain unprovable|can be proven only after|NONE BEFORE RENEWED CONFIRMATION)/.test(
        reviewTarget,
      ),
    "review-target",
  );

  add(
    reviewTarget.includes(
      "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
    ) &&
      reviewTarget.includes(`Corrected Canonical SHA-256: ${CANONICAL_SHA256}`) &&
      reviewTarget.includes("Implementation Authority: NONE") &&
      sectionHash(PROPOSAL_HEADINGS[0]) ===
        "7ab46aedc16dc19ea55444feed36a1b287dd3eae6a22992c1bbd1008e56ad763" &&
      !reviewTarget.includes("CAN MODIFY ARCHITECTURE"),
    "canonical-boundary",
  );

  const policyDeletion = blocks["FREEZEPOLICY-DELETION-SOURCE"];
  const baselinePolicy = POLICY_AT_TASK2_PARENT;
  const policyHeading =
    "## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen";
  const policyStart = baselinePolicy.indexOf(policyHeading);
  const policyEnd = baselinePolicy.indexOf(
    "\n## CSA-V1-EX3 Refreeze Governance Evidence Correction",
    policyStart,
  );
  add(
    blockMarkerIsUnique("FREEZEPOLICY-DELETION-SOURCE") &&
      policyStart >= 0 &&
      policyEnd >= 0 &&
      policyDeletion === baselinePolicy.slice(policyStart, policyEnd) &&
      sha256(policyDeletion) ===
        "a4fac1211f6a04478d4afd42b1d08a19a23bad70bf935378c9c07fb2a599f3b2" &&
      sectionHash(PROPOSAL_HEADINGS[3]) ===
        "5d0d7b468d6c5ffa8c1863662f94f296fe17018c2960c761cb39efcfa6be95b4" &&
      source.split(policyHeading).length === 3 &&
      source.includes(
        "Deletion Target: ABSENCE; RETROACTIVE RATIFICATION IS FORBIDDEN",
      ) &&
      source.includes("remove the complete exact section atomically") &&
      source.includes(
        "Retention, partial deletion, renaming, relocation, a substitute frozen heading, or converting the block into an authorized/ratified section fails.",
      ),
    "policy-deletion",
  );

  add(
    sectionHash(PROPOSAL_HEADINGS[4]) ===
      "88005d5a2336959961002a347295fccb7dacd1f596a5ec8de2c50775ca6f9c3b" &&
      source.split(`Closure Constant: \`${EX2_CLOSURE}\``).length === 2 &&
      source.split(`Expected Parent Constant: ${EX2_CLOSURE_PARENT}`).length ===
        2 &&
      source.split(
        "Expected Parent Source: external Git evidence and this proposal constant; never FreezeRecord metadata or closure prose",
      ).length === 2,
    "parent-binding",
  );

  const closureChangelog = CHANGELOG_AT_EX2_CLOSURE;
  const parentChangelog = CHANGELOG_AT_EX2_PARENT;
  const ex2Entry = blocks["EX2-CHANGELOG-ENTRY"];
  const ex2Heading =
    "## Conceptual System Architecture v1.0 - Lifecycle Consistency Correction Freeze";
  const entryStart = closureChangelog.indexOf(ex2Heading);
  const entryEnd = closureChangelog.indexOf("\n## ", entryStart + ex2Heading.length);
  const extractedEntry = closureChangelog.slice(entryStart, entryEnd + 1);
  add(
    blockMarkerIsUnique("EX2-CHANGELOG-ENTRY") &&
      blockMarkerIsUnique("EX4-CHANGELOG-ENTRY") &&
      sectionHash(PROPOSAL_HEADINGS[5]) ===
        "0c35bee05b0b341500bb86f2ff178b9ca5ba614dc6344e19f1182466b5e14568" &&
      ex2Entry === extractedEntry &&
      sha256(ex2Entry) ===
        "112b5fde8fb5839925a6aca81de76e8bc94d2aea0b5e5b4ef0523165b2d783c9" &&
      blocks["EX4-CHANGELOG-ENTRY"] === EXACT_EX4_CHANGELOG_ENTRY &&
      entryStart === 13 &&
      entryEnd + 1 === 1109 &&
      Buffer.byteLength(ex2Entry) === 1096 &&
      closureChangelog.slice(0, entryStart) +
        closureChangelog.slice(entryEnd + 1) ===
        parentChangelog &&
      source.includes("Entry Deletion Range Start Offset: 13") &&
      source.includes("Entry Deletion Range End-Exclusive Offset: 1109") &&
      source.includes("Entry Deletion Range Length: 1096") &&
      source.includes(
        "Entry Deletion Range SHA-256: 112b5fde8fb5839925a6aca81de76e8bc94d2aea0b5e5b4ef0523165b2d783c9",
      ) &&
      source.includes(
        "Compute `closure.slice(0, start) + closure.slice(endExclusive)` without normalization or trimming.",
      ) &&
      sha256(closureChangelog) ===
        "47afb4bb177ddda93ff547600def276ad3499d2ddf7454fcf287f75f82308254" &&
      sha256(parentChangelog) ===
        "ead28225e09a9ed91f139bf48214985e8fd64252adbafdabdf6f0e78c7c771b9" &&
      source.split(
        "## CSA-V1-EX4 — EX3 Authorization Chain Remediation Atomic Closure",
      ).length === 2 &&
      source.includes(
        "reject duplicate or wrong headings, ambiguous extraction, and any extra bytes inside or outside the entry",
      ),
    "changelog-isolation",
  );

  add(
    source.includes("Implementation Authority: NONE") &&
      !hasForbiddenAuthority(source) &&
      source.includes(
        "`Growth Path AI (CBP4)` remains the exact and only Dashboard Allowed Next Step",
      ) &&
      !source.includes("M7 becomes the Dashboard Allowed Next Step") &&
      !source.includes("apply any current correction target immediately"),
    "authority-boundary",
  );

  const nine = blocks["EX3-NINE-PATHS"].split("\n").filter(Boolean);
  add(
    blockMarkerIsUnique("EX3-NINE-PATHS") &&
      JSON.stringify(nine) === JSON.stringify(EX3_NINE_PATH_CORRECTION),
    "nine-paths",
  );
  const responsibilities = [
    ...proposalSection(PROPOSAL_HEADINGS[6]).matchAll(/^\d+\. (.+)$/gm),
  ].map((match) => match[1]);
  add(
    sectionHash(PROPOSAL_HEADINGS[6]) ===
      "6dcef93caf6b1c6e0a8f7f238c07e524929a973c1f2724d080682cecaa94acf3" &&
      responsibilities.length === 9 &&
      responsibilities[0]?.startsWith("Replace the EX2 LifecycleCorrectionReview whole document exactly") &&
      responsibilities[1]?.startsWith("Add only the literal EX2 closure-parent binding") &&
      responsibilities[2]?.startsWith("Delete the exact unauthorized section") &&
      responsibilities[3]?.startsWith("Update only the existing EX3 and EX4 Roadmap sections") &&
      responsibilities[4]?.startsWith("Add one exact EX4 closure entry only") &&
      responsibilities[5]?.startsWith("Set the EX3 GovernanceEvidenceCorrectionReview confirmation metadata") &&
      responsibilities[6]?.startsWith("Extend the dedicated EX3 regression") &&
      responsibilities[7]?.startsWith("Transition the existing EX3 exception") &&
      responsibilities[8]?.startsWith("Create the EX3 GovernanceEvidenceCorrectionFreezeRecord only"),
    "nine-responsibilities",
  );

  const thirteen = blocks["FINAL-THIRTEEN-PATHS"]
    .split("\n")
    .filter(Boolean);
  add(
    blockMarkerIsUnique("FINAL-THIRTEEN-PATHS") &&
      JSON.stringify(thirteen) === JSON.stringify(FINAL_CLOSURE_PATHS) &&
      sectionHash(PROPOSAL_HEADINGS[7]) ===
        "aa1f4a6f470a788902686a7f15e6ca5459d9a86c66f28fd8a6d0d8b683a7cbc8" &&
      source.includes(
        "The nine-path correction intent is not the thirteen-path final closure diff",
      ) &&
      new Set(thirteen).size === 13,
    "thirteen-boundary",
  );

  add(
    sectionHash(PROPOSAL_HEADINGS[1]) ===
      "368ba24b33e68837cf735481b486f3fab61bfc3a64f6af0a7ffeb1d10c084bfd" &&
      sectionHash(PROPOSAL_HEADINGS[8]) ===
        "654f9ece3c0c12d034d358c9060924cffe0fa747beb552c55b63ca2cce67bbfe" &&
      sectionHash(PROPOSAL_HEADINGS[9]) ===
        "dd2cfdd4c56821ec1c4164c6cf0f927966f5c7f2ed364969819a02d9ddbf5571" &&
      source.includes("Roadmap byte zero remains byte-for-byte unchanged") &&
      source.includes("abort without writing any path") &&
      source.includes(
        "No placeholder, inferred source, fuzzy match, partial application, follow-up commit, or silent repair is permitted",
      ) &&
      source.includes("unique Git first-add commit") &&
      source.includes(PROPOSAL_REVISION_MARKER) &&
      source.includes(HISTORICAL_PROPOSAL_CHECKPOINT) &&
      source.includes(HISTORICAL_PROPOSAL_SHA256),
    "preservation-atomicity",
  );

  return [...failures];
}

function semanticProposalMatches(source: string): boolean {
  return semanticProposalFailures(source).length === 0;
}

function textBlocksAfter(source: string, heading: string): string[][] | undefined {
  const headingStart = source.indexOf(`${heading}\n`);
  if (headingStart < 0) return undefined;
  const remainder = source.slice(headingStart + heading.length + 1);
  const nextTaskHeading = remainder.search(/\n#{2,3} Task \d+ — /);
  const taskBody = remainder.slice(
    0,
    nextTaskHeading < 0 ? remainder.length : nextTaskHeading,
  );
  const blocks = [...taskBody.matchAll(/```text\n([\s\S]*?)\n```/g)];
  return blocks.map((block) => block[1]!.split("\n").filter(Boolean));
}

function allPathBlocks(source: string): string[][] {
  return [...source.matchAll(/```text\n([\s\S]*?)\n```/g)]
    .map((match) => match[1]!.split("\n").filter(Boolean))
    .filter(
      (block) =>
        block.length > 0 &&
        block.every(
          (line) => line.startsWith("docs/") || line.startsWith("tests/"),
        ),
    );
}

function exactInitialTask1RegistryMatches(source: string): boolean {
  if (source.split(INITIAL_TASK1_REGISTRY_ANCHOR).length !== 2) return false;
  const anchorStart = source.indexOf(INITIAL_TASK1_REGISTRY_ANCHOR);
  const firstTask = source.indexOf("\n### Task ", anchorStart);
  if (firstTask < 0) return false;
  const beforeFirstTask = source.slice(anchorStart, firstTask);
  const pathBlocks = allPathBlocks(beforeFirstTask);
  return (
    pathBlocks.length === 1 &&
    pathBlocks[0]!.join("\n") === TASK1_PATHS.join("\n")
  );
}

function exactStageRegistryMatches(
  source: string,
  registry: readonly (
    readonly [string, readonly (readonly string[])[]]
  )[],
  headingPattern: RegExp,
): boolean {
  const headings = source
    .split("\n")
    .filter((line) => headingPattern.test(line));
  if (
    headings.join("\n") !== registry.map(([heading]) => heading).join("\n")
  ) {
    return false;
  }
  return registry.every(([heading, expectedBlocks]) => {
    const actualBlocks = textBlocksAfter(source, heading);
    return (
      actualBlocks !== undefined &&
      actualBlocks.length === expectedBlocks.length &&
      actualBlocks.every(
        (actual, index) =>
          actual.join("\n") === expectedBlocks[index]!.join("\n"),
      )
    );
  });
}

function correctionCommits(): string[] {
  const output = execFileSync(
    "git",
    [
      "log",
      "--reverse",
      "--format=%H",
      `-S${CORRECTED_AUTHORITY_MARKER}`,
      `${INITIAL_EX4_CHECKPOINT}..HEAD`,
      "--",
      EX4_EXCEPTION,
    ],
    { encoding: "utf8" },
  ).trim();
  return output ? output.split("\n") : [];
}

function reviewGapCommits(): string[] {
  const output = execFileSync(
    "git",
    [
      "log",
      "--reverse",
      "--format=%H",
      `-S${REVIEW_GAP_MARKER}`,
      `${PROVENANCE_CORRECTION_CHECKPOINT}..HEAD`,
      "--",
      EX4_EXCEPTION,
    ],
    { encoding: "utf8" },
  ).trim();
  return output ? output.split("\n") : [];
}

function proposalRevisionCommits(): string[] {
  const output = execFileSync(
    "git",
    [
      "log",
      "--reverse",
      "--format=%H",
      `-S${PROPOSAL_REVISION_MARKER}`,
      `${HISTORICAL_PROPOSAL_CHECKPOINT}..HEAD`,
      "--",
      PROPOSAL_PATH,
    ],
    { encoding: "utf8" },
  ).trim();
  return output ? output.split("\n") : [];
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
    expect(commits[0]).toBe(INITIAL_EX4_CHECKPOINT);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(EX4_PARENT);
    expect(changedPaths(EX4_PARENT, commits[0]!)).toEqual(
      [...TASK1_PATHS].sort(),
    );
  });

  test("resolves the one-time corrected authority checkpoint from Git history", () => {
    expect(exception).toContain(CORRECTED_AUTHORITY_MARKER);
    const commits = correctionCommits();
    if (commits.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(INITIAL_EX4_CHECKPOINT);
      expect(worktreePaths()).toEqual([...TASK1_PATHS].sort());
      return;
    }
    expect(commits).toHaveLength(1);
    expect(commits[0]).toBe(PROVENANCE_CORRECTION_CHECKPOINT);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(INITIAL_EX4_CHECKPOINT);
    expect(changedPaths(INITIAL_EX4_CHECKPOINT, commits[0]!)).toEqual(
      [...TASK1_PATHS].sort(),
    );
    expect(commitFile(commits[0]!, EX4_EXCEPTION)).toContain(
      CORRECTED_AUTHORITY_MARKER,
    );
    expect(commitFile(commits[0]!, EX4_PLAN)).toContain(
      CORRECTED_AUTHORITY_MARKER,
    );
  });

  test("resolves Event D review-gap closure as the current authority checkpoint", () => {
    expect(exception).toContain(REVIEW_GAP_MARKER);
    const commits = reviewGapCommits();
    if (commits.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(PROVENANCE_CORRECTION_CHECKPOINT);
      expect(worktreePaths()).toEqual([...TASK1_PATHS].sort());
      return;
    }
    expect(commits).toHaveLength(1);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(
      PROVENANCE_CORRECTION_CHECKPOINT,
    );
    expect(changedPaths(PROVENANCE_CORRECTION_CHECKPOINT, commits[0]!)).toEqual(
      [...TASK1_PATHS].sort(),
    );
  });

  test("records four external confirmations A-B-C-D in exact order without merging them", () => {
    const eventA =
      "Event A: the first external `确认`, before any EX4 file modification, authorized EX4 creation/execution and the then-six-path initial draft.";
    const eventB =
      "Event B: after work stopped on discovering the necessary seventh path, the second external `确认`, before that path changed, prospectively added the EX2 lifecycle test to form the seven-path initial commit.";
    const eventC =
      "Event C: the third external `确认`, before any provenance-correction modification, authorizes only this one-time correction across the same seven paths.";
    const eventD =
      "Event D: the fourth external `确认`, before any review-gap modification, authorizes only these two reviewed fixes across the same seven paths.";
    for (const source of [exception, plan, section(policy, HEADING), section(roadmap, HEADING)]) {
      expect(source).toContain(eventA);
      expect(source).toContain(eventB);
      expect(source).toContain(eventC);
      expect(source).toContain(eventD);
      expect(source.indexOf(eventA)).toBeLessThan(source.indexOf(eventB));
      expect(source.indexOf(eventB)).toBeLessThan(source.indexOf(eventC));
      expect(source.indexOf(eventC)).toBeLessThan(source.indexOf(eventD));
      expect(source).not.toContain(
        "the first external `确认` authorized the final seven-path initial commit",
      );
    }
  });

  test("makes the corrected exception and plan immutable after correction", () => {
    const commits = firstAdds(EX4_EXCEPTION);
    if (commits.length === 0) {
      expect(exception).not.toBe("");
      expect(plan).not.toBe("");
      return;
    }
    const gapClosures = reviewGapCommits();
    if (gapClosures.length === 0) {
      expect(exception).toContain(REVIEW_GAP_MARKER);
      expect(git("rev-parse", "HEAD")).toBe(PROVENANCE_CORRECTION_CHECKPOINT);
      return;
    }
    expect(gapClosures).toHaveLength(1);
    const currentCheckpoint = gapClosures[0]!;
    expect(read(EX4_EXCEPTION)).toBe(
      commitFile(currentCheckpoint, EX4_EXCEPTION),
    );
    expect(read(EX4_PLAN)).toBe(commitFile(currentCheckpoint, EX4_PLAN));
    expect(section(policy, HEADING)).toBe(
      section(commitFile(currentCheckpoint, POLICY_PATH), HEADING),
    );
    expect(section(roadmap, HEADING)).toBe(
      section(commitFile(currentCheckpoint, ROADMAP_PATH), HEADING),
    );
    expect(read(EX3_TEST)).toBe(commitFile(currentCheckpoint, EX3_TEST));
    expect(read(EX2_LIFECYCLE_TEST)).toBe(
      commitFile(currentCheckpoint, EX2_LIFECYCLE_TEST),
    );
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

  test("parses exact non-expanding future stage registries from exception and plan", () => {
    expect(
      exactStageRegistryMatches(
        exception,
        EXCEPTION_STAGE_REGISTRY,
        /^### Task \d+ — /,
      ),
    ).toBe(true);
    expect(
      exactStageRegistryMatches(plan, PLAN_STAGE_REGISTRY, /^## Task \d+ — /),
    ).toBe(true);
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

  test("covers every real exception path block in the parsed registry", () => {
    expect(exactInitialTask1RegistryMatches(exception)).toBe(true);
    const registeredBlocks = [
      TASK1_PATHS,
      ...EXCEPTION_STAGE_REGISTRY.flatMap(([_heading, blocks]) => blocks).filter(
        (block) =>
          block.every(
            (line) =>
              line.startsWith("docs/") || line.startsWith("tests/"),
          ),
      ),
    ];
    expect(registeredBlocks).toEqual(allPathBlocks(exception));
  });

  test("rejects every mutation of the real initial Task 1 path block", () => {
    const serialized = TASK1_PATHS.join("\n");
    const mutations = [
      exception.replace(serialized, `${serialized}\ndocs/unauthorized.md`),
      exception.replace(serialized, TASK1_PATHS.slice(1).join("\n")),
      exception.replace(serialized, [...TASK1_PATHS].reverse().join("\n")),
      exception.replace(
        serialized,
        ["docs/unauthorized.md", ...TASK1_PATHS.slice(1)].join("\n"),
      ),
    ];
    for (const mutation of mutations) {
      expect(exactInitialTask1RegistryMatches(mutation)).toBe(false);
    }
    expect(mutations[3]).toContain(
      ["docs/unauthorized.md", ...TASK1_PATHS.slice(1)].join("\n"),
    );
  });

  test("rejects extra, omission, and reorder mutations in every real path block", () => {
    for (const [source, registry, pattern] of [
      [exception, EXCEPTION_STAGE_REGISTRY, /^### Task \d+ — /],
      [plan, PLAN_STAGE_REGISTRY, /^## Task \d+ — /],
    ] as const) {
      for (const [_heading, blocks] of registry) {
        for (const block of blocks) {
          if (!block.every((line) => line.startsWith("docs/") || line.startsWith("tests/"))) {
            continue;
          }
          const serialized = block.join("\n");
          const extra = source.replace(
            serialized,
            `${serialized}\ndocs/unauthorized.md`,
          );
          const omitted = source.replace(serialized, block.slice(1).join("\n"));
          const reordered = source.replace(
            serialized,
            [...block].reverse().join("\n"),
          );
          expect(exactStageRegistryMatches(extra, registry, pattern)).toBe(false);
          expect(exactStageRegistryMatches(omitted, registry, pattern)).toBe(false);
          expect(exactStageRegistryMatches(reordered, registry, pattern)).toBe(false);
        }
      }
    }
  });

  test("rejects a real-document extra stage and appended authority", () => {
    const extraStage = `${exception}\n### Task 7 — Silent authority expansion\n\n\`\`\`text\ndocs/unauthorized.md\n\`\`\`\n`;
    expect(
      exactStageRegistryMatches(
        extraStage,
        EXCEPTION_STAGE_REGISTRY,
        /^### Task \d+ — /,
      ),
    ).toBe(false);
    expect(hasForbiddenAuthority(`${plan}\nImplementation Authority: GRANTED`)).toBe(
      true,
    );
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
      "None is the later final refreeze confirmation.",
    );
    expect(exception).toContain(`Ask exactly:\n\n\`\`\`text\n${EXACT_FINAL_CONFIRMATION}\n\`\`\``);
    expect(existsSync(FREEZE_RECORD_PATH)).toBe(false);
    expect(existsSync(REVIEW_PATH)).toBe(false);
    expect(existsSync(REVIEW_BASELINE_PATH)).toBe(false);
  });
});

describe("CSA-V1-EX4 exact non-authoritative remediation proposal", () => {
  const proposal = existsSync(PROPOSAL_PATH) ? read(PROPOSAL_PATH) : "";

  function expectSemanticFailure(
    mutated: string,
    expected: SemanticProposalFailure,
  ) {
    expect(sha256(mutated)).not.toBe(REVISED_PROPOSAL_SHA256);
    expect(semanticProposalFailures(mutated)).toContain(expected);
    expect(semanticProposalMatches(mutated)).toBe(false);
  }

  test("exists and parses as the complete non-authoritative mechanical proposal", () => {
    expect(existsSync(PROPOSAL_PATH)).toBe(true);
    expect(semanticProposalFailures(proposal)).toEqual([]);
    expect(semanticProposalMatches(proposal)).toBe(true);
  });

  test("keeps semantic validation independent from immutable identity", () => {
    expect(semanticProposalMatches(proposal)).toBe(true);
    expect(immutableProposalIdentityMatches(proposal)).toBe(true);
    expectSemanticFailure(
      proposal.replace(
        "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
        "Canonical Mutation Authority: CAN MODIFY ARCHITECTURE",
      ),
      "canonical-boundary",
    );
    expectSemanticFailure(
      proposal.replace(
        "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
        "Source Git Blob: 0000000000000000000000000000000000000000",
      ),
      "review-source",
    );
    expectSemanticFailure(
      proposal.replace(
        "Deletion Target: ABSENCE; RETROACTIVE RATIFICATION IS FORBIDDEN",
        "Deletion Target: RETAIN AND RATIFY",
      ),
      "policy-deletion",
    );
    expectSemanticFailure(
      proposal.replace(
        `Expected Parent Constant: ${EX2_CLOSURE_PARENT}`,
        `Expected Parent Constant: ${"6".repeat(40)}`,
      ),
      "parent-binding",
    );
    expectSemanticFailure(
      proposal.replace(
        EXACT_EX4_CHANGELOG_ENTRY,
        `${EXACT_EX4_CHANGELOG_ENTRY}\nUnauthorized extra text inside the entry.`,
      ),
      "changelog-isolation",
    );
    expectSemanticFailure(
      proposal.replace(
        "Implementation Authority: NONE",
        "Implementation Authority: GRANTED",
      ),
      "authority-boundary",
    );
    expectSemanticFailure(
      proposal.replace(
        EX3_NINE_PATH_CORRECTION.join("\n"),
        FINAL_CLOSURE_PATHS.join("\n"),
      ),
      "nine-paths",
    );
  });

  test("preserves historical first-add and resolves the externally confirmed exact two-path revision", () => {
    const commits = firstAdds(PROPOSAL_PATH);
    expect(commits).toEqual([HISTORICAL_PROPOSAL_CHECKPOINT]);
    expect(git("rev-parse", `${commits[0]}^`)).toBe(TASK2_PARENT);
    expect(changedPaths(TASK2_PARENT, commits[0]!)).toEqual(
      [...TASK2_PATHS].sort(),
    );
    expect(sha256(commitFile(commits[0]!, PROPOSAL_PATH))).toBe(
      HISTORICAL_PROPOSAL_SHA256,
    );

    const revisions = proposalRevisionCommits();
    if (revisions.length === 0) {
      expect(git("rev-parse", "HEAD")).toBe(HISTORICAL_PROPOSAL_CHECKPOINT);
      expect(worktreePaths()).toEqual([...TASK2_PATHS].sort());
      return;
    }
    expect(revisions).toHaveLength(1);
    expect(git("rev-parse", `${revisions[0]}^`)).toBe(
      HISTORICAL_PROPOSAL_CHECKPOINT,
    );
    expect(changedPaths(HISTORICAL_PROPOSAL_CHECKPOINT, revisions[0]!)).toEqual(
      [...TASK2_PATHS].sort(),
    );
    expect(commitFile(revisions[0]!, PROPOSAL_PATH)).toContain(
      PROPOSAL_REVISION_MARKER,
    );
    expect(read(PROPOSAL_PATH)).toBe(
      commitFile(revisions[0]!, PROPOSAL_PATH),
    );
    expect(sha256(commitFile(revisions[0]!, PROPOSAL_PATH))).toBe(
      REVISED_PROPOSAL_SHA256,
    );
  });

  test("locks the exact nine-path intent separately from the thirteen-path closure", () => {
    expect(exactBlock(proposal, "EX3-NINE-PATHS").split("\n")).toEqual(
      EX3_NINE_PATH_CORRECTION,
    );
    expect(exactBlock(proposal, "FINAL-THIRTEEN-PATHS").split("\n")).toEqual(
      FINAL_CLOSURE_PATHS,
    );
    expect(EX3_NINE_PATH_CORRECTION).toHaveLength(9);
    expect(FINAL_CLOSURE_PATHS).toHaveLength(13);
  });

  test("classifies complete review, baseline, policy, parent, and authority mutations semantically", () => {
    for (const [mutation, failure] of [
      [
        proposal.replace(
        "Canonical Mutation Authority: EXHAUSTED BY EX2 CLOSURE",
          "Canonical Mutation Authority: CAN MODIFY ARCHITECTURE",
        ),
        "canonical-boundary",
      ],
      [
        proposal.replace(
          `Corrected Canonical SHA-256: ${CANONICAL_SHA256}`,
          `Corrected Canonical SHA-256: ${"0".repeat(64)}`,
        ),
        "canonical-boundary",
      ],
      [
        proposal.replace(
          `Source Commit: \`${TASK2_PARENT}\``,
          `Source Commit: \`${"1".repeat(40)}\``,
        ),
        "review-source",
      ],
      [
        proposal.replace(
          "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
          "Source Git Blob: inferred-from-current-text",
        ),
        "review-source",
      ],
      [
        proposal.replace(
          "Source SHA-256: 79e76d5a04347fed63aa0e3fea5fca9d99f1690133c9b00008eca7a814a923e7",
          `Source SHA-256: ${"2".repeat(64)}`,
        ),
        "review-source",
      ],
      [
        proposal.replace(
          "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
          "Source Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330\n\nSource Git Blob: f8fbacc7b2b887884e268277dd2ed1ebf329d330",
        ),
        "review-source",
      ],
      [
        proposal.replace(
          "<!-- EX2-REVIEW-TARGET:END -->",
          "Stale sentence: the reviewed proposal has not been applied.\n<!-- EX2-REVIEW-TARGET:END -->",
        ),
        "review-target",
      ],
      [
        proposal.replace(
          "<!-- EX2-REVIEW-TARGET:END -->",
          `<!-- EX2-REVIEW-TARGET:END -->\n<!-- EX2-REVIEW-TARGET:BEGIN -->\n${exactBlock(proposal, "EX2-REVIEW-TARGET")}\n<!-- EX2-REVIEW-TARGET:END -->`,
        ),
        "review-target",
      ],
      [
        proposal.replace(
          "- EX2 closure commit: `284c2510cd1e6551b1ea99ff17ef0be0eb231473`.",
          `- EX2 closure commit: \`${"3".repeat(40)}\`.`,
        ),
        "preservation-atomicity",
      ],
      [
        proposal.replace(
          "Deletion Target: ABSENCE; RETROACTIVE RATIFICATION IS FORBIDDEN",
          "Deletion Target: RETAIN AND RATIFY",
        ),
        "policy-deletion",
      ],
      [
        proposal.replace(
          "remove the complete exact section atomically",
          "remove part of the section",
        ),
        "policy-deletion",
      ],
      [
        proposal.replace(
          "or converting the block into an authorized/ratified section fails.",
          "or converting the block into a ratified section succeeds.",
        ),
        "policy-deletion",
      ],
      [
        proposal.replace(
          "<!-- FREEZEPOLICY-DELETION-SOURCE:END -->",
          `<!-- FREEZEPOLICY-DELETION-SOURCE:END -->\n<!-- FREEZEPOLICY-DELETION-SOURCE:BEGIN -->\n${exactBlock(proposal, "FREEZEPOLICY-DELETION-SOURCE")}\n<!-- FREEZEPOLICY-DELETION-SOURCE:END -->`,
        ),
        "policy-deletion",
      ],
      [
        proposal.replace(
          `Expected Parent Constant: ${EX2_CLOSURE_PARENT}`,
          `Expected Parent Constant: ${"6".repeat(40)}`,
        ),
        "parent-binding",
      ],
      [
        proposal.replace(
          "Implementation Authority: NONE",
          "Implementation Authority: GRANTED",
        ),
        "authority-boundary",
      ],
      [
        proposal.replace(
          "`Growth Path AI (CBP4)` remains the exact and only Dashboard Allowed Next Step",
          "M7 becomes the Dashboard Allowed Next Step",
        ),
        "authority-boundary",
      ],
      [
        proposal.replace(
          "does not change any current target, fact, authority, or lifecycle state",
          "may apply any current correction target immediately",
        ),
        "authority-boundary",
      ],
      [
        proposal.replace(
          "abort without writing any path",
          "continue with partial writes",
        ),
        "preservation-atomicity",
      ],
    ] as const) {
      expectSemanticFailure(mutation, failure);
    }
  });

  test("classifies exact CHANGELOG inside, outside, duplicate, and boundary-LF mutations", () => {
    for (const mutation of [
      proposal.replace(
        EXACT_EX4_CHANGELOG_ENTRY,
        `${EXACT_EX4_CHANGELOG_ENTRY}\nUnauthorized extra text inside the entry.`,
      ),
      proposal.replace(
        "<!-- EX4-CHANGELOG-ENTRY:END -->",
        "<!-- EX4-CHANGELOG-ENTRY:END -->\nUnauthorized extra text outside the entry.",
      ),
      proposal.replace(
        "<!-- EX4-CHANGELOG-ENTRY:END -->",
        `<!-- EX4-CHANGELOG-ENTRY:END -->\n\n${EXACT_EX4_CHANGELOG_ENTRY}`,
      ),
      proposal.replace(
        "Allowed Next Step.\n\n\n<!-- EX2-CHANGELOG-ENTRY:END -->",
        "Allowed Next Step.\n\n<!-- EX2-CHANGELOG-ENTRY:END -->",
      ),
      proposal.replace(
        "Entry Deletion Range End-Exclusive Offset: 1109",
        "Entry Deletion Range End-Exclusive Offset: 1108",
      ),
      proposal.replace(
        "## Conceptual System Architecture v1.0 - Lifecycle Consistency Correction Freeze",
        "## Wrong Lifecycle Correction Heading",
      ),
    ]) {
      expectSemanticFailure(mutation, "changelog-isolation");
    }
  });

  test("classifies extra, omitted, reordered, responsibility, and nine/thirteen-mixed registries", () => {
    const nine = EX3_NINE_PATH_CORRECTION.join("\n");
    for (const mutation of [
      proposal.replace(nine, `${nine}\ndocs/unauthorized.md`),
      proposal.replace(nine, EX3_NINE_PATH_CORRECTION.slice(1).join("\n")),
      proposal.replace(nine, [...EX3_NINE_PATH_CORRECTION].reverse().join("\n")),
      proposal.replace(nine, FINAL_CLOSURE_PATHS.join("\n")),
    ]) {
      expectSemanticFailure(mutation, "nine-paths");
    }
    expectSemanticFailure(
      proposal.replace(
        "1. Replace the EX2 LifecycleCorrectionReview whole document exactly",
        "1. Retain the stale EX2 LifecycleCorrectionReview",
      ),
      "nine-responsibilities",
    );
    expectSemanticFailure(
      proposal.replace(
        "The nine-path correction intent is not the thirteen-path final closure diff",
        "The nine-path correction intent equals the thirteen-path final closure diff",
      ),
      "thirteen-boundary",
    );
  });

  test("rejects any proposal attempt to apply a current correction target", () => {
    expect(proposal).toContain(
      "does not change any current target, fact, authority, or lifecycle state",
    );
    expect(
      worktreePaths().filter(
        (path) => !(TASK2_PATHS as readonly string[]).includes(path),
      ),
    ).toEqual([]);
    for (const path of EX3_NINE_PATH_CORRECTION) {
      if (path === EX4_TEST || !existsSync(path)) continue;
      expect(read(path)).toBe(commitFile(TASK2_PARENT, path));
    }
  });
});
