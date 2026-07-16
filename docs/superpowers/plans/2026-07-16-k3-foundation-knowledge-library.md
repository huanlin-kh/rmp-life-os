# K3 Foundation Knowledge Library Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Open M7 as Kernel v3 Foundation and complete only MDS Step 1, a validated Knowledge Library for root admission, projections, confidence, World flow, model updates, sensitivity, and Life State transitions.

**Architecture:** M1-M6 remain frozen. M7 is the milestone identity for logical module K3 Foundation. The Library contains fixed policy knowledge only; it has no Contract, Engine, persistence, AI call, or state mutation. The generated Dashboard advances one MDS step at a time and must show Contract as next only after Library tests pass.

**Tech Stack:** TypeScript 5, Vitest 4, existing milestone-gate generator, Markdown governance documents.

---

## Scope

Implement:

- M7 governance identity: `Kernel v3 Foundation`.
- Step-aware generated `Allowed Next Step`.
- 16 Kernel root-admission records.
- Resource Availability Projection classification.
- 6 confidence-source priors.
- World-change relevance rule.
- 4 Life State transition rules.
- 2 model-update governance rules.
- 3 sensitivity defaults.
- Library validation and focused test command.

Do not implement:

- Contract or Engine files.
- `ResourceAvailabilitySnapshot` runtime projection.
- `LifeStateTransitionEngine` runtime logic.
- Event Ledger, Repository, Context Assembly, AI, external data, synchronization, UI, pages, or islands.
- Any M1-M6 Frozen change.

## File Map

Create:

- `docs/KernelV3FoundationKnowledgeLibrary.md`
- `src/core/kernel-v3-foundation-knowledge-library/types.ts`
- `src/core/kernel-v3-foundation-knowledge-library/library.ts`
- `src/core/kernel-v3-foundation-knowledge-library/validate-library.ts`
- `src/core/kernel-v3-foundation-knowledge-library/index.ts`
- `src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts`

Modify:

- `.gitignore`
- `scripts/check-milestone-gate.ts`
- `scripts/check-milestone-gate.test.ts`
- `docs/RMP-Roadmap.md`
- `docs/RMP-Development-Guide.md`
- `package.json`
- generated `docs/MilestoneDashboard.md`

Forbidden paths:

- `src/core/conversation-state/**`
- `src/core/engine-contract/**`
- `src/core/kernel/**`
- all M1-M6 Library, Contract, Engine, test, and milestone files.

## Task 1: Isolate Work in the SSD Repository

**Files:**

- Modify: `.gitignore`

- [ ] **Step 1: Verify `.worktrees` is not already ignored**

Run:

```bash
git check-ignore -q .worktrees
```

Expected: non-zero. If it already exits 0, leave `.gitignore` unchanged and continue to Step 5.

- [ ] **Step 2: Add the ignore rule**

Use `apply_patch` to append:

```gitignore
.worktrees/
```

- [ ] **Step 3: Verify the rule**

Run:

```bash
git check-ignore -q .worktrees
```

Expected: exit 0.

- [ ] **Step 4: Commit only `.gitignore`**

Run:

```bash
git commit --only .gitignore -m "chore: ignore local worktrees"
```

Expected: one-file commit. Existing staged user files remain staged in the original worktree.

- [ ] **Step 5: Create the isolated branch and worktree**

Run:

```bash
git worktree add .worktrees/k3-foundation-library -b codex/k3-foundation-library
```

Expected: worktree at `/Volumes/SSD/MyProjects/my-life-os真身/.worktrees/k3-foundation-library`.

- [ ] **Step 6: Verify the clean baseline inside the new worktree**

Run:

```bash
npm run test:m6
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: both pass. Stop if either baseline fails.

## Task 2: Write M7 Governance Tests First

**Files:**

- Modify: `scripts/check-milestone-gate.test.ts`

- [ ] **Step 1: Import the result type**

Update the existing local import to include:

```ts
import {
  checkMilestoneGate,
  inferCurrentMilestone,
  renderDashboard,
  type MilestoneGateResult,
} from "./check-milestone-gate";
```

- [ ] **Step 2: Add test-result builders**

Add below `makeRepo()`:

```ts
function milestoneResult(
  milestone: string,
  overrides: Partial<MilestoneGateResult> = {},
): MilestoneGateResult {
  return {
    milestone,
    gate: "LOCKED",
    status: "DO_NOT_START",
    library: "PENDING",
    contract: "PENDING",
    engine: "PENDING",
    unit: "PENDING",
    integration: "PENDING",
    architecture: "PENDING",
    freeze: "PENDING",
    failedItems: [],
    ...overrides,
  };
}

