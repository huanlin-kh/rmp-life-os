# RMP Life OS Full Evolution Architecture v1.0

- **Status:** FROZEN
- **Date:** 2026-08-01
- **Freeze date:** 2026-08-01
- **Authority:** CANONICAL PRODUCT CAPABILITY AND UNLOCK ARCHITECTURE
- **Approved candidate baseline:** commit `52e211673`
- **Architecture review:** `docs/FullEvolutionArchitectureV1Review.md`
- **Freeze record:** `docs/FullEvolutionArchitectureV1FreezeRecord.md`
- **User confirmation:** CONFIRMED
- **Product model:** Full Architecture First + Evolution Unlock
- **Technical baseline:** `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.1.md`
- **Execution authority:** `docs/MilestoneDashboard.md` → `Allowed Next Step`
- **Implementation authority:** NONE

## 0. Architecture decision

RMP Life OS 采用：

> 完整逻辑架构一次性设计，产品能力通过 Evolution Unlock 逐步开放，物理实现严格按治理 Gate 增量落地。

本文中的 Phase 1–6 是产品能力与用户成长解锁层，不是新的技术层、六套后端、六个 App 或六个状态权威。既有 Product、Application、Kernel、AI、Infrastructure 五层技术架构继续保持权威。

“数据模型一次性完整”表示一次冻结完整逻辑模型、数据所有权、Contract、Port、Event Catalog 与演进规则；物理表、Migration、Engine 和业务实现仍按 Dashboard 与 MDS 逐模块落地。

## 1. Overall Architecture

```mermaid
flowchart TB
    U["用户成长与 Feature Unlock"]

    subgraph CAP["产品能力演进栈 · Phase 不是技术层"]
        P6["Phase 6 · Personal Evolution OS"]
        P5["Phase 5 · Earth Online"]
        P4["Phase 4 · Life Blueprint"]
        P3["Phase 3 · AI Evolution Brain"]
        P2["Phase 2 · Character Growth"]
        P1["Phase 1 · Minimum Evolution Loop"]
        F["Foundation · Evolution Kernel"]
    end

    U --> P6 --> P5 --> P4 --> P3 --> P2 --> P1 --> F

    subgraph TECH["冻结的五层技术架构"]
        T1["Product Experience · SwiftUI"]
        T2["Application · Contract / Use Case / Orchestrator"]
        T3["Kernel · Domain / CSE / State Machine / Event"]
        T4["AI Intelligence · Context / Reasoning / Verification"]
        T5["Infrastructure · Repository / Store / Event / Provider"]
    end

    CAP -. "所有 Phase 均映射回" .-> TECH
    T1 --> T2 --> T3
    T2 --> T4
    T2 --> T5
    T3 --> T5
```

唯一合法写入路径：

```text
SwiftUI Intent
→ Application Contract
→ Use Case / Evolution Orchestrator
→ Domain Command
→ Kernel Facade
→ CSE
→ Entity Version + Domain Event + Audit + Outbox
```

AI 路径：

```text
Application
→ Purpose-scoped Context
→ AI Capability
→ Schema / Rule / Version / Fingerprint Validation
→ Candidate / Proposal
→ User Confirmation or Authorized Command
→ CSE
```

架构不变量：

1. SwiftUI 是正式产品交付端。
2. TypeScript RMP Core 是 Contract、JSON Schema 与状态机权威。
3. Next.js 仅用于测试、预览和 Mock。
4. PlanningCoordinator 是规划链路唯一编排入口。
5. Evolution Orchestrator 是跨进化闭环的唯一 Application 编排入口，但不拥有规范事实。
6. CSE 是唯一语义提交权威。
7. AI、UI、Event Consumer、Repository 均不能直接修改规范状态。
8. Phase 2–6 当前只建立 Knowledge、Contract、Port 和 Event 接口，不实现完整业务。

## 2. Module Dependency and DDD Boundaries

