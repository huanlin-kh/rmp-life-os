# Four-System Scope and 51-Failure Attribution Correction Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the ambiguous whole-product four-system score with three independently reproducible layers, attribute all 51 diagnostic failures, and create one corrected single-parent governance Candidate.

**Architecture:** Keep Relay Exact 79 evidence isolated as Layer 1, score Phase 0–0.5 product integration from a new 60-check binary matrix as Layer 2, and retain the independent release-readiness matrix as Layer 3. Registry and Dashboard validation fail closed if layers are mixed, failures are unaccounted, or the superseded Candidate is presented as acceptable.

**Tech Stack:** Markdown governance evidence, JSON Registry, TypeScript Dashboard generator, Vitest, Git worktrees.

---

### Task 1: Freeze attribution evidence

**Files:**
- Create: `docs/EngineeringFoundation/Four-System-51-Failure-Attribution-Reconciliation-Report.md`
- Create: `docs/EngineeringFoundation/Three-Layer-Score-Scope-Reconciliation-Report.md`

- [ ] Record the structured full-suite identity: 2,117 tests, 2,067 pass, 50 current fail, plus one prior-only timeout failure.
- [ ] Record 45 stable F2 rows and 6 F4 rows with Layer 1/2 membership, P0/P1 status and scoring effect.
- [ ] Prove zero F1, F3, F5, F6 and F7 rows; therefore 51/51 are attributed.

### Task 2: Define and calculate Layer 2

**Files:**
- Create: `docs/EngineeringFoundation/Phase-0-0.5-Product-Integration-Maturity-Assessment.md`
- Modify: `docs/EngineeringFoundation/Four-System-Canonical-Capability-Maturity-Rubric.md`
- Modify: `docs/EngineeringFoundation/Final-Four-System-Capability-Maturity-Reassessment-Report.md`
- Modify: `docs/EngineeringFoundation/Four-System-Evidence-to-Score-Matrix.md`

- [ ] Define ten binary ten-point checks for each of six Layer 2 dimensions.
- [ ] Calculate `50/50/50/40/40/20`, arithmetic mean `42/100`.
- [ ] Keep Layer 1 Relay scores at 100 only under the exact name `Relay Four-System Component Capability`.
- [ ] Keep Layer 3 at `5/100 / BLOCKED`.

### Task 3: Establish fail-closed RED tests

**Files:**
- Modify: `scripts/check-milestone-gate.test.ts`

- [ ] Add assertions for all three layer names and scores.
- [ ] Add negative mutations for ambiguous component naming, 50/51 attribution, Layer 2 at 95, and superseded Candidate acceptability.
- [ ] Run `./node_modules/.bin/vitest run scripts/check-milestone-gate.test.ts`; expect failure before implementation.

### Task 4: Implement Registry and Dashboard correction

**Files:**
- Modify: `docs/EngineeringFoundation/FoundationTaskAuthorizationRegistry.json`
- Modify: `scripts/check-milestone-gate.ts`
- Modify: `docs/MilestoneDashboard.md`

- [ ] Add strict three-layer Registry data and exact report references.
- [ ] Reject any attribution count other than 51, any Layer 2 score at or above 95, and any status that accepts the old Candidate.
- [ ] Render the three layers without changing the existing Allowed Next Step.
- [ ] Run the focused test; expect GREEN.

### Task 5: Freeze exact governance scope and remaining packages

**Files:**
- Modify: `docs/EngineeringFoundation/Four-System-95-Point-Gap-Closure-Task-Package.md`
- Modify: `docs/EngineeringFoundation/Corrected-Governance-Exact-Manifest.md`
- Modify: `docs/EngineeringFoundation/Corrected-Governance-Candidate-Human-Acceptance-Request.md`
- Preserve byte-for-byte: three inherited lineage/V6 governance documents.

- [ ] Limit remaining work to three consolidated packages.
- [ ] Mark Candidate `b1b22b7f2eb7d7f4bbbda52da00ccc1d910fbcd5` superseded and not Human acceptable.
- [ ] Record one exact manifest and one final Human request.

### Task 6: Verify and create Candidate

**Files:** Exact governance manifest only.

- [ ] Run TypeScript, Lint, focused tests, governance/Frozen regressions and `git diff --check`.
- [ ] Generate Dashboard twice and require identical SHA-256.
- [ ] Verify Formal Audit, Runtime, Frozen, Relay and MVP-T16 candidate paths have zero drift.
- [ ] Stage only the exact manifest and create one commit with Parent `7db0113da212bbbb17607fb4342ee94595b863a8`.
- [ ] Verify Parent Count 1; do not Merge, Push, PR or Tag.
