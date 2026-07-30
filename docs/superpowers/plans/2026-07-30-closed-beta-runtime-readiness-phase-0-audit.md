# Closed Beta Runtime Readiness Phase 0 Audit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Re-verify the formal Closed Beta baseline against the approved Runtime Readiness design and produce an evidence-backed PASS or BLOCKED audit without modifying frozen M1–M6 behavior.

**Architecture:** This is a read-only production audit plus one Markdown evidence report. It verifies the generated Dashboard, frozen regression, planning single-entry boundary, state lifecycle, AI governance, local persistence, privacy/export, observability, and iOS build in a dedicated clean worktree. Discovered gaps are recorded as blockers and do not authorize repair.

**Tech Stack:** TypeScript 5, Vitest 4, Swift/SwiftUI, Xcode, shell source scans, Markdown audit evidence.

---

## Scope and file map

This plan intentionally covers only Phase 0 from `docs/superpowers/specs/2026-07-30-closed-beta-runtime-readiness-design.md`.

**Files created by execution:**

- `docs/Audit/ClosedBetaRuntimeReadinessAuditReport.md`: current evidence, verdict, blockers, and next legal action.

**Files read but not modified:**

- `docs/MilestoneDashboard.md`: current gate authority.
- `docs/RMP-Module-Development-Standard.md`: development sequence and bug investigation order.
- `docs/superpowers/specs/2026-07-30-closed-beta-runtime-readiness-design.md`: approved design.
- `docs/SingleEntryAudit.md`: current Result Clarification single-entry evidence.
- `docs/Audit/SingleEntryAuditReport.md`: historical and current single-entry details.
- `mylifeos/mylifeos/Views/StarterGuidePage.swift`: current onboarding/planning entry.
- `mylifeos/mylifeos/Views/HomeView.swift`: current planning read/write consumer.
- `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`: legacy planning store.
- `mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift`: direct AI capability used by planning UI.
- `tests/kernel/single-entry-audit.test.ts`: executable Result Clarification single-entry guard.
- `tests/kernel/cse-state-persistence-regression.test.ts`: state persistence guard.
- `tests/kernel/technical-architecture-v1.1.acceptance.test.ts`: frozen architecture boundary guard.

**Production modification rule:** No Swift, TypeScript, configuration, generated Dashboard, frozen document, or existing audit report may be modified by this plan.

### Task 1: Establish a clean and authorized audit baseline

**Files:**

- Read: `docs/MilestoneDashboard.md`
- Read: `docs/RMP-Module-Development-Standard.md`
- Read: `docs/superpowers/specs/2026-07-30-closed-beta-runtime-readiness-design.md`
- No files modified

- [ ] **Step 1: Execute from a dedicated clean worktree**

Use the worktree prepared by the selected execution workflow. Confirm it is not the dirty formal workspace:

```bash
pwd
git status --short
git branch --show-current
```

Expected: the path is a dedicated audit worktree, `git status --short` prints nothing, and the branch name begins with `codex/`.

- [ ] **Step 2: Read the two mandatory project gates**

```bash
sed -n '1,120p' docs/MilestoneDashboard.md
sed -n '1,180p' docs/RMP-Module-Development-Standard.md
```

Expected: M1–M6 are green and frozen, M7 is locked, and the only Allowed Next Step is `Closed Beta Preparation`.

- [ ] **Step 3: Verify the generated milestone gate**

```bash
npm run gate
```

Expected: exit code 0; the generated Dashboard still authorizes only `Closed Beta Preparation`.

- [ ] **Step 4: Stop if the baseline is not clean or the gate changed**

Do not repair the worktree, regenerate architecture, or reinterpret a changed gate. Report the exact `git status --short` or `npm run gate` output and stop this plan.

### Task 2: Re-run frozen Core and architecture evidence

**Files:**

- Test: `tests/kernel/architecture.acceptance.test.ts`
- Test: `tests/kernel/technical-architecture-v1.1.acceptance.test.ts`
- Test: `tests/kernel/m6-freeze.acceptance.test.ts`
- Test: `tests/dogfooding/golden-dataset.test.ts`
- No files modified

- [ ] **Step 1: Run the complete frozen M1–M6 regression chain**

```bash
npm run test:m6
```

