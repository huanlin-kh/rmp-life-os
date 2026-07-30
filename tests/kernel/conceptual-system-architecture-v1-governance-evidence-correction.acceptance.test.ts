import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { describe, expect, test } from "vitest";

const EX2_CLOSURE = "284c2510cd1e6551b1ea99ff17ef0be0eb231473";
const AUTHORIZATION_COMMIT =
  "5bfc4e2d3138a0274056ed935bdfbc66f8e49bed";
const AUTHORIZATION_V1_CHECKPOINT =
  "097851150137effdb1a1f777987cf98401cbf593";
const AUTHORIZATION_V2_CHECKPOINT =
  "3547d65c7bfc951d6b4535ec6c2abdbdbf34cfd1";
const AUTHORIZATION_V3_CHECKPOINT =
  "1c1fc4aa49fa806e59219cd04815a201bdbaea73";
const AUTHORIZATION_V4_CHECKPOINT =
  "65e8c8830e4fecc4b4fd76afa28f585827b97551";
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
const EX4_EXCEPTION_PATH =
  "docs/Exceptions/CSA-V1-EX4-EX3-Authorization-Chain-Remediation.md";
const EX4_HEADING = "## CSA-V1-EX4 — EX3 Authorization Chain Remediation";
const EX4_INITIAL_CHECKPOINT =
  "b8318acd47bf11cca7c2576c008f883063baa8ee";
const EX4_CORRECTION_MARKER =
  "Authorization Provenance Correction: CONFIRMED BEFORE CORRECTION";
const EX4_PROVENANCE_CORRECTION_CHECKPOINT =
  "e14d911a90719bc73c3e7244c75d89779adaf2af";
const EX4_REVIEW_GAP_MARKER =
  "Authorization Review Gap Closure: CONFIRMED BEFORE CORRECTION";
const EX4_CURRENT_AUTHORITY_CHECKPOINT =
  "93c106f92b81ec4fb9b98e65e92e362ba3ec70f6";
const EX3_FREEZE_RECORD =
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionFreezeRecord.md";
const AUTHORIZATION_BASELINE_PATH = "docs/CSA-V1-EX3-AuthorizationBaseline.md";
const AUTHORIZATION_BASELINE_V2_PATH =
  "docs/CSA-V1-EX3-AuthorizationBaselineV2.md";
const AUTHORIZATION_BASELINE_V3_PATH =
  "docs/CSA-V1-EX3-AuthorizationBaselineV3.md";
const AUTHORIZATION_BASELINE_V4_PATH =
  "docs/CSA-V1-EX3-AuthorizationBaselineV4.md";
const REVIEW_BASELINE_PATH =
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceReviewBaseline.md";
const PROPOSAL_PATH =
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionProposal.md";
const REVIEW_PATH =
  "docs/ConceptualSystemArchitectureV1GovernanceEvidenceCorrectionReview.md";
const EX2_LIFECYCLE_TEST_PATH =
  "tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts";
const HEADING = "## CSA-V1-EX3 Refreeze Governance Evidence Correction";
const UNAUTHORIZED_EX2_HEADING =
  "## Conceptual System Architecture v1.0 Lifecycle Consistency Correction Frozen";
const OPERATIVE_EX4_FINAL_QUESTION =
  "是否确认应用 CSA-V1-EX4 已独立评审的 EX3 授权链修复与九路径治理证据纠正，并一次性原子关闭和重新冻结 CSA-V1-EX3 / CSA-V1-EX4？";
const UNUSED_EX3_ONLY_DRAFT_QUESTION =
  "是否确认应用 CSA-V1-EX3 已评审的重新冻结治理证据纠正，并将纠正后的治理证据重新冻结？";

const FOUR_DEFECTS = [
  `1. The EX2 Review contains post-closure contradictions: confirmed metadata coexists with pending, future, and not-applied prose.`,
  `2. EX2 closure added the unpreauthorized second FreezePolicy section \`${UNAUTHORIZED_EX2_HEADING}\`; it must be removed, not retroactively ratified.`,
  `3. The EX2 lifecycle regression does not require closure commit \`${EX2_CLOSURE}\` to have exact parent \`${REQUIRED_EX2_PARENT}\`.`,
  `4. The EX2 CHANGELOG regression does not isolate the exact lifecycle-correction entry and prove that removing only that entry leaves its parent byte-for-byte unchanged.`,
] as const;

const AUTHORIZED_SCOPE = [
  `\`${PLAN_PATH}\` — EX3 execution plan; finalized and pinned by the authorization-baseline fix, then immutable.`,
  `\`${EXCEPTION_PATH}\` — narrow EX3 authorization and, only in the confirmed atomic correction, transition from \`APPROVED\` to \`APPROVED AND CLOSED\`.`,
  `\`${AUTHORIZATION_BASELINE_PATH}\` — immutable external checkpoint for the complete Task 1 authorization files and compatibility-test blob; first-added only in the exact four-path authorization-baseline fix commit.`,
  `\`${AUTHORIZATION_BASELINE_V2_PATH}\` — immutable superseding checkpoint that corrects only stale preconfirmation exclusivity wording without adding authority beyond the already planned ReviewBaseline stage.`,
  `\`${AUTHORIZATION_BASELINE_V3_PATH}\` — immutable historical checkpoint for the V3 correction; it is not current authority.`,
  `\`${AUTHORIZATION_BASELINE_V4_PATH}\` — sole FINAL CURRENT immutable preconfirmation authorization checkpoint.`,
  `\`${PROPOSAL_PATH}\` — exact non-authoritative correction proposal before final confirmation; immutable in the confirmed atomic correction.`,
  `\`${REVIEW_PATH}\` — independent EX3 review before final confirmation, then confirmation metadata only in the confirmed atomic correction.`,
  `\`${REVIEW_BASELINE_PATH}\` — immutable external checkpoint first-added after independent review and spec/quality approval, before the user question; it is the hard closure-parent authority.`,
  `\`${EX3_FREEZE_RECORD}\` — new EX3 freeze evidence only after final confirmation and only in the confirmed atomic correction.`,
  `\`${EX3_TEST_PATH}\` — dedicated EX3 lifecycle protection; proposal/review protection before confirmation and exact closure protection in the confirmed atomic correction.`,
  "`docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md` — replace only the exact stale post-closure EX2 Review prose after final confirmation.",
  "`tests/kernel/conceptual-system-architecture-v1-lifecycle-correction.acceptance.test.ts` — in Task 1 and V2 recognize only the exact pre-registered EX3 FreezePolicy/Roadmap bodies without weakening any EX2 invariant; after final confirmation add only exact EX2 closure-parent binding and exact CHANGELOG-entry isolation.",
  `\`docs/FreezePolicy.md\` — pre-register and later update only this \`${HEADING}\` section; after final confirmation remove the exact complete \`${UNAUTHORIZED_EX2_HEADING}\` section; no second EX3 frozen section.`,
  `\`docs/RMP-Roadmap.md\` — pre-register and later update only this \`${HEADING}\` section; byte-zero remains immutable.`,
  "`docs/CHANGELOG.md` — add one exact EX3 governance-evidence correction freeze entry only in the confirmed atomic correction.",
] as const;

const INITIAL_AUTHORIZATION_PATHS = [
  EXCEPTION_PATH,
  "docs/FreezePolicy.md",
  "docs/RMP-Roadmap.md",
  PLAN_PATH,
  EX3_TEST_PATH,
  EX2_LIFECYCLE_TEST_PATH,
] as const;

const AUTHORIZATION_FIX_PATHS = [
  AUTHORIZATION_BASELINE_PATH,
  EXCEPTION_PATH,
  PLAN_PATH,
  EX3_TEST_PATH,
] as const;

const AUTHORIZATION_V2_FIX_PATHS = [
  AUTHORIZATION_BASELINE_V2_PATH,
  EXCEPTION_PATH,
  PLAN_PATH,
  EX3_TEST_PATH,
  "docs/FreezePolicy.md",
  "docs/RMP-Roadmap.md",
  EX2_LIFECYCLE_TEST_PATH,
] as const;