```mermaid
flowchart LR
    PX["Product Experience"] --> AB["Application Boundary"]
    AB --> EO["Evolution Orchestrator"]
    EO --> PC["PlanningCoordinator"]
    EO --> AC["Action Domain"]
    EO --> AI["AI Intelligence"]
    EO --> UN["Unlock & Entitlement Domain"]

    PC --> PL["Planning Domain"]
    PL --> PM["Personal Model Domain"]
    PL --> DL["Deliberation Domain"]
    AC --> RT["Reality Domain"]
    RT --> EV["Evolution Domain"]
    EV --> MEM["Memory Domain"]
    EV --> PM
    CH["Character Domain"] --> UN
    WO["World Intelligence Domain"] --> RT
    WO --> DL
    IAM["Identity & Access Domain"] --> AB
    IAM --> AI

    GOV["Shared Governance · CSE / Event / Evidence / Version"] --- PM
    GOV --- DL
    GOV --- RT
    GOV --- EV
    GOV --- PL
    GOV --- AC
    GOV --- CH
    GOV --- UN
    GOV --- MEM
    GOV --- WO
    GOV --> INF["Infrastructure Adapters"]
    AI --> INF
```

| Domain | Owns | Must not own |
| --- | --- | --- |
| Identity & Access | Subject、Role、Permission、Consent、Purpose authorization | 人生事实和成长判断 |
| Personal Model | Self、Belief、Life State、Meaning、Goal | 游戏等级、奖励、临时 AI 判断 |
| Deliberation | Decision、Option、Assumption、Prediction | 最终现实结果 |
| Reality | Action、Outcome、World Observation、Evidence | 自动人格与能力结论 |
| Evolution | Feedback、Experience、Model Update Proposal | 直接覆盖 Personal Model |
| Planning | Roadmap、Stage、Quest、Milestone、Step | Kernel Goal 的第二副本 |
| Character | Avatar、Equipment、Inventory、Pet、Base | 真实身份和能力事实 |
| Unlock & Entitlement | Feature Catalog、Rule、Grant、Progress | UI 直接标记解锁 |
| Memory | 长期可复用 Memory Claim 与检索视图 | 聊天记录或 Embedding 权威 |
| World Intelligence | Industry、Opportunity、Reality Connection | 未验证外部信息直接成为事实 |
| AI Intelligence | Context、Job、Candidate、Generation Audit | Command、Event 或数据库写入权 |

跨 Domain 不直接写表。跨域变化只能通过：

```text
Accepted Event
→ Process Manager
→ Target Domain Command
→ Target Domain Validation
→ CSE Commit
→ New Event
```

## 3. Complete Logical Database Schema

### 3.1 Storage model

系统采用：

> Versioned Canonical State + Immutable Event Ledger + Rebuildable Projection

所有规范 Entity Version 共享：`logical_id`、`version_id`、`subject_id`、`entity_type`、`schema_version`、`version_number`、`previous_version_id`、`lifecycle_status`、双时间、来源、权限、置信语义、reason、command/event/correlation/causation 引用、payload hash 与 typed payload。

### 3.2 Identity and permission

| Logical record set | Required semantics |
| --- | --- |
| `subject_registry` | stable subject、status、created time、governance reference |
| `account_identity` | account、subject、provider reference、status |
| `user_profile` | display-safe profile、locale、timezone、preferences version |
| `role_definition` | role、version、status |
| `permission_definition` | domain、resource、action、sensitivity |
| `role_permission` | role permission and constraint |
| `actor_role_grant` | actor、role、validity window |
| `consent_grant` | purpose、data domains、operations、expiry、revocation |
| `authorization_decision` | request、actor、purpose、decision、policy version、reason |

权限使用 RBAC + ABAC。读取许可不自动授予写入、长期保存或跨用途复用许可。

### 3.3 Shared Kernel governance