Expected: exit code 0 with no failed M1–M6 Library, Contract, Engine, integration, architecture, or freeze test.

- [ ] **Step 2: Run the frozen Golden Dataset**

```bash
npm run test:golden-dataset
```

Expected: exit code 0 and a score at or above the threshold recorded in `docs/MilestoneDashboard.md`.

- [ ] **Step 3: Run the current architecture authority tests directly**

```bash
npx vitest run \
  tests/kernel/architecture.acceptance.test.ts \
  tests/kernel/technical-architecture-v1.1.acceptance.test.ts \
  tests/kernel/personal-evolution-intelligence-architecture-v3.acceptance.test.ts
```

Expected: exit code 0; no test claims implementation authority for the future Runtime.

- [ ] **Step 4: Stop on any frozen failure**

Record the failing test file, test name, and assertion. Do not edit a frozen module. A repair requires a separate diagnosis and, when frozen behavior is involved, the Exception Rule.

### Task 3: Verify single-entry and lifecycle closure

**Files:**

- Test: `tests/kernel/rco-single-entry-p0.test.ts`
- Test: `tests/kernel/single-entry-audit.test.ts`
- Test: `tests/kernel/input-router-regression.test.ts`
- Test: `tests/kernel/candidate-id-binding-regression.test.ts`
- Test: `tests/kernel/cse-state-persistence-regression.test.ts`
- Test: `tests/e2e/conversation-flow.test.ts`
- Read: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Read: `mylifeos/mylifeos/Views/HomeView.swift`
- Read: `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- No files modified

- [ ] **Step 1: Run the focused Result Clarification and state-lifecycle suite**

```bash
npx vitest run \
  tests/kernel/rco-single-entry-p0.test.ts \
  tests/kernel/single-entry-audit.test.ts \
  tests/kernel/input-router-regression.test.ts \
  tests/kernel/candidate-id-binding-regression.test.ts \
  tests/kernel/cse-state-persistence-regression.test.ts \
  tests/e2e/conversation-flow.test.ts
```

Expected: exit code 0. This proves the frozen Result Clarification path, not the separate SwiftUI planning path.

- [ ] **Step 2: Verify that a formal PlanningCoordinator implementation exists**

```bash
rg -n "(actor|class|struct|protocol)[[:space:]]+PlanningCoordinator" \
  mylifeos/mylifeos --glob '*.swift'
```

Expected on the baseline described by the 2026-07-26 audit: no match. Treat no match as a BLOCKED planning-entry finding, not as permission to add a Coordinator.

- [ ] **Step 3: Scan SwiftUI for direct AI and legacy planning-store calls**

```bash
rg -n "GoalPathArchitectAIService\(\)\.generate|ExpeditionBlueprintStore\.shared" \
  mylifeos/mylifeos/Views/StarterGuidePage.swift \
  mylifeos/mylifeos/Views/HomeView.swift
```

Expected on the current formal baseline: matches in both files. Record each file and line as evidence that the target `SwiftUI → Application Contract → PlanningCoordinator` boundary is not yet integrated.

- [ ] **Step 4: Verify that the legacy store is not SwiftData Repository authority**

```bash
rg -n "final class ExpeditionBlueprintStore|UserDefaults|@Model|ModelContainer|Repository" \
  mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift
```

Expected on the current formal baseline: the store exists and no complete SwiftData Repository authority is established in this file. Record the exact matches; do not migrate storage in this plan.

- [ ] **Step 5: Apply the mandatory diagnosis order**

Classify findings in this order:

```text
single entry → state lifecycle closure → Prompt
```

Expected: direct UI calls and missing PlanningCoordinator are assessed before any Prompt issue. This plan performs no Prompt edits.

### Task 4: Verify AI generation governance evidence

**Files:**

- Read: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- Read: `mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift`
- Test: `app/starter-guide-goal-readiness.test.ts`
- Test: `app/starter-guide-goal-decomposition-persistence.test.ts`
- Test: `app/starter-guide-route-generation-latency.test.ts`
- Test: `app/starter-guide-growth-path-compressor.test.ts`
- No files modified

- [ ] **Step 1: Run the current onboarding generation safeguards**

```bash
npx vitest run \
  app/starter-guide-goal-readiness.test.ts \
  app/starter-guide-goal-decomposition-persistence.test.ts \
  app/starter-guide-route-generation-latency.test.ts \
  app/starter-guide-growth-path-compressor.test.ts
