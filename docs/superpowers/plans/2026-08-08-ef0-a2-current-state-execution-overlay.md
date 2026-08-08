# EF0-A2 Current-State Reconciliation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Execute and close the EF0-A2 Planning Application Contract against the current governed repository state without losing the separately authorized Closed Beta product track or importing the incomplete dirty-root draft as authority.

**Architecture:** This plan is the current-state execution overlay for `docs/superpowers/plans/2026-08-01-ef0-a2-planning-application-contract.md`, which remains the complete Contract implementation specification. Execute its Tasks 2–9 exactly, with only the baseline, dual-track Gate, fixture cleanup, and allowlist corrections stated here; all 11 Intent, three Query, seven Result, closed-Schema, fail-closed Swift, validation, regression, and stop-gate requirements remain mandatory.

**Tech Stack:** TypeScript 5, JSON Schema Draft 2020-12, Vitest 4, Swift Codable, Xcode/iOS Debug Build, generated Milestone Dashboard, Git worktree isolation.

---

## 0. Authority and precedence

Read these files completely before execution:

1. `docs/MilestoneDashboard.md`
2. `docs/RMP-Module-Development-Standard.md`
3. `docs/superpowers/specs/2026-08-08-technical-architecture-92-engineering-foundation-design.md`
4. `docs/superpowers/plans/2026-08-01-ef0-a2-planning-application-contract.md`
5. this overlay

For EF0-A2 execution:

- the 2026-08-01 plan owns the complete Contract contents and test implementation;
- this overlay replaces only its old baseline/worktree instructions and its single-track Dashboard assumptions;
- if the two plans conflict outside those two areas, stop instead of guessing;
- EF0-A3, Runtime dispatch, Coordinator construction, Repository, AI, UI migration, M7, and M1–M6 changes remain forbidden.

## 1. Current-state corrections

The 2026-08-01 plan assumed baseline:

```text
fdd851d5d38f7449fa28f0105bde3af57316fbfc
```

That baseline predates approved product-track work and the confirmed 92% design. Use this reviewed baseline instead:

```text
6ba7dd96cec667be93f1de949d71c6ce9a1c670f
```

The current dirty root contains incomplete EF0-A2 candidate files. They are review input only:

```text
src/core/planning-application-contract/**
mylifeos/mylifeos/Application/Planning/**
tests/kernel/ef0-a2-application-contract/**
docs/EngineeringFoundation/**
```

Do not delete, overwrite, commit, or use the dirty root as the implementation worktree. Recreate the accepted design independently in the isolated worktree. The dirty root remains recoverable until the completed branch is reviewed.

The committed baseline already contains:

```text
docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json
```

The generated Dashboard must preserve both authorized tracks:

```text
EF0-A2 Application Contract only
CBP-UI-001 Problem Solver Action Home only
```

The Closed Beta registry is verify-only. It must not be modified by EF0-A2.

## 2. Corrected file responsibility map

### Created or modified by EF0-A2

- `docs/EngineeringFoundation/EF0-A2-Human-Authorization-Record.md`
- `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- `docs/EngineeringFoundation/EF0-A2-Planning-Application-Contract.md`
- `docs/EngineeringFoundation/EF0-A2-Contract-Validation-Report.md`
- `docs/TaskPackages/EF0-A2-Application-Contract-Authorization-Request.md`
- `docs/MilestoneDashboard.md` — generated only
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

### Verify only

- `docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json`
- all Product Views and ViewModels
- `PlanningCoordinator` and existing Planning contracts
- Repository, SwiftData, storage, migration, and sync files
- AI Services, Provider adapters, Prompt, and audit files
- Kernel/CSE and M1–M6 files
- `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md`

The untracked dirty-root `fixtures/v1.json` is obsolete and must not appear in the isolated implementation. The accepted structure uses only `v1.valid.json` and `v1.invalid.json`.

### Task 1: Create and verify the isolated current-baseline worktree

**Files:**
- No repository file changes

- [ ] **Step 1: Confirm the exact baseline and local worktree policy**

Run from the formal repository root:

```bash
git cat-file -e 6ba7dd96cec667be93f1de949d71c6ce9a1c670f^{commit}
git check-ignore -q .worktrees
git status --short
```

Expected: both checks exit `0`; root status remains dirty with pre-existing work. If `.worktrees` is not ignored, stop because `.gitignore` is outside this task.

- [ ] **Step 2: Create the isolated branch**

```bash
git worktree add .worktrees/ef0-a2-current-state \
  -b codex/ef0-a2-current-state \
  6ba7dd96cec667be93f1de949d71c6ce9a1c670f
