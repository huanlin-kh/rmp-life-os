# Closed Beta Integration Baseline Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Produce a clean, fully verified Closed Beta product baseline and integrate the Planning Data Foundation candidate so `CBP2-EX1` can receive an evidence-based Architecture Review and Freeze decision.

**Architecture:** Start from the committed formal baseline in an isolated worktree, reproduce failures, and mechanically transfer only test-proven product files from the dirty formal workspace. After the baseline is green, merge the Planning candidate and resolve overlaps around `PlanningCoordinator` as the sole planning mutation entry, then complete the exception's review and freeze records.

**Tech Stack:** Swift 5 / SwiftUI / SwiftData, TypeScript 5, Vitest 4, ESLint, Xcode simulator build, Markdown governance documents, Git worktrees.

---

## File map

- `docs/superpowers/specs/2026-07-27-closed-beta-integration-baseline-design.md` — scope, transfer manifest, authority and completion rules.
- `docs/superpowers/plans/2026-07-27-closed-beta-integration-baseline.md` — executable checklist and evidence commands.
- `docs/ClosedBetaIntegrationBaselineReview.md` — final clean-baseline verification record, created only after all baseline checks pass.
- `tests/kernel/planning-swiftdata-architecture.acceptance.test.ts` — executable CBP2-EX1 architecture and freeze constraints.
- `docs/PlanningSwiftDataArchitectureReview.md` — CBP2-EX1 Architecture Review evidence.
- `docs/Milestones/CBP2-EX1.md` — exception completion record.
- `docs/FreezePolicy.md`, `docs/CHANGELOG.md`, `docs/RMP-Roadmap.md`, `docs/MilestoneDashboard.md` — freeze governance, updated only in the sequence defined below.
- Swift files listed in the design transfer manifest — current product baseline and subsequent Planning conflict resolution.

### Task 0: Establish the governed work unit

**Files:**
- Create: `docs/superpowers/specs/2026-07-27-closed-beta-integration-baseline-design.md`
- Create: `docs/superpowers/plans/2026-07-27-closed-beta-integration-baseline.md`

- [x] **Step 1: Confirm the unique allowed entry**

Run `sed -n '1,220p' docs/MilestoneDashboard.md` and `sed -n '1,280p' docs/RMP-Module-Development-Standard.md`.

Expected: M1-M6 are green and Frozen, M7 is locked, and `Allowed Next Step` is `Closed Beta Preparation`.

- [x] **Step 2: Confirm isolation**

Run `git status --short --branch` and `git worktree list`.

Expected: current path is the clean `codex/closed-beta-integration-baseline-v2` worktree, not the dirty formal workspace.

- [x] **Step 3: Write and self-review design and plan**

Run:

```bash
rg -n 'T[B]D|T[O]DO|implement la[t]er|fill in detai[l]s|similar t[o]' \
  docs/superpowers/specs/2026-07-27-closed-beta-integration-baseline-design.md \
  docs/superpowers/plans/2026-07-27-closed-beta-integration-baseline.md
```

Expected: no placeholder instructions.

- [ ] **Step 4: Commit governance documents**

```bash
git add docs/superpowers/specs/2026-07-27-closed-beta-integration-baseline-design.md \
  docs/superpowers/plans/2026-07-27-closed-beta-integration-baseline.md
git commit -m "docs: define closed beta integration baseline"
```

Expected: one documentation-only commit.

### Task 1: Capture clean-baseline RED evidence

**Files:**
- Read: `package.json`
- Read: `mylifeos/mylifeos.xcodeproj/project.pbxproj`
- Test: existing product regression suites

- [ ] **Step 1: Install locked dependencies**

Run `npm install`.

Expected: dependencies install without changing application behavior. Retain a lockfile change only if required by the installed toolchain.

- [ ] **Step 2: Reproduce action/growth failures**

```bash
npx vitest run app/action-expedition-route-animation.test.ts \
  app/action-growth-detail-sheets.test.ts \
  tests/ios/action-focus-step-settlement.test.ts
```