```

Expected: exit code 0. Passing these tests proves current fingerprint and flow protections only; it does not prove a Coordinator commit boundary.

- [ ] **Step 2: Locate request, version, schema, and audit guards**

```bash
rg -n "requestID|requestFingerprint|schema|version|latency|validation|rawResponse|audit" \
  mylifeos/mylifeos/Views/StarterGuidePage.swift \
  mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift
```

Expected: request ID and fingerprint protection have matches. Any missing model identifier, Prompt version, schema version, raw-result history, latency, or validation audit field is recorded as a readiness gap; it is not implemented by this plan.

- [ ] **Step 3: Confirm provider output cannot be declared accepted by a source scan alone**

```bash
rg -n "updateAcceptedGoalPathArchitecture|setGeneratedLevels|updateQuickDirectionJSON" \
  mylifeos/mylifeos/Views/StarterGuidePage.swift
```

Expected on the current formal baseline: direct store-write matches. Classify this as PARTIAL governance because fingerprint checks exist but the approved Coordinator and Repository commit boundary is absent.

### Task 5: Audit privacy, export, deletion, and observability readiness

**Files:**

- Read: `mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift`
- Read: `mylifeos/mylifeos/Models/SOPAIService.swift`
- Read: `mylifeos/mylifeos/Views/StarterGuidePage.swift`
- No files modified

- [ ] **Step 1: Search for a formal user-data export and deletion boundary**

```bash
rg -n "exportUserData|deleteAllUserData|UserDataExport|PrivacySettings|deleteAccountData" \
  mylifeos/mylifeos --glob '*.swift'
```

Expected on the current formal baseline: no match. Record user export and comprehensive deletion as a Closed Beta readiness blocker; do not create the feature in this plan.

- [ ] **Step 2: Inspect existing generation observability records**

```bash
rg -n "ExpeditionRouteGenerationAuditLog|routeGenerationAuditLogs|appendRouteGenerationAuditLog" \
  mylifeos/mylifeos/Models/ExpeditionBlueprintModels.swift \
  mylifeos/mylifeos/Models/SOPAIService.swift
```

Expected: current route-generation audit types and writes have matches. Classify observability as PARTIAL because the records remain attached to the legacy store and do not prove the approved Repository, privacy, export, or deletion boundary.

- [ ] **Step 3: Check sensitive logging surfaces**

```bash
rg -n "print\(|NSLog\(|Logger\(|os_log\(" \
  mylifeos/mylifeos/Views/StarterGuidePage.swift \
  mylifeos/mylifeos/Models/GoalPathArchitectAIService.swift \
  mylifeos/mylifeos/Models/SOPAIService.swift
```

Expected: copy every match into the audit evidence and classify whether it logs identifiers/diagnostics or full personal content. Any full personal content in default logs is a privacy blocker; this plan does not edit logging code.

### Task 6: Run full static checks and iOS Debug build

**Files:**

- Read: `package.json`
- Read: `mylifeos/mylifeos.xcodeproj/project.pbxproj`
- No files modified

- [ ] **Step 1: Run the full Vitest suite**

```bash
npm test
```

Expected: exit code 0 with zero failed tests.

- [ ] **Step 2: Run lint**

```bash
npm run lint
```

Expected: exit code 0. Record warnings; any error blocks readiness.

- [ ] **Step 3: Run TypeScript type checking**

```bash
npx tsc --noEmit
```

Expected: exit code 0.

- [ ] **Step 4: Run an isolated iOS Simulator Debug build**

```bash
AUDIT_DERIVED_DATA="$(mktemp -d /tmp/rmp-cbp-runtime-audit.XXXXXX)"
xcodebuild -quiet \
  -project mylifeos/mylifeos.xcodeproj \
  -scheme mylifeos \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$AUDIT_DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  build
