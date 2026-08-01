# EF0-A2 Planning Application Contract Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Establish the versioned, machine-verifiable Planning Application Contract that is the only UI-facing Planning protocol, while stopping before Application Session, runtime dispatch, UI migration, persistence, AI execution, and EF0-A3.

**Architecture:** TypeScript types and JSON Schema are the protocol authority. Swift provides a fail-closed Codable mirror proved against shared valid and invalid fixtures. The Contract carries semantic Intent, side-effect-free Query, exhaustive public outcomes, and read-only presentation ViewState; it contains no runtime handler, Coordinator construction, Domain transition, Repository, storage, provider, or Prompt behavior.

**Tech Stack:** TypeScript 5, JSON Schema Draft 2020-12, Vitest 4, Swift Codable, Xcode/iOS Debug Build, repository Milestone Gate.

---

## Scope and execution prerequisites

This plan implements only the Dashboard entry:

```text
EF0-A2 Application Contract only
```

It deliberately does not add the future Phase1 Intent variants from the
approved Minimum Evolution Loop design. Those variants require a separately
authorized module after EF0-A2–A5. EF0-A2 defines the stable generic Planning
boundary that later work will extend by versioned Contract evolution.

The repository root currently contains unrelated modified and staged files plus
an untracked EF0-A2 candidate draft. Do not implement this plan in that dirty
root. Use an isolated worktree based on the governed EF0-A2 baseline commit
`fdd851d5d38f7449fa28f0105bde3af57316fbfc`.
The existing untracked draft is review input only; do not copy it blindly or
delete it.

### Approved implementation allowlist

Only these files may differ from baseline
`fdd851d5d38f7449fa28f0105bde3af57316fbfc`:

- `docs/EngineeringFoundation/EF0-A2-Human-Authorization-Record.md`
- `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- `docs/EngineeringFoundation/EF0-A2-Planning-Application-Contract.md`
- `docs/EngineeringFoundation/EF0-A2-Contract-Validation-Report.md`
- `docs/TaskPackages/EF0-A2-Application-Contract-Authorization-Request.md`
- `docs/MilestoneDashboard.md` (generated only)
- `scripts/check-milestone-gate.ts`
- `scripts/check-milestone-gate.test.ts`
- `src/core/planning-application-contract/index.ts`
- `src/core/planning-application-contract/types.ts`
- `src/core/planning-application-contract/validate.ts`
- `src/core/planning-application-contract/schema.json`
- `src/core/planning-application-contract/fixtures/v1.valid.json`
- `src/core/planning-application-contract/fixtures/v1.invalid.json`
- `mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift`
- `tests/kernel/ef0-a2-application-contract/application-contract.test.ts`
- `tests/kernel/ef0-a2-application-contract/main.swift`

All Product Views/ViewModels, PlanningCoordinator, Domain Commands/Events,
Repository, SwiftData, `UserDefaults`, file storage, AI Services, providers,
prompts, Kernel/CSE, M1–M6 files, Roadmap, FreezePolicy, and M7 files are
protected and must have zero diff.

## Target file structure

```text
docs/EngineeringFoundation/
├── EF0-A2-Human-Authorization-Record.md
├── EF0-A2-Planning-Application-Contract.md
├── EF0-A2-Contract-Validation-Report.md
└── FoundationTaskAuthorizationRegistry.json
docs/TaskPackages/
└── EF0-A2-Application-Contract-Authorization-Request.md
src/core/planning-application-contract/
├── index.ts
├── types.ts
├── validate.ts
├── schema.json
└── fixtures/
    ├── v1.valid.json
    └── v1.invalid.json
mylifeos/mylifeos/Application/Planning/
└── PlanningApplicationContract.swift
tests/kernel/ef0-a2-application-contract/
├── application-contract.test.ts
└── main.swift
```

Responsibilities:

- Contract specification owns vocabulary, variants, permission matrix, public
  error semantics, and explicit non-scope.
- `types.ts` owns TypeScript compile-time meaning.
- `schema.json` owns serialized wire shape with closed objects.
- `validate.ts` performs boundary-shape validation only.
- fixtures are the cross-language protocol corpus.
- Swift mirrors serialized meaning and fails closed on unknown keys/variants.
- Vitest proves Contract behavior, schema closure, fixture parity, Query purity,
  and forbidden dependency absence.
- Validation Report records evidence but does not close EF0-A2 or authorize
  EF0-A3.

---

### Task 1: Create the isolated EF0-A2 worktree and prove the baseline

**Files:**
- No repository file changes

- [ ] **Step 1: Confirm the approved baseline exists and the root is dirty**

Run:

```bash
git cat-file -e fdd851d5d38f7449fa28f0105bde3af57316fbfc^{commit}
git status --short
```

Expected: the first command exits `0`; the status output shows pre-existing
changes in the root workspace.

- [ ] **Step 2: Confirm the repository-local worktree directory is ignored**

Run:

```bash
git check-ignore -q .worktrees
```

Expected: exit `0`. If it does not, stop; do not create a worktree or edit
`.gitignore` because `.gitignore` is outside this task's allowlist.

- [ ] **Step 3: Create the isolated branch and worktree**

Run:

```bash
git worktree add .worktrees/ef0-a2-contract-v2 -b codex/ef0-a2-contract-v2 \
  fdd851d5d38f7449fa28f0105bde3af57316fbfc
```

Expected: a clean worktree on `codex/ef0-a2-contract-v2` at
`fdd851d5d38f7449fa28f0105bde3af57316fbfc`.

- [ ] **Step 4: Verify the isolated baseline**

Run from `.worktrees/ef0-a2-contract-v2`:

```bash
git status --short
git rev-parse HEAD
pnpm install --frozen-lockfile --ignore-scripts
```

Expected: status is empty; HEAD is
`fdd851d5d38f7449fa28f0105bde3af57316fbfc`; dependency installation exits `0`
without changing tracked files.

- [ ] **Step 5: Record the clean starting state outside Git history**

Run:

```bash
git diff --quiet
git diff --cached --quiet
```

Expected: both commands exit `0`. Do not commit an empty baseline commit.

---

### Task 2: Reconcile and activate the exact EF0-A2 governance record

**Files:**
- Create: `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- Create: `docs/EngineeringFoundation/EF0-A2-Human-Authorization-Record.md`
- Create: `docs/TaskPackages/EF0-A2-Application-Contract-Authorization-Request.md`
- Modify: `scripts/check-milestone-gate.test.ts`
- Modify: `scripts/check-milestone-gate.ts`
- Modify generated: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Write failing Gate tests for the exact EF0-A2 record**