function greenM6(): MilestoneGateResult {
  return milestoneResult("M6", {
    gate: "GREEN",
    status: "READY_FOR_NEXT_MILESTONE",
    library: "PASS",
    contract: "PASS",
    engine: "PASS",
    unit: "PASS",
    integration: "PASS",
    architecture: "PASS",
    freeze: "PASS",
  });
}
```

- [ ] **Step 3: Preserve Closed Beta while M7 is locked**

Replace the existing M6 render test with:

```ts
test("keeps Closed Beta Preparation while M7 is locked", () => {
  const dashboard = renderDashboard([greenM6(), milestoneResult("M7")]);

  expect(dashboard).toContain("- Closed Beta Preparation");
  expect(dashboard).toContain("修改 M1-M6 Frozen 模块，除非 Exception Rule。");
});
```

- [ ] **Step 4: Add the RED test for K3 Knowledge Library**

```ts
test("opens M7 Kernel v3 Foundation Knowledge Library when M7 is active", () => {
  const dashboard = renderDashboard([
    greenM6(),
    milestoneResult("M7", {
      gate: "YELLOW",
      status: "KEEP_WORKING",
      library: "FAIL",
    }),
  ]);

  expect(dashboard).toContain("- M7 Kernel v3 Foundation — Knowledge Library");
  expect(dashboard).not.toContain("- Closed Beta Preparation");
});
```

- [ ] **Step 5: Add the RED sequential-gate test**

```ts
test("advances M7 to Contract only after the K3 Library passes", () => {
  const dashboard = renderDashboard([
    greenM6(),
    milestoneResult("M7", {
      gate: "YELLOW",
      status: "KEEP_WORKING",
      library: "PASS",
      contract: "FAIL",
    }),
  ]);

  expect(dashboard).toContain("- M7 Kernel v3 Foundation — Contract");
  expect(dashboard).not.toContain("- M7 Kernel v3 Foundation — Engine");
});
```

- [ ] **Step 6: Verify RED**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: the two new K3 assertions fail because the renderer still outputs Closed Beta Preparation.

## Task 3: Open M7 Without Touching Frozen Modules

**Files:**

- Modify: `scripts/check-milestone-gate.ts`
- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/RMP-Development-Guide.md`

- [ ] **Step 1: Replace the M7 specification**

Replace the M7 `Feedback` entry in `SPECS` with:

```ts
{
  id: "M7",
  name: "Kernel v3 Foundation",
  docs: {
    library: ["docs/KernelV3FoundationKnowledgeLibrary.md"],
    contract: ["docs/KernelV3FoundationContract.md"],
    freeze: "docs/Milestones/M7.md",
  },
  paths: {
    library: ["src/core/kernel-v3-foundation-knowledge-library"],
    contract: ["src/core/kernel-v3-foundation-contract/validate-kernel-v3-foundation-patch.ts"],
    engine: ["src/core/kernel-v3-foundation-engine/kernel-v3-foundation-engine.ts"],
  },
  tests: {
    library: [
      "src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts",
    ],
    contract: ["src/core/kernel-v3-foundation-contract/kernel-v3-foundation-contract.test.ts"],
    engine: ["src/core/kernel-v3-foundation-engine/kernel-v3-foundation-engine.test.ts"],
    unit: ["src/core/kernel-v3-foundation-engine/kernel-v3-foundation-engine.test.ts"],
    integration: ["tests/kernel/kernel-v3-foundation.integration.test.ts"],
    architecture: [
      "tests/kernel/architecture.acceptance.test.ts",
      "tests/kernel/kernel-v3-foundation-architecture.acceptance.test.ts",
    ],
  },
},
```

Future paths are gate declarations only. Do not create them in this plan.

- [ ] **Step 2: Add the sequential M7 label map**

Add above `renderDashboard`:

```ts
const M7_STEPS: ReadonlyArray<[
  keyof Pick<
    MilestoneGateResult,
    "library" | "contract" | "engine" | "unit" | "integration" | "architecture" | "freeze"
  >,
  string,
]> = [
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
  if (m6?.gate !== "GREEN") return undefined;

  const m7 = results.find((result) => result.milestone === "M7");
  if (!m7 || m7.gate === "LOCKED") return "Closed Beta Preparation";

  const next = M7_STEPS.find(([field]) => m7[field] !== "PASS");
  return next ? `M7 Kernel v3 Foundation — ${next[1]}` : "M7 Kernel v3 Foundation — Freeze Complete";
}
```

- [ ] **Step 3: Use the generated next-step value**

Replace the hard-coded M6 Allowed Next Step block with:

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