```

Expected: exit code 0. Record warnings, but any compiler error blocks readiness. Preserve the explicit temporary path in the audit evidence; cleanup is optional because it is isolated under `/tmp`.

### Task 7: Write the evidence report and stop at the legal boundary

**Files:**

- Create: `docs/Audit/ClosedBetaRuntimeReadinessAuditReport.md`
- No production files modified

- [ ] **Step 1: Create the report from observed evidence**

Create the report with this exact structure and with command results copied accurately:

```markdown
# Closed Beta Runtime Readiness Audit Report

Status: BLOCKED

Date: 2026-07-30

Scope: Closed Beta Preparation Phase 0 audit only

Implementation Authority: NONE

## Gate

- Allowed Next Step: Closed Beta Preparation
- M1–M6: Frozen
- M7: Locked

## Verification Results

| Check | Result | Evidence |
| --- | --- | --- |
| Milestone gate | PASS | `npm run gate` |
| Frozen M1–M6 regression | PASS | `npm run test:m6` |
| Golden Dataset | PASS | `npm run test:golden-dataset` |
| Result Clarification single entry | PASS | Focused six-file Vitest command |
| PlanningCoordinator single entry | BLOCKED | No formal Swift implementation found |
| UI isolation from AI and storage | FAIL | Direct calls in `StarterGuidePage.swift` and `HomeView.swift` |
| Planning Repository authority | BLOCKED | Formal baseline still uses legacy planning store |
| AI request fingerprint protection | PARTIAL PASS | Request ID and fingerprint checks exist |
| AI generation audit completeness | PARTIAL | Request ID and fingerprint exist; no unified governed generation record is proven |
| User export and comprehensive deletion | BLOCKED | No formal Swift boundary found |
| Local observability | PARTIAL | Route-generation audit exists in the legacy store |
| Sensitive logging review | PARTIAL | Diagnostic `print` calls exist and require content classification |
| Full TypeScript checks | PASS | `npm test`, `npm run lint`, `npx tsc --noEmit` |
| iOS Debug Build | PASS | Isolated `xcodebuild` command |

## Blocking Findings

1. The formal SwiftUI planning path has no integrated `PlanningCoordinator` single entry.
2. Planning UI directly invokes AI and writes the legacy planning store.
3. The formal baseline does not yet prove the approved Repository/SwiftData authority and recovery boundary.
4. Existing fingerprint protection does not replace the missing Application commit boundary.
5. The formal baseline does not expose a complete user-data export and deletion boundary.

## Preserved Boundaries

- No M1–M6 frozen behavior was modified.
- No M7 or Personal Evolution Runtime capability was opened.
- No Prompt was modified before single-entry and lifecycle findings were resolved.
- No NestJS, FastAPI, network API, cloud database, or remote synchronization was introduced.

## Next Legal Action

Do not implement the Future Runtime. Review the existing isolated Planning/CBP2 candidate branches against their own MDS, architecture-review, acceptance, freeze, and integration evidence. Any proposed integration into the formal baseline requires a separate approved plan with explicit conflict handling and must preserve all user worktree changes.
```

If any expected PASS command failed, keep `Status: BLOCKED`, change only the corresponding table result to `FAIL`, and add the exact failing test or command under `Blocking Findings`. Do not soften or omit a failure.

- [ ] **Step 2: Validate report scope and wording**

```bash
rg -n "Status: BLOCKED|Implementation Authority: NONE|M7: Locked|No M1–M6 frozen behavior was modified|Do not implement the Future Runtime" \
  docs/Audit/ClosedBetaRuntimeReadinessAuditReport.md
git diff --check -- docs/Audit/ClosedBetaRuntimeReadinessAuditReport.md
```

Expected: every required boundary statement is present and `git diff --check` prints nothing.

- [ ] **Step 3: Confirm that only the audit report changed**

```bash
git status --short
```

Expected: only `docs/Audit/ClosedBetaRuntimeReadinessAuditReport.md` is untracked or modified in the dedicated audit worktree.

- [ ] **Step 4: Commit only the audit report**

```bash
git add -- docs/Audit/ClosedBetaRuntimeReadinessAuditReport.md
git commit -m "docs: audit closed beta runtime readiness"
```

Expected: one commit containing only the audit report.

- [ ] **Step 5: Handoff without starting repairs**

Report the audit verdict, command evidence, exact blockers, report path, and commit. Stop. A separate approved design and plan are required before integrating a PlanningCoordinator candidate or changing production code.