Add these constants and factory to `scripts/check-milestone-gate.test.ts`:

```ts
const EF0_A2_BASELINE = "fdd851d5d38f7449fa28f0105bde3af57316fbfc";
const AUTHORIZED_EF0_A2_STEP = "EF0-A2 Application Contract only";
const NO_AUTHORIZED_FOUNDATION_STEP = "NO_AUTHORIZED_NEXT_MILESTONE (M7 locked)";

function applicationContractWorkUnit(overrides: Record<string, unknown> = {}): Record<string, unknown> {
  return {
    id: "EF0-A2",
    name: "Application Contract",
    phase: "Phase0",
    baseline: EF0_A2_BASELINE,
    authorizationStatus: "approved",
    allowedStep: "Application Contract only",
    restrictions: [
      "No Application Session",
      "No Boundary Enforcement",
      "No Verification",
      "No Freeze",
      "M7 locked",
      "No successor",
    ],
    ...overrides,
  };
}
```

Add the positive and fail-closed tests:

```ts
test("authorizes only the exact EF0-A2 Application Contract work unit", () => {
  const root = makeRepo();
  writeFoundationRegistry(root, applicationContractWorkUnit());

  const result = checkMilestoneGate("M7", {
    cwd: root,
    runCommands: false,
    writeDashboard: true,
  });
  const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

  expect(result.foundationAuthorization).toBe(AUTHORIZED_EF0_A2_STEP);
  expect(result.gate).toBe("LOCKED");
  expect(dashboard).toContain(`## Engineering Foundation\n\n- ${AUTHORIZED_EF0_A2_STEP}`);
  expect(dashboard).toContain("| M7 | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | ⬜ | 🔒 |");
});

test.each([
  { authorizationStatus: "candidate" },
  { baseline: "wrong-baseline" },
  { allowedStep: "Application Contract and Session" },
  { id: "EF0-A3" },
  { successorId: "EF0-A3" },
])("fails closed for invalid EF0-A2 record %#", (override) => {
  const root = makeRepo();
  writeFoundationRegistry(root, applicationContractWorkUnit(override));

  const result = checkMilestoneGate("M7", {
    cwd: root,
    runCommands: false,
    writeDashboard: false,
  });

  expect(result.foundationAuthorization).toBe(NO_AUTHORIZED_FOUNDATION_STEP);
  expect(result.gate).toBe("LOCKED");
});
```

- [ ] **Step 2: Run the Gate test and verify failure**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: FAIL because the baseline and EF0-A2 authorization shape are not yet
recognized by the Gate.

- [ ] **Step 3: Implement exact Foundation authorization in the Gate**

Add to `scripts/check-milestone-gate.ts`:

```ts
type FoundationWorkUnit = {
  id: string;
  name: string;
  phase: string;
  baseline: string;
  authorizationStatus: string;
  allowedStep: string;
  restrictions: string[];
};

const FOUNDATION_REGISTRY_PATH =
  "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json";
const EF0_A2_BASELINE = "fdd851d5d38f7449fa28f0105bde3af57316fbfc";
const AUTHORIZED_EF0_A2_STEP = "EF0-A2 Application Contract only";
const NO_AUTHORIZED_FOUNDATION_STEP =
  "NO_AUTHORIZED_NEXT_MILESTONE (M7 locked)";

function readFoundationAuthorization(cwd: string): string {
  const path = join(cwd, FOUNDATION_REGISTRY_PATH);
  if (!existsSync(path)) return NO_AUTHORIZED_FOUNDATION_STEP;

  try {
    const parsed: unknown = JSON.parse(readFileSync(path, "utf8"));
    const entries = Array.isArray(parsed) ? parsed : [parsed];
    if (entries.length !== 1 || !isAuthorizedEF0A2(entries[0])) {
      return NO_AUTHORIZED_FOUNDATION_STEP;
    }
    return AUTHORIZED_EF0_A2_STEP;
  } catch {
    return NO_AUTHORIZED_FOUNDATION_STEP;
  }
}

function isAuthorizedEF0A2(value: unknown): value is FoundationWorkUnit {
  if (typeof value !== "object" || value === null || Array.isArray(value)) return false;
  const record = value as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authorizationStatus",
    "baseline",
    "id",
    "name",
    "phase",
    "restrictions",
  ];
  if (Object.keys(record).sort().join("\n") !== expectedKeys.join("\n")) return false;

  const restrictions = record.restrictions;
  const expectedRestrictions = [
    "No Application Session",
    "No Boundary Enforcement",
    "No Verification",
    "No Freeze",
    "M7 locked",
    "No successor",
  ];

  return (
    record.id === "EF0-A2" &&
    record.name === "Application Contract" &&
    record.phase === "Phase0" &&
    record.baseline === EF0_A2_BASELINE &&
    record.authorizationStatus === "approved" &&
    record.allowedStep === "Application Contract only" &&
    Array.isArray(restrictions) &&
    restrictions.length === expectedRestrictions.length &&
    restrictions.every((item) => typeof item === "string" && expectedRestrictions.includes(item)) &&
    expectedRestrictions.every((item) => restrictions.includes(item))
  );
}
```

Extend `MilestoneGateResult` with `foundationAuthorization`, call
`readFoundationAuthorization(cwd)` inside `checkMilestoneGate`, pass it into
`renderDashboard`, and render these exact sections after Failed Items:

```ts
lines.push("", "## Engineering Foundation", "", `- ${foundationAuthorization}`);

lines.push(
  "",
  "## Existing Product Track",
  "",
  "- Closed Beta Preparation (existing product track; M7 remains locked)",
  "",
  "## Allowed Next Step",
  "",
  `- ${foundationAuthorization}`,
);
```

- [ ] **Step 4: Add the exact Registry and reconcile human records**

Create `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`:

```json
{
  "id": "EF0-A2",
  "name": "Application Contract",
  "phase": "Phase0",
  "baseline": "fdd851d5d38f7449fa28f0105bde3af57316fbfc",
  "authorizationStatus": "approved",
  "allowedStep": "Application Contract only",
  "restrictions": [
    "No Application Session",
    "No Boundary Enforcement",
    "No Verification",
    "No Freeze",
    "M7 locked",
    "No successor"
  ]
}
```

Update the Human Authorization Record and Task Package so they state all of the
following exact facts without retaining contradictory pre-activation claims:

```text
Authorization status: ACTIVE — CONTRACT ONLY
Approved baseline: fdd851d5d38f7449fa28f0105bde3af57316fbfc
Allowed step: EF0-A2 Application Contract only
Implementation scope: exact allowlist from this plan
EF0-A3–A5: LOCKED
M1–M6: FROZEN
M7: LOCKED
Stop condition: validation report complete; human acceptance still required
```

The Task Package must include the allowlist from this plan, the commands from
Task 8, and the explicit statement that Contract validation does not close A2
or authorize A3.

- [ ] **Step 5: Run Gate tests, generate Dashboard, and commit activation**

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
npx tsx scripts/check-milestone-gate.ts M7
git diff --check
```

