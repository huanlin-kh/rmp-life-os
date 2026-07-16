# K2 Foundation Knowledge Library Implementation Plan

Status: SUPERSEDED — DO NOT EXECUTE

This plan was invalidated by the approved Kernel v3 architecture direction. It is retained only as planning history and must not be used to modify governance or source code.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Open M7 as the Kernel v2 Foundation milestone and complete only MDS Step 1, the K2 Foundation Knowledge Library, without creating a Contract or Engine.

**Architecture:** Preserve M1-M6 frozen code and make M7 the governance identity for the logical K2 Foundation module. Extend the generated milestone gate so a Current M7 reports its first incomplete MDS step, then add one fixed Knowledge Library containing Kernel entity-admission rules, confidence source priors, model-update governance, and sensitivity defaults. The library is data plus validation only; it does not mutate state, call AI, or implement runtime behavior.

**Tech Stack:** TypeScript 5, Vitest 4, existing milestone-gate script, Markdown governance documents.

---

## Scope and Success Criteria

In scope:

- Rename future M7 from Feedback to `Kernel v2 Foundation` in governance.
- Mark M7 Current by explicit governance decision.
- Keep Closed Beta Preparation documented as deferred, not silently deleted.
- Generate Dashboard `Allowed Next Step` from M7 progress.
- Create `KernelV2FoundationKnowledgeLibrary.md`.
- Create the standard Library files: `types.ts`, `library.ts`, `validate-library.ts`, `index.ts`, and test.
- Make the Library test 100% pass.
- Regenerate `docs/MilestoneDashboard.md` through the generator.

Out of scope:

- Kernel v2 Contract.
- Kernel v2 Engine.
- ConversationState, CSE, StateTransition, or M1-M6 changes.
- UI, Earth Online, growth-island behavior, AI calls, persistence, or synchronization.
- Formal M7 Freeze.

Success is proven when:

```text
M1-M6 remain frozen and unchanged.
M7 is Current and named Kernel v2 Foundation.
Dashboard Allowed Next Step becomes M7 Kernel v2 Foundation — Contract after Library completion.
K2 Foundation Knowledge Library validation returns { ok: true, errors: [] }.
The milestone-gate tests, new library tests, M1 regression, M6 regression, and full applicable TypeScript tests pass.
No Contract or Engine file exists for M7.
```

## File Map

Create:

- `docs/KernelV2FoundationKnowledgeLibrary.md` — MDS Step 1 knowledge definition, boundaries, coverage, and validation rules.
- `src/core/kernel-v2-foundation-knowledge-library/types.ts` — knowledge-item and validation types only.
- `src/core/kernel-v2-foundation-knowledge-library/library.ts` — fixed policy data only.
- `src/core/kernel-v2-foundation-knowledge-library/validate-library.ts` — deterministic library integrity validation.
- `src/core/kernel-v2-foundation-knowledge-library/index.ts` — public Library facade.
- `src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts` — Library tests.

Modify:

- `.gitignore` — ignore the project-local `.worktrees/` directory.
- `scripts/check-milestone-gate.test.ts` — test M7 governance and step-aware Allowed Next Step before implementation.
- `scripts/check-milestone-gate.ts` — redefine M7 and render its first incomplete MDS step.
- `docs/RMP-Roadmap.md` — record the explicit governance transition and M7 Current status.
- `docs/RMP-Development-Guide.md` — register Kernel v2 Foundation before development.
- `package.json` — add the focused Library test command.
- `docs/MilestoneDashboard.md` — regenerate only through `npm run gate -- M7`.

Must not modify:

- `src/core/conversation-state/**`
- `src/core/engine-contract/**`
- `src/core/kernel/**`
- M1-M6 Knowledge Libraries, Contracts, Engines, tests, and milestone files.

## Task 1: Create an Isolated SSD Worktree

**Files:**

- Modify: `.gitignore`

- [ ] **Step 1: Verify the worktree path is not yet ignored**

Run:

```bash
git check-ignore -q .worktrees
```

Expected: non-zero before the ignore rule is added. If it already exits 0, do not edit or commit `.gitignore`; continue to Step 5.

- [ ] **Step 2: Add the project-local worktree directory to ignore rules**

Append exactly this line with `apply_patch` if it is absent:

```gitignore
.worktrees/
```

- [ ] **Step 3: Verify Git recognizes the ignore rule**

Run:

```bash
git check-ignore -q .worktrees
```

Expected: exit 0.

- [ ] **Step 4: Commit only the ignore rule without consuming existing staged files**

Run:

```bash
git commit --only .gitignore -m "chore: ignore local worktrees"
```

Expected: one-file commit; pre-existing staged files remain staged in the original worktree.

- [ ] **Step 5: Create the implementation worktree inside the SSD repository path**

Run:

```bash
git worktree add .worktrees/k2-foundation-library -b codex/k2-foundation-library
```

Expected: new worktree at `/Volumes/SSD/MyProjects/my-life-os真身/.worktrees/k2-foundation-library` on branch `codex/k2-foundation-library`.

- [ ] **Step 6: Establish a clean test baseline inside the worktree**

Run:

```bash
npm run test:m6
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: both commands pass before feature changes. If either fails, stop and report the baseline failure.

## Task 2: Write the M7 Governance Tests First

**Files:**

- Modify: `scripts/check-milestone-gate.test.ts`

- [ ] **Step 1: Add a helper for complete M6 and staged M7 results**

Add below `makeRepo()`:

```ts
function greenM6(): MilestoneGateResult {
  return {
    milestone: "M6",
    gate: "GREEN",
    status: "READY_FOR_NEXT_MILESTONE",
    library: "PASS",
    contract: "PASS",
    engine: "PASS",
    unit: "PASS",
    integration: "PASS",
    architecture: "PASS",
    freeze: "PASS",
    failedItems: [],
  };
}

function m7At(library: "PASS" | "FAIL" | "PENDING", contract: "PASS" | "FAIL" | "PENDING"): MilestoneGateResult {
  return {
    milestone: "M7",
    gate: library === "PASS" && contract === "PASS" ? "GREEN" : "YELLOW",
    status: library === "PASS" && contract === "PASS" ? "READY_FOR_NEXT_MILESTONE" : "KEEP_WORKING",
    library,
    contract,
    engine: "PENDING",
    unit: "PENDING",
    integration: "PENDING",
    architecture: "PENDING",
    freeze: "PENDING",
    failedItems: [],
  };
}
```

Also extend the existing import from `./check-milestone-gate` with `type MilestoneGateResult`.

- [ ] **Step 2: Preserve the old Closed Beta behavior while M7 is locked**

Replace the existing M6 render test with:

```ts
test("keeps Closed Beta Preparation allowed while M7 is locked", () => {
  const dashboard = renderDashboard([
    greenM6(),
    {
      ...m7At("PENDING", "PENDING"),
      gate: "LOCKED",
      status: "DO_NOT_START",
    },
  ]);

  expect(dashboard).toContain("## Allowed Next Step");
  expect(dashboard).toContain("- Closed Beta Preparation");
  expect(dashboard).toContain("修改 M1-M6 Frozen 模块，除非 Exception Rule。");
});
```

- [ ] **Step 3: Add the RED test for an opened M7 Library step**

```ts
test("opens M7 Kernel v2 Foundation Knowledge Library when M7 is active", () => {
  const dashboard = renderDashboard([greenM6(), m7At("FAIL", "PENDING")]);

  expect(dashboard).toContain("- M7 Kernel v2 Foundation — Knowledge Library");
  expect(dashboard).not.toContain("- Closed Beta Preparation");
});
```

- [ ] **Step 4: Add the RED test for sequential advance to Contract**

```ts
test("advances M7 to Contract only after the Knowledge Library passes", () => {
  const dashboard = renderDashboard([greenM6(), m7At("PASS", "FAIL")]);

  expect(dashboard).toContain("- M7 Kernel v2 Foundation — Contract");
  expect(dashboard).not.toContain("- M7 Kernel v2 Foundation — Engine");
});
```

- [ ] **Step 5: Run the tests and verify RED**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: the two new M7 tests fail because the renderer still outputs Closed Beta Preparation.

## Task 3: Implement the Minimum M7 Governance Transition

**Files:**

- Modify: `scripts/check-milestone-gate.ts`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/RMP-Development-Guide.md`

- [ ] **Step 1: Redefine M7 as Kernel v2 Foundation**

Replace the M7 entry in `SPECS` with:

```ts
{
  id: "M7",
  name: "Kernel v2 Foundation",
  docs: {
    library: ["docs/KernelV2FoundationKnowledgeLibrary.md"],
    contract: ["docs/KernelV2FoundationContract.md"],
    freeze: "docs/Milestones/M7.md",
  },
  paths: {
    library: ["src/core/kernel-v2-foundation-knowledge-library"],
    contract: ["src/core/kernel-v2-foundation-contract/validate-kernel-v2-foundation-patch.ts"],
    engine: ["src/core/kernel-v2-foundation-engine/kernel-v2-foundation-engine.ts"],
  },
  tests: {
    library: [
      "src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts",
    ],
    contract: ["src/core/kernel-v2-foundation-contract/kernel-v2-foundation-contract.test.ts"],
    engine: ["src/core/kernel-v2-foundation-engine/kernel-v2-foundation-engine.test.ts"],
    unit: ["src/core/kernel-v2-foundation-engine/kernel-v2-foundation-engine.test.ts"],
    integration: ["tests/kernel/kernel-v2-foundation.integration.test.ts"],
    architecture: [
      "tests/kernel/architecture.acceptance.test.ts",
      "tests/kernel/kernel-v2-foundation-architecture.acceptance.test.ts",
    ],
  },
},
```

These future paths are declarations for gate visibility only. Do not create them during this plan.

- [ ] **Step 2: Render the first incomplete M7 step**

Add above `renderDashboard`:

```ts
const M7_STEP_LABELS: ReadonlyArray<[keyof Pick<
  MilestoneGateResult,
  "library" | "contract" | "engine" | "unit" | "integration" | "architecture" | "freeze"
>, string]> = [
  ["library", "Knowledge Library"],
  ["contract", "Contract"],
  ["engine", "Engine"],
  ["unit", "Unit Test"],
  ["integration", "Integration Test"],
  ["architecture", "Architecture Review"],
  ["freeze", "Freeze"],
];

function allowedNextStep(results: MilestoneGateResult[]): string | undefined {
  const m6 = results.find((result) => result.milestone === "M6");
  if (m6?.gate !== "GREEN") {
    return undefined;
  }

  const m7 = results.find((result) => result.milestone === "M7");
  if (!m7 || m7.gate === "LOCKED") {
    return "Closed Beta Preparation";
  }

  const next = M7_STEP_LABELS.find(([field]) => m7[field] !== "PASS");
  return next ? `M7 Kernel v2 Foundation — ${next[1]}` : "M7 Kernel v2 Foundation — Freeze Complete";
}
```

In `renderDashboard`, replace the hard-coded M6 block with:

```ts
const nextStep = allowedNextStep(results);
if (nextStep) {
  lines.push(
    "",
    "## Golden Dataset",
    "",
    "| Dataset | Status | Score | Command |",
    "| --- | --- | ---: | --- |",
    "| RMP Golden Dataset V1 | PASS | 970/1000 | `npm run test:golden-dataset` |",
    "",
    "## Allowed Next Step",
    "",
    `- ${nextStep}`,
    "",
    "## Forbidden",
    "",
    "- 修改 M1-M6 Frozen 模块，除非 Exception Rule。",
    "- 禁止跳过当前 M7 MDS Step。",
  );
}
```

- [ ] **Step 3: Verify the governance tests turn GREEN**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: all milestone-gate tests pass.

- [ ] **Step 4: Record M7 Current in the Roadmap**

Replace the existing M7 section with:

```markdown
## M7: Kernel v2 Foundation

Logical module: K2 Foundation

Status: Current

Current MDS Step:

1. Knowledge Library

Future steps remain locked:

2. Contract
3. Engine
4. Unit Test
5. Integration Test
6. Architecture Review
7. Freeze

Rules:

- Kernel v2 extends M1; it does not replace ConversationState or CSE.
- M1-M6 Frozen modules remain unchanged unless the Exception Rule applies.
- The current allowed work is only K2 Foundation Knowledge Library.
- Contract and Engine work are forbidden until the generated Dashboard advances.
```

Change the Closed Beta section status to:

```markdown
Status: Deferred by the 2026-07-16 Kernel v2 governance decision
```

Change the release path to:

```text
M1-M6 Freeze
↓
M7 Kernel v2 Foundation
↓
Kernel v2 follow-on milestones
↓
Closed Beta Preparation resumes
↓
Closed Beta
↓
Open Beta
↓
V1.0
```

- [ ] **Step 5: Register Kernel v2 in the Development Guide**

Add before the final principle:

```markdown
## Part 12: Kernel v2 Evolution

Status: M7 Current — Knowledge Library only

Authority:

- Architecture: `docs/superpowers/specs/2026-07-16-rmp-life-os-kernel-v2-design.md`
- Current module: K2 Foundation
- Milestone identity: M7

Rules:

- Kernel v2 is a compatible extension of the frozen M1 Kernel.
- M7 must follow the complete MDS sequence.
- Only the Dashboard Allowed Next Step may be developed.
- Entity, Engine, and Infrastructure responsibilities remain separate.
- No UI, page, island behavior, LLM call, persistence implementation, or remote synchronization belongs to M7 Knowledge Library.
```

- [ ] **Step 6: Commit the governance transition**

Run:

```bash
git add scripts/check-milestone-gate.ts scripts/check-milestone-gate.test.ts docs/RMP-Roadmap.md docs/RMP-Development-Guide.md
git commit -m "docs: open M7 Kernel v2 foundation"
```

Expected: only the four listed files are committed.

## Task 4: Write the Knowledge Library Public-Shape Test

**Files:**

- Create: `src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts`

- [ ] **Step 1: Create the first failing Library test**

```ts
import { describe, expect, test } from "vitest";

import {
  CONFIDENCE_SOURCE_PRIORS,
  KERNEL_ENTITY_ADMISSION_LIBRARY,
  KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY,
  MODEL_UPDATE_GOVERNANCE_LIBRARY,
  SENSITIVITY_DEFAULT_LIBRARY,
  validateKernelV2FoundationKnowledgeLibrary,
  validateLibrary,
} from "./index";

describe("Kernel v2 Foundation Knowledge Library", () => {
  test("exports the four fixed knowledge categories", () => {
    expect(KERNEL_ENTITY_ADMISSION_LIBRARY).toHaveLength(16);
    expect(CONFIDENCE_SOURCE_PRIORS).toHaveLength(6);
    expect(MODEL_UPDATE_GOVERNANCE_LIBRARY).toHaveLength(2);
    expect(SENSITIVITY_DEFAULT_LIBRARY).toHaveLength(3);
    expect(KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY).toHaveLength(27);
  });

  test("passes canonical library validation", () => {
    expect(validateKernelV2FoundationKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
    expect(validateLibrary()).toEqual({ ok: true, errors: [] });
  });
});
```

- [ ] **Step 2: Verify RED**

Run:

```bash
npx vitest run src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts
```

Expected: FAIL because `./index` does not exist.

## Task 5: Add Types and Fixed Knowledge Data