| Logical record set | Required semantics |
| --- | --- |
| `logical_entity_registry` | logical identity、subject、type、aggregate、current version |
| `entity_version_store` | immutable version envelope and typed payload |
| `relationship_store` | version/live reference、type、direction、status |
| `evidence_source_version` | provenance、sensitivity、status、protected payload reference |
| `evidence_link` | source version、target、role、scope、independence group |
| `command_receipt` | idempotency、actor、target、expected version、result |
| `kernel_event_ledger` | event envelope、aggregate sequence、before/after references |
| `transactional_outbox` | event reference、delivery、attempt、retry |
| `audit_record` | actor、operation、permission decision、result、time |
| `process_checkpoint` | process、correlation、step、retry、next allowed command |
| `dependency_reevaluation` | changed source、dependent target、review status |
| `protected_blob` | encrypted content、integrity、retention |

### 3.4 Canonical entities

`HumanAgent`、`SelfModel`、`BeliefClaim`、`LifeState`、`WorldObservation`、`Meaning`、`Goal`、`Decision`、`Action`、`Outcome`、`Feedback`、`Experience`、`Memory`、`ModelUpdateProposal` 使用统一 Logical Entity / Entity Version 语义保存。

### 3.5 Planning

| Record set | Core ownership |
| --- | --- |
| `roadmap` | Goal version、current stage、status、version |
| `stage` | roadmap、sequence、title、status、version |
| `quest` | stage、current-only generation lifecycle、status |
| `milestone` | quest、sequence、success criteria、status |
| `step` | milestone、sequence、action candidate reference、status |
| `planning_candidate` | type、source versions、fingerprint、expiry、disposition |
| `planning_history` | predecessor、successor、reason、actor |

生成顺序固定为：首次只生成 Goal、Roadmap、Stage 骨架；定位后生成当前唯一 Quest；进入 Quest 后生成 Milestones；进入单个 Milestone 后生成 Steps。

### 3.6 Action and evolution loop

| Record set | Core ownership |
| --- | --- |
| `growth_challenge_candidate` | source Goal version、duration、success condition、learning signal、expiry |
| `reflection` | user-authored reflection、Experience reference |
| `reward_definition` | reward policy and version |
| `reward_grant` | subject、source event、reward、amount、status |
| `growth_record` | source version set、summary、time |
| `evolution_process` | recoverable application process state |
| `evolution_state_projection` | purpose、source manifest、policy version、staleness |
| `model_alignment_projection` | prediction/outcome references、differences、competing explanations |
| `resource_projection` | time、attention、energy、constraint、source manifest |

Reward、GrowthRecord 与 EvolutionState 不自动证明能力或身份变化。

### 3.7 Unlock and achievement

| Record set | Core ownership |
| --- | --- |
| `feature_definition` | feature、domain、phase、discoverability、contract version |
| `feature_unlock_rule` | feature、rule version、match mode、status |
| `unlock_rule_predicate` | metric、operator、threshold、window |
| `user_feature_access` | subject、feature、status、grant time、source event |
| `unlock_progress_projection` | progress、missing conditions、source manifest |
| `achievement_definition` | criteria version、reward policy |
| `achievement_progress_projection` | purpose-specific progress |
| `achievement_award` | subject、achievement、source event |

Rule 定义与用户解锁状态必须分离，不能把 `unlock_status` 放在共享 Rule 上。

### 3.8 Character

`character_profile`、`experience_ledger`、`level_projection`、`attribute_projection`、`equipment_definition`、`inventory_item`、`equipment_loadout`、`pet`、`base_state`。

Character Attribute 属于游戏化 Projection，不得冒充真实 Capability Claim。

### 3.9 AI and memory infrastructure

`ai_job`、`ai_generation_audit`、`memory_candidate`、`memory_retrieval_manifest`、`vector_index_manifest`。模型原始结果与 Prompt 保存为受保护 Blob；业务记录仅保留引用与最小审计语义。

### 3.10 World intelligence

`industry_catalog`、`opportunity_candidate`、`reality_connection`、`world_model_projection`、`external_source_registry`。外部信息必须先成为带来源、时效和权限的 World Observation；AI 摘要不能直接成为 World Fact。

## 4. API Architecture

API 首先是稳定 Application Contract，其次才是 HTTP。Closed Beta 可使用进程内 Adapter；未来远端服务使用同样语义的 `/api/v1` HTTPS/JSON。