Expected: Gate tests PASS; the Gate command reports M7 `LOCKED` and Foundation
authorization `EF0-A2 Application Contract only`; generated Dashboard contains
the same facts.

Commit only the Task 2 files:

```bash
git add docs/EngineeringFoundation/EF0-A2-Human-Authorization-Record.md \
  docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json \
  docs/TaskPackages/EF0-A2-Application-Contract-Authorization-Request.md \
  docs/MilestoneDashboard.md \
  scripts/check-milestone-gate.ts \
  scripts/check-milestone-gate.test.ts
git commit -m "chore: activate EF0-A2 contract gate"
```

---

### Task 3: Define the Contract specification and failing conformance tests

**Files:**
- Create: `docs/EngineeringFoundation/EF0-A2-Planning-Application-Contract.md`
- Create: `tests/kernel/ef0-a2-application-contract/application-contract.test.ts`
- Create: `src/core/planning-application-contract/fixtures/v1.valid.json`
- Create: `src/core/planning-application-contract/fixtures/v1.invalid.json`

- [ ] **Step 1: Write the authoritative semantic Contract document**

Create `docs/EngineeringFoundation/EF0-A2-Planning-Application-Contract.md` with
these exact V1 variants:

```text
Contract version: 1.0.0
Purpose: planning

Intent:
- startPlanning
- submitGoal(goalText)
- confirmUnderstanding(goalId)
- requestReinterpretation(goalId, reason)
- selectStage(goalId, stageId)
- answerPositioning(goalId, questionId, answerId)
- enterCurrentQuest(goalId, questId)
- openMilestone(goalId, milestoneId)
- selectTodayStep(goalId, stepId)
- retryActiveRequest(activeRequestId)
- resumePlanning(goalId)

Query (effect is always read):
- getFormalEntryAvailability
- getCurrentPlanningPresentation(goalId optional)
- getGoalPlanningPresentation(goalId)

Result:
- success(value)
- loading(requestId)
- confirmationRequired(requestId, message)
- stale(requestId, message)
- empty(reason)
- unavailable(reason)
- failure(error)

Planning route:
- welcome
- collectingGoal
- reviewingUnderstanding
- selectingStage
- positioning
- questReady
- milestoneReady
- stepReady
- unavailable
- failed
```

Every request uses `{ version, requestId, subjectId, purpose: "planning" }`.
Every object is closed to unknown fields. IDs and user text must contain at
least one non-whitespace character. Queries never trigger generation, resume,
recovery mutation, or legal transition. The document must include the EF0-A1
permission matrix and all protected payload categories.

- [ ] **Step 2: Add valid fixtures covering every variant**

Create `v1.valid.json` with one object for each of the 11 Intent variants, three
Query variants, seven Result variants, and representative ViewState routes.
Use these shared envelope values consistently:

```json
{
  "version": "1.0.0",
  "requestId": "request-001",
  "subjectId": "subject-001",
  "purpose": "planning"
}
```

The success fixture must use this presentation-safe value:

```json
{
  "route": "stepReady",
  "title": "Your next step is ready",
  "message": "Choose the step when you are ready to act.",
  "availableActions": ["selectTodayStep"],
  "goal": {
    "id": "goal-001",
    "title": "Build a sustainable writing practice"
  },
  "selection": {
    "stageId": "stage-001",
    "questId": "quest-001",
    "milestoneId": "milestone-001",
    "stepId": "step-001"
  }
}
```

- [ ] **Step 3: Add invalid fixtures for fail-closed behavior**

Create `v1.invalid.json` containing these named cases and payloads:

```json
[
  {
    "name": "unknown-version",
    "family": "intent",
    "value": {
      "version": "2.0.0",
      "requestId": "request-001",
      "subjectId": "subject-001",
      "purpose": "planning",
      "kind": "startPlanning"
    }
  },
  {
    "name": "unknown-intent",
    "family": "intent",
    "value": {
      "version": "1.0.0",
      "requestId": "request-001",
      "subjectId": "subject-001",
      "purpose": "planning",
      "kind": "deleteGoal"
    }
  },
  {
    "name": "whitespace-goal",
    "family": "intent",
    "value": {
      "version": "1.0.0",
      "requestId": "request-001",
      "subjectId": "subject-001",
      "purpose": "planning",
      "kind": "submitGoal",
      "goalText": "   "
    }
  },
  {
    "name": "query-write-effect",
    "family": "query",
    "value": {
      "version": "1.0.0",
      "requestId": "query-001",
      "subjectId": "subject-001",
      "purpose": "planning",
      "effect": "write",
      "kind": "getFormalEntryAvailability"
    }
  },
  {
    "name": "repository-leak",
    "family": "result",
    "value": {
      "version": "1.0.0",
      "kind": "success",
      "value": {
        "route": "welcome",
        "title": "Start planning",
        "availableActions": ["startPlanning"],
        "repository": { "save": true }
      }
    }
  }
]
```

- [ ] **Step 4: Write failing Vitest coverage before implementation**

Create `application-contract.test.ts` with these required assertions:

```ts
describe("EF0-A2 Planning Application Contract", () => {
  it("covers all approved semantic variants", () => {
    expect(valid.intents.map((item) => item.kind)).toEqual([
      "startPlanning",
      "submitGoal",
      "confirmUnderstanding",
      "requestReinterpretation",
      "selectStage",
      "answerPositioning",
      "enterCurrentQuest",
      "openMilestone",
      "selectTodayStep",
      "retryActiveRequest",
      "resumePlanning",
    ]);
    expect(valid.queries.map((item) => item.kind)).toEqual([
      "getFormalEntryAvailability",
      "getCurrentPlanningPresentation",
      "getGoalPlanningPresentation",
    ]);
    expect(valid.results.map((item) => item.kind)).toEqual([
      "success",
      "loading",
      "confirmationRequired",
      "stale",
      "empty",
      "unavailable",
      "failure",
    ]);
  });

  it("accepts every valid fixture through TypeScript validators", () => {
    for (const value of valid.intents) expect(validatePlanningIntent(value).ok).toBe(true);
    for (const value of valid.queries) expect(validatePlanningQuery(value).ok).toBe(true);
    for (const value of valid.results) expect(validatePlanningQueryResult(value).ok).toBe(true);
  });

  it("rejects every invalid fixture", () => {
    for (const fixture of invalid) {
      const result = fixture.family === "intent"
        ? validatePlanningIntent(fixture.value)
        : fixture.family === "query"
          ? validatePlanningQuery(fixture.value)
          : validatePlanningQueryResult(fixture.value);
      expect(result.ok, fixture.name).toBe(false);
    }
  });

  it("keeps Query validation side-effect free", () => {
    for (const query of valid.queries) {
      const before = JSON.stringify(query);
      expect(validatePlanningQuery(query).ok).toBe(true);
      expect(query.effect).toBe("read");
      expect(JSON.stringify(query)).toBe(before);
    }
  });
});
```

- [ ] **Step 5: Run the focused test and verify failure**

Run:

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts
```

Expected: FAIL because TypeScript authority, Schema, and validators do not yet
exist.

Do not commit while the test is red.

---

### Task 4: Implement TypeScript authority, closed Schema, and validators

**Files:**
- Create: `src/core/planning-application-contract/types.ts`
- Create: `src/core/planning-application-contract/validate.ts`
- Create: `src/core/planning-application-contract/schema.json`
- Create: `src/core/planning-application-contract/index.ts`
- Modify: `tests/kernel/ef0-a2-application-contract/application-contract.test.ts`

- [ ] **Step 1: Add the complete TypeScript discriminated unions**

Create `types.ts` with this envelope and variant structure:

```ts
export const PLANNING_APPLICATION_CONTRACT_VERSION = "1.0.0" as const;
export type PlanningApplicationContractVersion =
  typeof PLANNING_APPLICATION_CONTRACT_VERSION;

export type PlanningRequestEnvelope = {
  readonly version: PlanningApplicationContractVersion;
  readonly requestId: string;
  readonly subjectId: string;
  readonly purpose: "planning";
};

export type PlanningIntent =
  | (PlanningRequestEnvelope & { readonly kind: "startPlanning" })
  | (PlanningRequestEnvelope & { readonly kind: "submitGoal"; readonly goalText: string })
  | (PlanningRequestEnvelope & { readonly kind: "confirmUnderstanding"; readonly goalId: string })
  | (PlanningRequestEnvelope & { readonly kind: "requestReinterpretation"; readonly goalId: string; readonly reason: string })
  | (PlanningRequestEnvelope & { readonly kind: "selectStage"; readonly goalId: string; readonly stageId: string })
  | (PlanningRequestEnvelope & { readonly kind: "answerPositioning"; readonly goalId: string; readonly questionId: string; readonly answerId: string })
  | (PlanningRequestEnvelope & { readonly kind: "enterCurrentQuest"; readonly goalId: string; readonly questId: string })
  | (PlanningRequestEnvelope & { readonly kind: "openMilestone"; readonly goalId: string; readonly milestoneId: string })
  | (PlanningRequestEnvelope & { readonly kind: "selectTodayStep"; readonly goalId: string; readonly stepId: string })
  | (PlanningRequestEnvelope & { readonly kind: "retryActiveRequest"; readonly activeRequestId: string })
  | (PlanningRequestEnvelope & { readonly kind: "resumePlanning"; readonly goalId: string });

type ReadOnlyQueryEnvelope = PlanningRequestEnvelope & { readonly effect: "read" };

export type PlanningQuery =
  | (ReadOnlyQueryEnvelope & { readonly kind: "getFormalEntryAvailability" })
  | (ReadOnlyQueryEnvelope & { readonly kind: "getCurrentPlanningPresentation"; readonly goalId?: string })
  | (ReadOnlyQueryEnvelope & { readonly kind: "getGoalPlanningPresentation"; readonly goalId: string });

export type PlanningRoute =
  | "welcome"
  | "collectingGoal"
  | "reviewingUnderstanding"
  | "selectingStage"
  | "positioning"
  | "questReady"
  | "milestoneReady"
  | "stepReady"
  | "unavailable"
  | "failed";

export type PlanningAvailableAction = PlanningIntent["kind"];

export type PlanningViewState = {
  readonly route: PlanningRoute;
  readonly title: string;
  readonly message?: string;
  readonly availableActions: readonly PlanningAvailableAction[];
  readonly goal?: { readonly id: string; readonly title: string };
  readonly selection?: {
    readonly stageId?: string;
    readonly questId?: string;
    readonly milestoneId?: string;
    readonly stepId?: string;
  };
};

export type PlanningPublicErrorCode =
  | "invalid_request"
  | "unauthorized"
  | "planning_unavailable"
  | "conflict"
  | "unknown_contract_version"
  | "unknown_variant"
  | "internal_failure";

export type PlanningQueryResult =
  | { readonly version: PlanningApplicationContractVersion; readonly kind: "success"; readonly value: PlanningViewState }
  | { readonly version: PlanningApplicationContractVersion; readonly kind: "loading"; readonly requestId: string }
  | { readonly version: PlanningApplicationContractVersion; readonly kind: "confirmationRequired"; readonly requestId: string; readonly message: string }
  | { readonly version: PlanningApplicationContractVersion; readonly kind: "stale"; readonly requestId: string; readonly message: string }
  | { readonly version: PlanningApplicationContractVersion; readonly kind: "empty"; readonly reason: string }
  | { readonly version: PlanningApplicationContractVersion; readonly kind: "unavailable"; readonly reason: string }
  | { readonly version: PlanningApplicationContractVersion; readonly kind: "failure"; readonly error: { readonly code: PlanningPublicErrorCode; readonly message: string; readonly retryable: boolean } };

export type ContractValidationResult<T> =
  | { readonly ok: true; readonly value: T }
  | { readonly ok: false; readonly error: string };
```

- [ ] **Step 2: Implement exact-key, non-whitespace validators**

Create `validate.ts` using these shared helpers:

```ts
import {
  PLANNING_APPLICATION_CONTRACT_VERSION,
  type ContractValidationResult,
  type PlanningAvailableAction,
  type PlanningIntent,
  type PlanningPublicErrorCode,
  type PlanningQuery,
  type PlanningQueryResult,
  type PlanningRoute,
  type PlanningViewState,
} from "./types";

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function isNonBlankString(value: unknown): value is string {
  return typeof value === "string" && value.trim().length > 0;
}