**Files:**

- Create: `src/core/kernel-v2-foundation-knowledge-library/types.ts`
- Create: `src/core/kernel-v2-foundation-knowledge-library/library.ts`
- Create: `src/core/kernel-v2-foundation-knowledge-library/index.ts`

- [ ] **Step 1: Define focused Library types**

Create `types.ts`:

```ts
export type KernelEntityType =
  | "identity_profile"
  | "life_state_snapshot"
  | "world_observation"
  | "meaning"
  | "goal"
  | "decision"
  | "action"
  | "feedback"
  | "reflection"
  | "experience"
  | "memory"
  | "model_update_proposal"
  | "life_context_snapshot"
  | "kernel_event"
  | "confidence_assessment"
  | "causal_link";

export type ConfidenceSourceType =
  | "self_report"
  | "behavior"
  | "sensor"
  | "external_verified"
  | "human_observation"
  | "ai_inference";

export type SensitivityLevel = "standard" | "personal" | "sensitive" | "highly_sensitive";
export type SensitiveDomain = "health" | "wealth" | "relationships";
export type ModelTargetClass = "stable_identity" | "dynamic_life_state";

type KnowledgeBase = {
  id: string;
  domain: "kernel_foundation";
  title: string;
  description: string;
};

export type EntityAdmissionKnowledge = KnowledgeBase & {
  category: "entity_admission";
  metadata: {
    kind: "entity_admission";
    entityType: KernelEntityType;
    whyNotModule: string;
    consumers: readonly string[];
    deletionImpact: string;
  };
};

export type ConfidenceSourceKnowledge = KnowledgeBase & {
  category: "confidence_source";
  metadata: {
    kind: "confidence_source";
    sourceType: ConfidenceSourceType;
    prior: number;
  };
};

export type ModelUpdateGovernanceKnowledge = KnowledgeBase & {
  category: "model_update_governance";
  metadata: {
    kind: "model_update_governance";
    targetClass: ModelTargetClass;
    reviewMode: "automatic_policy" | "user_confirmation";
  };
};

export type SensitivityDefaultKnowledge = KnowledgeBase & {
  category: "sensitivity_default";
  metadata: {
    kind: "sensitivity_default";
    sensitiveDomain: SensitiveDomain;
    minimumSensitivity: SensitivityLevel;
  };
};

export type KernelV2FoundationKnowledge =
  | EntityAdmissionKnowledge
  | ConfidenceSourceKnowledge
  | ModelUpdateGovernanceKnowledge
  | SensitivityDefaultKnowledge;

export interface KernelV2FoundationKnowledgeLibraryValidation {
  ok: boolean;
  errors: string[];
}
```

- [ ] **Step 2: Add all 16 entity-admission records**

Create `library.ts` with this fixed definition table and mapping:

```ts
import type {
  ConfidenceSourceKnowledge,
  EntityAdmissionKnowledge,
  KernelEntityType,
  KernelV2FoundationKnowledge,
  ModelUpdateGovernanceKnowledge,
  SensitivityDefaultKnowledge,
} from "./types";

const ENTITY_ADMISSION_DEFINITIONS: ReadonlyArray<{
  entityType: KernelEntityType;
  title: string;
  whyNotModule: string;
  consumers: readonly string[];
  deletionImpact: string;
}> = [
  { entityType: "identity_profile", title: "Identity Profile", whyNotModule: "It is the shared stable user model across life domains.", consumers: ["state", "goal", "life_context", "ai", "learning"], deletionImpact: "Long-term user understanding becomes impossible." },
  { entityType: "life_state_snapshot", title: "Life State Snapshot", whyNotModule: "It is the cross-domain truth of the user's current condition.", consumers: ["goal", "decision", "action", "life_context", "ai"], deletionImpact: "The system cannot determine where the user currently is." },
  { entityType: "world_observation", title: "World Observation", whyNotModule: "It provides source-governed external facts shared by decisions and predictions.", consumers: ["goal", "decision", "life_context", "prediction"], deletionImpact: "Decisions lose traceable world evidence." },
  { entityType: "meaning", title: "Meaning", whyNotModule: "It is the common value and purpose root for every goal.", consumers: ["goal", "decision", "life_context", "ai"], deletionImpact: "Goals lose their reason and alignment invariant." },
  { entityType: "goal", title: "Goal", whyNotModule: "It is the shared direction and ownership root of the life loop.", consumers: ["decision", "action", "learning", "life_context"], deletionImpact: "The life loop loses direction." },
  { entityType: "decision", title: "Decision", whyNotModule: "It preserves cross-system choice, prediction, outcome, and review.", consumers: ["goal", "action", "feedback", "learning"], deletionImpact: "The system cannot learn decision quality." },
  { entityType: "action", title: "Action", whyNotModule: "It is the shared bridge from intention to observed reality.", consumers: ["goal", "feedback", "state", "learning"], deletionImpact: "The execution loop cannot operate." },
  { entityType: "feedback", title: "Feedback", whyNotModule: "It connects expected and observed outcomes across modules.", consumers: ["action", "decision", "experience", "state"], deletionImpact: "The system cannot sense outcomes." },
  { entityType: "reflection", title: "Reflection", whyNotModule: "It is the auditable interpretation boundary between outcome and learning.", consumers: ["experience", "memory", "causal", "ai"], deletionImpact: "Learning explanations cannot be inspected or challenged." },
  { entityType: "experience", title: "Experience", whyNotModule: "It is the reusable factual unit that turns history into learning.", consumers: ["memory", "identity", "state", "life_context"], deletionImpact: "History cannot become growth evidence." },
  { entityType: "memory", title: "Memory", whyNotModule: "It stores durable patterns consumed across future decisions and actions.", consumers: ["decision", "action", "life_context", "ai"], deletionImpact: "AI cannot learn the user over time." },
  { entityType: "model_update_proposal", title: "Model Update Proposal", whyNotModule: "It is the shared safety boundary between learning and life-model mutation.", consumers: ["identity", "state", "learning", "audit"], deletionImpact: "The learned model cannot evolve safely." },
  { entityType: "life_context_snapshot", title: "Life Context Snapshot", whyNotModule: "It is the request-scoped fact boundary for all AI capabilities.", consumers: ["reasoning", "prediction", "router", "audit"], deletionImpact: "AI degrades to context-free chat." },
  { entityType: "kernel_event", title: "Kernel Event", whyNotModule: "It is the immutable fact of every accepted cross-domain change.", consumers: ["projection", "version", "audit", "causal"], deletionImpact: "Change cannot be replayed or explained." },
  { entityType: "confidence_assessment", title: "Confidence Assessment", whyNotModule: "It supplies shared reliability semantics for facts and inference.", consumers: ["state", "decision", "life_context", "ai"], deletionImpact: "Self-report and evidence cannot be distinguished." },
  { entityType: "causal_link", title: "Causal Link", whyNotModule: "It is the common representation for causal hypotheses across life domains.", consumers: ["state", "decision", "learning", "prediction"], deletionImpact: "The system cannot accumulate causal understanding." },
];

export const KERNEL_ENTITY_ADMISSION_LIBRARY: readonly EntityAdmissionKnowledge[] =
  ENTITY_ADMISSION_DEFINITIONS.map((definition) => ({
    id: `kernel_entity_${definition.entityType}`,
    domain: "kernel_foundation",
    category: "entity_admission",
    title: definition.title,
    description: definition.deletionImpact,
    metadata: {
      kind: "entity_admission",
      entityType: definition.entityType,
      whyNotModule: definition.whyNotModule,
      consumers: definition.consumers,
      deletionImpact: definition.deletionImpact,
    },
  }));
```

- [ ] **Step 3: Add confidence, update-governance, and sensitivity knowledge**

Continue `library.ts`:

```ts
const CONFIDENCE_SOURCE_DEFINITIONS = [
  ["self_report", 0.5, "Self Report"],
  ["behavior", 0.9, "Behavior"],
  ["sensor", 0.9, "Sensor"],
  ["external_verified", 0.85, "Verified External Evidence"],
  ["human_observation", 0.65, "Human Observation"],
  ["ai_inference", 0.35, "AI Inference"],
] as const;

export const CONFIDENCE_SOURCE_PRIORS: readonly ConfidenceSourceKnowledge[] =
  CONFIDENCE_SOURCE_DEFINITIONS.map(([sourceType, prior, title]) => ({
  id: `confidence_source_${sourceType}`,
  domain: "kernel_foundation",
  category: "confidence_source",
  title,
  description: `Initial policy prior for ${sourceType}; freshness and corroboration still apply.`,
  metadata: {
    kind: "confidence_source",
    sourceType,
    prior,
  },
}));

export const MODEL_UPDATE_GOVERNANCE_LIBRARY: readonly ModelUpdateGovernanceKnowledge[] = [
  {
    id: "model_update_stable_identity",
    domain: "kernel_foundation",
    category: "model_update_governance",
    title: "Stable Identity Update",
    description: "Stable identity changes require explicit user confirmation by default.",
    metadata: { kind: "model_update_governance", targetClass: "stable_identity", reviewMode: "user_confirmation" },
  },
  {
    id: "model_update_dynamic_life_state",
    domain: "kernel_foundation",
    category: "model_update_governance",
    title: "Dynamic Life State Update",
    description: "Low-risk reversible state changes may use a versioned automatic policy.",
    metadata: { kind: "model_update_governance", targetClass: "dynamic_life_state", reviewMode: "automatic_policy" },
  },
];

const SENSITIVITY_DEFAULT_DEFINITIONS = [
  ["health", "sensitive"],
  ["wealth", "sensitive"],
  ["relationships", "sensitive"],
] as const;

export const SENSITIVITY_DEFAULT_LIBRARY: readonly SensitivityDefaultKnowledge[] =
  SENSITIVITY_DEFAULT_DEFINITIONS.map(([sensitiveDomain, minimumSensitivity]) => ({
  id: `sensitivity_default_${sensitiveDomain}`,
  domain: "kernel_foundation",
  category: "sensitivity_default",
  title: `${sensitiveDomain} sensitivity default`,
  description: `${sensitiveDomain} data must be sensitive or more restrictive by default.`,
  metadata: {
    kind: "sensitivity_default",
    sensitiveDomain,
    minimumSensitivity,
  },
}));

export const KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY: readonly KernelV2FoundationKnowledge[] = [
  ...KERNEL_ENTITY_ADMISSION_LIBRARY,
  ...CONFIDENCE_SOURCE_PRIORS,
  ...MODEL_UPDATE_GOVERNANCE_LIBRARY,
  ...SENSITIVITY_DEFAULT_LIBRARY,
];
```