```

Expected: a new clean worktree at the exact reviewed baseline.

- [ ] **Step 3: Verify baseline authorities**

Run from `.worktrees/ef0-a2-current-state`:

```bash
git status --short
git rev-parse HEAD
test -f docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: clean status; HEAD equals the reviewed baseline; Closed Beta registry exists; existing Gate tests pass before EF0-A2 additions.

### Task 2: Reconcile the dual-track Gate before Contract work

**Files:**
- Modify: `scripts/check-milestone-gate.test.ts`
- Modify: `scripts/check-milestone-gate.ts`
- Create: `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- Create: `docs/EngineeringFoundation/EF0-A2-Human-Authorization-Record.md`
- Modify: `docs/TaskPackages/EF0-A2-Application-Contract-Authorization-Request.md`
- Generate: `docs/MilestoneDashboard.md`
- Verify only: `docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json`

- [ ] **Step 1: Apply Task 2 of the complete 2026-08-01 plan with the corrected baseline**

Use this exact EF0-A2 baseline everywhere the old plan used its superseded baseline:

```ts
const EF0_A2_BASELINE = "6ba7dd96cec667be93f1de949d71c6ce9a1c670f";
```

The Foundation registry must contain:

```json
{
  "id": "EF0-A2",
  "name": "Application Contract",
  "phase": "Phase0",
  "baseline": "6ba7dd96cec667be93f1de949d71c6ce9a1c670f",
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

- [ ] **Step 2: Add failing tests that preserve the separately authorized product track**

Add these assertions to `scripts/check-milestone-gate.test.ts` after its EF0-A2 positive case:

```ts
test("renders EF0-A2 and the approved Closed Beta task as independent allowed tracks", () => {
  const root = makeRepo();
  writeFoundationRegistry(root, applicationContractWorkUnit());
  writeClosedBetaRegistry(root, {
    id: "CBP-UI-001",
    name: "Problem Solver Action Home",
    track: "Closed Beta Preparation",
    authorizationStatus: "approved",
    allowedStep: "Problem Solver Action Home only",
    restrictions: [
      "No M1-M6 Frozen Core changes",
      "No Planning Contract or Coordinator changes",
      "No Repository or SwiftData changes",
      "No AI Service or Prompt changes",
      "No successor",
    ],
  });

  const result = checkMilestoneGate("M7", {
    cwd: root,
    runCommands: false,
    writeDashboard: true,
  });
  const dashboard = readFileSync(join(root, "docs/MilestoneDashboard.md"), "utf8");

  expect(result.foundationAuthorization).toBe("EF0-A2 Application Contract only");
  expect(result.closedBetaAuthorization).toBe(
    "CBP-UI-001 Problem Solver Action Home only",
  );
  expect(dashboard).toContain("- EF0-A2 Application Contract only");
  expect(dashboard).toContain("- CBP-UI-001 Problem Solver Action Home only");
  expect(dashboard).toContain("M7 remains locked");
});
```

Use a test helper that writes JSON only inside the temporary test repository:

```ts
function writeClosedBetaRegistry(root: string, value: unknown): void {
  const directory = join(root, "docs/ClosedBeta");
  mkdirSync(directory, { recursive: true });
  writeFileSync(
    join(directory, "ClosedBetaTaskAuthorizationRegistry.json"),
    `${JSON.stringify(value, null, 2)}\n`,
  );
}
```

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: the new dual-track test fails until the Gate reads and validates the Closed Beta registry.

- [ ] **Step 3: Implement closed, fail-safe Closed Beta registry validation**

The Gate must accept only the exact tracked record. Add the closed validation already defined by the approved registry:

```ts
const CLOSED_BETA_REGISTRY_PATH =
  "docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json";
const AUTHORIZED_CBP_UI_STEP =
  "CBP-UI-001 Problem Solver Action Home only";
const NO_AUTHORIZED_CLOSED_BETA_TASK =
  "NO_AUTHORIZED_CLOSED_BETA_TASK";

type ClosedBetaWorkUnit = {
  id: string;
  name: string;
  track: string;
  authorizationStatus: string;
  allowedStep: string;
  restrictions: string[];
};
```

Add the authorization reader and exact validator:

```ts
function readClosedBetaAuthorization(cwd: string): string {
  const path = join(cwd, CLOSED_BETA_REGISTRY_PATH);
  if (!existsSync(path)) {
    return NO_AUTHORIZED_CLOSED_BETA_TASK;
  }

  try {
    const parsed: unknown = JSON.parse(readFileSync(path, "utf8"));
    return isAuthorizedClosedBetaWorkUnit(parsed)
      ? AUTHORIZED_CBP_UI_STEP
      : NO_AUTHORIZED_CLOSED_BETA_TASK;
  } catch {
    return NO_AUTHORIZED_CLOSED_BETA_TASK;
  }
}

function isAuthorizedClosedBetaWorkUnit(
  value: unknown,
): value is ClosedBetaWorkUnit {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    return false;
  }

  const workUnit = value as Record<string, unknown>;
  const expectedKeys = [
    "allowedStep",
    "authorizationStatus",
    "id",
    "name",
    "restrictions",
    "track",
  ];
  if (Object.keys(workUnit).sort().join("\n") !== expectedKeys.join("\n")) {
    return false;
  }

  const restrictions = workUnit.restrictions;
  return (
    workUnit.id === "CBP-UI-001" &&
    workUnit.name === "Problem Solver Action Home" &&
    workUnit.track === "Closed Beta Preparation" &&
    workUnit.authorizationStatus === "approved" &&
    workUnit.allowedStep === "Problem Solver Action Home only" &&
    Array.isArray(restrictions) &&
    hasExactRestrictions(restrictions, [
      "No M1-M6 Frozen Core changes",
      "No Planning Contract or Coordinator changes",
      "No Repository or SwiftData changes",
      "No AI Service or Prompt changes",
      "No successor",
    ])
  );
}

function hasExactRestrictions(actual: unknown[], expected: string[]): boolean {
  return (
    actual.length === expected.length &&
    actual.every(
      (value) => typeof value === "string" && expected.includes(value),
    ) &&
    expected.every((value) => actual.includes(value))
  );
}
```

Extend the public result and `checkMilestoneGate` composition:

```ts
export type MilestoneGateResult = ProductMilestoneGateResult & {
  foundationAuthorization: string;
  closedBetaAuthorization: string;
};

const foundationAuthorization = readFoundationAuthorization(cwd);
const closedBetaAuthorization = readClosedBetaAuthorization(cwd);
const result: MilestoneGateResult = {
  ...productResult,
  foundationAuthorization,
  closedBetaAuthorization,
};
```

Pass both authorization values to `renderDashboard`. Build its allowed-step list exactly as follows:

```ts
const allowedSteps = [foundationAuthorization];
if (closedBetaAuthorization !== NO_AUTHORIZED_CLOSED_BETA_TASK) {
  allowedSteps.push(closedBetaAuthorization);
}

lines.push(
  "",
  "## Existing Product Track",
  "",
  "- Closed Beta Preparation (existing product track; M7 remains locked)",
  "",
  "## Allowed Next Step",
  "",
  ...allowedSteps.map((step) => `- ${step}`),
);
```

The generated Dashboard appends the Closed Beta step only when the registry validates. An invalid or missing Closed Beta registry returns `NO_AUTHORIZED_CLOSED_BETA_TASK` without weakening the Foundation result.

Run:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
npx tsx scripts/check-milestone-gate.ts M7
git diff --check
```

Expected: Gate tests pass; M7 remains locked; Dashboard contains both authorized steps; `docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json` has zero diff.

### Task 3: Execute the complete Contract implementation plan

**Files:**
- All Contract/specification/fixture/Swift/test files listed in section 2

- [ ] **Step 1: Execute Tasks 3–6 of the 2026-08-01 plan without reduction**

Required resulting surface:

```text
11 Planning Intent variants
3 read-only Planning Query variants
7 Planning Result variants
10 presentation routes
closed request envelope: version + requestId + subjectId + purpose
closed JSON Schema
v1.valid.json + v1.invalid.json
fail-closed TypeScript validation
fail-closed Swift Codable mirror
valid round-trip + invalid rejection parity
static A3/downstream dependency guard
```

Run the red/green commands at every step exactly as specified in the complete plan. Do not retain or create `fixtures/v1.json`.

- [ ] **Step 2: Confirm the Contract contains no Runtime dependency**

```bash
rg -n "ApplicationSession|IntentHandler|PlanningCoordinator|SwiftData|UserDefaults|URLSession|OpenAI|Anthropic|Prompt|ConversationState" \
  src/core/planning-application-contract \
  mylifeos/mylifeos/Application/Planning/PlanningApplicationContract.swift
```

Expected: no matches.

### Task 4: Execute compilation, regression, and validation evidence

**Files:**
- Create: `docs/EngineeringFoundation/EF0-A2-Contract-Validation-Report.md`
- Modify: `tests/kernel/ef0-a2-application-contract/application-contract.test.ts` only to register the report in the exact allowlist

- [ ] **Step 1: Execute Tasks 7–8 of the complete 2026-08-01 plan**

Run all required commands:

```bash
npx vitest run scripts/check-milestone-gate.test.ts
npx vitest run tests/kernel/ef0-a2-application-contract/application-contract.test.ts
npx tsc --noEmit
npx eslint src/core/planning-application-contract \
  tests/kernel/ef0-a2-application-contract/application-contract.test.ts \
  scripts/check-milestone-gate.ts \
  scripts/check-milestone-gate.test.ts
npm run test:m6
npm run test:golden-dataset
npx tsx scripts/check-milestone-gate.ts M7
xcodebuild -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-ef0-a2-current-state-derived \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: all commands exit `0`; Golden Dataset reports 970/1000 or a newer accepted score; M7 remains locked; iOS reports `BUILD SUCCEEDED`.

- [ ] **Step 2: Write only observed evidence into the Validation Report**

The report must use:

```text
Status: PASS — HUMAN ACCEPTANCE REQUIRED
Baseline: 6ba7dd96cec667be93f1de949d71c6ce9a1c670f
Allowed step: EF0-A2 Application Contract only
Contract version: 1.0.0
Runtime change: None
UI migration: None
EF0-A3 authorization: None
M7: Locked
Closed Beta track: Preserved independently
```

Do not record a passing command, count, score, or build result unless it was observed in the current execution.

### Task 5: Final allowlist, protected-scope, and handoff audit

**Files:**
- No new files

- [ ] **Step 1: Audit the branch against the corrected baseline**

```bash
git diff --name-only 6ba7dd96cec667be93f1de949d71c6ce9a1c670f...HEAD | sort
git diff --check 6ba7dd96cec667be93f1de949d71c6ce9a1c670f...HEAD
git status --short
```

Expected: only the files listed under “Created or modified by EF0-A2” differ; worktree is clean after planned commits.

- [ ] **Step 2: Prove protected authorities are unchanged**

```bash
git diff --quiet 6ba7dd96cec667be93f1de949d71c6ce9a1c670f...HEAD -- \
  docs/ClosedBeta/ClosedBetaTaskAuthorizationRegistry.json \
  docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md \
  mylifeos/mylifeos/Views \
  mylifeos/mylifeos/ViewModels
```

Expected: exit `0`.

- [ ] **Step 3: Stop for human acceptance**

Report:

```text
EF0-A2 Contract validation: PASS or actual failing status
Technical architecture ceiling after acceptance: 84%
EF0-A3: NOT AUTHORIZED
Repository boundary: NOT AUTHORIZED
AI Gateway boundary: NOT AUTHORIZED
M7: LOCKED
```

Do not activate EF0-A3. The project owner must accept the A2 Validation Report and separately authorize the A3 Task Package.

## Success criteria

This plan is complete only when:

1. the full 11/3/7 Contract exists;
2. TypeScript and Swift accept all valid fixtures and reject all invalid fixtures;
3. unknown fields and non-blank violations fail closed in both languages;
4. the Gate preserves EF0-A2 and CBP-UI-001 as independent authorized tracks;
5. the tracked Closed Beta registry and all protected product/runtime paths remain unchanged;
6. TypeScript, lint, M1–M6, Golden Dataset, Gate, and iOS Debug Build pass;
7. the Validation Report contains current observed evidence;
8. work stops for human acceptance with EF0-A3 and all later boundaries still locked.