- [ ] **Step 4: Verify GREEN**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: all milestone-gate tests pass.

- [ ] **Step 5: Record the governance decision in Roadmap**

Replace the Closed Beta status with:

```markdown
Status: Deferred by the 2026-07-16 Kernel v3 governance decision
```

Replace the M7 section with:

```markdown
## M7: Kernel v3 Foundation

Logical module: K3 Foundation

Status: Current

Current MDS Step:

1. Knowledge Library

Locked steps:

2. Contract
3. Engine
4. Unit Test
5. Integration Test
6. Architecture Review
7. Freeze

Rules:

- Kernel v3 extends the frozen M1 Kernel.
- M1-M6 Frozen modules remain unchanged unless the Exception Rule applies.
- Only K3 Foundation Knowledge Library is currently allowed.
- Contract and Engine work remain forbidden.
```

Update the Release Path to:

```text
M1-M6 Freeze
↓
M7 Kernel v3 Foundation
↓
Kernel v3 follow-on milestones
↓
Closed Beta Preparation resumes
↓
Closed Beta
↓
Open Beta
↓
V1.0
```

- [ ] **Step 6: Register v3 in the Development Guide**

Add before the final principle:

```markdown
## Part 12: Kernel v3 Evolution

Status: M7 Current — Knowledge Library only

Authority:

- Architecture: `docs/superpowers/specs/2026-07-16-rmp-life-os-kernel-v3-design.md`
- Current module: K3 Foundation
- Milestone identity: M7

Rules:

- Kernel v3 is a compatible extension of the frozen M1 Kernel.
- M7 follows the full MDS sequence.
- Only the generated Dashboard Allowed Next Step may be developed.
- Entity, Engine, Projection, and Infrastructure remain separate.
- No UI, page, island, LLM, persistence implementation, or remote synchronization belongs to Step 1.
```

- [ ] **Step 7: Commit only governance files**

Run:

```bash
git add scripts/check-milestone-gate.ts scripts/check-milestone-gate.test.ts docs/RMP-Roadmap.md docs/RMP-Development-Guide.md
git commit -m "docs: open M7 Kernel v3 foundation"
```

Expected: exactly four files committed.

## Task 4: Write the Library Contract Test Before Data

**Files:**

- Create: `src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts`

- [ ] **Step 1: Create the failing test**

```ts
import { describe, expect, test } from "vitest";

import {
  CONFIDENCE_SOURCE_LIBRARY,
  KERNEL_ROOT_ADMISSION_LIBRARY,
  KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY,
  LIFE_STATE_TRANSITION_RULE_LIBRARY,
  MODEL_UPDATE_GOVERNANCE_LIBRARY,
  PROJECTION_CLASSIFICATION_LIBRARY,
  SENSITIVITY_DEFAULT_LIBRARY,
  WORLD_FLOW_RULE_LIBRARY,
  validateKernelV3FoundationKnowledgeLibrary,
  validateLibrary,
} from "./index";

describe("Kernel v3 Foundation Knowledge Library", () => {
  test("exports every fixed knowledge category", () => {
    expect(KERNEL_ROOT_ADMISSION_LIBRARY).toHaveLength(16);
    expect(PROJECTION_CLASSIFICATION_LIBRARY).toHaveLength(1);
    expect(CONFIDENCE_SOURCE_LIBRARY).toHaveLength(6);
    expect(WORLD_FLOW_RULE_LIBRARY).toHaveLength(1);
    expect(LIFE_STATE_TRANSITION_RULE_LIBRARY).toHaveLength(4);
    expect(MODEL_UPDATE_GOVERNANCE_LIBRARY).toHaveLength(2);
    expect(SENSITIVITY_DEFAULT_LIBRARY).toHaveLength(3);
    expect(KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY).toHaveLength(33);
  });

  test("passes canonical validation", () => {
    expect(validateKernelV3FoundationKnowledgeLibrary()).toEqual({ ok: true, errors: [] });
    expect(validateLibrary()).toEqual({ ok: true, errors: [] });
  });
});
```

- [ ] **Step 2: Verify RED**

Run:

```bash
npx vitest run src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts
```

Expected: FAIL because `./index` does not exist.

## Task 5: Define Knowledge Types and Fixed Data

**Files:**

- Create: `src/core/kernel-v3-foundation-knowledge-library/types.ts`
- Create: `src/core/kernel-v3-foundation-knowledge-library/library.ts`
- Create: `src/core/kernel-v3-foundation-knowledge-library/index.ts`

- [ ] **Step 1: Define discriminated knowledge types**

Create `types.ts`:

```ts
export type KernelKnowledgeCategory =
  | "root_entity_admission"
  | "projection_classification"
  | "confidence_source"
  | "world_flow_rule"
  | "life_state_transition_rule"
  | "model_update_governance"
  | "sensitivity_default";

export type KernelRootEntityType =
  | "identity_profile" | "life_state_snapshot" | "world_observation" | "meaning"
  | "goal" | "decision" | "action" | "feedback" | "reflection" | "experience"
  | "memory" | "model_update_proposal" | "life_context_snapshot" | "kernel_event"
  | "confidence_assessment" | "causal_link";

export type ConfidenceSourceType =
  | "self_report" | "behavior" | "sensor" | "external_verified"
  | "human_observation" | "ai_inference";

export type KnowledgeMetadata =
  | { kind: "root_entity_admission"; entityType: KernelRootEntityType; whyNotModule: string; consumers: readonly string[]; deletionImpact: string }
  | { kind: "projection_classification"; projectionType: "resource_availability"; sourceRoots: readonly KernelRootEntityType[]; rebuildable: boolean }
  | { kind: "confidence_source"; sourceType: ConfidenceSourceType; prior: number }
  | { kind: "world_flow_rule"; trigger: "world_change"; requiredNext: "relevance_evaluation"; decisionMayFollowOnlyAfterRelevance: true }
  | { kind: "life_state_transition_rule"; rule: "evidence_required" | "confidence_required" | "stable_change_confirmation" | "cse_commit_required" }
  | { kind: "model_update_governance"; targetClass: "stable_identity" | "dynamic_life_state"; reviewMode: "user_confirmation" | "automatic_policy" }
  | { kind: "sensitivity_default"; sensitiveDomain: "health" | "wealth" | "relationships"; minimumSensitivity: "sensitive" };

export interface KernelV3FoundationKnowledge {
  id: string;
  domain: "kernel_foundation";
  category: KernelKnowledgeCategory;
  title: string;
  description: string;
  metadata: KnowledgeMetadata;
}

export interface KernelV3FoundationKnowledgeValidation {
  ok: boolean;
  errors: string[];
}
```

- [ ] **Step 2: Add the 16 root-admission definitions**

Create `library.ts` with imports and this complete table:

```ts
import type { KernelRootEntityType, KernelV3FoundationKnowledge } from "./types";

const ROOTS: ReadonlyArray<[KernelRootEntityType, string, readonly string[], string]> = [
  ["identity_profile", "Shared stable user model", ["state", "goal", "life_context", "ai", "learning"], "Long-term user understanding fails"],
  ["life_state_snapshot", "Cross-domain current-state truth", ["goal", "decision", "action", "life_context", "ai"], "Current position cannot be determined"],
  ["world_observation", "Shared source-governed external fact", ["goal", "decision", "life_context", "prediction"], "World interaction loses evidence"],
  ["meaning", "Shared purpose and value root", ["goal", "decision", "life_context", "ai"], "Goals lose purpose alignment"],
  ["goal", "Shared direction root", ["decision", "action", "learning", "life_context"], "The life loop loses direction"],
  ["decision", "Shared choice-prediction-outcome record", ["goal", "action", "feedback", "learning"], "Decision quality cannot be learned"],
  ["action", "Shared bridge from intent to reality", ["goal", "feedback", "state", "learning"], "The execution loop cannot operate"],
  ["feedback", "Shared expected-versus-observed result", ["action", "decision", "experience", "state"], "Outcomes cannot be sensed"],
  ["reflection", "Auditable interpretation boundary", ["experience", "memory", "causal", "ai"], "Explanations cannot be challenged"],
  ["experience", "Reusable factual learning unit", ["memory", "identity", "state", "life_context"], "History cannot become learning"],
  ["memory", "Durable reusable pattern", ["decision", "action", "life_context", "ai"], "Long-term personalized learning fails"],
  ["model_update_proposal", "Safety boundary from learning to mutation", ["identity", "state", "learning", "audit"], "Model evolution becomes unsafe"],
  ["life_context_snapshot", "Request-scoped AI fact boundary", ["reasoning", "prediction", "router", "audit"], "AI becomes context-free chat"],
  ["kernel_event", "Immutable cross-domain change fact", ["projection", "version", "audit", "causal"], "Change cannot be replayed or explained"],
  ["confidence_assessment", "Shared evidence reliability semantics", ["state", "decision", "life_context", "ai"], "Evidence reliability cannot be distinguished"],
  ["causal_link", "Shared causal hypothesis representation", ["state", "decision", "learning", "prediction"], "Causal understanding cannot accumulate"],
];

export const KERNEL_ROOT_ADMISSION_LIBRARY: readonly KernelV3FoundationKnowledge[] = ROOTS.map(
  ([entityType, whyNotModule, consumers, deletionImpact]) => ({
    id: `root_${entityType}`,
    domain: "kernel_foundation",
    category: "root_entity_admission",
    title: entityType,
    description: deletionImpact,
    metadata: { kind: "root_entity_admission", entityType, whyNotModule, consumers, deletionImpact },
  }),
);
```

