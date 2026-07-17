# Personal Intelligence OS Product Architecture v2.0 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Produce the review-ready canonical candidate `RMP Life OS Personal Intelligence OS Product Architecture v2.0` without changing code, technical architecture, Kernel details, or current execution authority.

**Architecture:** Establish Personal Intelligence OS as the highest product architecture layer above RMP Life OS, then place Kernel, Earth Online, the path home, growth islands, and AI Companion within explicit product responsibilities. Preserve Product Architecture v1.1 and Kernel Specification v2.0 through a traceable compatibility section while keeping v1.1 authoritative until v2.0 is separately reviewed and frozen.

**Tech Stack:** Markdown product-architecture documentation; repository governance documents; no runtime technology.

---

## File Structure

- Create: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md` — complete Product Architecture v2.0 review candidate.
- Reference only: `docs/RMP-Life-OS-Product-Architecture-v1.1.md` — current frozen product authority; do not edit.
- Reference only: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md` — frozen downstream semantic authority; do not edit.
- Reference only: `docs/superpowers/specs/2026-07-17-personal-intelligence-os-product-architecture-audit-design.md` — approved migration design.
- Reference only: `docs/MilestoneDashboard.md` — current execution authority; do not edit.

### Task 1: Establish Document Authority and Product Thesis

**Files:**
- Create: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

- [ ] **Step 1: Create the authority header**

Set status to `REVIEW CANDIDATE`, identify Product Architecture v1.1 and the approved audit as sources, identify Kernel v2.0 as a downstream compatibility authority, and state that the document does not authorize implementation or alter Dashboard governance.

- [ ] **Step 2: Write Part 1 — redefine the product problem**

Explain why self-discipline, procrastination, task management, information, and effort are surface symptoms. Define the missing capability as a long-term personal intelligence loop for understanding self, understanding the relevant world, choosing, acting, learning, and adapting.

- [ ] **Step 3: Write Part 2 — define Personal Intelligence OS**

Define the mission, core value, user sovereignty, ten-year compounding asset, difference from an AI assistant, and difference from productivity tools. State explicitly that Personal Intelligence OS does not replace RMP Life OS; it is RMP's highest product philosophy and system architecture.

- [ ] **Step 4: Verify the thesis**

Run:

```bash
rg -n "最高产品|用户主权|普通 AI|效率工具|不替代 RMP" docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md
```

Expected: each required distinction appears in Parts 1–2.

### Task 2: Define the Overall System and Core Product Systems

**Files:**
- Modify: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

- [ ] **Step 1: Write Part 3 — overall architecture**

Define the authority relationship:

```text
Personal Intelligence OS
→ RMP Life OS
→ Kernel + Product Capability Systems
→ Earth Online / 路径主页 / 八岛 / AI Companion
```

Clarify that Kernel and product experiences are dependent responsibilities under RMP Life OS, not a misleading sequence where UI systems are below Kernel implementation.

- [ ] **Step 2: Write Personal Intelligence Model**

Include Self, Meaning & Values, Life State, Belief, Capability, Memory, and World. Preserve the five models required by the prompt while explicitly retaining Meaning & Values and Life State from v1.1 and the approved audit.

- [ ] **Step 3: Write Decision Intelligence System**

Define Context, Options, Prediction, Trade-off, Recommendation, and user-owned Decision. Separate recommendation from decision and decision-process quality from outcome quality.

- [ ] **Step 4: Write Evolution System**

Define Feedback, Experience, Learning, Model Update, and the closed loop in which the accepted update is used by the next Context.

- [ ] **Step 5: Write AI Companion System**

Define long-term Context, Reasoning, Recommendation, continuity, and Agent orchestration. State that AI is a product capability and companion, never the source of canonical personal facts or the owner of the user's final choice.

- [ ] **Step 6: Verify core-system coverage**

Run:

```bash
rg -n "Personal Intelligence Model|Decision Intelligence System|Evolution System|AI Companion System|Meaning & Values|Life State" docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md
```

Expected: all four systems and both preserved v1.1 concepts are present.

### Task 3: Place Existing Products and Define Boundaries

**Files:**
- Modify: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

- [ ] **Step 1: Write Part 5 — existing product relationships**