function hasExactKeys(
  value: Record<string, unknown>,
  required: readonly string[],
  optional: readonly string[] = [],
): boolean {
  const allowed = new Set([...required, ...optional]);
  return required.every((key) => Object.hasOwn(value, key)) &&
    Object.keys(value).every((key) => allowed.has(key));
}

function hasRequestEnvelope(value: Record<string, unknown>): boolean {
  return value.version === PLANNING_APPLICATION_CONTRACT_VERSION &&
    isNonBlankString(value.requestId) &&
    isNonBlankString(value.subjectId) &&
    value.purpose === "planning";
}

function invalid<T>(error: string): ContractValidationResult<T> {
  return { ok: false, error };
}
```

Use the helpers in these complete exported validators:

```ts
const ENVELOPE_KEYS = ["version", "requestId", "subjectId", "purpose", "kind"] as const;
const INTENT_PAYLOAD_KEYS: Record<PlanningIntent["kind"], readonly string[]> = {
  startPlanning: [],
  submitGoal: ["goalText"],
  confirmUnderstanding: ["goalId"],
  requestReinterpretation: ["goalId", "reason"],
  selectStage: ["goalId", "stageId"],
  answerPositioning: ["goalId", "questionId", "answerId"],
  enterCurrentQuest: ["goalId", "questId"],
  openMilestone: ["goalId", "milestoneId"],
  selectTodayStep: ["goalId", "stepId"],
  retryActiveRequest: ["activeRequestId"],
  resumePlanning: ["goalId"],
};

const QUERY_KINDS = new Set([
  "getFormalEntryAvailability",
  "getCurrentPlanningPresentation",
  "getGoalPlanningPresentation",
]);

const ROUTES = new Set<PlanningRoute>([
  "welcome", "collectingGoal", "reviewingUnderstanding", "selectingStage",
  "positioning", "questReady", "milestoneReady", "stepReady", "unavailable", "failed",
]);

const ACTIONS = new Set<PlanningAvailableAction>(
  Object.keys(INTENT_PAYLOAD_KEYS) as PlanningAvailableAction[],
);

const ERROR_CODES = new Set<PlanningPublicErrorCode>([
  "invalid_request", "unauthorized", "planning_unavailable", "conflict",
  "unknown_contract_version", "unknown_variant", "internal_failure",
]);

export function validatePlanningIntent(
  value: unknown,
): ContractValidationResult<PlanningIntent> {
  if (!isRecord(value) || !hasRequestEnvelope(value) ||
      typeof value.kind !== "string" || !(value.kind in INTENT_PAYLOAD_KEYS)) {
    return invalid("intent contains an unknown version, variant, or envelope");
  }
  const payloadKeys = INTENT_PAYLOAD_KEYS[value.kind as PlanningIntent["kind"]];
  if (!hasExactKeys(value, [...ENVELOPE_KEYS, ...payloadKeys]) ||
      !payloadKeys.every((key) => isNonBlankString(value[key]))) {
    return invalid("intent contains forbidden, missing, or blank fields");
  }
  return { ok: true, value: value as PlanningIntent };
}

export function validatePlanningQuery(
  value: unknown,
): ContractValidationResult<PlanningQuery> {
  if (!isRecord(value) || !hasRequestEnvelope(value) || value.effect !== "read" ||
      typeof value.kind !== "string" || !QUERY_KINDS.has(value.kind)) {
    return invalid("query must be a recognized read-only variant");
  }
  const goalRequired = value.kind === "getGoalPlanningPresentation";
  const goalOptional = value.kind === "getCurrentPlanningPresentation";
  const required = [...ENVELOPE_KEYS, "effect", ...(goalRequired ? ["goalId"] : [])];
  const optional = goalOptional ? ["goalId"] : [];
  if (!hasExactKeys(value, required, optional) ||
      ((goalRequired || value.goalId !== undefined) && !isNonBlankString(value.goalId))) {
    return invalid("query contains forbidden, missing, or blank fields");
  }
  return { ok: true, value: value as PlanningQuery };
}

function validateSelection(value: unknown): boolean {
  if (!isRecord(value) || !hasExactKeys(
    value,
    [],
    ["stageId", "questId", "milestoneId", "stepId"],
  )) return false;
  return Object.values(value).every(isNonBlankString);
}

function validateViewState(value: unknown): value is PlanningViewState {
  if (!isRecord(value) || !hasExactKeys(
    value,
    ["route", "title", "availableActions"],
    ["message", "goal", "selection"],
  ) || !ROUTES.has(value.route as PlanningRoute) || !isNonBlankString(value.title) ||
      (value.message !== undefined && !isNonBlankString(value.message)) ||
      !Array.isArray(value.availableActions) ||
      !value.availableActions.every((action) => ACTIONS.has(action as PlanningAvailableAction)) ||
      new Set(value.availableActions).size !== value.availableActions.length) return false;

  if (value.goal !== undefined && (!isRecord(value.goal) ||
      !hasExactKeys(value.goal, ["id", "title"]) ||
      !isNonBlankString(value.goal.id) || !isNonBlankString(value.goal.title))) return false;
  return value.selection === undefined || validateSelection(value.selection);
}

function validatePublicError(value: unknown): boolean {
  return isRecord(value) && hasExactKeys(value, ["code", "message", "retryable"]) &&
    ERROR_CODES.has(value.code as PlanningPublicErrorCode) &&
    isNonBlankString(value.message) && typeof value.retryable === "boolean";
}