- [ ] **Step 3: Add Projection, Confidence, World, and Transition knowledge**

Continue `library.ts`:

```ts
export const PROJECTION_CLASSIFICATION_LIBRARY: readonly KernelV3FoundationKnowledge[] = [{
  id: "projection_resource_availability",
  domain: "kernel_foundation",
  category: "projection_classification",
  title: "Resource Availability Projection",
  description: "Rebuildable from Identity, Life State, and World; never a canonical root.",
  metadata: {
    kind: "projection_classification",
    projectionType: "resource_availability",
    sourceRoots: ["identity_profile", "life_state_snapshot", "world_observation"],
    rebuildable: true,
  },
}];

const CONFIDENCE_PRIORS = [
  ["self_report", 0.5], ["behavior", 0.9], ["sensor", 0.9],
  ["external_verified", 0.85], ["human_observation", 0.65], ["ai_inference", 0.35],
] as const;

export const CONFIDENCE_SOURCE_LIBRARY: readonly KernelV3FoundationKnowledge[] = CONFIDENCE_PRIORS.map(
  ([sourceType, prior]) => ({
    id: `confidence_${sourceType}`,
    domain: "kernel_foundation",
    category: "confidence_source",
    title: sourceType,
    description: "Versioned source prior; final confidence also requires context dimensions.",
    metadata: { kind: "confidence_source", sourceType, prior },
  }),
);

export const WORLD_FLOW_RULE_LIBRARY: readonly KernelV3FoundationKnowledge[] = [{
  id: "world_change_requires_relevance",
  domain: "kernel_foundation",
  category: "world_flow_rule",
  title: "World change relevance gate",
  description: "A World change reaches Decision only after relevance evaluation.",
  metadata: {
    kind: "world_flow_rule",
    trigger: "world_change",
    requiredNext: "relevance_evaluation",
    decisionMayFollowOnlyAfterRelevance: true,
  },
}];

const TRANSITION_RULES = [
  ["evidence_required", "Every State change references evidence"],
  ["confidence_required", "Every State change references confidence"],
  ["stable_change_confirmation", "Stable or high-risk effects require confirmation"],
  ["cse_commit_required", "Only CSE may commit an accepted State transition"],
] as const;

export const LIFE_STATE_TRANSITION_RULE_LIBRARY: readonly KernelV3FoundationKnowledge[] = TRANSITION_RULES.map(
  ([rule, description]) => ({
    id: `life_state_transition_${rule}`,
    domain: "kernel_foundation",
    category: "life_state_transition_rule",
    title: rule,
    description,
    metadata: { kind: "life_state_transition_rule", rule },
  }),
);
```

- [ ] **Step 4: Add model-update and sensitivity knowledge, then compose**

Continue `library.ts`:

```ts
export const MODEL_UPDATE_GOVERNANCE_LIBRARY: readonly KernelV3FoundationKnowledge[] = [
  {
    id: "model_update_stable_identity",
    domain: "kernel_foundation",
    category: "model_update_governance",
    title: "Stable Identity update",
    description: "Stable Identity changes require user confirmation.",
    metadata: { kind: "model_update_governance", targetClass: "stable_identity", reviewMode: "user_confirmation" },
  },
  {
    id: "model_update_dynamic_life_state",
    domain: "kernel_foundation",
    category: "model_update_governance",
    title: "Dynamic Life State update",
    description: "Low-risk reversible State changes may use automatic policy.",
    metadata: { kind: "model_update_governance", targetClass: "dynamic_life_state", reviewMode: "automatic_policy" },
  },
];

const SENSITIVE_DOMAINS = ["health", "wealth", "relationships"] as const;
export const SENSITIVITY_DEFAULT_LIBRARY: readonly KernelV3FoundationKnowledge[] = SENSITIVE_DOMAINS.map(
  (sensitiveDomain) => ({
    id: `sensitivity_${sensitiveDomain}`,
    domain: "kernel_foundation",
    category: "sensitivity_default",
    title: `${sensitiveDomain} sensitivity`,
    description: `${sensitiveDomain} defaults to sensitive or more restrictive.`,
    metadata: { kind: "sensitivity_default", sensitiveDomain, minimumSensitivity: "sensitive" },
  }),
);

export const KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY: readonly KernelV3FoundationKnowledge[] = [
  ...KERNEL_ROOT_ADMISSION_LIBRARY,
  ...PROJECTION_CLASSIFICATION_LIBRARY,
  ...CONFIDENCE_SOURCE_LIBRARY,
  ...WORLD_FLOW_RULE_LIBRARY,
  ...LIFE_STATE_TRANSITION_RULE_LIBRARY,
  ...MODEL_UPDATE_GOVERNANCE_LIBRARY,
  ...SENSITIVITY_DEFAULT_LIBRARY,
];
```