Expected before repair: FAIL because the committed baseline lacks or diverges from current formal action/growth sources.

- [ ] **Step 3: Reproduce life-experience/world failures**

```bash
npx vitest run app/archive-sediment-single-screen.test.ts \
  app/my-world-life-track-route.test.ts \
  app/my-world-overview-safe-area.test.ts app/sediment-hero-banner.test.ts
```

Expected before repair: FAIL in current world/life-experience source contracts.

- [ ] **Step 4: Reproduce starter-guide/focus failures**

```bash
npx vitest run app/starter-guide-position-entry-dialog.test.ts \
  app/starter-guide-starting-point-ai.test.ts \
  tests/ios/action-focus-step-settlement.test.ts
```

Expected before repair: FAIL in current starter-guide or focus source contracts.

- [ ] **Step 5: Reproduce iOS build failure**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-cbp-integration-baseline-red \
  CODE_SIGNING_ALLOWED=NO build
```

Expected before repair: FAIL on missing symbols or project references; preserve the exact diagnostics as execution evidence.

### Task 2: Restore action and growth product state

**Files:**
- Create/modify: design section 5.1 files
- Test: action route, growth sheets and focus settlement suites

- [ ] **Step 1: Transfer compiler-proven missing action/growth model files**

Copy these exact files from `/Volumes/SSD/MyProjects/my-life-os真身` to the same relative locations here:

```text
mylifeos/mylifeos/Models/GrowthValueRules.swift
mylifeos/mylifeos/Models/GrowthWinRateSummary.swift
mylifeos/mylifeos/Models/ActionExpeditionHomeAssets.swift
mylifeos/mylifeos/Models/CommittedActionStore.swift
mylifeos/mylifeos/Models/AppAppearanceStore.swift
mylifeos/mylifeos/Models/ActionWinRateRules.swift
mylifeos/mylifeos/DeepFocus/Models/FocusCrystalRewardRules.swift
```

Expected: `git status --short` lists only these additions and work-unit documents.

- [ ] **Step 2: Transfer only divergent sources and their current regression contracts**

For each candidate file, run `git diff --no-index -- <formal-file> <worktree-file>` before copying. Synchronize the three action/growth test files from design section 5.4 and verify they are byte-identical to the passing formal versions. If `project.pbxproj` is required, confirm its diff contains only file references/build membership, not signing or scheme changes.

- [ ] **Step 3: Run focused action/growth tests**

```bash
npx vitest run app/action-expedition-route-animation.test.ts \
  app/action-growth-detail-sheets.test.ts \
  tests/ios/action-focus-step-settlement.test.ts
```

Expected: PASS.

- [ ] **Step 4: Build the repaired slice**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-cbp-action-growth CODE_SIGNING_ALLOWED=NO build
```

Expected: `BUILD SUCCEEDED`, or the next failure points exclusively to a Task 3/4 dependency.

- [ ] **Step 5: Commit the slice**

Stage only proven action/growth files and run `git commit -m "fix: restore action and growth baseline"`.

### Task 3: Restore life-experience and world product state

**Files:**
- Create/modify: design section 5.2 files
- Test: world/life-experience suites from Task 1

- [ ] **Step 1: Transfer life-experience/world sources and current regression contracts**

Copy the exact design-section 5.2 files and four paired world/life-experience tests from design section 5.4. Inspect `git diff --stat` and `git diff --check`, and verify transferred tests are byte-identical to the passing formal versions.

- [ ] **Step 2: Run focused tests**

```bash
npx vitest run app/archive-sediment-single-screen.test.ts \
  app/my-world-life-track-route.test.ts \
  app/my-world-overview-safe-area.test.ts app/sediment-hero-banner.test.ts
```

Expected: PASS.