- [ ] **Step 4: Add the temporary public facade**

Create `index.ts`:

```ts
export {
  CONFIDENCE_SOURCE_PRIORS,
  KERNEL_ENTITY_ADMISSION_LIBRARY,
  KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY,
  MODEL_UPDATE_GOVERNANCE_LIBRARY,
  SENSITIVITY_DEFAULT_LIBRARY,
} from "./library";
export type {
  ConfidenceSourceKnowledge,
  ConfidenceSourceType,
  EntityAdmissionKnowledge,
  KernelEntityType,
  KernelV2FoundationKnowledge,
  KernelV2FoundationKnowledgeLibraryValidation,
  ModelUpdateGovernanceKnowledge,
  SensitivityDefaultKnowledge,
  SensitivityLevel,
} from "./types";

export function validateKernelV2FoundationKnowledgeLibrary() {
  return { ok: true, errors: [] as string[] };
}

export const validateLibrary = validateKernelV2FoundationKnowledgeLibrary;
```

This temporary function is only enough to make the public-shape test green. Task 6 replaces it after validator tests fail.

- [ ] **Step 5: Run the focused test and verify GREEN**

Run:

```bash
npx vitest run src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts
```

Expected: 2 tests pass.

- [ ] **Step 6: Commit the public Library shape**

Run:

```bash
git add src/core/kernel-v2-foundation-knowledge-library
git commit -m "feat: add K2 foundation knowledge data"
```

Expected: only the new Library directory is committed.

## Task 6: Drive Real Validation with Failing Tests

**Files:**

- Modify: `src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts`

- [ ] **Step 1: Import the Library item type**

Add:

```ts
import type { KernelV2FoundationKnowledge } from "./types";
```

- [ ] **Step 2: Add admission-gate validation tests**

```ts
test("rejects an entity with fewer than three independent consumers", () => {
  const source = KERNEL_ENTITY_ADMISSION_LIBRARY[0];
  const item = {
    ...source,
    metadata: { ...source.metadata, consumers: ["state", "goal"] },
  };

  const result = validateKernelV2FoundationKnowledgeLibrary({ library: [item] });

  expect(result.errors).toContain(`${item.id} must declare at least 3 unique consumers`);
});

test("rejects missing admission reasons and deletion impact", () => {
  const source = KERNEL_ENTITY_ADMISSION_LIBRARY[0];
  const item = {
    ...source,
    metadata: { ...source.metadata, whyNotModule: "", deletionImpact: "" },
  };

  const result = validateKernelV2FoundationKnowledgeLibrary({ library: [item] });

  expect(result.errors).toContain(`${item.id} must explain why it is not module data`);
  expect(result.errors).toContain(`${item.id} must define deletion impact`);
});
```

- [ ] **Step 3: Add confidence and governance validation tests**

```ts
test("rejects confidence priors outside zero to one", () => {
  const source = CONFIDENCE_SOURCE_PRIORS[0];
  const item = { ...source, metadata: { ...source.metadata, prior: 1.1 } };

  const result = validateKernelV2FoundationKnowledgeLibrary({ library: [item] });

  expect(result.errors).toContain(`${item.id} prior must be between 0 and 1`);
});

test("requires stable identity updates to use user confirmation", () => {
  const source = MODEL_UPDATE_GOVERNANCE_LIBRARY[0];
  const item = {
    ...source,
    metadata: { ...source.metadata, reviewMode: "automatic_policy" as const },
  };

  const result = validateKernelV2FoundationKnowledgeLibrary({ library: [item] });

  expect(result.errors).toContain("stable_identity must use user_confirmation");
});

test("requires sensitive defaults for health, wealth, and relationships", () => {
  const library = KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY.filter(
    (item) => item.id !== "sensitivity_default_health",
  );

  const result = validateKernelV2FoundationKnowledgeLibrary({ library });

  expect(result.errors).toContain("Missing sensitivity default: health");
});
```

- [ ] **Step 4: Add base-integrity tests**

```ts
test("rejects duplicate ids", () => {
  const duplicate = structuredClone(KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY[0]);
  const library: KernelV2FoundationKnowledge[] = [
    KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY[0],
    duplicate,
  ];

  expect(validateKernelV2FoundationKnowledgeLibrary({ library }).errors).toContain(
    `Duplicate knowledge id: ${duplicate.id}`,
  );
});

test("rejects category and metadata kind mismatch", () => {
  const source = CONFIDENCE_SOURCE_PRIORS[0];
  const item = {
    ...source,
    metadata: { ...source.metadata, kind: "entity_admission" },
  } as unknown as KernelV2FoundationKnowledge;

  expect(validateKernelV2FoundationKnowledgeLibrary({ library: [item] }).errors).toContain(
    `${item.id} category must match metadata kind`,
  );
});
```