- [ ] **Step 5: Add a temporary facade and verify the public shape**

Create `index.ts`:

```ts
export * from "./library";
export type * from "./types";

export function validateKernelV3FoundationKnowledgeLibrary() {
  return { ok: true, errors: [] as string[] };
}

export const validateLibrary = validateKernelV3FoundationKnowledgeLibrary;
```

Run:

```bash
npx vitest run src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts
```

Expected: 2 tests pass.

- [ ] **Step 6: Commit the fixed data shape**

Run:

```bash
git add src/core/kernel-v3-foundation-knowledge-library
git commit -m "feat: add K3 foundation knowledge data"
```

## Task 6: Write Validator Tests Before the Validator

**Files:**

- Modify: `src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts`

- [ ] **Step 1: Import the knowledge item type**

Add below the existing imports:

```ts
import type { KernelV3FoundationKnowledge } from "./types";
```

- [ ] **Step 2: Add root and projection boundary tests**

```ts
test("rejects a root with fewer than three unique consumers", () => {
  const source = KERNEL_ROOT_ADMISSION_LIBRARY[0];
  const item = {
    ...source,
    metadata: { ...source.metadata, consumers: ["state", "goal"] },
  } as unknown as KernelV3FoundationKnowledge;
  const result = validateKernelV3FoundationKnowledgeLibrary({ library: [item] });
  expect(result.errors).toContain(`${item.id} must declare at least 3 unique consumers`);
});

test("requires Resource Availability to remain rebuildable", () => {
  const source = PROJECTION_CLASSIFICATION_LIBRARY[0];
  const item = {
    ...source,
    metadata: { ...source.metadata, rebuildable: false },
  } as unknown as KernelV3FoundationKnowledge;
  const result = validateKernelV3FoundationKnowledgeLibrary({ library: [item] });
  expect(result.errors).toContain("resource_availability must remain a rebuildable projection");
});
```

- [ ] **Step 3: Add World and transition-rule tests**

```ts
test("requires World change relevance before Decision", () => {
  const library = KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY.filter(
    (item) => item.id !== "world_change_requires_relevance",
  );
  const result = validateKernelV3FoundationKnowledgeLibrary({ library });
  expect(result.errors).toContain("Missing World change relevance rule");
});

test("requires every Life State transition rule", () => {
  const library = KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY.filter(
    (item) => item.id !== "life_state_transition_cse_commit_required",
  );
  const result = validateKernelV3FoundationKnowledgeLibrary({ library });
  expect(result.errors).toContain("Missing Life State transition rule: cse_commit_required");
});
```

- [ ] **Step 4: Add confidence and stable-update tests**

```ts
test("rejects confidence priors outside zero to one", () => {
  const source = CONFIDENCE_SOURCE_LIBRARY[0];
  const item = {
    ...source,
    metadata: { ...source.metadata, prior: 1.1 },
  } as unknown as KernelV3FoundationKnowledge;
  const result = validateKernelV3FoundationKnowledgeLibrary({ library: [item] });
  expect(result.errors).toContain(`${item.id} prior must be between 0 and 1`);
});

test("requires stable Identity to use user confirmation", () => {
  const source = MODEL_UPDATE_GOVERNANCE_LIBRARY[0];
  const item = {
    ...source,
    metadata: { ...source.metadata, reviewMode: "automatic_policy" },
  } as unknown as KernelV3FoundationKnowledge;
  const result = validateKernelV3FoundationKnowledgeLibrary({ library: [item] });
  expect(result.errors).toContain("stable_identity must use user_confirmation");
});
```

- [ ] **Step 5: Add base-integrity and sensitivity tests**

```ts
test("rejects duplicate knowledge ids", () => {
  const item = KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY[0];
  const result = validateKernelV3FoundationKnowledgeLibrary({ library: [item, item] });
  expect(result.errors).toContain(`Duplicate knowledge id: ${item.id}`);
});

test("requires all three sensitivity defaults", () => {
  const library = KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY.filter(
    (item) => item.id !== "sensitivity_health",
  );
  const result = validateKernelV3FoundationKnowledgeLibrary({ library });
  expect(result.errors).toContain("Missing sensitivity default: health");
});
```