- [ ] **Step 3: Run iOS Debug build**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-cbp-life-world CODE_SIGNING_ALLOWED=NO build
```

Expected: `BUILD SUCCEEDED`, or remaining diagnostics exclusively identify Task 4 files.

- [ ] **Step 4: Commit the slice**

Stage only life-experience/world files and run `git commit -m "fix: restore life experience baseline"`.

### Task 4: Restore starter-guide and focus product state

**Files:**
- Modify: design section 5.3 files
- Test: starter-guide and focus suites from Task 1

- [ ] **Step 1: Transfer only sources named by focused failures**

Compare before copying. Start with `HomeView.swift`, `StarterGuidePage.swift`, `ExpeditionBlueprintModels.swift`, and `ActionFocusStepPage.swift`. Add `StartingPointAIService.swift` or `BlueprintPageLayout.swift` only if a still-failing assertion proves it is required.

- [ ] **Step 2: Run focused tests**

```bash
npx vitest run app/starter-guide-position-entry-dialog.test.ts \
  app/starter-guide-starting-point-ai.test.ts \
  tests/ios/action-focus-step-settlement.test.ts
```

Expected: PASS.

- [ ] **Step 3: Run iOS Debug build**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-cbp-starter-focus CODE_SIGNING_ALLOWED=NO build
```

Expected: `BUILD SUCCEEDED`.

- [ ] **Step 4: Commit the slice**

Stage only starter-guide/focus files and run `git commit -m "fix: restore starter guide baseline"`.

### Task 5: Certify the clean product baseline

**Files:**
- Create: `docs/ClosedBetaIntegrationBaselineReview.md`

- [ ] **Step 0: Close any additional full-regression product slice**

If the first `npm test` reveals a source/test pair outside Tasks 2-4, add it to the design manifest, synchronize only the proven files, run its focused tests, run the iOS Debug build, and commit it as a separate baseline slice before certification. The first observed slice is character appearance: six affected test files, four directly-read SwiftUI sources, and compiler-proven model dependencies from design section 5.5.

- [ ] **Step 1: Run complete verification**

```bash
npm test
npm run lint
npx tsc --noEmit
npm run gate
npm run test:m6
npm run test:golden-dataset
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-cbp-baseline-final CODE_SIGNING_ALLOWED=NO build
```

Expected: all pass; Golden Dataset remains 970/1000; M1-M6 remain green and M7 locked.

If TypeScript fails in frozen core, stop the matrix, activate only `docs/Exceptions/CBP-BASELINE-EX1-Type-Coherence.md`, reproduce the failure, synchronize its nine exact files, and require `npx tsc --noEmit`, `npm test`, `npm run test:m1`, and `npm run test:m6` to pass before resuming this step.

- [ ] **Step 2: Create review from actual evidence**

Record branch/commit, command, result, test counts, build result, authority checks, scope checks and `Overall: PASS`. Do not write PASS before Step 1 passes.

- [ ] **Step 3: Commit certification**

Run `git add docs/ClosedBetaIntegrationBaselineReview.md` and `git commit -m "docs: certify closed beta integration baseline"`.

### Task 6: Merge Planning Data Foundation

**Files:**
- Merge source: `codex/planning-data-foundation`
- Modify: only merge-conflicted product/planning files
- Test: planning and conflict-adjacent suites

- [ ] **Step 1: Merge without committing**

Run `git merge --no-ff --no-commit codex/planning-data-foundation` and inspect `git status --short`.

Expected: conflicts are explicit; no silent product overwrite.

- [ ] **Step 2: Resolve conflicts around the single entry**

In `HomeView.swift`, `StarterGuidePage.swift`, `ExpeditionBlueprintModels.swift` and related files, preserve current UI behavior while routing planning writes through `PlanningCoordinator`. Views may not call AI services, SwiftData contexts, repositories or legacy mutators directly. Use `apply_patch` for semantic resolution.

- [ ] **Step 3: Run all 15 candidate planning suites and conflict-adjacent suites**

Expected: the existing 124 planning tests and starter-guide/focus regressions pass.

- [ ] **Step 4: Run iOS Debug build**

```bash
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-cbp-planning-merge CODE_SIGNING_ALLOWED=NO build
```

Expected: `BUILD SUCCEEDED`.

- [ ] **Step 5: Complete merge commit**

Run `git commit`, retain the generated merge message, and verify the commit has two parents.