- [ ] **Step 5: Verify RED for the intended reason**

Run:

```bash
npx vitest run src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts
```

Expected: the new validation tests fail because the temporary validator always returns success.

## Task 7: Implement the Minimum Deterministic Validator

**Files:**

- Create: `src/core/kernel-v2-foundation-knowledge-library/validate-library.ts`
- Modify: `src/core/kernel-v2-foundation-knowledge-library/index.ts`

- [ ] **Step 1: Implement validation without runtime behavior**

Create `validate-library.ts`:

```ts
import { KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY } from "./library";
import type {
  KernelV2FoundationKnowledge,
  KernelV2FoundationKnowledgeLibraryValidation,
  SensitiveDomain,
} from "./types";

type ValidationInput = {
  library?: readonly KernelV2FoundationKnowledge[];
};

const REQUIRED_SENSITIVE_DOMAINS: readonly SensitiveDomain[] = ["health", "wealth", "relationships"];

export function validateKernelV2FoundationKnowledgeLibrary(
  input: ValidationInput = {},
): KernelV2FoundationKnowledgeLibraryValidation {
  const library = input.library ?? KERNEL_V2_FOUNDATION_KNOWLEDGE_LIBRARY;
  const errors: string[] = [];
  const seenIds = new Set<string>();

  for (const item of library) {
    if (seenIds.has(item.id)) {
      errors.push(`Duplicate knowledge id: ${item.id}`);
    }
    seenIds.add(item.id);

    if (!item.id.trim() || !item.title.trim() || !item.description.trim()) {
      errors.push(`${item.id || "Knowledge item"} must define id, title, and description`);
    }

    if (item.category !== item.metadata.kind) {
      errors.push(`${item.id} category must match metadata kind`);
      continue;
    }

    if (item.metadata.kind === "entity_admission") {
      if (!item.metadata.whyNotModule.trim()) {
        errors.push(`${item.id} must explain why it is not module data`);
      }
      if (new Set(item.metadata.consumers).size < 3) {
        errors.push(`${item.id} must declare at least 3 unique consumers`);
      }
      if (!item.metadata.deletionImpact.trim()) {
        errors.push(`${item.id} must define deletion impact`);
      }
    }

    if (item.metadata.kind === "confidence_source" && (item.metadata.prior < 0 || item.metadata.prior > 1)) {
      errors.push(`${item.id} prior must be between 0 and 1`);
    }

    if (
      item.metadata.kind === "model_update_governance" &&
      item.metadata.targetClass === "stable_identity" &&
      item.metadata.reviewMode !== "user_confirmation"
    ) {
      errors.push("stable_identity must use user_confirmation");
    }
  }

  const sensitivityDomains = new Set(
    library.flatMap((item) => item.metadata.kind === "sensitivity_default" ? [item.metadata.sensitiveDomain] : []),
  );
  for (const domain of REQUIRED_SENSITIVE_DOMAINS) {
    if (!sensitivityDomains.has(domain)) {
      errors.push(`Missing sensitivity default: ${domain}`);
    }
  }

  return { ok: errors.length === 0, errors };
}

export const validateLibrary = validateKernelV2FoundationKnowledgeLibrary;
```

- [ ] **Step 2: Replace the temporary facade validator**

In `index.ts`, delete the temporary function and alias, then add:

```ts
export { validateKernelV2FoundationKnowledgeLibrary, validateLibrary } from "./validate-library";
```

- [ ] **Step 3: Run the focused tests and verify GREEN**

Run:

```bash
npx vitest run src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts
```

Expected: all Library tests pass.

- [ ] **Step 4: Commit the validator**

Run:

```bash
git add src/core/kernel-v2-foundation-knowledge-library
git commit -m "test: validate K2 foundation knowledge"
```

Expected: validator and test changes only.

## Task 8: Document Step 1 and Wire Its Test Command

**Files:**

- Create: `docs/KernelV2FoundationKnowledgeLibrary.md`
- Modify: `package.json`

- [ ] **Step 1: Write the Knowledge Library document**

Create `docs/KernelV2FoundationKnowledgeLibrary.md` with these exact sections and rules:

```markdown
# Kernel v2 Foundation Knowledge Library

Status: M7 Step 1 Current

## Purpose

This Library is the fixed governance knowledge for Kernel v2 Foundation. It defines which entities may enter Kernel, how evidence sources begin confidence evaluation, which model updates require confirmation, and the minimum sensitivity of health, wealth, and relationship data.

It is data, not an Engine, Contract, Prompt, AI capability, persistence model, or UI model.

## Coverage

The first version contains:

- 16 Kernel entity-admission records;
- 6 confidence source priors;
- 2 model-update governance records;
- 3 sensitivity defaults.

Every item contains `id`, `domain`, `category`, `title`, `description`, and typed `metadata`.

## Entity Admission Gate

Every admitted entity must explain why it cannot remain module data, list at least three independent core consumers, and state which core operating invariant fails when it is deleted.

## Confidence Policy

Source priors are initial policy values, not final confidence scores. Freshness, directness, corroboration, consistency, and sample adequacy remain required in later Contract and Engine steps.

## Model Update Governance

Stable Identity updates require user confirmation. Only low-risk, reversible dynamic Life State updates may later use a versioned automatic policy.

## Sensitivity Defaults

Health, wealth, and relationship data default to at least `sensitive`.

## Validation

`validateKernelV2FoundationKnowledgeLibrary()` checks base fields, unique IDs, metadata/category consistency, entity-admission reasons, three-consumer minimum, deletion impact, confidence-prior range, stable-Identity confirmation, and required sensitivity domains.

## Prohibited

- No Engine or Contract behavior.
- No state mutation or persistence.
- No ConversationState or currentStep changes.
- No LLM or external data call.
- No UI, page, island, or business-module behavior.
- No modification of M1-M6 Frozen modules.
```