- [ ] **Step 6: Verify RED**

Run:

```bash
npx vitest run src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts
```

Expected: new tests fail because the temporary validator always returns success.

## Task 7: Implement Deterministic Library Validation

**Files:**

- Create: `src/core/kernel-v3-foundation-knowledge-library/validate-library.ts`
- Modify: `src/core/kernel-v3-foundation-knowledge-library/index.ts`

- [ ] **Step 1: Implement the validator**

Create `validate-library.ts`:

```ts
import { KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY } from "./library";
import type { KernelV3FoundationKnowledge, KernelV3FoundationKnowledgeValidation } from "./types";

type ValidationInput = { library?: readonly KernelV3FoundationKnowledge[] };
const REQUIRED_TRANSITIONS = [
  "evidence_required", "confidence_required", "stable_change_confirmation", "cse_commit_required",
] as const;
const REQUIRED_SENSITIVE = ["health", "wealth", "relationships"] as const;

export function validateKernelV3FoundationKnowledgeLibrary(
  input: ValidationInput = {},
): KernelV3FoundationKnowledgeValidation {
  const library = input.library ?? KERNEL_V3_FOUNDATION_KNOWLEDGE_LIBRARY;
  const errors: string[] = [];
  const seen = new Set<string>();

  for (const item of library) {
    if (seen.has(item.id)) errors.push(`Duplicate knowledge id: ${item.id}`);
    seen.add(item.id);

    if (!item.id.trim() || !item.title.trim() || !item.description.trim()) {
      errors.push(`${item.id || "Knowledge item"} must define id, title, and description`);
    }
    if (item.category !== item.metadata.kind) {
      errors.push(`${item.id} category must match metadata kind`);
      continue;
    }
    if (item.metadata.kind === "root_entity_admission") {
      if (!item.metadata.whyNotModule.trim()) errors.push(`${item.id} must explain why it is not module data`);
      if (new Set(item.metadata.consumers).size < 3) errors.push(`${item.id} must declare at least 3 unique consumers`);
      if (!item.metadata.deletionImpact.trim()) errors.push(`${item.id} must define deletion impact`);
    }
    if (
      item.metadata.kind === "projection_classification" &&
      item.metadata.projectionType === "resource_availability" &&
      item.metadata.rebuildable !== true
    ) errors.push("resource_availability must remain a rebuildable projection");
    if (item.metadata.kind === "confidence_source" && (item.metadata.prior < 0 || item.metadata.prior > 1)) {
      errors.push(`${item.id} prior must be between 0 and 1`);
    }
    if (
      item.metadata.kind === "model_update_governance" &&
      item.metadata.targetClass === "stable_identity" &&
      item.metadata.reviewMode !== "user_confirmation"
    ) errors.push("stable_identity must use user_confirmation");
  }

  if (!library.some((item) => item.metadata.kind === "world_flow_rule")) {
    errors.push("Missing World change relevance rule");
  }
  const transitions = new Set(library.flatMap((item) =>
    item.metadata.kind === "life_state_transition_rule" ? [item.metadata.rule] : [],
  ));
  for (const rule of REQUIRED_TRANSITIONS) {
    if (!transitions.has(rule)) errors.push(`Missing Life State transition rule: ${rule}`);
  }
  const sensitive = new Set(library.flatMap((item) =>
    item.metadata.kind === "sensitivity_default" ? [item.metadata.sensitiveDomain] : [],
  ));
  for (const domain of REQUIRED_SENSITIVE) {
    if (!sensitive.has(domain)) errors.push(`Missing sensitivity default: ${domain}`);
  }

  return { ok: errors.length === 0, errors };
}

export const validateLibrary = validateKernelV3FoundationKnowledgeLibrary;
```

- [ ] **Step 2: Export the real validator**

Replace the temporary function in `index.ts` with:

```ts
export { validateKernelV3FoundationKnowledgeLibrary, validateLibrary } from "./validate-library";
```

- [ ] **Step 3: Verify GREEN**

Run:

```bash
npx vitest run src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts
```

Expected: all tests pass.

- [ ] **Step 4: Commit validator and tests**

Run:

```bash
git add src/core/kernel-v3-foundation-knowledge-library
git commit -m "test: validate K3 foundation knowledge"
```

## Task 8: Document the Library and Add Its Command

**Files:**

- Create: `docs/KernelV3FoundationKnowledgeLibrary.md`
- Modify: `package.json`

- [ ] **Step 1: Create the Library document**