| API type | Purpose |
| --- | --- |
| Command API | 请求变化；带幂等、权限和期望版本 |
| Query API | 读取用途专属 Projection；无副作用 |
| Async Job API | AI、导入和长任务 |
| Event Contract | 传播已发生事实，不接受客户端伪造 |

完整 namespace：

- `/api/v1/user`
- `/api/v1/evolution`
- `/api/v1/action`
- `/api/v1/ai`
- `/api/v1/character`
- `/api/v1/blueprint`
- `/api/v1/world`
- `/api/v1/unlock`

Mutation 使用 Command 语义，例如 `POST /api/v1/action/commands`；Query 使用用途专属 DTO，例如 `GET /api/v1/action/current`。Unlock Evaluation 由受治理 Process Manager 触发，客户端只查询 Catalog、Status 和 Progress。

每个 Command Envelope 在语义上必须包含 API/Schema version、Command ID、Idempotency Key、Actor、Subject、Purpose、Target、Expected Version、Time、Correlation、Causation 与 Payload。

## 5. Event System

Event 必须区分 Kernel Event、Application Event、Product Event、AI Generation Event 与 Telemetry Event。只有 CSE 可以在规范变化提交成功后产生 Kernel Event。

Event Envelope 包含：Event ID、Type、Version、Category、Subject、Aggregate、Aggregate Version、Actor、Authority、双时间、Command、Correlation、Causation、Evidence、Before/After Version 与受保护 Payload 引用。

初始事实事件目录：

- `UserCreated`
- `GoalCreated`
- `GoalActivated`
- `ActionCommitted`
- `ActionStarted`
- `ActionCompleted`
- `OutcomeReported`
- `ReflectionCreated`
- `FeedbackAccepted`
- `ExperienceAccepted`
- `MemoryCreated`
- `LevelAdvanced`
- `AchievementAwarded`
- `FeatureUnlocked`
- `PlanCreated`
- `WorldObservationAccepted`
- `RealityConnectionCreated`

处理规则：单 Aggregate 内有序、至少一次投递、Consumer 幂等、下游失败不回滚已接受事实、需要变化时提交新 Command、Replay 默认只重建 Projection。

## 6. Evolution Unlock System

有效访问必须同时满足：

```text
Built Capability
AND Release / Cohort Enabled
AND Permission / Entitlement Allowed
AND Personal Evolution Rule Satisfied
= Effective Access
```

Unlock Engine 只读取已接受 Event、规范 Entity 和可重建 Projection；不读取 UI 猜测状态。相同 Rule Version 与 Source Manifest 必须产生确定性结果。解锁幂等，Rule 更新不静默撤销已授予能力，安全与隐私权限不能被等级绕过。

锁定 UI 可以展示功能、主要条件、当前进度和缺失条件，但不得展示未实现按钮、不可保证的日期、敏感内部策略或可被伪造的底层条件。

## 7. Phase 1–6 Dependency

```mermaid
flowchart LR
    G["Governance & Application Boundary"]
    F["Foundation"]
    P1["Phase 1 · Minimum Evolution Loop"]
    P2["Phase 2 · Character Growth"]
    P3["Phase 3 · AI Evolution Brain"]
    P4["Phase 4 · Life Blueprint"]
    P5["Phase 5 · Earth Online"]
    P6["Phase 6 · Personal Evolution OS"]

    G --> F --> P1
    P1 --> P2
    P1 --> P3
    P1 --> P4
    P3 --> P4
    P3 --> P5
    P4 --> P5
    P2 --> P6
    P3 --> P6
    P4 --> P6
    P5 --> P6
```

Phase 2–6 当前只建立 Domain Knowledge、Contract、Event Catalog、Port、Query/ViewState、Unlock Definition、fixtures 和架构约束，不建立完整 Engine、全量物理表或正式 UI 接入。

