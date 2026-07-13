# RMP Module Development Standard (MDS) V1.0

中文名：RMP 模块开发标准

Status: READY

## 1. File Position

RMP Module Development Standard, abbreviated as MDS, is the unified development standard for all RMP modules.

Any new module must follow MDS.

Mandatory rules:
- Do not skip steps.
- Do not develop Engine directly.
- Do not bypass tests.

Bug investigation order:
- First check whether the bug bypasses the single entry point.
- Then check whether the related state lifecycle is not closed.
- Only after the entry point and state lifecycle are verified, check Prompt.

MDS is not only for Milestone development. It applies to every new module, including but not limited to:
- AI Coach
- Social System
- PK System
- Any future RMP module

## 2. Fixed Development Sequence

Every module must strictly follow this order:

```text
Step 1
Knowledge Library
↓
Step 2
Contract
↓
Step 3
Engine Implementation
↓
Step 4
Unit Test
↓
Step 5
Integration Test
↓
Step 6
Architecture Review
↓
Step 7
Freeze
```

Forbidden:
- Skipping steps.

## Step 1: Knowledge Library

Goal:

Build the knowledge asset.

Includes:
- Data structure
- Knowledge
- Rule
- Validation
- Test

Forbidden:
- Engine
- LLM

Output:
- `XXXKnowledgeLibrary.md`
- `types.ts`
- `library.ts`
- `validate-library.ts`
- `test.ts`

Completion standard:

Library Test must be 100% PASS.

## Step 2: Contract

Goal:

Define:
- Input
- Output
- Patch
- Permission
- Validation

Forbidden:
- Engine
- LLM

Output:
- `XXXContract.md`
- `types.ts`
- `validate-patch.ts`
- `test.ts`

Completion standard:

Contract Test must PASS.

## Step 3: Engine

Goal:

Implement:

```text
Library
↓
Patch
```

Forbidden:
- Free generation
- Saving state
- Modifying `ConversationState`

Output:
- `XXXEngine.ts`

Completion standard:

Engine must compile successfully.

## Step 4: Unit Test

Goal:

Verify Engine.

Only test:
- Engine

Forbidden:
- Testing Pipeline

Completion standard:

100% PASS.

## Step 5: Integration Test

Goal:

Verify Pipeline.

Example:

```text
Kernel
↓
Intent
↓
Result
↓
Verification
↓
Stage
```

All relevant parts must work together.

Completion standard:

100% PASS.

## Step 6: Architecture Review

Goal:

Check whether the whole module violates RMP architecture.

At minimum, review:
- Library is the single source of knowledge.
- Engine does not save state.
- Patch is legal.
- `ConversationState` is not polluted.
- LLM is not called.
- History is complete.
- Version is complete.

Completion standard:

Architecture Review must PASS.

## Step 7: Freeze

Goal:

Officially freeze the module.

Create or update:
- Milestone
- FreezePolicy
- Regression
- CHANGELOG
- Roadmap

Future modifications must pass Regression.

## 3. Knowledge Layer

Use the unified Knowledge Library pattern.

Examples:
- Result Knowledge Library
- Verification Knowledge Library
- Stage Knowledge Library
- Position Knowledge Library
- Blueprint Knowledge Library
- Action Knowledge Library

Forbidden:
- Engine hardcoding knowledge.

## 4. Contract Layer

Use the unified Contract pattern.

Contract is responsible for boundaries.

Forbidden:
- Business logic.

## 5. Engine Layer

Use the unified Engine pattern:
- Retrieval
- Evaluation
- Engine

Forbidden:
- Generation
- LLM
- Saving state

## 6. Testing Layer

Use the unified testing sequence:

```text
Unit Test
↓
Integration Test
↓
Architecture Review
```

Forbidden:
- Direct Freeze.

## 7. Freeze Layer

Use the unified Freeze pattern.

Includes:
- Regression
- Roadmap
- CHANGELOG
- Legacy
- Merge Rule

## 8. Milestone Checklist

Any Milestone must be fully YES before completion.

- Library: ☐
- Contract: ☐
- Engine: ☐
- Unit Test: ☐
- Integration Test: ☐
- Architecture Review: ☐
- Freeze: ☐

All items must be YES before a Milestone can be completed.

## 9. Roadmap Rule

Roadmap must progress step by step:

```text
M1
↓
M2
↓
M3
↓
M4
↓
M5
↓
M6
```

Forbidden:
- Crossing Milestones.

## 10. AI Rule

Before any development, any AI coding agent, including Codex, Claude Code, and Cursor, must first read the project entry point:

```text
docs/MilestoneDashboard.md
```

Then read this standard:

```text
docs/RMP-Module-Development-Standard.md
```

Then development may begin.

Forbidden:
- Skipping Dashboard.
- Skipping MDS.

## 11. Bug Investigation Rule

任何 Bug，必须按以下顺序排查：

```text
Step 1
是否绕过了唯一入口
↓
Step 2
状态是否没有闭环
↓
Step 3
Prompt 是否有问题
```

Mandatory rules:
- 唯一入口优先于局部补丁。
- 状态闭环优先于 Prompt 修改。
- Prompt 只能在确认入口正确、状态闭环正确之后再排查。
- 禁止把入口绕行或状态生命周期缺口归因给 Prompt。

## 12. Final Principle

RMP is not Prompt-driven development.

RMP is not AI-driven development.

RMP is Standard-driven development.

Standard is above Prompt.

Standard is above Engine.

Standard is above AI.

Every module must follow MDS.
