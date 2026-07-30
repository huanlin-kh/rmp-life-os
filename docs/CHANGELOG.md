# Changelog

## Product Architecture Closed Beta Progression Governance Closure

Status: FROZEN

Date: 2026-07-30

Notes:

- Closed `PA-GOV-EX1` after correcting unqualified freeze-time Dashboard wording across the current product architecture authorities.
- Preserved `Closed Beta Preparation` as historical freeze context and registered `Growth Path AI (CBP4)` as the current Dashboard Allowed Next Step.
- Changed no product semantics, Kernel/CSE authority or implementation scope; M1–M6 remain Frozen and M7 remains locked.
- Added independent PASS review, freeze record and executable acceptance regression.

## Product Positioning Specification v1.0 - Strategic Freeze

Status: FROZEN

Date: 2026-07-30

Freeze evidence:

- `docs/RMP-Life-OS-Product-Positioning-Specification-v1.0.md`;
- `docs/ProductPositioningV1Review.md`;
- `docs/ProductPositioningV1FreezeRecord.md`;
- `tests/kernel/product-positioning-v1.acceptance.test.ts`.

Notes:

- Froze Personal Evolution System as the product category and strategic positioning.
- Preserved Kernel / CSE authority, user sovereignty, and identity and gamification boundaries.
- This strategic freeze makes no runtime or milestone scope change and grants no implementation authority.

## 0.10.0 - Closed Beta Preparation CBP4

Version: 0.10.0

Milestone: CBP4

Status: Frozen

Date: 2026-07-29

Description: Growth Path AI Stable on Technical Architecture v1.1

Notes:
- 初始增长路径 AI 生成已冻结为单一 `goal_analysis` 责任，只输出目标理解、路线摘要与阶段骨架。
- 所有模型输出先经过有界精确 JSON Schema、业务规则、当前请求身份、版本与指纹校验，再进入合法 Planning Command。
- `PlanningCoordinator` 保持唯一编排入口；规范 Roadmap 候选与内部生成审计原子持久化，原始诊断不进入公开 ViewState。
- CBP4 核心 78 项、Architecture 6 项、cutover 42 项与治理 152 项定向验证通过；全仓 197 files / 2170 tests 通过。
- 本冻结不授权或实现 M7；Dashboard 继续将 M7 保持为锁定状态。

## 0.9.2 - CBP4-CUTOVER-EX1 Growth Path AI Cutover Freeze Exception

Version: 0.9.2

Milestone: CBP4-CUTOVER-EX1

Status: Frozen

Date: 2026-07-29

Description: Growth Path AI Unique-Entry Cutover and Atomic Generation Audit Stable

Notes:
- 仅替换既有 `PlanningCoordinator` 下的 `goal_analysis` 生成责任，不增加第二产品入口。
- 规范候选与校验后的内部生成审计同一原子提交；失败、陈旧、过深、循环或非法输出不改变规范状态。
- CBP3 其余渐进式规划责任、公共 DTO 脱敏、本地优先语义与五文件精确替换边界保持不变。
- Cutover、Planning Mock、SwiftData、治理回归、完整仓库测试与两个 iOS Debug scheme 通过。
- 本记录仅冻结 `CBP4-CUTOVER-EX1`；下一允许步骤为 Growth Path AI (CBP4)，M7 继续锁定。

## Technical Architecture v1.1 - Canonical Freeze

Status: Frozen Canonical Technical Architecture

Date: 2026-07-28

Notes:

- Froze Technical Architecture v1.1 as the canonical system-level technical architecture and preserved v1.0 as its historical baseline.
- Preserved the Product, Application, Kernel, AI, and Infrastructure five-layer model, CSE single commit authority, stateless Engine rule, Repository boundary, Local-first deployment, AI Gateway, and Event Governance.
- Added the governed Personal Evolution Runtime mapping: Evolution Orchestrator, Model Alignment Projection, Prediction–Reality–Correction flow, four semantic contracts, and separate Self / World correction targets.
- Added an independent PASS review, explicit freeze record, and executable architecture acceptance regression.
- Database Design, API Design, UI, Prompt, Provider, Runtime implementation, M7, and all new implementation work remain unauthorized; at this freeze date the Dashboard Allowed Next Step was Closed Beta Preparation.

## 3.0.0 - Personal Evolution Intelligence Architecture v3.0

Status: Frozen Unified Architecture

Date: 2026-07-28

Notes:

- Froze v3.0 as the canonical unified architecture and succession index across Personal Intelligence OS, Personal Evolution Theory, Personal Evolution Architecture, Kernel / CSE, and RMP Life OS.
- Preserved all existing domain authorities and the single Kernel / CSE fact and commit authority.
- Formalized the ten semantic roles, Challenge cross-layer mechanism, governed identity transition, and user-owned Personal Evolution Assets without creating new fact authorities.
- Distinguished Action, Governed Model Update, and Validated Adaptive Change.
- Added an independent PASS review, explicit freeze record, and executable architecture acceptance regression.
- Implementation remains unauthorized; at this freeze date the Dashboard Allowed Next Step was Closed Beta Preparation and M7 remained locked.