每个未来模块仍必须严格遵循 MDS：Knowledge Library → Contract → Engine → Unit Test → Integration Test → Architecture Review → Freeze，并交付 Migration、API Documentation、Test Cases 与 Architecture Explanation。

## 8. Repository Gap Analysis

1. M1–M6 Frozen、M7 Locked；当前 Dashboard 只允许 EF0-A2 Application Contract。
2. 五层架构、Kernel、CSE、Event、Memory 和 Evolution Runtime 已有冻结设计，新产品能力栈必须映射到这些权威。
3. TypeScript Planning Contract 与 Swift mirror 当前存在于工作区，但尚不能被本架构冻结解释为已接受实现。
4. SwiftUI 已有行动、角色、蓝图、成长与世界体验，但仍存在直接 AI、UserDefaults、文件存储和通知链路。
5. 尚无统一 Version Store、Kernel Event Ledger、Transactional Outbox、Consumer Checkpoint 或 SwiftData 运行时基础。
6. Unlock 逻辑分散在局部 Feature Flag 和 UI state 中，没有统一 Catalog、Rule、Grant Ledger 与 Progress Projection。
7. 业务 REST API 尚未建立；现有进程内接口与 AI Provider 调用尚未统一到 Application Contract。
8. DDD 已在冻结文档中定义，但产品代码目录仍以页面和 Model 为主，Bounded Context Enforcement 不完整。
9. 当前工作区存在大量既有修改；任何后续工作必须使用明确 baseline 和文件 allowlist。

最优先缺口是正式 Application Boundary 尚未完成并冻结，而不是缺少更多产品功能。

## 9. Governed Implementation Roadmap

### 9.1 Current legal step

当前只允许 EF0-A2 Application Contract：Intent、side-effect-free Query、QueryResult、presentation-safe ViewState、TypeScript Contract、JSON Schema、Swift mirror、fixtures 与 Contract validation。必须停止在 EF0-A3 之前。

### 9.2 Application Boundary sequence

```text
EF0-A2 Application Contract
→ EF0-A3 Application Session + Boundary Enforcement
→ EF0-A4 Runtime Verification
→ EF0-A5 Application Boundary Freeze
```

每一步均需要独立 Dashboard 许可和用户接受。

### 9.3 Foundation modules

未来依次为 Identity & Permission、Versioned Repository、Command/CSE Commit、Kernel Event/Ledger/Outbox、Unlock & Entitlement、AI Gateway/Generation Audit、Projection Rebuild 建立独立 MDS 模块。禁止创建一个未经分解的超级 Foundation Engine。

### 9.4 Phase 1 vertical slice

Phase 1 只实现一个可恢复、幂等、可审计闭环：三项现实输入 → 结构化理解 → 用户确认 → 合法规划顺序 → 一个十五分钟以内 Action → 用户报告 Outcome → Feedback → 第一条 Evolution Record → Unlock Evaluation。

### 9.5 Phase 2–6 reservation and activation

先冻结接口，再逐个激活已验证能力：Feature Definition → Build Complete → Architecture Review → Release Flag → Unlock Rule Active → User Progress Projection → FeatureUnlocked → UI Available。

## 10. Freeze boundary

本文冻结的是：产品能力栈、五层技术映射、DDD Domain、数据所有权、API 类型、Event Governance、Unlock 模型、Phase 依赖与治理路线。

本文不冻结或授权：物理数据库表、Migration、API endpoint 实现、Engine、Runtime、SwiftUI 改动、Prompt、Provider、远端同步、微服务、Phase 1–6 完整业务、M1–M6 修改或 M7 开放。

最终定义：

> RMP Life OS 是一个以 Versioned Personal Intelligence Kernel 为事实基础，以 Evolution Event 和 CSE 为唯一合法变化机制，以 DDD Bounded Context 管理业务能力，以 Feature Unlock 控制用户认知复杂度，并通过长期 Memory、Reality Feedback 与 Human Governance 持续演进的 Personal Evolution Operating System。

它不是六个 App，也不是六套后端；它是一个完整操作系统架构，通过六个产品成长阶段逐步向用户显现。