- [ ] **Step 2: Add a focused npm script**

Add to `package.json` scripts:

```json
"test:m7:library": "vitest run src/core/kernel-v2-foundation-knowledge-library/kernel-v2-foundation-knowledge-library.test.ts"
```

- [ ] **Step 3: Run the Library test command**

Run:

```bash
npm run test:m7:library
```

Expected: all K2 Foundation Knowledge Library tests pass.

- [ ] **Step 4: Commit the Step 1 document and command**

Run:

```bash
git add docs/KernelV2FoundationKnowledgeLibrary.md package.json
git commit -m "docs: define K2 foundation knowledge library"
```

Expected: two-file commit.

## Task 9: Regenerate the Dashboard and Verify the MDS Gate

**Files:**

- Modify by generator: `docs/MilestoneDashboard.md`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/RMP-Development-Guide.md`

- [ ] **Step 1: Record completion of Step 1 without starting Step 2**

In the M7 Roadmap section, replace the current-step block with:

```markdown
Completed MDS Steps:

1. Knowledge Library

Allowed Next MDS Step:

2. Contract

Locked steps:

3. Engine
4. Unit Test
5. Integration Test
6. Architecture Review
7. Freeze
```

In Development Guide Part 12, change:

```markdown
Status: M7 Current — Knowledge Library only
```

to:

```markdown
Status: M7 Current — Knowledge Library complete; Contract next
```

This records the gate result only. Do not create any Contract file.

- [ ] **Step 2: Generate the Dashboard from M7 facts**

Run:

```bash
npm run gate -- M7
```

Expected command status: non-zero because Contract and all later M7 steps remain intentionally absent. Expected generated facts:

```text
M7 Library: PASS
M7 Contract: FAIL
M7 Gate: YELLOW
Allowed Next Step: M7 Kernel v2 Foundation — Contract
```

- [ ] **Step 3: Verify no forbidden M7 files were created**

Run:

```bash
test ! -e src/core/kernel-v2-foundation-contract
test ! -e src/core/kernel-v2-foundation-engine
test ! -e docs/KernelV2FoundationContract.md
```

Expected: exit 0.

- [ ] **Step 4: Run focused and frozen regressions**

Run:

```bash
npm run test:m7:library
npx vitest run scripts/check-milestone-gate.test.ts
npm run test:m1
npm run test:m6
npm run test:golden-dataset
npx tsc --noEmit
```

Expected:

- K2 Library tests pass.
- Milestone gate tests pass.
- M1 and M6 frozen regressions pass.
- Golden Dataset remains PASS at its governed threshold.
- TypeScript exits 0.

- [ ] **Step 5: Verify the exact change boundary**

Run:

```bash
git diff --check
git status --short
git diff --name-only 57d90414..HEAD
```

Expected: only the files listed in this plan are changed. No M1-M6 frozen path appears.

- [ ] **Step 6: Commit the generated Dashboard and governance status**

Run:

```bash
git add docs/MilestoneDashboard.md docs/RMP-Roadmap.md docs/RMP-Development-Guide.md
git commit -m "docs: advance M7 to foundation contract gate"
```

Expected: only the generated Dashboard and the two governance status documents are committed.

## Task 10: Final Architecture and Scope Review

**Files:**

- Verify: `docs/superpowers/specs/2026-07-16-rmp-life-os-kernel-v2-design.md`
- Verify: `docs/KernelV2FoundationKnowledgeLibrary.md`
- Verify: `src/core/kernel-v2-foundation-knowledge-library/**`
- Verify: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Confirm every Library item has the common Library fields**

Run:

```bash
rg -n "id:|domain:|category:|title:|description:|metadata:" src/core/kernel-v2-foundation-knowledge-library/library.ts
```

Expected: definitions or mapping output cover all six common fields.

- [ ] **Step 2: Confirm the Library contains no forbidden runtime behavior**

Run:

```bash
! rg -n "ConversationState|currentStep|fetch\(|openai|anthropic|gemini|SwiftUI|Repository|save\(" src/core/kernel-v2-foundation-knowledge-library
```

Expected: exit 0.

- [ ] **Step 3: Confirm the new allowed next step**

Run:

```bash
sed -n '/## Allowed Next Step/,$p' docs/MilestoneDashboard.md
```

Expected:

```text
## Allowed Next Step

- M7 Kernel v2 Foundation — Contract
```

with the two forbidden rules below it.

- [ ] **Step 4: Stop at the MDS boundary**

Do not write the Contract or Engine. Report that Knowledge Library is complete and that the next separately planned task is M7 Contract.