## 0.9.1 - CBP2-EX1 SwiftData Freeze Exception

Version: 0.9.1

Milestone: CBP2-EX1

Status: Frozen

Description: SwiftData Adapter and Idempotent Legacy Migration Stable

Notes:
- SwiftData Repository、规范化记录、不可变历史、幂等双来源迁移及失败关闭恢复已冻结。
- PlanningCoordinator 保持唯一正式规划写入入口；遗留 `.expedition` 写入在变更前被拒绝。
- 全量 1986 项测试、TypeScript 类型检查、架构审查与 iOS Debug 构建通过。
- Personal Evolution 与 M7 未开放；下一允许模块为 Growth Path AI (CBP4)。

## 0.9.0 - Closed Beta Preparation CBP3

Version: 0.9.0

Milestone: CBP3

Status: Frozen

Description: Planning Mock Flow Stable

Notes:
- Planning Mock Flow Knowledge Library, Contract, schemas, fixtures, pure TypeScript/Swift Engines, PlanningCoordinator runtime, local persistence closure, and SwiftUI delivery flow are frozen.
- Unit, 30-case Swift parity, 16-case real-filesystem integration, UI source-contract, clean iOS build, and Architecture Review checks are verified PASS.
- CBP1, CBP2, and M1–M6 frozen source remain unchanged; Mock Today remains a local deterministic link rather than a production Today insertion.
- Next allowed module: Growth Path AI (CBP4).

## 0.8.0 - Closed Beta Preparation CBP2

Version: 0.8.0

Milestone: CBP2

Status: Frozen

Description: Planning Local Persistence Stable

Notes:
- Planning Persistence Knowledge Library, Contract, schemas, fixtures, pure Engine, local Repository, immutable history, and recovery behavior are frozen.
- Unit, real-filesystem integration, cross-language, timeout, strict-concurrency, and Architecture Review checks are verified PASS.
- The only CBP1 change is the reviewed concurrency-annotation exception; CBP1 semantics and M1-M6 frozen source remain unchanged.
- Next allowed module: Planning Mock Flow (CBP3).

## 0.7.0 - Closed Beta Preparation CBP1

Version: 0.7.0

Milestone: CBP1

Status: Frozen

Description: Planning Data Foundation Stable

Notes:
- Planning Knowledge Library, Contract, JSON Schemas, pure state machine, fixtures, and Swift mirrors are frozen.
- Planning unit, integration, cross-language, and Architecture Review checks are verified PASS.
- Frozen M1-M6 source remains unchanged.
- Next allowed module: Planning Local Persistence (CBP2).

## 0.6.0 - RMP Milestone M6

Version: 0.6.0

Milestone: M6

Status: Frozen

Description: Execution / Action System Stable

Notes:
- Execution / Action System Stable.
- Action Knowledge Library, Action Contract, Action Retrieval Engine, Action Loop, Action Unit Test, and Action Integration Test are frozen.
- Architecture Review, Kernel, M1, M2, M3, M4, and M5 are verified PASS.
- Next allowed module: Closed Beta Preparation.

## 0.5.0 - RMP Milestone M5

Status: Frozen

Milestone: M5

Notes:
- Blueprint System Stable.
- Blueprint Knowledge Library, Blueprint Contract, Blueprint Retrieval Engine, Blueprint Unit Test, and Blueprint Integration Test are frozen.
- Architecture Review, Kernel, M1, M2, M3, and M4 are verified PASS.
- Next allowed module: Action Knowledge Library.

## 0.4.0 - RMP Milestone M4

Status: Frozen

Milestone: M4

Notes:
- Position System Stable.
- Position Knowledge Library, Position Contract, Position Evaluation Engine, Position Unit Test, and Position Integration Test are frozen.
- Architecture Review, Kernel, M1, M2, and M3 are verified PASS.
- Next allowed module: Blueprint Knowledge Library.

## 0.3.0 - RMP Milestone M3

Status: Frozen

Milestone: M3

Notes:
- Stage System Stable.
- Stage Library, Stage Contract, Stage Retrieval Engine, Stage Unit Test, and Stage Integration Test are frozen.
- Architecture Review, Kernel, M1, and M2 are verified PASS.
- Next allowed module: Position Library.

## 0.1.0 - RMP Core Milestone M1

Status: Frozen

Kernel: Stable

Notes:
- First formal freeze of RMP Core Milestone M1.
- Conversation State Engine, EngineContract, Intent Engine, Result Retrieval Engine, and Result Confirm Engine are frozen.
- Result Clarification integration is verified.
- Next allowed module: Verification Engine.