export function validatePlanningQueryResult(
  value: unknown,
): ContractValidationResult<PlanningQueryResult> {
  if (!isRecord(value) || value.version !== PLANNING_APPLICATION_CONTRACT_VERSION) {
    return invalid("result contains an unknown version");
  }
  const valid =
    (value.kind === "success" && hasExactKeys(value, ["version", "kind", "value"]) &&
      validateViewState(value.value)) ||
    (value.kind === "loading" && hasExactKeys(value, ["version", "kind", "requestId"]) &&
      isNonBlankString(value.requestId)) ||
    ((value.kind === "confirmationRequired" || value.kind === "stale") &&
      hasExactKeys(value, ["version", "kind", "requestId", "message"]) &&
      isNonBlankString(value.requestId) && isNonBlankString(value.message)) ||
    ((value.kind === "empty" || value.kind === "unavailable") &&
      hasExactKeys(value, ["version", "kind", "reason"]) && isNonBlankString(value.reason)) ||
    (value.kind === "failure" && hasExactKeys(value, ["version", "kind", "error"]) &&
      validatePublicError(value.error));
  return valid
    ? { ok: true, value: value as PlanningQueryResult }
    : invalid("result contains an unknown variant or invalid fields");
}
```

- [ ] **Step 3: Add the closed JSON Schema**

Create `schema.json` using Draft 2020-12 with:

```json
{
  "$schema": "https://json-schema.org/draft/2020-12/schema",
  "$id": "https://rmp.life/schemas/planning-application-contract/1.0.0",
  "title": "RMP Planning Application Contract V1",
  "oneOf": [
    { "$ref": "#/$defs/PlanningIntent" },
    { "$ref": "#/$defs/PlanningQuery" },
    { "$ref": "#/$defs/PlanningQueryResult" }
  ]
}
```

Every object definition must set `"additionalProperties": false`. Every ID,
message, reason, title, and user-text field must use this non-whitespace shape:

```json
{ "type": "string", "pattern": ".*\\S.*" }
```

Define `PlanningIntent.oneOf` with 11 references, `PlanningQuery.oneOf` with
three references, and `PlanningQueryResult.oneOf` with seven references. The
serialized discriminators and required keys must exactly match `types.ts` and
the Contract specification.

- [ ] **Step 4: Export the authority and strengthen Schema assertions**

Create `index.ts`:

```ts
export * from "./types";
export * from "./validate";
```

Add these assertions to `application-contract.test.ts`:

```ts
expect(schema.$id).toBe(
  "https://rmp.life/schemas/planning-application-contract/1.0.0",
);
expect(schema.$defs.PlanningIntent.oneOf).toHaveLength(11);
expect(schema.$defs.PlanningQuery.oneOf).toHaveLength(3);
expect(schema.$defs.PlanningQueryResult.oneOf).toHaveLength(7);
expect(JSON.stringify(schema)).toContain('"additionalProperties":false');
expect(JSON.stringify(schema)).toContain('"pattern":".*\\\\S.*"');
```

- [ ] **Step 5: Run focused tests and commit TypeScript authority**

Run:

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts
npx tsc --noEmit
```

Expected: every Contract test currently present passes; TypeScript exits `0`.
The Swift parity test is added next and therefore is not part of this command's
test set yet.

Commit:

```bash
git add docs/EngineeringFoundation/EF0-A2-Planning-Application-Contract.md \
  src/core/planning-application-contract \
  tests/kernel/ef0-a2-application-contract/application-contract.test.ts
git commit -m "feat: define planning application contract"
```

---

### Task 5: Make the Swift mirror fail closed and prove valid/invalid parity

**Files:**
- Create: `mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift`
- Create: `tests/kernel/ef0-a2-application-contract/main.swift`
- Modify: `tests/kernel/ef0-a2-application-contract/application-contract.test.ts`

- [ ] **Step 1: Add a failing Swift valid/invalid parity test**

Add this test to `application-contract.test.ts`:

```ts
it("round-trips valid fixtures and rejects every invalid fixture in Swift", () => {
  const buildDirectory = mkdtempSync(join(tmpdir(), "ef0-a2-contract-"));
  const binary = join(buildDirectory, "swift-contract-parity");

  try {
    execFileSync("/usr/bin/xcrun", [
      "swiftc",
      join(repoRoot, "mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift"),
      join(repoRoot, "tests/kernel/ef0-a2-application-contract/main.swift"),
      "-o",
      binary,
    ]);

    const output = execFileSync(binary, [
      join(repoRoot, "src/core/planning-application-contract/fixtures/v1.valid.json"),
      join(repoRoot, "src/core/planning-application-contract/fixtures/v1.invalid.json"),
    ], { encoding: "utf8" });

    expect(JSON.parse(output)).toEqual({
      validRoundTrip: valid,
      rejectedInvalidNames: invalid.map((item) => item.name),
    });
  } finally {
    rmSync(buildDirectory, { recursive: true, force: true });
  }
});
```

- [ ] **Step 2: Run the test and verify failure**

Run:

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts
```

Expected: FAIL because the Swift mirror and two-path parity executable do not
exist.

- [ ] **Step 3: Implement fail-closed Swift decoding helpers**

Begin `PlanningApplicationContract.swift` with:

```swift
import Foundation

enum PlanningApplicationContractVersion: String, Codable, Equatable, Sendable {
    case v1 = "1.0.0"
}

private struct AnyCodingKey: CodingKey {
    let stringValue: String
    let intValue: Int? = nil

    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { return nil }
}

private extension Decoder {
    func rejectUnknownKeys(_ allowed: Set<String>) throws {
        let container = try self.container(keyedBy: AnyCodingKey.self)
        let unknown = Set(container.allKeys.map(\.stringValue)).subtracting(allowed)
        guard unknown.isEmpty else {
            throw DecodingError.dataCorrupted(
                .init(codingPath: codingPath, debugDescription: "Unknown keys: \(unknown.sorted())")
            )
        }
    }
}

private extension KeyedDecodingContainer {
    func decodeNonBlankString(forKey key: Key) throws -> String {
        let value = try decode(String.self, forKey: key)
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw DecodingError.dataCorruptedError(
                forKey: key,
                in: self,
                debugDescription: "Value must contain a non-whitespace character"
            )
        }
        return value
    }
}
```

Implement Swift enums/structs mirroring every TypeScript discriminator and
payload. Every custom `init(from:)` must call `decoder.rejectUnknownKeys` with
the exact keys for the decoded variant before reading values. Validate all IDs,
titles, messages, reasons, and user-entered strings with
`decodeNonBlankString`. Do not add service methods, handlers, ObservableObject,
SwiftData annotations, storage, AI, or Coordinator references.

- [ ] **Step 4: Implement the parity executable**

Create `main.swift` with these complete top-level responsibilities:

```swift
import Foundation

struct ValidBundle: Codable, Equatable {
    let intents: [PlanningIntent]
    let queries: [PlanningQuery]
    let results: [PlanningQueryResult]
}

struct InvalidFixture: Decodable {
    let name: String
    let family: String
    let value: AnyJSONValue
}

struct Output: Encodable {
    let validRoundTrip: ValidBundle
    let rejectedInvalidNames: [String]
}

guard CommandLine.arguments.count == 3 else {
    fatalError("Expected valid and invalid fixture paths")
}