### Task 7: Complete CBP2-EX1 Architecture Review

**Files:**
- Create: `tests/kernel/planning-swiftdata-architecture.acceptance.test.ts`
- Create: `docs/PlanningSwiftDataArchitectureReview.md`
- Create: `docs/Milestones/CBP2-EX1.md`
- Modify: `docs/FreezePolicy.md`
- Modify: `docs/CHANGELOG.md`

- [ ] **Step 1: Add architecture acceptance test and prove RED**

Use the existing red test from `codex/cbp2-ex1-freeze`. It must assert Coordinator-only writes/no SwiftData in views, atomic versioned recovery, idempotent migration/relaunch, all 18 guarded legacy mutators, complete review/freeze evidence, and M7 Not Started.

Run `npx vitest run tests/kernel/planning-swiftdata-architecture.acceptance.test.ts`.

Expected initially: RED only for missing review/freeze evidence, not implementation behavior.

- [ ] **Step 2: Write review from verified facts**

Cover single entry, state closure, atomic boundary, history, migration idempotency, fingerprint validation, UI isolation, local-first scope and M1-M6 non-regression. Set `Overall: PASS` only with command evidence.

- [ ] **Step 3: Write exception and freeze records**

Create the milestone record and update FreezePolicy/CHANGELOG. Keep Roadmap and Dashboard unchanged. State explicitly that CBP2-EX1 is a Closed Beta freeze exception, not M7.

- [ ] **Step 4: Run acceptance regressions**

```bash
npx vitest run tests/kernel/planning-swiftdata-architecture.acceptance.test.ts
npx vitest run scripts/check-milestone-gate.test.ts
```

Expected: pass except any assertion intentionally awaiting Task 8's Roadmap-only transition.

- [ ] **Step 5: Commit review artifacts**

Stage only the test, review, milestone, FreezePolicy and CHANGELOG; commit with `test: certify planning SwiftData architecture`.

### Task 8: Freeze CBP2-EX1 and verify final state

**Files:**
- Modify: `docs/RMP-Roadmap.md`
- Regenerate: `docs/MilestoneDashboard.md`

- [ ] **Step 1: Make Roadmap-only freeze commit**

Change only the CBP2-EX1 machine authorization and matching prose status from `Current` to `Frozen`. Verify `git status --short` lists only `docs/RMP-Roadmap.md`, then commit with `docs: freeze CBP2-EX1`.

- [ ] **Step 2: Regenerate Dashboard**

Run `npm run gate` and inspect `git diff -- docs/MilestoneDashboard.md`.

Expected: frozen exception shown, M1-M6 green, M7 locked.

- [ ] **Step 3: Run final verification**

```bash
npm test
npm run lint
npx tsc --noEmit
npm run gate
npm run test:m6
npm run test:golden-dataset
xcodebuild -project mylifeos/mylifeos.xcodeproj -scheme mylifeos \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath /tmp/rmp-cbp-planning-final CODE_SIGNING_ALLOWED=NO build
git diff --check
git status --short
```

Expected: all checks pass, Golden Dataset 970/1000, `BUILD SUCCEEDED`, only generated Dashboard awaits commit.

- [ ] **Step 4: Commit generated Dashboard**

Run `git add docs/MilestoneDashboard.md` and `git commit -m "docs: refresh closed beta milestone dashboard"`.

- [ ] **Step 5: Record final state**

Run `git log --oneline --decorate -12` and `git status --short --branch`.

Expected: clean, auditable baseline restoration, Planning merge, Architecture Review and freeze sequence.

## Self-review result

- Scope coverage: baseline restoration, Planning merge, Coordinator invariant, persistence closure, Architecture Review, freeze ordering and full verification each map to a task.
- Placeholder scan: no deferred implementation placeholders are permitted.
- Type consistency: no speculative API is introduced; semantic changes remain constrained by existing Planning contracts and tests.
- Governance consistency: M1-M6 stay Frozen, M7 stays Not Started, and CBP2-EX1 remains a Closed Beta freeze exception.