```markdown
# Kernel v3 Foundation Knowledge Library

Status: M7 Step 1 Current

## Purpose

This fixed Library governs Kernel root admission, rebuildable projections, confidence source priors, World-change flow, Life State transitions, model updates, and minimum sensitivity. It is data and validation only.

## Coverage

- 16 root-entity admission records
- 1 Resource Availability Projection classification
- 6 confidence-source priors
- 1 World-change relevance rule
- 4 Life State transition rules
- 2 model-update governance rules
- 3 sensitivity defaults

Every item has `id`, `domain`, `category`, `title`, `description`, and typed `metadata`.

## Invariants

- Every root explains why it is not module data, names three independent consumers, and defines deletion impact.
- Resource Availability remains rebuildable from Identity, Life State, and World.
- World change reaches Decision only after relevance evaluation.
- Life State changes require evidence, confidence, transition policy, and CSE commit.
- Stable Identity changes require user confirmation.
- Health, wealth, and relationship data default to at least sensitive.

## Prohibited

- No Contract or Engine behavior.
- No persistence, state mutation, ConversationState, currentStep, LLM, UI, page, island, or business-module behavior.
- No M1-M6 Frozen modification.
```

- [ ] **Step 2: Add the focused package script**

Add to `package.json` scripts:

```json
"test:m7:library": "vitest run src/core/kernel-v3-foundation-knowledge-library/kernel-v3-foundation-knowledge-library.test.ts"
```

- [ ] **Step 3: Verify the command**

Run:

```bash
npm run test:m7:library
```

Expected: all K3 Library tests pass.

- [ ] **Step 4: Commit documentation and command**

Run:

```bash
git add docs/KernelV3FoundationKnowledgeLibrary.md package.json
git commit -m "docs: define K3 foundation knowledge library"
```

## Task 9: Regenerate the Dashboard and Stop at Contract

**Files:**

- Modify: `docs/RMP-Roadmap.md`
- Modify: `docs/RMP-Development-Guide.md`
- Modify by generator: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Record Step 1 completion**

Replace the M7 current-step block in Roadmap with:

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

Change Development Guide Part 12 status to:

```markdown
Status: M7 Current — Knowledge Library complete; Contract next
```

- [ ] **Step 2: Regenerate the Dashboard**

Run:

```bash
npm run gate -- M7
```

Expected: non-zero because Contract and later steps remain absent. Generated Dashboard must show M7 Library PASS, M7 Gate YELLOW, and `Allowed Next Step: M7 Kernel v3 Foundation — Contract`.

- [ ] **Step 3: Prove forbidden implementation is absent**

Run:

```bash
test ! -e src/core/kernel-v3-foundation-contract
test ! -e src/core/kernel-v3-foundation-engine
test ! -e docs/KernelV3FoundationContract.md
```

Expected: exit 0.

- [ ] **Step 4: Run all applicable verification**

Run:

```bash
npm run test:m7:library
npx vitest run scripts/check-milestone-gate.test.ts
npm run test:m1
npm run test:m6
npm run test:golden-dataset
npx tsc --noEmit
```

Expected: every command passes; Golden Dataset remains at its governed passing threshold.

- [ ] **Step 5: Verify the change boundary**

Run:

```bash
git diff --check
git diff --name-only e96559b8..HEAD
! git diff --name-only e96559b8..HEAD | rg '^src/core/(conversation-state|engine-contract|kernel)/'
```

Expected: only files listed by this plan; forbidden-path check exits 0.

- [ ] **Step 6: Commit the generated gate state**

Run:

```bash
git add docs/MilestoneDashboard.md docs/RMP-Roadmap.md docs/RMP-Development-Guide.md
git commit -m "docs: advance M7 to K3 foundation contract gate"
```

## Task 10: Final Step-1 Review

**Files:**

- Verify: `docs/KernelV3FoundationKnowledgeLibrary.md`
- Verify: `src/core/kernel-v3-foundation-knowledge-library/**`
- Verify: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Confirm no prohibited runtime concepts exist**

Run:

```bash
! rg -n "ConversationState|currentStep|fetch\(|openai|anthropic|gemini|SwiftUI|Repository|save\(" src/core/kernel-v3-foundation-knowledge-library
```

Expected: exit 0.

- [ ] **Step 2: Confirm the exact next gate**

Run:

```bash
sed -n '/## Allowed Next Step/,$p' docs/MilestoneDashboard.md
```

Expected: `M7 Kernel v3 Foundation — Contract`, followed by both forbidden rules.

- [ ] **Step 3: Stop**

Do not create a Contract or Engine. Contract requires a separately reviewed plan after Dashboard authorization.