const AUTHORIZATION_V3_FIX_PATHS = [
  AUTHORIZATION_BASELINE_V3_PATH,
  EXCEPTION_PATH,
  PLAN_PATH,
  EX3_TEST_PATH,
  "docs/FreezePolicy.md",
  "docs/RMP-Roadmap.md",
  EX2_LIFECYCLE_TEST_PATH,
] as const;

const AUTHORIZATION_V4_FIX_PATHS = [
  AUTHORIZATION_BASELINE_V4_PATH,
  EXCEPTION_PATH,
  PLAN_PATH,
  EX3_TEST_PATH,
  "docs/FreezePolicy.md",
  "docs/RMP-Roadmap.md",
  EX2_LIFECYCLE_TEST_PATH,
] as const;

const REVIEW_CHECKPOINT_PATHS = [REVIEW_BASELINE_PATH, EX3_TEST_PATH] as const;

const REQUIRED_PRECONFIRMATION_PROTECTION = [
  `docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md@${EX2_CLOSURE}`,
  `docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md@${EX2_CLOSURE}`,
  `docs/ConceptualSystemArchitectureV1FreezeRecord.md@${EX2_CLOSURE}`,
  `docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md@${EX2_CLOSURE}`,
  `docs/MilestoneDashboard.md@${EX2_CLOSURE}`,
  `${EX2_LIFECYCLE_TEST_PATH}@AuthorizationBaselineV4`,
] as const;

const EXACT_PRECONFIRMATION_STAGES = [
  "non-authoritative proposal",
  "independent EX3 review",
  "mechanical ReviewBaseline checkpoint",
] as const;

const EXACT_PRECONFIRMATION_WORDING =
  "Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation.";
const FINAL_V4_BLOB_WORDING =
  "The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority.";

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

function finalEx3ExceptionSemanticFailures(source: string): string[] {
  const failures: string[] = [];
  const authorization = section(source, "## 1. Authorization Boundary");
  const defects = section(source, "## 3. Historical Preclosure Four Defects");
  const closure = section(source, "## 9. Confirmed Closure Evidence");
  if (metadata(source, "Final Confirmation Question") !== OPERATIVE_EX4_FINAL_QUESTION)
    failures.push("operative-question-metadata");
  if (!authorization.includes("historical EX3-only draft question"))
    failures.push("draft-question-history");
  if (!authorization.includes("was superseded and was never asked"))
    failures.push("draft-question-unused");
  if (!authorization.includes(UNUSED_EX3_ONLY_DRAFT_QUESTION))
    failures.push("draft-question-preservation");
  if (authorization.includes("The later confirmation question is exact:"))
    failures.push("draft-question-current");
  for (const historicalFinding of [
    "contained post-closure contradictions",
    "had added the unpreauthorized second FreezePolicy section",
    "did not require closure commit",
    "did not isolate the exact lifecycle-correction entry",
  ]) {
    if (!defects.includes(historicalFinding))
      failures.push(`historical-defect:${historicalFinding}`);
  }
  if (!defects.includes("All four historical preclosure defects are closed"))
    failures.push("defects-current-closure");
  if (defects.includes("The EX2 Review contains post-closure contradictions"))
    failures.push("defects-current-tense");
  if (!closure.includes(`The operative final question recorded in the document metadata — \`${OPERATIVE_EX4_FINAL_QUESTION}\` — received the exact response \`确认\`.`))
    failures.push("operative-question-reference");
  if (closure.includes("The exact final question above"))
    failures.push("ambiguous-question-reference");
  if (unqualifiedCurrentDefectLines(source).length > 0)
    failures.push("unqualified-current-defects");
  return failures;
}

function unqualifiedCurrentDefectLines(source: string): string[] {
  const currentDefect =
    /(The EX2 Review contains post-closure contradictions|EX2 closure added the unpreauthorized|must eventually be removed|lifecycle regression does not require closure commit|CHANGELOG regression does not isolate the exact)/i;
  return source.split("\n").filter((line) => currentDefect.test(line));
}

const POLICY_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

\`CSA-V1-EX3\` is a governance-evidence-only correction. The user's authorization to create and execute EX3 is not the later User Governance Evidence Freeze Confirmation. Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation.

Frozen facts remain: EX2 closure \`${EX2_CLOSURE}\`; required EX2 closure parent \`${REQUIRED_EX2_PARENT}\`; corrected canonical SHA-256 \`${CANONICAL_SHA256}\`; original canonical freeze commit \`${ORIGINAL_CANONICAL_FREEZE}\`. The canonical architecture path is forbidden and remains byte-for-byte and blob-identical to EX2 closure.

The exact four defects are: stale contradictory post-closure EX2 Review prose; the unpreauthorized second \`${UNAUTHORIZED_EX2_HEADING}\` section; missing exact EX2 closure-parent binding; and missing exact CHANGELOG-entry isolation. The unpreauthorized section must remain unchanged before confirmation and be removed, not ratified, after confirmation.

Before final confirmation, the canonical architecture, existing EX2 Review, original and EX2 correction Freeze Records, Dashboard, and unpreauthorized FreezePolicy section remain at their \`${EX2_CLOSURE}\` blobs. The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority. After confirmation, exactly the nine Task 5 paths authorized by the exception change in one atomic commit, all nine changes occur together, and \`Status: APPROVED\` transitions atomically to \`Status: APPROVED AND CLOSED\`. The canonical path is never authorized.

This is the only EX3 FreezePolicy section. It is pre-registered now and may only be updated in place after confirmation; no second EX3 frozen section may be added. Dashboard and MDS remain authoritative, the Roadmap byte-zero marker remains immutable, \`Growth Path AI (CBP4)\` remains the only Allowed Next Step, and no Product, Theory, Runtime, Kernel, Technical Architecture, source, dependency, schema, API, UI, Prompt, persistence, deployment, M1–M6 Frozen module, M7, CBP4 implementation, or other implementation authority is granted.`;