Define Earth Online as Personal Intelligence Visualization & Sensemaking, the path home as Action Navigation, the eight islands as Personal Intelligence Improvement Environments, and PlanningCoordinator as the single planning orchestration entry.

- [ ] **Step 2: Map all eight islands**

Retain 蓝图岛、认知岛、竞技岛、荣耀岛、复盘岛、小屋基地、人生沉淀岛、联盟岛. For each, define its improvement purpose, evidence contribution, and prohibition against directly rewriting Kernel facts.

- [ ] **Step 3: Write Part 6 — Kernel relationship**

State that Kernel defines semantic facts, decision and model-update legality, lifecycle, evidence, history, and unique authority. State that Personal Intelligence OS defines mission, user value, capability composition, product experience, and long-term evolution.

- [ ] **Step 4: Write Part 8 — four-way boundary matrix**

Separate Personal Intelligence OS, Kernel, product layer, and technical layer. Include examples, authority, outputs, and forbidden responsibilities for each.

- [ ] **Step 5: Verify boundary language**

Run:

```bash
rg -n "Earth Online|路径主页|蓝图岛|认知岛|竞技岛|荣耀岛|复盘岛|小屋基地|人生沉淀岛|联盟岛|Kernel|技术层" docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md
```

Expected: every named existing product and every architecture boundary appears.

### Task 4: Define the Ten-Year Roadmap, Compatibility, and Freeze Recommendation

**Files:**
- Modify: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

- [ ] **Step 1: Write Part 7 — ten-year roadmap**

Define the required five phases: Personal Intelligence Navigation MVP, Personal Model Accumulation, Life Digital Mirror, AI Life Companion, and Personal Intelligence OS Ecosystem. Distinguish product sequencing from current Dashboard authorization.

- [ ] **Step 2: Add v1.1 compatibility mapping**

Map v1.1 product definition, five layers, Earth Online, path home, eight islands, AI system, lifecycle, MVP, and long-term roadmap into v2.0. Mark each as preserved, reframed, or expanded; do not silently delete any responsibility.

- [ ] **Step 3: Add Kernel v2.0 consistency statement**

Confirm user sovereignty, fact-versus-inference separation, Decision primacy, legal state transition, feedback, evidence, history, and model-update governance remain downstream invariants.

- [ ] **Step 4: Write Part 9 — freeze recommendation**

Recommend formal upgrade because Personal Intelligence OS supplies the missing highest-order product purpose and a stable ten-year organizing principle. Keep the document as `REVIEW CANDIDATE` until user review and explicit freeze approval; do not claim that v1.1 has already been superseded.

### Task 5: Self-Review, Verify, and Commit Only the Architecture Document

**Files:**
- Verify: `docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md`

- [ ] **Step 1: Scan for placeholders and prohibited scope**

Run:

```bash
rg -n "TBD|TODO|FIXME|数据库字段|API 接口|具体代码|Kernel Detailed Design" docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md
```

Expected: no placeholders; any prohibited-scope term appears only in an explicit exclusion statement.

- [ ] **Step 2: Verify all nine required parts**

Run:

```bash
rg -n "^# 第一部分|^# 第二部分|^# 第三部分|^# 第四部分|^# 第五部分|^# 第六部分|^# 第七部分|^# 第八部分|^# 第九部分" docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md
```

Expected: exactly one heading for each required part.

- [ ] **Step 3: Verify repository formatting**

Run:

```bash
git diff --check -- docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md
```

Expected: exit 0 with no output.

- [ ] **Step 4: Verify no frozen authority was modified**

Run:

```bash
git diff --name-only -- docs/RMP-Life-OS-Product-Architecture-v1.1.md docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Specification-v2.0.md docs/MilestoneDashboard.md
```

Expected: no output.

- [ ] **Step 5: Commit only the architecture candidate**

Run:

```bash
git add -- docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md
git commit --only docs/RMP-Life-OS-Personal-Intelligence-OS-Product-Architecture-v2.0.md -m "docs: propose personal intelligence os product architecture v2"
```

Expected: commit contains exactly one new architecture document; pre-existing staged or unstaged user changes remain outside the commit.