let decoder = JSONDecoder()
let validData = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
let invalidData = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[2]))
let valid = try decoder.decode(ValidBundle.self, from: validData)
let invalid = try decoder.decode([InvalidFixture].self, from: invalidData)

let rejected = invalid.compactMap { fixture -> String? in
    guard let data = try? JSONEncoder().encode(fixture.value) else { return nil }
    let accepted: Bool
    switch fixture.family {
    case "intent": accepted = (try? decoder.decode(PlanningIntent.self, from: data)) != nil
    case "query": accepted = (try? decoder.decode(PlanningQuery.self, from: data)) != nil
    case "result": accepted = (try? decoder.decode(PlanningQueryResult.self, from: data)) != nil
    default: accepted = true
    }
    return accepted ? nil : fixture.name
}

guard rejected == invalid.map(\.name) else {
    fatalError("Swift accepted one or more invalid fixtures")
}

let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
FileHandle.standardOutput.write(try encoder.encode(Output(
    validRoundTrip: valid,
    rejectedInvalidNames: rejected
)))
```

Add this complete recursive JSON value above `InvalidFixture` so invalid
payloads can be decoded and re-encoded without losing unknown keys:

```swift
enum AnyJSONValue: Codable {
    case null
    case bool(Bool)
    case number(Double)
    case string(String)
    case array([AnyJSONValue])
    case object([String: AnyJSONValue])

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() { self = .null; return }
        if let value = try? container.decode(Bool.self) { self = .bool(value); return }
        if let value = try? container.decode(Double.self) { self = .number(value); return }
        if let value = try? container.decode(String.self) { self = .string(value); return }
        if let value = try? container.decode([AnyJSONValue].self) { self = .array(value); return }
        if let value = try? container.decode([String: AnyJSONValue].self) {
            self = .object(value)
            return
        }
        throw DecodingError.dataCorruptedError(
            in: container,
            debugDescription: "Unsupported JSON value"
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .null: try container.encodeNil()
        case .bool(let value): try container.encode(value)
        case .number(let value): try container.encode(value)
        case .string(let value): try container.encode(value)
        case .array(let value): try container.encode(value)
        case .object(let value): try container.encode(value)
        }
    }
}
```

- [ ] **Step 5: Run parity tests and commit the Swift mirror**

Run:

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts
```

Expected: all focused Contract tests PASS, including valid round-trip and all
invalid fixture rejections.

Commit:

```bash
git add mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift \
  tests/kernel/ef0-a2-application-contract/main.swift \
  tests/kernel/ef0-a2-application-contract/application-contract.test.ts
git commit -m "test: prove Swift contract parity"
```

---

### Task 6: Add static boundary and non-scope enforcement

**Files:**
- Modify: `tests/kernel/ef0-a2-application-contract/application-contract.test.ts`

- [ ] **Step 1: Write the boundary audit test**

Add:

```ts
it("contains no EF0-A3 runtime or downstream implementation dependencies", () => {
  const contractFiles = [
    "src/core/planning-application-contract/types.ts",
    "src/core/planning-application-contract/validate.ts",
    "mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift",
  ];
  const forbidden = [
    /PlanningCoordinator/,
    /ApplicationSession/,
    /IntentHandler/,
    /SwiftData/,
    /UserDefaults/,
    /Repository/,
    /OpenAI/,
    /Anthropic/,
    /URLSession/,
    /fetch\s*\(/,
    /Prompt/,
    /ConversationState/,
  ];

  for (const path of contractFiles) {
    const source = readFileSync(path, "utf8");
    for (const pattern of forbidden) {
      expect(source, `${path} contains ${pattern}`).not.toMatch(pattern);
    }
  }
});

it("keeps the approved protected paths unchanged", () => {
  const changed = execFileSync("git", [
    "diff", "--name-only", "fdd851d5d38f7449fa28f0105bde3af57316fbfc...HEAD",
  ], { encoding: "utf8" }).trim().split("\n").filter(Boolean);

  const allowed = new Set([
    "docs/EngineeringFoundation/EF0-A2-Human-Authorization-Record.md",
    "docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json",
    "docs/EngineeringFoundation/EF0-A2-Planning-Application-Contract.md",
    "docs/TaskPackages/EF0-A2-Application-Contract-Authorization-Request.md",
    "docs/MilestoneDashboard.md",
    "scripts/check-milestone-gate.ts",
    "scripts/check-milestone-gate.test.ts",
    "src/core/planning-application-contract/index.ts",
    "src/core/planning-application-contract/types.ts",
    "src/core/planning-application-contract/validate.ts",
    "src/core/planning-application-contract/schema.json",
    "src/core/planning-application-contract/fixtures/v1.valid.json",
    "src/core/planning-application-contract/fixtures/v1.invalid.json",
    "mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift",
    "tests/kernel/ef0-a2-application-contract/application-contract.test.ts",
    "tests/kernel/ef0-a2-application-contract/main.swift",
  ]);

  expect(changed.filter((path) => !allowed.has(path))).toEqual([]);
});
```

- [ ] **Step 2: Run and verify the audit**

Run:

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts
```

Expected: PASS. If the allowlist test fails, remove or separately authorize the
unexpected change; do not expand the allowlist for convenience.

- [ ] **Step 3: Commit the enforcement test**

```bash
git add tests/kernel/ef0-a2-application-contract/application-contract.test.ts
git commit -m "test: enforce EF0-A2 contract boundary"
```

---

### Task 7: Verify TypeScript and iOS compilation without runtime integration

**Files:**
- No intended file changes

- [ ] **Step 1: Run TypeScript checks**

```bash
npx tsc --noEmit
npx eslint src/core/planning-application-contract \
  tests/kernel/ef0-a2-application-contract/application-contract.test.ts \
  scripts/check-milestone-gate.ts \
  scripts/check-milestone-gate.test.ts
```

Expected: both commands exit `0`.

- [ ] **Step 2: Compile the standalone Swift parity target**

```bash
/usr/bin/xcrun swiftc \
  mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift \
  tests/kernel/ef0-a2-application-contract/main.swift \
  -o /tmp/rmp-ef0-a2-contract-parity
```

Expected: exit `0`. This proves mirror compilation without creating Session or
runtime integration.

- [ ] **Step 3: Run the iOS Debug Build**

```bash
xcodebuild \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-ef0-a2-derived \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: `** BUILD SUCCEEDED **`. The filesystem-synchronized Xcode group
compiles the Swift mirror, but no app caller uses it yet.