const ROADMAP_BODY = `Status: APPROVED

Architecture Exception: PASS

Implementation Authority: NONE

User Governance Evidence Freeze Confirmation: PENDING

\`CSA-V1-EX3\` corrects governance evidence only. The user's authorization to create and execute EX3 is not the later User Governance Evidence Freeze Confirmation. Before final confirmation, EX3 permits exactly these three stages in order: the non-authoritative proposal, the independent EX3 review, then the mechanical ReviewBaseline checkpoint; the dedicated EX3 test may change only to lock those three stages. No canonical or governance correction may be applied before final confirmation.

Frozen facts remain: EX2 closure \`${EX2_CLOSURE}\`; required EX2 closure parent \`${REQUIRED_EX2_PARENT}\`; corrected canonical SHA-256 \`${CANONICAL_SHA256}\`; original canonical freeze commit \`${ORIGINAL_CANONICAL_FREEZE}\`. The exact four defects are stale contradictory post-closure EX2 Review prose, the unpreauthorized second FreezePolicy section, missing exact EX2 closure-parent binding, and missing exact CHANGELOG-entry isolation.

Before final confirmation, the canonical architecture, existing EX2 Review, original and EX2 correction Freeze Records, Dashboard, and unpreauthorized FreezePolicy section remain at their \`${EX2_CLOSURE}\` blobs. The existing EX2 lifecycle test is pinned exactly by immutable AuthorizationBaselineV4; the V1, V2, and V3 checkpoints and compatibility blobs are historical evidence only and are not current authority. After confirmation, exactly the nine Task 5 paths authorized by \`${EXCEPTION_PATH}\` change in one atomic commit, all nine changes occur together, and \`Status: APPROVED\` transitions atomically to \`Status: APPROVED AND CLOSED\`. The canonical path is never authorized.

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

function rawSection(source: string, heading: string): string {
  const start = source.indexOf(`${heading}\n`);
  if (start < 0) return "";
  const next = source.indexOf("\n## ", start + heading.length + 1);
  return source.slice(start, next < 0 ? source.length : next);
}

function removeSection(source: string, heading: string): string {
  const start = source.indexOf(`\n${heading}\n`);
  if (start < 0) return source;
  const next = source.indexOf("\n## ", start + heading.length + 2);
  return next < 0 ? source.slice(0, start) : source.slice(0, start) + source.slice(next);
}

type HistoryCommit = { sha: string; parent?: string; addedPaths: readonly string[] };

function resolveUniqueFirstAdd(
  history: readonly HistoryCommit[],
  head: string,
  path: string,
): string {
  const firstAdds = history.filter((entry) => entry.addedPaths.includes(path));
  if (firstAdds.length !== 1) {
    throw new Error(`expected exactly one first-add commit for ${path}`);
  }
  const bySha = new Map(history.map((entry) => [entry.sha, entry]));
  let cursor: string | undefined = head;
  while (cursor) {
    if (cursor === firstAdds[0]!.sha) return cursor;
    cursor = bySha.get(cursor)?.parent;
  }
  throw new Error(`${path} first-add commit is not an ancestor of HEAD`);
}

function firstAddCommits(path: string): string[] {
  return execFileSync(
    "git",
    ["log", "--diff-filter=A", "--format=%H", "--", path],
    { encoding: "utf8" },
  )
    .trim()
    .split("\n")
    .filter(Boolean);
}

function parentOf(commit: string): string {
  return execFileSync("git", ["rev-parse", `${commit}^`], {
    encoding: "utf8",
  }).trim();
}

function changedPaths(parent: string, commit: string): string[] {
  return execFileSync(
    "git",
    ["diff-tree", "--no-commit-id", "--name-only", "-r", parent, commit],
    { encoding: "utf8" },
  )
    .trim()
    .split("\n")
    .filter(Boolean)
    .sort();
}

function authorizationRecordMatches(
  record: string,
  exception: string,
  plan: string,
): boolean {
  return (
    metadata(record, "Status") === "CHECKPOINTED" &&
    metadata(record, "Architecture Exception") === "PASS" &&
    metadata(record, "Implementation Authority") === "NONE" &&
    metadata(record, "Initial Authorization Commit") === AUTHORIZATION_COMMIT &&
    metadata(record, "Initial Authorization Parent") === EX2_CLOSURE &&
    metadata(record, "EX3 Exception SHA-256") === sha256(exception) &&
    metadata(record, "EX3 Plan SHA-256") === sha256(plan) &&
    metadata(record, "EX2 Lifecycle Test Blob") ===
      blob(AUTHORIZATION_COMMIT, EX2_LIFECYCLE_TEST_PATH) &&
    section(record, "## Exact Initial Authorization Paths") ===
      ["```text", ...INITIAL_AUTHORIZATION_PATHS, "```"].join("\n")
  );
}

function authorizationV2RecordMatches(
  record: string,
  exception: string,
  plan: string,
  policy: string,
  roadmap: string,
  v2Ex2LifecycleTestBlob: string,
): boolean {
  const policyBody = section(policy, HEADING);
  const roadmapBody = section(roadmap, HEADING);
  return (
    metadata(record, "Status") === "CHECKPOINTED" &&
    metadata(record, "Architecture Exception") === "PASS" &&
    metadata(record, "Implementation Authority") === "NONE" &&
    metadata(record, "Supersedes Authorization Commit") ===
      AUTHORIZATION_V1_CHECKPOINT &&
    metadata(record, "Original AuthorizationBaseline SHA-256") ===
      "1be6887855161f16e26b1b61a8a6cd1612bacf2f2045a506b16030cbb3bb6c38" &&
    metadata(record, "Original AuthorizationBaseline Blob") ===
      "ddd70cc5d997cae8ea442dd0888a22f8387aae61" &&
    metadata(record, "Revised EX3 Exception SHA-256") === sha256(exception) &&
    metadata(record, "Revised EX3 Plan SHA-256") === sha256(plan) &&
    metadata(record, "FreezePolicy EX3 Section SHA-256") ===
      sha256(rawSection(policy, HEADING)) &&
    metadata(record, "FreezePolicy EX3 Body SHA-256") === sha256(policyBody) &&
    metadata(record, "Roadmap EX3 Section SHA-256") ===
      sha256(rawSection(roadmap, HEADING)) &&
    metadata(record, "Roadmap EX3 Body SHA-256") === sha256(roadmapBody) &&
    metadata(record, "Historical Task 1 EX2 Lifecycle Test Blob") ===
      blob(AUTHORIZATION_COMMIT, EX2_LIFECYCLE_TEST_PATH) &&
    metadata(record, "V2 EX2 Lifecycle Test Blob") === v2Ex2LifecycleTestBlob &&
    section(record, "## Exact V2 Checkpoint Paths") ===
      ["```text", ...AUTHORIZATION_V2_FIX_PATHS, "```"].join("\n") &&
    metadata(record, "Supersession Scope") ===
      "STALE PRECONFIRMATION EXCLUSIVITY WORDING ONLY; NO NEW AUTHORITY BEYOND THE ALREADY PLANNED REVIEWBASELINE STAGE"
  );
}

function authorizationV3RecordMatches(
  record: string,
  exception: string,
  plan: string,
  policy: string,
  roadmap: string,
  ex2LifecycleTest: string,
  ex2LifecycleTestBlob: string,
): boolean {
  return (
    metadata(record, "Status") === "CHECKPOINTED" &&
    metadata(record, "Architecture Exception") === "PASS" &&
    metadata(record, "Implementation Authority") === "NONE" &&
    metadata(record, "Parent Authorization Commit") ===
      AUTHORIZATION_V2_CHECKPOINT &&
    metadata(record, "AuthorizationBaseline V1 SHA-256") ===
      "1be6887855161f16e26b1b61a8a6cd1612bacf2f2045a506b16030cbb3bb6c38" &&
    metadata(record, "AuthorizationBaseline V2 SHA-256") ===
      "b471209483e919e919a663ed1f13b7b4887bcfb430e3c13a23fb379828719eae" &&
    metadata(record, "Historical Task 1 EX2 Lifecycle Test Blob") ===
      "d46faa6c7b0f073779e788dc850a4afc4bf5f60f" &&
    metadata(record, "Historical V2 EX2 Lifecycle Test Blob") ===
      "7df3867c7f693d3651fc6700b8e557ce75e0f0c0" &&
    metadata(record, "Final EX3 Exception SHA-256") === sha256(exception) &&
    metadata(record, "Final EX3 Plan SHA-256") === sha256(plan) &&
    metadata(record, "Final FreezePolicy EX3 Section SHA-256") ===
      sha256(rawSection(policy, HEADING)) &&
    metadata(record, "Final FreezePolicy EX3 Body SHA-256") ===
      sha256(section(policy, HEADING)) &&
    metadata(record, "Final Roadmap EX3 Section SHA-256") ===
      sha256(rawSection(roadmap, HEADING)) &&
    metadata(record, "Final Roadmap EX3 Body SHA-256") ===
      sha256(section(roadmap, HEADING)) &&
    metadata(record, "Final V3 EX2 Lifecycle Test Blob") ===
      ex2LifecycleTestBlob &&
    metadata(record, "Final V3 EX2 Lifecycle Test SHA-256") ===
      sha256(ex2LifecycleTest) &&
    section(record, "## Exact V3 Checkpoint Paths") ===
      ["```text", ...AUTHORIZATION_V3_FIX_PATHS, "```"].join("\n")
  );
}

function authorizationV4RecordMatches(
  record: string,
  exception: string,
  plan: string,
  policy: string,
  roadmap: string,
  ex2LifecycleTest: string,
  ex2LifecycleTestBlob: string,
): boolean {
  return (
    metadata(record, "Status") === "CHECKPOINTED" &&
    metadata(record, "Architecture Exception") === "PASS" &&
    metadata(record, "Implementation Authority") === "NONE" &&
    metadata(record, "Parent Authorization Commit") ===
      AUTHORIZATION_V3_CHECKPOINT &&
    metadata(record, "Historical AuthorizationBaseline V1 SHA-256") ===
      "1be6887855161f16e26b1b61a8a6cd1612bacf2f2045a506b16030cbb3bb6c38" &&
    metadata(record, "Historical AuthorizationBaseline V1 Blob") ===
      "ddd70cc5d997cae8ea442dd0888a22f8387aae61" &&
    metadata(record, "Historical AuthorizationBaseline V2 SHA-256") ===
      "b471209483e919e919a663ed1f13b7b4887bcfb430e3c13a23fb379828719eae" &&
    metadata(record, "Historical AuthorizationBaseline V2 Blob") ===
      "c2ea36e88d0c75b932f2a2eb6d3ced33d732a9f6" &&
    metadata(record, "Historical AuthorizationBaseline V3 SHA-256") ===
      "9935c12126ec56bd9006a1d74ee4e2148104248c5816eaffd6aafca51b9505c6" &&
    metadata(record, "Historical AuthorizationBaseline V3 Blob") ===
      "35b4f4600c67c18c39a8f630c5b5b3adabbc0ad8" &&
    metadata(record, "Final EX3 Exception SHA-256") === sha256(exception) &&
    metadata(record, "Final EX3 Plan SHA-256") === sha256(plan) &&
    metadata(record, "Final FreezePolicy EX3 Section SHA-256") ===
      sha256(rawSection(policy, HEADING)) &&
    metadata(record, "Final FreezePolicy EX3 Body SHA-256") ===
      sha256(section(policy, HEADING)) &&
    metadata(record, "Final Roadmap EX3 Section SHA-256") ===
      sha256(rawSection(roadmap, HEADING)) &&
    metadata(record, "Final Roadmap EX3 Body SHA-256") ===
      sha256(section(roadmap, HEADING)) &&
    metadata(record, "Final V4 EX2 Lifecycle Test Blob") ===
      ex2LifecycleTestBlob &&
    metadata(record, "Final V4 EX2 Lifecycle Test SHA-256") ===
      sha256(ex2LifecycleTest) &&
    section(record, "## Exact V4 Checkpoint Paths") ===
      ["```text", ...AUTHORIZATION_V4_FIX_PATHS, "```"].join("\n")
  );
}

function fullApprovedCheckpointMatches(
  currentException: string,
  currentPlan: string,
  currentRecord: string,
  checkpointException: string,
  checkpointPlan: string,
  checkpointRecord: string,
): boolean {
  return (
    currentException === checkpointException &&
    currentPlan === checkpointPlan &&
    currentRecord === checkpointRecord
  );
}

function oldSelfDeclaredParentMatches(
  actualParent: string,
  freezeRecord: string,
): boolean {
  return actualParent === metadata(freezeRecord, "Final EX3 Review Baseline");
}

function externalReviewCheckpointParentMatches(
  actualParent: string,
  reviewCheckpoint: string,
): boolean {
  return actualParent === reviewCheckpoint;
}

function oldSelectedAuthorizationMatches(source: string): boolean {
  return (
    metadata(source, "Status") === "APPROVED" &&
    metadata(source, "Architecture Exception") === "PASS" &&
    metadata(source, "Implementation Authority") === "NONE" &&
    section(source, "## 4. Exact Ordered Path Authorization") !== ""
  );
}

function exactProtectedBaselineSetMatches(entries: readonly string[]): boolean {
  return (
    JSON.stringify([...entries].sort()) ===
    JSON.stringify([...REQUIRED_PRECONFIRMATION_PROTECTION].sort())
  );
}

function exactPreconfirmationStagesMatch(stages: readonly string[]): boolean {
  return JSON.stringify(stages) === JSON.stringify(EXACT_PRECONFIRMATION_STAGES);
}

function hasSupersededCurrentAuthority(source: string): boolean {
  return [
    /AuthorizationBaselineV[123] is (?:the )?(?:sole )?(?:FINAL|final)(?: current| CURRENT)? (?:preconfirmation )?(?:authorization baseline|authorization checkpoint|current authority)/,
    /pinned exactly by immutable AuthorizationBaselineV[123]/,
    /(?:complete )?current (?:exception|authority)[^\n]*(?:match|equal)[^\n]*(?:V[123]|checkpoint)/i,
  ].some((pattern) => pattern.test(source));
}

describe("CSA-V1-EX3 refreeze governance-evidence authorization", () => {
  const exception = commitFile(AUTHORIZATION_V4_CHECKPOINT, EXCEPTION_PATH);
  const plan = commitFile(AUTHORIZATION_V4_CHECKPOINT, PLAN_PATH);
  const policy = commitFile(AUTHORIZATION_V4_CHECKPOINT, "docs/FreezePolicy.md");
  const roadmap = commitFile(AUTHORIZATION_V4_CHECKPOINT, "docs/RMP-Roadmap.md");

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

  test("resolves the unique initial authorization commit and exact parent and paths", () => {
    const commits = firstAddCommits(EXCEPTION_PATH);
    expect(commits).toEqual([AUTHORIZATION_COMMIT]);
    expect(parentOf(AUTHORIZATION_COMMIT)).toBe(EX2_CLOSURE);
    expect(changedPaths(EX2_CLOSURE, AUTHORIZATION_COMMIT)).toEqual(
      [...INITIAL_AUTHORIZATION_PATHS].sort(),
    );
    expect(() =>
      execFileSync("git", [
        "merge-base",
        "--is-ancestor",
        AUTHORIZATION_COMMIT,
        "HEAD",
      ]),
    ).not.toThrow();
  });

  test("pins complete approved authorization files to an external checkpoint", () => {
    const checkpointCommits = firstAddCommits(AUTHORIZATION_BASELINE_PATH);
    if (checkpointCommits.length === 0) {
      expect(existsSync(AUTHORIZATION_BASELINE_PATH)).toBe(true);
      const record = read(AUTHORIZATION_BASELINE_PATH);
      expect(authorizationRecordMatches(record, exception, plan)).toBe(true);
      return;
    }

    expect(checkpointCommits).toHaveLength(1);
    const checkpoint = checkpointCommits[0]!;
    expect(parentOf(checkpoint)).toBe(AUTHORIZATION_COMMIT);
    expect(changedPaths(AUTHORIZATION_COMMIT, checkpoint)).toEqual(
      [...AUTHORIZATION_FIX_PATHS].sort(),
    );
    const checkpointException = commitFile(checkpoint, EXCEPTION_PATH);
    const checkpointPlan = commitFile(checkpoint, PLAN_PATH);
    const checkpointRecord = commitFile(checkpoint, AUTHORIZATION_BASELINE_PATH);
    expect(
      authorizationRecordMatches(
        checkpointRecord,
        checkpointException,
        checkpointPlan,
      ),
    ).toBe(true);
    expect(blob("HEAD", AUTHORIZATION_BASELINE_PATH)).toBe(
      blob(checkpoint, AUTHORIZATION_BASELINE_PATH),
    );
    expect(read(AUTHORIZATION_BASELINE_PATH)).toBe(checkpointRecord);
  });

  test("pins the corrected three-stage wording to immutable AuthorizationBaselineV2", () => {
    const checkpointCommits = firstAddCommits(AUTHORIZATION_BASELINE_V2_PATH);
    if (checkpointCommits.length === 0) {
      expect(existsSync(AUTHORIZATION_BASELINE_V2_PATH)).toBe(true);
      expect(
        authorizationV2RecordMatches(
          read(AUTHORIZATION_BASELINE_V2_PATH),
          exception,
          plan,
          policy,
          roadmap,
          currentBlob(EX2_LIFECYCLE_TEST_PATH),
        ),
      ).toBe(true);
      return;
    }

    expect(checkpointCommits).toHaveLength(1);
    const checkpoint = checkpointCommits[0]!;
    expect(parentOf(checkpoint)).toBe(AUTHORIZATION_V1_CHECKPOINT);
    expect(changedPaths(AUTHORIZATION_V1_CHECKPOINT, checkpoint)).toEqual(
      [...AUTHORIZATION_V2_FIX_PATHS].sort(),
    );
    const checkpointException = commitFile(checkpoint, EXCEPTION_PATH);
    const checkpointPlan = commitFile(checkpoint, PLAN_PATH);
    const checkpointPolicy = commitFile(checkpoint, "docs/FreezePolicy.md");
    const checkpointRoadmap = commitFile(checkpoint, "docs/RMP-Roadmap.md");
    const checkpointRecord = commitFile(
      checkpoint,
      AUTHORIZATION_BASELINE_V2_PATH,
    );
    expect(
      authorizationV2RecordMatches(
        checkpointRecord,
        checkpointException,
        checkpointPlan,
        checkpointPolicy,
        checkpointRoadmap,
        blob(checkpoint, EX2_LIFECYCLE_TEST_PATH),
      ),
    ).toBe(true);
    expect(read(AUTHORIZATION_BASELINE_V2_PATH)).toBe(checkpointRecord);
    expect(read(AUTHORIZATION_BASELINE_PATH)).toBe(
      commitFile(AUTHORIZATION_V1_CHECKPOINT, AUTHORIZATION_BASELINE_PATH),
    );
    expect(currentBlob(AUTHORIZATION_BASELINE_PATH)).toBe(
      blob(AUTHORIZATION_V1_CHECKPOINT, AUTHORIZATION_BASELINE_PATH),
    );
  });

  test("preserves AuthorizationBaselineV3 as immutable historical evidence", () => {
    const checkpointCommits = firstAddCommits(AUTHORIZATION_BASELINE_V3_PATH);
    if (checkpointCommits.length === 0) {
      expect(existsSync(AUTHORIZATION_BASELINE_V3_PATH)).toBe(true);
      expect(
        authorizationV3RecordMatches(
          read(AUTHORIZATION_BASELINE_V3_PATH),
          exception,
          plan,
          policy,
          roadmap,
          read(EX2_LIFECYCLE_TEST_PATH),
          currentBlob(EX2_LIFECYCLE_TEST_PATH),
        ),
      ).toBe(true);
      return;
    }

    expect(checkpointCommits).toHaveLength(1);
    const checkpoint = checkpointCommits[0]!;
    expect(parentOf(checkpoint)).toBe(AUTHORIZATION_V2_CHECKPOINT);
    expect(changedPaths(AUTHORIZATION_V2_CHECKPOINT, checkpoint)).toEqual(
      [...AUTHORIZATION_V3_FIX_PATHS].sort(),
    );
    const checkpointException = commitFile(checkpoint, EXCEPTION_PATH);
    const checkpointPlan = commitFile(checkpoint, PLAN_PATH);
    const checkpointPolicy = commitFile(checkpoint, "docs/FreezePolicy.md");
    const checkpointRoadmap = commitFile(checkpoint, "docs/RMP-Roadmap.md");
    const checkpointEx2Test = commitFile(checkpoint, EX2_LIFECYCLE_TEST_PATH);
    const checkpointRecord = commitFile(
      checkpoint,
      AUTHORIZATION_BASELINE_V3_PATH,
    );
    expect(
      authorizationV3RecordMatches(
        checkpointRecord,
        checkpointException,
        checkpointPlan,
        checkpointPolicy,
        checkpointRoadmap,
        checkpointEx2Test,
        blob(checkpoint, EX2_LIFECYCLE_TEST_PATH),
      ),
    ).toBe(true);
    expect(read(AUTHORIZATION_BASELINE_PATH)).toBe(
      commitFile(AUTHORIZATION_V1_CHECKPOINT, AUTHORIZATION_BASELINE_PATH),
    );
    expect(read(AUTHORIZATION_BASELINE_V2_PATH)).toBe(
      commitFile(AUTHORIZATION_V2_CHECKPOINT, AUTHORIZATION_BASELINE_V2_PATH),
    );
    expect(read(AUTHORIZATION_BASELINE_V3_PATH)).toBe(checkpointRecord);
  });

  test("preserves AuthorizationBaselineV4 as immutable historical evidence", () => {
    const finalRule =
      "AuthorizationBaselineV4 is the sole FINAL CURRENT preconfirmation authorization baseline. Any future V5 requires fresh explicit user authorization; no V5 may be created silently.";
    expect(exception).toContain(finalRule);
    expect(plan).toContain(finalRule);
    const checkpointCommits = firstAddCommits(AUTHORIZATION_BASELINE_V4_PATH);
    if (checkpointCommits.length === 0) {
      expect(existsSync(AUTHORIZATION_BASELINE_V4_PATH)).toBe(true);
      expect(
        authorizationV4RecordMatches(
          read(AUTHORIZATION_BASELINE_V4_PATH),
          exception,
          plan,
          policy,
          roadmap,
          read(EX2_LIFECYCLE_TEST_PATH),
          currentBlob(EX2_LIFECYCLE_TEST_PATH),
        ),
      ).toBe(true);
      return;
    }

    expect(checkpointCommits).toHaveLength(1);
    const checkpoint = checkpointCommits[0]!;
    expect(parentOf(checkpoint)).toBe(AUTHORIZATION_V3_CHECKPOINT);
    expect(changedPaths(AUTHORIZATION_V3_CHECKPOINT, checkpoint)).toEqual(
      [...AUTHORIZATION_V4_FIX_PATHS].sort(),
    );
    const checkpointException = commitFile(checkpoint, EXCEPTION_PATH);
    const checkpointPlan = commitFile(checkpoint, PLAN_PATH);
    const checkpointPolicy = commitFile(checkpoint, "docs/FreezePolicy.md");
    const checkpointRoadmap = commitFile(checkpoint, "docs/RMP-Roadmap.md");
    const checkpointEx2Test = commitFile(checkpoint, EX2_LIFECYCLE_TEST_PATH);
    const checkpointRecord = commitFile(
      checkpoint,
      AUTHORIZATION_BASELINE_V4_PATH,
    );
    expect(
      authorizationV4RecordMatches(
        checkpointRecord,
        checkpointException,
        checkpointPlan,
        checkpointPolicy,
        checkpointRoadmap,
        checkpointEx2Test,
        blob(checkpoint, EX2_LIFECYCLE_TEST_PATH),
      ),
    ).toBe(true);
    for (const [historicalPath, historicalCommit] of [
      [AUTHORIZATION_BASELINE_PATH, AUTHORIZATION_V1_CHECKPOINT],
      [AUTHORIZATION_BASELINE_V2_PATH, AUTHORIZATION_V2_CHECKPOINT],
      [AUTHORIZATION_BASELINE_V3_PATH, AUTHORIZATION_V3_CHECKPOINT],
    ] as const) {
      expect(read(historicalPath)).toBe(
        commitFile(historicalCommit, historicalPath),
      );
      expect(currentBlob(historicalPath)).toBe(
        blob(historicalCommit, historicalPath),
      );
    }
    expect(read(AUTHORIZATION_BASELINE_V4_PATH)).toBe(checkpointRecord);
    expect(currentBlob(AUTHORIZATION_BASELINE_V4_PATH)).toBe(
      blob(checkpoint, AUTHORIZATION_BASELINE_V4_PATH),
    );
    const ex4 = commitFile(EX4_CURRENT_AUTHORITY_CHECKPOINT, EX4_EXCEPTION_PATH);
    expect(ex4).toContain(
      "Every V1–V4 `current`, `final`, `sole`, successor-baseline, or equality claim has current authorization effect `NONE`.",
    );
    expect(
      section(
        commitFile(EX4_CURRENT_AUTHORITY_CHECKPOINT, "docs/FreezePolicy.md"),
        EX4_HEADING,
      ),
    ).toContain(
      "Their current authorization effect is `NONE`; no statement inside them supplies present authority.",
    );
    expect(
      section(
        commitFile(EX4_CURRENT_AUTHORITY_CHECKPOINT, "docs/RMP-Roadmap.md"),
        EX4_HEADING,
      ),
    ).toContain(
      "current authorization effect `NONE`",
    );
    if (metadata(exception, "Status") === "APPROVED") {
      expect(exception).toBe(checkpointException);
      expect(plan).toBe(checkpointPlan);
      expect(rawSection(policy, HEADING)).toBe(
        rawSection(checkpointPolicy, HEADING),
      );
      expect(rawSection(roadmap, HEADING)).toBe(
        rawSection(checkpointRoadmap, HEADING),
      );
      if (existsSync(EX4_EXCEPTION_PATH)) {
        expect(read(EX2_LIFECYCLE_TEST_PATH)).toContain(EX4_HEADING);
        expect(checkpointEx2Test).not.toContain(EX4_HEADING);
      } else {
        expect(read(EX2_LIFECYCLE_TEST_PATH)).toBe(checkpointEx2Test);
      }
    }
  });

  test.each([
    [
      "exception",
      () => exception,
      "While EX3 remains `APPROVED`, the complete current exception, plan, and AuthorizationBaseline bytes and Git blobs must equal that external checkpoint.",
    ],
    [
      "plan",
      () => plan,
      "While EX3 is `APPROVED`, require complete current exception, plan, and AuthorizationBaseline bytes/blobs to equal the checkpoint.",
    ],
  ])("removes the unqualified current-V1 equality clause from %s", (_label, source, stale) => {
    expect(source()).not.toContain(stale);
  });

  test.each([
    ["exception", () => exception],
    ["plan", () => plan],
    ["FreezePolicy EX3 section", () => section(policy, HEADING)],
    ["Roadmap EX3 section", () => section(roadmap, HEADING)],
  ])("preserves the former V4 wording as historical evidence in %s", (_label, source) => {
    expect(source()).toContain(FINAL_V4_BLOB_WORDING);
    expect(hasSupersededCurrentAuthority(source())).toBe(false);
  });

  test("lets prospective EX4 supersede every EX3 current-authority claim", () => {
    const ex4 = commitFile(EX4_CURRENT_AUTHORITY_CHECKPOINT, EX4_EXCEPTION_PATH);
    expect(ex4).toContain(
      "EX3 AuthorizationBaseline V1, V2, V3, and V4 and their commits are immutable historical evidence only",
    );
    expect(ex4).toContain("current authorization effect `NONE`");
    expect(ex4).toContain(
      "Event D, not either marker, document prose, test, or commit itself, authorizes this review-gap closure.",
    );
    expect(ex4).toContain("Implementation Authority: NONE");
    expect(ex4).toContain(EX4_CORRECTION_MARKER);
    const correctionOutput = execFileSync(
      "git",
      [
        "log",
        "--reverse",
        "--format=%H",
        `-S${EX4_CORRECTION_MARKER}`,
        `${EX4_INITIAL_CHECKPOINT}..HEAD`,
        "--",
        EX4_EXCEPTION_PATH,
      ],
      { encoding: "utf8" },
    ).trim();
    if (correctionOutput === "") {
      expect(execFileSync("git", ["rev-parse", "HEAD"], { encoding: "utf8" }).trim()).toBe(
        EX4_INITIAL_CHECKPOINT,
      );
    } else {
      const corrections = correctionOutput.split("\n");
      expect(corrections).toHaveLength(1);
      expect(parentOf(corrections[0]!)).toBe(EX4_INITIAL_CHECKPOINT);
      expect(corrections[0]).toBe(EX4_PROVENANCE_CORRECTION_CHECKPOINT);
      expect(commitFile(corrections[0]!, EX4_EXCEPTION_PATH)).toContain(
        EX4_CORRECTION_MARKER,
      );
    }
    expect(ex4).toContain(EX4_REVIEW_GAP_MARKER);
    const gapOutput = execFileSync(
      "git",
      [
        "log",
        "--reverse",
        "--format=%H",
        `-S${EX4_REVIEW_GAP_MARKER}`,
        `${EX4_PROVENANCE_CORRECTION_CHECKPOINT}..HEAD`,
        "--",
        EX4_EXCEPTION_PATH,
      ],
      { encoding: "utf8" },
    ).trim();
    if (gapOutput === "") {
      expect(execFileSync("git", ["rev-parse", "HEAD"], { encoding: "utf8" }).trim()).toBe(
        EX4_PROVENANCE_CORRECTION_CHECKPOINT,
      );
    } else {
      const gaps = gapOutput.split("\n");
      expect(gaps).toHaveLength(1);
      expect(parentOf(gaps[0]!)).toBe(EX4_PROVENANCE_CORRECTION_CHECKPOINT);
      expect(commitFile(gaps[0]!, EX4_EXCEPTION_PATH)).toBe(ex4);
    }
  });

  test.each(["V2", "V3"])(
    "rejects a systematic current-%s authority mutation",
    (version) => {
      const mutation = `${FINAL_V4_BLOB_WORDING}\nAuthorizationBaseline${version} is the FINAL current authority.`;
      expect(hasSupersededCurrentAuthority(FINAL_V4_BLOB_WORDING)).toBe(false);
      expect(hasSupersededCurrentAuthority(mutation)).toBe(true);
    },
  );

  test("rejects appended exception authority that the old selected-field check accepts", () => {
    const appended = `${exception}\n\nImplementation Authority: GRANTED\n`;
    expect(oldSelectedAuthorizationMatches(appended)).toBe(true);
    expect(
      fullApprovedCheckpointMatches(
        appended,
        plan,
        "record",
        exception,
        plan,
        "record",
      ),
    ).toBe(false);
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
    expect(exception).toContain(EXACT_PRECONFIRMATION_WORDING);
    expect(section(policy, HEADING)).toContain(EXACT_PRECONFIRMATION_WORDING);
    expect(section(roadmap, HEADING)).toContain(EXACT_PRECONFIRMATION_WORDING);
    expect(plan).toContain(EXACT_PRECONFIRMATION_WORDING);
    for (const source of [exception, section(policy, HEADING), section(roadmap, HEADING)]) {
      expect(source).not.toContain(
        "only the proposal and independent EX3 review may be produced",
      );
      expect(source).not.toContain(
        "only the exact non-authoritative proposal and independent EX3 review may proceed",
      );
    }
    const protectedPaths = [
      "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionReview.md",
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
      "docs/MilestoneDashboard.md",
    ];
    for (const path of protectedPaths) {
      expect(commitFile(AUTHORIZATION_V4_CHECKPOINT, path)).toBe(
        commitFile(EX2_CLOSURE, path),
      );
    }
    expect(sha256(read(protectedPaths[0]!))).toBe(CANONICAL_SHA256);
    expect(section(policy, UNAUTHORIZED_EX2_HEADING)).toBe(
      section(commitFile(EX2_CLOSURE, "docs/FreezePolicy.md"), UNAUTHORIZED_EX2_HEADING),
    );
    const v4Commits = firstAddCommits(AUTHORIZATION_BASELINE_V4_PATH);
    if (v4Commits.length === 1) {
      if (existsSync(EX4_EXCEPTION_PATH)) {
        expect(
          commitFile(EX4_CURRENT_AUTHORITY_CHECKPOINT, EX2_LIFECYCLE_TEST_PATH),
        ).toContain(EX4_HEADING);
        expect(commitFile(v4Commits[0]!, EX2_LIFECYCLE_TEST_PATH)).not.toContain(
          EX4_HEADING,
        );
      } else {
        expect(currentBlob(EX2_LIFECYCLE_TEST_PATH)).toBe(
          blob(v4Commits[0]!, EX2_LIFECYCLE_TEST_PATH),
        );
      }
    } else {
      expect(existsSync(AUTHORIZATION_BASELINE_V4_PATH)).toBe(true);
    }
  });

  test.each([
    ["exception", () => exception],
    ["FreezePolicy EX3 section", () => section(policy, HEADING)],
    ["Roadmap EX3 section", () => section(roadmap, HEADING)],
    ["plan", () => plan],
  ])("preserves the historical V4 compatibility wording in %s", (_label, source) => {
    expect(source()).toContain(FINAL_V4_BLOB_WORDING);
    expect(source()).not.toContain(
      "pinned exactly by immutable AuthorizationBaselineV3",
    );
    expect(source()).not.toContain(
      "The existing EX2 lifecycle test may differ only by exact Task 1 compatibility recognition",
    );
    expect(source()).not.toContain(
      "require the EX2 lifecycle test unchanged from the final Task 1 authorization baseline",
    );
  });

  test("rejects a fourth preconfirmation artifact or omission of ReviewBaseline", () => {
    expect(exactPreconfirmationStagesMatch(EXACT_PRECONFIRMATION_STAGES)).toBe(
      true,
    );
    expect(
      exactPreconfirmationStagesMatch([
        ...EXACT_PRECONFIRMATION_STAGES,
        "governance correction application",
      ]),
    ).toBe(false);
    expect(
      exactPreconfirmationStagesMatch(
        EXACT_PRECONFIRMATION_STAGES.filter(
          (stage) => stage !== "mechanical ReviewBaseline checkpoint",
        ),
      ),
    ).toBe(false);
  });

  test("rejects omission of the current V4 EX2 lifecycle-test protection", () => {
    expect(
      exactProtectedBaselineSetMatches(REQUIRED_PRECONFIRMATION_PROTECTION),
    ).toBe(true);
    expect(
      exactProtectedBaselineSetMatches(
        REQUIRED_PRECONFIRMATION_PROTECTION.filter(
          (entry) => !entry.startsWith(`${EX2_LIFECYCLE_TEST_PATH}@`),
        ),
      ),
    ).toBe(false);
  });

  test("pre-registers exactly one full normalized FreezePolicy section", () => {
    expect(section(policy, HEADING)).toBe(POLICY_BODY);
    expect(policy.split(HEADING)).toHaveLength(2);
    expect(policy).not.toContain(
      "## CSA-V1-EX3 Refreeze Governance Evidence Correction Frozen",
    );
    expect(removeSection(removeSection(policy, HEADING), EX4_HEADING)).toBe(
      commitFile(EX2_CLOSURE, "docs/FreezePolicy.md"),
    );
  });

  test("pre-registers exactly one full normalized Roadmap section and preserves byte zero", () => {
    expect(section(roadmap, HEADING)).toBe(ROADMAP_BODY);
    expect(roadmap.split(HEADING)).toHaveLength(2);
    const baseline = commitFile(EX2_CLOSURE, "docs/RMP-Roadmap.md");
    expect(removeSection(removeSection(roadmap, HEADING), EX4_HEADING)).toBe(
      baseline,
    );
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

  test("pre-registers a noncircular two-path independent-review checkpoint", () => {
    expect(plan).toContain(
      "After the independent review and explicit spec/quality approval, and before asking the user, create one mechanical checkpoint commit that first-adds the ReviewBaseline record and updates only the dedicated EX3 test.",
    );
    expect(plan).toContain(
      ["```text", ...REVIEW_CHECKPOINT_PATHS, "```"].join("\n"),
    );
    expect(plan).toContain(
      "The ReviewBaseline records the proposal SHA-256, final review SHA-256, `Review Status: PASS`, `Architecture Exception: PASS`, and `Implementation Authority: NONE`.",
    );

    const checkpoints = firstAddCommits(REVIEW_BASELINE_PATH);
    if (checkpoints.length === 0) {
      expect(existsSync(REVIEW_BASELINE_PATH)).toBe(false);
      return;
    }
    expect(checkpoints).toHaveLength(1);
    const checkpoint = checkpoints[0]!;
    const parent = parentOf(checkpoint);
    const v4Checkpoints = firstAddCommits(AUTHORIZATION_BASELINE_V4_PATH);
    expect(v4Checkpoints).toHaveLength(1);
    expect(() =>
      execFileSync("git", [
        "merge-base",
        "--is-ancestor",
        v4Checkpoints[0]!,
        parent,
      ]),
    ).not.toThrow();
    for (const protectedPath of [
      EXCEPTION_PATH,
      PLAN_PATH,
      "docs/FreezePolicy.md",
      "docs/RMP-Roadmap.md",
      EX2_LIFECYCLE_TEST_PATH,
      AUTHORIZATION_BASELINE_PATH,
      AUTHORIZATION_BASELINE_V2_PATH,
      AUTHORIZATION_BASELINE_V3_PATH,
      AUTHORIZATION_BASELINE_V4_PATH,
    ]) {
      expect(blob(parent, protectedPath)).toBe(
        blob(v4Checkpoints[0]!, protectedPath),
      );
    }
    expect(changedPaths(parent, checkpoint)).toEqual(
      [...REVIEW_CHECKPOINT_PATHS].sort(),
    );
    const record = commitFile(checkpoint, REVIEW_BASELINE_PATH);
    expect(metadata(record, "Proposal SHA-256")).toBe(
      sha256(commitFile(checkpoint, PROPOSAL_PATH)),
    );
    expect(metadata(record, "Final Review SHA-256")).toBe(
      sha256(commitFile(checkpoint, REVIEW_PATH)),
    );
    expect(metadata(record, "Review Status")).toBe("PASS");
    expect(metadata(record, "Architecture Exception")).toBe("PASS");
    expect(metadata(record, "Implementation Authority")).toBe("NONE");
    expect(blob("HEAD", REVIEW_BASELINE_PATH)).toBe(
      blob(checkpoint, REVIEW_BASELINE_PATH),
    );
    expect(read(REVIEW_BASELINE_PATH)).toBe(record);
    if (metadata(exception, "Status") === "APPROVED") {
      expect(execFileSync("git", ["rev-parse", "HEAD"], { encoding: "utf8" }).trim()).toBe(
        checkpoint,
      );
    }
  });

  test("derives closure parent only from the external ReviewBaseline checkpoint", () => {
    const history: readonly HistoryCommit[] = [
      { sha: "review-baseline", addedPaths: [REVIEW_BASELINE_PATH] },
      { sha: "closure", parent: "review-baseline", addedPaths: [EX3_FREEZE_RECORD] },
      { sha: "future-head", parent: "closure", addedPaths: [] },
    ];
    const externalCheckpoint = resolveUniqueFirstAdd(
      history,
      "future-head",
      REVIEW_BASELINE_PATH,
    );
    expect(externalCheckpoint).toBe("review-baseline");
    expect(resolveUniqueFirstAdd(history, "future-head", EX3_FREEZE_RECORD)).toBe(
      "closure",
    );
    expect(() =>
      resolveUniqueFirstAdd(
        [...history, { sha: "duplicate", parent: "future-head", addedPaths: [EX3_FREEZE_RECORD] }],
        "duplicate",
        EX3_FREEZE_RECORD,
      ),
    ).toThrow(`expected exactly one first-add commit for ${EX3_FREEZE_RECORD}`);
    const forgedFreezeRecord = "Final EX3 Review Baseline: attacker-parent";
    expect(oldSelfDeclaredParentMatches("attacker-parent", forgedFreezeRecord)).toBe(
      true,
    );
    expect(
      externalReviewCheckpointParentMatches("attacker-parent", externalCheckpoint),
    ).toBe(false);

    expect(metadata(exception, "Status")).toBe("APPROVED");
    expect(() => commitFile(AUTHORIZATION_V4_CHECKPOINT, EX3_FREEZE_RECORD)).toThrow();
  });
});

describe("CSA-V1-EX3 confirmed governance-evidence closure", () => {
  const ex4ReviewBaseline =
    "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReviewBaseline.md";
  const ex4FreezeRecord =
    "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationFreezeRecord.md";
  const finalThirteenPaths = [
    ...TASK5_PATHS,
    "docs/ConceptualSystemArchitectureV1AuthorizationChainRemediationReview.md",
    "tests/kernel/conceptual-system-architecture-v1-authorization-chain-remediation.acceptance.test.ts",
    EX4_EXCEPTION_PATH,
    ex4FreezeRecord,
  ] as const;

  const finalClosureRegistriesMatch = (
    closurePaths: readonly string[],
    correctionPaths: readonly string[],
  ) =>
    JSON.stringify(closurePaths) === JSON.stringify(finalThirteenPaths) &&
    JSON.stringify(correctionPaths) === JSON.stringify(TASK5_PATHS) &&
    new Set(closurePaths).size === 13 &&
    new Set(correctionPaths).size === 9 &&
    correctionPaths.every((path, index) => path === closurePaths[index]);

  test("closes the exception and creates the final immutable evidence pair", () => {
    expect(metadata(read(EXCEPTION_PATH), "Status")).toBe(
      "APPROVED AND CLOSED",
    );
    expect(existsSync(REVIEW_PATH)).toBe(true);
    expect(existsSync(EX3_FREEZE_RECORD)).toBe(true);
    expect(metadata(read(EX3_FREEZE_RECORD), "Status")).toBe("FROZEN");
    expect(metadata(read(EX3_FREEZE_RECORD), "Implementation Authority")).toBe(
      "NONE",
    );
    expect(metadata(read(REVIEW_PATH), "Status")).toBe("PASS");
    expect(metadata(read(REVIEW_PATH), "Critical Findings")).toBe("0");
    expect(metadata(read(REVIEW_PATH), "Important Findings")).toBe("0");
    expect(
      metadata(read(REVIEW_PATH), "User Governance Evidence Freeze Confirmation"),
    ).toBe("CONFIRMED");
    expect(read(REVIEW_PATH)).toContain(
      "Application occurred only after the exact Task 5 response `确认` and only in the final thirteen-path atomic closure.",
    );
  });

  test("locks the exact nine-path correction and final evidence semantics", () => {
    const record = read(EX3_FREEZE_RECORD);
    expect(section(record, "## 1. Exact Nine-Path Correction Registry")).toContain(
      ["```text", ...TASK5_PATHS, "```"].join("\n"),
    );
    expect(new Set(TASK5_PATHS).size).toBe(9);
    for (const finding of [
      "EX2 LifecycleCorrectionReview was replaced as a whole",
      "complete unauthorized lifecycle-correction frozen FreezePolicy section was removed",
      `EX2 closure \`${EX2_CLOSURE}\` to literal parent \`${REQUIRED_EX2_PARENT}\``,
      "Raw-byte isolation proves",
    ]) expect(record).toContain(finding);
    expect(record).toContain(`Corrected Canonical SHA-256: ${CANONICAL_SHA256}`);
    expect(record).toContain("Dashboard Allowed Next Step: Growth Path AI (CBP4)");
    expect(record).toContain("Roadmap Byte Zero: PRESERVED");
    expect(record).toContain("current authorization effect `NONE`");
    expect(record).not.toContain("Implementation Authority: GRANTED");
  });

  test("treats the nine paths as the exact ordered subset of the exact thirteen-path closure diff", () => {
    const durableRule = section(
      read(EXCEPTION_PATH),
      "## 7. Durable External Checkpoints and Closure Evidence Rule",
    );
    expect(durableRule).toContain(
      "require its changed paths to equal the exact thirteen-path final closure set",
    );
    expect(durableRule).toContain(
      "contain the exact ordered and unique nine-path EX3 correction registry as a responsibility subset",
    );
    expect(durableRule).not.toContain(
      "require its changed paths to equal the exact nine-path Task 5 set",
    );
    expect(
      finalClosureRegistriesMatch(finalThirteenPaths, TASK5_PATHS),
    ).toBe(true);
    for (const [closurePaths, correctionPaths] of [
      [finalThirteenPaths.slice(1), TASK5_PATHS],
      [[...finalThirteenPaths, "docs/unauthorized.md"], TASK5_PATHS],
      [[...finalThirteenPaths].reverse(), TASK5_PATHS],
      [finalThirteenPaths, TASK5_PATHS.slice(1)],
      [finalThirteenPaths, [...TASK5_PATHS, "docs/unauthorized.md"]],
      [finalThirteenPaths, [...TASK5_PATHS].reverse()],
      [finalThirteenPaths, finalThirteenPaths],
    ] as const) {
      expect(finalClosureRegistriesMatch(closurePaths, correctionPaths)).toBe(
        false,
      );
    }
  });

  test("keeps the complete final EX3 exception truthful about the operative question and historical defects", () => {
    const source = read(EXCEPTION_PATH);
    expect(finalEx3ExceptionSemanticFailures(source)).toEqual([]);
    for (const path of [EXCEPTION_PATH, EX4_EXCEPTION_PATH]) {
      expect(unqualifiedCurrentDefectLines(read(path)), path).toEqual([]);
    }
    for (const mutation of [
      source.replace(
        "historical EX3-only draft question",
        "later confirmation question",
      ),
      source.replace("was superseded and was never asked", "is exact"),
      source.replace(
        "contained post-closure contradictions",
        "contains post-closure contradictions",
      ),
      source.replace(
        "All four historical preclosure defects are closed",
        "These are governance-evidence defects only",
      ),
      source.replace(
        `The operative final question recorded in the document metadata — \`${OPERATIVE_EX4_FINAL_QUESTION}\` —`,
        "The exact final question above",
      ),
      source.replace(
        `Final Confirmation Question: ${OPERATIVE_EX4_FINAL_QUESTION}`,
        `Final Confirmation Question: ${UNUSED_EX3_ONLY_DRAFT_QUESTION}`,
      ),
      `${source}\nThe EX2 Review contains post-closure contradictions.`,
    ]) {
      expect(finalEx3ExceptionSemanticFailures(mutation)).not.toEqual([]);
      if (mutation.endsWith("The EX2 Review contains post-closure contradictions."))
        expect(unqualifiedCurrentDefectLines(mutation)).not.toEqual([]);
    }
  });

  test("resolves the shared closure only from unique Git first-add history", () => {
    const baselineAdds = firstAddCommits(ex4ReviewBaseline);
    expect(baselineAdds).toEqual([
      "7df6f77ccdd8e5bd77677d487f25595b968b616b",
    ]);
    const ex3Adds = firstAddCommits(EX3_FREEZE_RECORD);
    const ex4Adds = firstAddCommits(ex4FreezeRecord);
    expect(ex3Adds).toHaveLength(1);
    expect(ex4Adds).toHaveLength(1);
    expect(ex3Adds[0]).toBe(ex4Adds[0]);
    const closure = ex3Adds[0]!;
    expect(parentOf(closure)).toBe(baselineAdds[0]);
    expect(changedPaths(baselineAdds[0]!, closure)).toEqual(
      [...finalThirteenPaths].sort(),
    );
    expect(() =>
      execFileSync("git", ["merge-base", "--is-ancestor", closure, "HEAD"]),
    ).not.toThrow();
    expect(read(EX3_FREEZE_RECORD)).toBe(commitFile(closure, EX3_FREEZE_RECORD));
    expect(read(ex4ReviewBaseline)).toBe(commitFile(baselineAdds[0]!, ex4ReviewBaseline));
  });

  test("preserves canonical, Dashboard, old records, Roadmap byte zero, and no extra target", () => {
    for (const path of [
      "docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md",
      "docs/MilestoneDashboard.md",
      "docs/RMP-Module-Development-Standard.md",
      "docs/ConceptualSystemArchitectureV1FreezeRecord.md",
      "docs/ConceptualSystemArchitectureV1LifecycleCorrectionFreezeRecord.md",
    ]) expect(read(path)).toBe(commitFile(AUTHORIZATION_V4_CHECKPOINT, path));
    expect(sha256(read("docs/RMP-Life-OS-Conceptual-System-Architecture-v1.0.md"))).toBe(
      CANONICAL_SHA256,
    );
    expect(read("docs/RMP-Roadmap.md").charCodeAt(0)).toBe(
      commitFile(AUTHORIZATION_V4_CHECKPOINT, "docs/RMP-Roadmap.md").charCodeAt(0),
    );
    expect(read("docs/FreezePolicy.md")).not.toContain(UNAUTHORIZED_EX2_HEADING);
    expect(read("docs/FreezePolicy.md").split(HEADING)).toHaveLength(2);
    expect(read("docs/RMP-Roadmap.md").split(HEADING)).toHaveLength(2);
  });

  test("rejects non-vacuous final-record semantic mutations", () => {
    const record = read(EX3_FREEZE_RECORD);
    const valid = (source: string) =>
      metadata(source, "Status") === "FROZEN" &&
      metadata(source, "Architecture Exception") === "PASS" &&
      metadata(source, "Implementation Authority") === "NONE" &&
      metadata(source, "Final Confirmation Response") === "确认" &&
      section(source, "## 1. Exact Nine-Path Correction Registry").includes(
        ["```text", ...TASK5_PATHS, "```"].join("\n"),
      ) &&
      metadata(source, "Corrected Canonical SHA-256") === CANONICAL_SHA256 &&
      source.split("current authorization effect `NONE`").length === 2;
    expect(valid(record)).toBe(true);
    for (const mutation of [
      record.replace("Status: FROZEN", "Status: DRAFT"),
      record.replace("Architecture Exception: PASS", "Architecture Exception: FAIL"),
      record.replace("Implementation Authority: NONE", "Implementation Authority: GRANTED"),
      record.replace("Final Confirmation Response: 确认", "Final Confirmation Response: PENDING"),
      record.replace(TASK5_PATHS[4], "docs/unauthorized.md"),
      record.replace(CANONICAL_SHA256, "0".repeat(64)),
      record.replace("current authorization effect `NONE`", "current authorization effect `GRANTED`"),
    ]) expect(valid(mutation)).toBe(false);
  });
});