- [ ] **Step 4: Confirm verification created no tracked diff**

```bash
git status --short
```

Expected: empty. Do not commit build artifacts.

---

### Task 8: Run Frozen regressions and create the Contract Validation Report

**Files:**
- Create: `docs/EngineeringFoundation/EF0-A2-Contract-Validation-Report.md`

- [ ] **Step 1: Run the complete authorized verification set**

Run in this order:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts
npx tsc --noEmit
npm run test:m6
npm run test:golden-dataset
npx tsx scripts/check-milestone-gate.ts M7
```

Expected:

```text
Milestone Gate tests: PASS
EF0-A2 Contract tests: PASS
TypeScript: PASS
M1–M6 regression: PASS
Golden Dataset: PASS, score 970/1000
M7: LOCKED
Foundation Allowed Next Step: EF0-A2 Application Contract only
```

- [ ] **Step 2: Audit the final diff against the allowlist**

Run:

```bash
git diff --name-only fdd851d5d38f7449fa28f0105bde3af57316fbfc...HEAD | sort
git diff --check fdd851d5d38f7449fa28f0105bde3af57316fbfc...HEAD
git status --short
```

Expected: only allowlisted files appear; whitespace check exits `0`; status is
clean before creating the report.

- [ ] **Step 3: Write the validation report**

Create `docs/EngineeringFoundation/EF0-A2-Contract-Validation-Report.md` with:

```markdown
# EF0-A2 Planning Application Contract Validation Report

- Status: PASS — HUMAN ACCEPTANCE REQUIRED
- Baseline: `fdd851d5d38f7449fa28f0105bde3af57316fbfc`
- Allowed step: `EF0-A2 Application Contract only`
- Contract version: `1.0.0`
- Runtime change: None
- UI migration: None
- EF0-A3 authorization: None
- M7: Locked

## Evidence

| Check | Command | Result |
| --- | --- | --- |
| Gate fail-closed behavior | `npx vitest run scripts/check-milestone-gate.test.ts` | PASS |
| Contract validation and Swift parity | `npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts` | PASS |
| TypeScript | `npx tsc --noEmit` | PASS |
| Frozen M1–M6 regression | `npm run test:m6` | PASS |
| Golden Dataset | `npm run test:golden-dataset` | PASS — 970/1000 |
| iOS Debug Build | `xcodebuild ... CODE_SIGNING_ALLOWED=NO build` | PASS |
| Protected-path audit | `git diff --name-only fdd851d5d38f7449fa28f0105bde3af57316fbfc...HEAD` | PASS |

## Contract decision

The Contract defines versioned semantic Intent, read-only Query, exhaustive
public outcomes, and presentation-safe ViewState. TypeScript and JSON Schema
are authoritative. Swift rejects unknown versions, variants, fields, and
non-blank violations against the shared fixture corpus.

## Scope decision

No Application Session, handler, dispatch, Composition Seam,
PlanningCoordinator construction, UI migration, Domain change, Repository,
SwiftData, storage, AI, Prompt, Kernel, CSE, M7, or successor-stage work is
present.

## Stop gate

Validation evidence does not close EF0-A2. Work stops for human acceptance.
EF0-A3 remains unauthorized.
```

Replace the abbreviated `xcodebuild ...` command in the table with the exact
multi-line Task 7 command rendered on one line. Do not add timestamps, counts,
or claims that were not observed in command output.

- [ ] **Step 4: Commit the validation evidence**

```bash
git add docs/EngineeringFoundation/EF0-A2-Contract-Validation-Report.md
git commit -m "docs: record EF0-A2 contract validation"
```

- [ ] **Step 5: Re-run the allowlist audit including the report**

Update the allowlist set in the boundary test to include:

```ts
"docs/EngineeringFoundation/EF0-A2-Contract-Validation-Report.md",
```

Run:

```bash
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts
git diff --check fdd851d5d38f7449fa28f0105bde3af57316fbfc...HEAD
git status --short
```

Expected: PASS and clean status.

Commit the allowlist-only test update:

```bash
git add tests/kernel/ef0-a2-application-contract/application-contract.test.ts
git commit -m "test: include EF0-A2 validation evidence"
```

---

### Task 9: Final EF0-A2 handoff and mandatory stop

**Files:**
- No file changes

- [ ] **Step 1: Review the commit range**

```bash
git log --oneline fdd851d5d38f7449fa28f0105bde3af57316fbfc..HEAD
git diff --stat fdd851d5d38f7449fa28f0105bde3af57316fbfc...HEAD
git diff --name-only fdd851d5d38f7449fa28f0105bde3af57316fbfc...HEAD | sort
```

Expected: only the planned activation, Contract, parity, enforcement, and
validation-evidence commits and allowlisted files.

- [ ] **Step 2: Confirm forbidden runtime symbols are absent**

```bash
rg -n "ApplicationSession|IntentHandler|PlanningCoordinator|SwiftData|UserDefaults|URLSession|OpenAI|Anthropic|Prompt|ConversationState" \
  src/core/planning-application-contract \
  mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift
```

Expected: no matches.

- [ ] **Step 3: Report for human acceptance**

Report:

```text
EF0-A2 Contract artifacts and validation evidence are complete.
Runtime behavior is unchanged.
EF0-A3, Phase1 Runtime, UI migration, persistence, AI execution, and M7 were not started.
Human acceptance is required before any Dashboard successor change.
```

- [ ] **Step 4: Stop**

Do not create an EF0-A2 Acceptance Record, change the Registry to EF0-A3,
change the Dashboard successor, wire a handler, migrate SwiftUI, or start the
Minimum Evolution Loop. Those actions require a new human decision and a new
Dashboard-authorized plan.

---

## Plan success criteria

This plan is complete only when:

1. the exact EF0-A2 governance record is internally consistent and fail-closed;
2. TypeScript, Schema, validators, fixtures, and Swift share Contract V1 meaning;
3. unknown versions, variants, fields, whitespace-only values, and downstream
   object leakage fail closed in both TypeScript and Swift;
4. Query purity is tested;
5. Contract files contain no runtime or infrastructure dependencies;
6. the diff is limited to the exact allowlist;
7. TypeScript, focused Contract tests, M1–M6 regressions, Golden Dataset, Gate,
   standalone Swift compile, and iOS Debug Build pass;
8. the Validation Report records observed evidence;
9. M1–M6 remain Frozen, M7 remains locked, and EF0-A3 remains unauthorized;
10. execution stops for human acceptance.
