# RMP Life OS Database Design Specification v1.0

中文名：RMP Life OS 数据库设计规范 v1.0

Status: Draft for Written Review

Date: 2026-07-17

Document Type: Canonical logical database design and phased physical schema specification

Upstream Technical Authority: `docs/RMP-Life-OS-Technical-Architecture-Specification-v1.0.md`

Upstream Domain Authority: `docs/RMP-Life-OS-Personal-Intelligence-Evolution-Kernel-Detailed-Design-v1.1.md`

Planning Subordinate Specification: `docs/data-schema.md`

Implementation Status: Database design only; this document does not authorize schema implementation or migration execution

---

## 0. 文档定位与权威

### 0.1 文档目标

本文档将已冻结的 Product Architecture、Kernel 规范与 Technical Architecture 转换为可实现的数据库设计，回答：

- 哪些数据是规范事实，哪些是治理历史、业务聚合或可重建 Projection；
- 如何同时支持高效当前读取、不可覆盖版本链和不可变 Event Ledger；
- 如何保存 Effective Time、Recorded Time、Evidence、Authority、Confidence 和版本关系；
- 如何在数据库层承载 CSE 的唯一语义提交；
- 如何区分 Snapshot Reference 与 Live Reference；
- 如何处理来源撤回、依赖重评估、隐私删除、数据导出和迁移恢复；
- 如何使完整十年逻辑模型与 Closed Beta 最小物理子集并存。

### 0.2 执行治理

- `docs/MilestoneDashboard.md` 是项目唯一执行入口。
- `docs/RMP-Module-Development-Standard.md` 决定任何未来持久化模块的开发顺序。
- 当前 M1–M6 Frozen，`Allowed Next Step` 仍为 Closed Beta Preparation。
- 本文档可定义长期逻辑模型，但不开放 M7，不授权创建新 Kernel Entity、SwiftData Model、远端表或数据迁移代码。
- 未来实现必须按当时 Dashboard 允许的 Schema Profile 逐步启用，不得一次性创建所有长期表。

### 0.3 与现有 `data-schema.md` 的关系

`docs/data-schema.md` 保留为 Planning 专项子规范，继续描述 Goal 规划、Roadmap、Stage、Quest、Milestone、Step、PositioningSession 和 Planning AI Generation 的子域细节。

本文档是全系统数据库上游，负责：

- 跨域权威分区；
- Kernel 规范 Entity 与版本模型；
- 共享 Event、Evidence、Audit、Outbox 与迁移治理；
- 全局 ID、时间、引用、事务、索引和隐私规则；
- Closed Beta、Learning MVP 与 Cloud 的物理启用顺序。

两者冲突时，本文档的全局权威、版本、Event、Evidence、引用和 Schema Profile 规则优先；Planning 业务语义仍以已冻结 Planning Contract 为准。

### 0.4 非目标

本文档不定义：

- API 路径、请求或响应参数；
- Swift / TypeScript 持久化代码；
- SwiftUI 页面或 ViewState；
- Prompt 文本或 AI 模型选择；
- 具体云厂商、远端数据库产品或同步协议；
- 法务确定的数据保留天数；
- 未经 Dashboard 授权的实现项目。

---

# 第一部分：数据架构决策

## 1. 总体模式

采用：

```text
Hybrid Temporal Relational Model
= Typed Aggregate Tables
+ Stable Entity Heads
+ Immutable Entity Versions
+ Shared Governance Spine
+ Rebuildable Projections
```

不采用纯 Event Sourcing。Event 不是唯一当前状态来源，读取当前状态不需重放十年 Event。

不采用普通 CRUD + Audit Log。任何规范变化都不能原地覆盖当前行后只补一条日志。

不采用“单一通用 Entity JSON 表”作为长期主模型。每个规范聚合使用类型化 Head / Version 表，Event、Evidence、Audit、Outbox 使用共享治理主干。

## 2. 四个数据权威区

| 区域 | 内容 | 是否规范事实 | 写入权威 |
| --- | --- | --- | --- |
| Canonical | Human Agent、Self、Belief、State、Meaning、Goal、Decision、Action、Outcome、Feedback、Experience、Memory、Proposal | 是；Proposal 只是规范治理对象，不是已接受目标事实 | CSE 经合法 Command 提交 |
| Governance | Kernel Event、Evidence、Source、Audit、Permission Snapshot、Command Receipt、Outbox | 拥有治理事实，不替代 Entity 当前状态 | CSE 或专用治理用例 |
| Application-owned | Roadmap、Stage、Quest、Milestone、Step、PositioningSession、Notification / Sync Metadata | 是各自业务模块的权威数据，不是 Kernel 规范事实 | 所属 Application Service / Coordinator |
| Rebuildable | Life Context、World Model、Resource Availability、Product ViewState、Search / Vector Index | 否 | 无领域写入权；只由规范源重建 |

## 3. 不变量

1. 每个规范 Entity 只有一个稳定 Head 和一个当前 Version Pointer。
2. 完整语义内容只存在不可变 Version 记录，Head 不复制当前 payload。
3. 每次规范变化同时产生新 Version 和对应 Kernel Event。
4. 同一语义提交中的 Version、Current Pointer、Event、Audit、Outbox 和必要 Checkpoint 原子可见。
5. 历史 Version 和 Event 不原地修改；Correct、Supersede、Revoke 都创建新记录。
6. Proposal 被 Reject、Defer 或 Withdraw 时，Target Entity 不变。
7. Projection 不接受 Command 直接写入，可删除重建。
8. AI Candidate 不直接成为规范 Version。
9. Snapshot Reference 永久指向当时 Version；Live Reference 在读取时解析当前 Pointer。
10. 来源撤回只直接改变 Source / Evidence 的当前可用性，依赖对象必须逐聚合重评估。

---

# 第二部分：全局数据约定

## 4. 命名与标识符

### 4.1 表命名

- 物理表名使用小写 `snake_case` 复数形式。
- 规范 Head 表使用实体复数名，例如 `goals`。
- 规范 Version 表使用 `<entity>_versions`，例如 `goal_versions`。
- 聚合内 Value Concept 表使用 `<aggregate>_<concept>`，例如 `decision_options`。
- 业务子域表使用域前缀，例如 `planning_roadmaps`。

### 4.2 ID

| 语义 | 逻辑类型 | 规则 |
| --- | --- | --- |
| Entity / Aggregate ID | Opaque Text ID | 应用端生成、全局稳定、不从标题或展示文本派生；必须容纳现有非 UUID 旧 ID |
| Version ID | Opaque Text ID | 唯一标识一条不可变 Version，与数字 `entity_version` 同时存在 |
| Event / Evidence / Command / Commit ID | Opaque Text ID | 跨进程幂等与追踪；禁止使用数据库自增 ID 作为唯一对外标识 |
| Legacy ID | Text | 只保存在 `legacy_record_mappings`，不泄漏为新聚合的主键规则 |

### 4.3 外键

- 所有稳定引用使用 ID，不使用 title、name、order 或页面路由。
- Snapshot Reference 必须指向 Version ID。
- Live Reference 必须指向 Entity / Aggregate ID，禁止同时存储一个会过期的 target version。
- 跨 Schema Profile 尚未物理存在的引用，通过 Adapter / Mapping 记录承载，不建立伪外键。

## 5. 时间模型

时间一律使用 UTC 绝对时间存储，用户时区作为独立上下文保存。不使用本地时间字符串作为排序或冲突裁决依据。

| 字段语义 | 用途 |
| --- | --- |
| `effective_from` | 该 Version 描述的人生事实从何时开始有效 |
| `effective_to` | 有效区间结束；可空表示开放区间，不表示永久真理 |
| `recorded_at` | 系统何时接受并记录该 Version |
| `created_at` | Head、Job、Blob 等非双时对象的创建时间 |
| `updated_at` | 只用于可变技术/流程记录；不用于规范 Version 原地更新 |

历史查询必须支持：

- “人生时间 T 时什么成立”：effective-time view；
- “系统在记录时间 R 当时知道什么”：recorded-time view；
- “以 R 时所知还原 T 时”：bitemporal view。

## 6. 类型、Enum 与 JSON 边界

- 金额使用定点数或最小货币单位整数，禁止浮点。
- 置信度数值使用受约束的十进制数，必须同时保存级别、来源或计算策略版本；单独分数不构成事实。
- 生命周期状态、关系类型、数据分类使用版本化字符串 Enum，不使用隐含数字序号。
- 聚合内部、不被跨聚合引用且不需独立索引的 Value Concept 可使用类型化 JSON。
- 规范 Entity、跨聚合关系、Evidence Link、Version Reference、Event、Permission 和需要约束/索引的字段禁止只存在 JSON 中。
- JSON payload 必须携带 payload schema version 并由 TypeScript Contract 验证；Swift 使用同一 fixture 镜像验证。

## 7. 通用 Head 与 Version Envelope

### 7.0 共享身份注册表

为使 Event、Evidence、Reference 和 Audit 能对多种类型 Entity 建立真实外键，数据库使用两个不保存领域 payload 的共享注册表：

`entity_registry`：

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| `entity_id` | Text | PK |
| `entity_type` | Text Enum | not null |
| `subject_id` | Text | FK `human_agents.id`, not null |
| `current_version_id` | Text | FK `entity_version_registry.version_id`; create transaction 内可短暂为空，commit 时必须有值 |
| `aggregate_version` | Integer | not null, `>= 1` |
| `created_at` | Timestamp | not null |

`entity_version_registry`：

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| `version_id` | Text | PK |
| `entity_id` | Text | FK `entity_registry.entity_id`, not null |
| `entity_type` | Text Enum | not null; 必须与 Entity Registry 匹配 |
| `entity_version` | Integer | unique with `entity_id`, `>= 1` |
| `schema_version` | Integer | not null, `>= 1` |
| `status` | Text Enum | not null |
| `effective_from`, `effective_to`, `recorded_at` | Timestamp | 符合第 5 节双时间规则 |
| `supersedes_version_id` | Text | nullable FK same registry; 必须属于同 Entity |
| `semantic_commit_id` | Text | FK `semantic_commits.id` |
| `authority_type`, `change_reason`, `confidence_level`, `confidence_value`, `content_fingerprint` | typed scalar | 符合第 7.2 节 |

每个类型化 Head 表与 `entity_registry` 是 1:1 PK/FK 扩展，只保存该聚合的稳定身份键。每个类型化 Version 表与 `entity_version_registry` 是 1:1 PK/FK 扩展，只保存领域 payload。

例如，逻辑上的 `goals` Head 由 `entity_registry` + `goals` 类型扩展组成；逻辑上的 `goal_versions` 由 `entity_version_registry` + `goal_versions` payload 扩展组成。这不是“通用 JSON Entity 表”：所有领域内容仍由类型表、列和约束拥有。

共享治理表通过 registry 外键进行引用，禁止仅依赖 `entity_type + opaque id` 的应用层惯例来假装引用完整性。

### 7.1 Head 共同字段

以下共同字段物理保存在 `entity_registry`，类型化 Head 作为 1:1 扩展：

| 字段 | 类型 | 约束 | 语义 |
| --- | --- | --- | --- |
| `entity_id` | Text | PK, not null | 稳定 Entity ID |
| `subject_id` | Text | FK `human_agents.id`, not null | 人生主体；World Observation 仍属于为该主体治理的观察 |
| `current_version_id` | Text | unique FK to matching version table, initially nullable only inside create transaction | 当前规范 Version |
| `aggregate_version` | Integer | not null, `>= 1` | 乐观并发控制版本，必须与当前 Entity Version 序号一致 |
| `created_at` | Timestamp | not null | Head 创建时间 |

Head 可增加“稳定身份键”，例如 `life_states.domain`，但不得复制会随 Version 变化的状态或内容。

### 7.2 Version 共同字段

以下共同字段物理保存在 `entity_version_registry`，类型化 Version 作为 1:1 payload 扩展：

| 字段 | 类型 | 约束 | 语义 |
| --- | --- | --- | --- |
| `version_id` | Text | PK, not null | Version ID |
| `entity_id` | Text | FK matching Head, not null | 所属 Entity |
| `entity_version` | Integer | not null, `>= 1`, unique with `entity_id` | 单 Entity 递增版本序号 |
| `schema_version` | Integer | not null, `>= 1` | Version payload 的 Schema 版本 |
| `status` | Text Enum | not null | 该 Version 的领域生命周期状态 |
| `effective_from` | Timestamp | not null | 有效时间起点 |
| `effective_to` | Timestamp | nullable, check `> effective_from` | 有效时间终点 |
| `recorded_at` | Timestamp | not null | 系统接受时间 |
| `supersedes_version_id` | Text | nullable FK same version table | 被修订、替代或更正的前版本 |
| `semantic_commit_id` | Text | FK `semantic_commits.id`, not null | 与 Event / Audit 共享的语义提交 |
| `authority_type` | Text Enum | not null | user / governed_policy / authorized_source |
| `change_reason` | Text | not null | 创建或变化原因；不存隐藏思维链 |
| `confidence_level` | Text Enum | not null | known / supported / contested / uncertain / unknown 等受 Contract 约束等级 |
| `confidence_value` | Decimal | nullable, check range | 可选数值；不替代等级与证据 |
| `content_fingerprint` | Text | not null | 经规范化 payload 的完整性与幂等校验 |

Version 记录只 insert，不 update / delete。唯一允许变化的是 Head Pointer 和独立治理对象；已提交 Version 的可用性变化通过新 Version、Source / Evidence 状态和 Event 表达。

## 8. 通用 Reference 表

`entity_version_references` 承载跨聚合关系：

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| `id` | Text | PK |
| `from_entity_type` | Text Enum | not null |
| `from_version_id` | Text | FK `entity_version_registry.version_id`, not null |
| `relation_type` | Text Enum | not null |
| `reference_mode` | Text Enum | `snapshot` or `live` |
| `to_entity_type` | Text Enum | not null |
| `to_entity_id` | Text | FK `entity_registry.entity_id`, not null |
| `to_version_id` | Text | FK `entity_version_registry.version_id`; snapshot 必填，live 必空 |
| `created_at` | Timestamp | not null |

约束：

- snapshot：`to_version_id` 必须属于 `to_entity_id`；
- live：读取时解析 `to_entity_id.current_version_id`；
- 同一 `from_version_id + relation_type + target` 不得重复；
- 历史复盘、Decision Context、Action Commitment、Feedback Input 和 Experience Chain 必须使用 snapshot；
- 当前 Life Context、Projection、Current Goal / State / Memory 使用 live，或在 Projection 生成时物化为带指纹的 snapshot source set。

---

# 第三部分：Kernel 规范表

## 9. Human Agent

`human_agents` 是 Kernel 人生主体边界，不是账号、Profile、设备用户或游戏角色。

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| `id` | Text | PK |
| `local_subject_key` | Text | Closed Beta 本地唯一；不具有远端账号语义 |
| `created_at` | Timestamp | not null |
| `subject_status` | Text Enum | active / export_pending / deletion_pending / detached |

Closed Beta 不建立 `users` 表。未来账号与 Human Agent 的关系通过 Cloud Profile 的 owner mapping 承载，不改变 Kernel Subject ID。

## 10. 规范 Head / Version 目录

| 聚合 | Head 表 | Version 表 | 稳定 Head 扩展键 |
| --- | --- | --- | --- |
| Self Model | `self_models` | `self_model_versions` | `subject_id` unique |
| Belief Claim | `belief_claims` | `belief_claim_versions` | `belief_type` |
| Life State | `life_states` | `life_state_versions` | `domain`; unique `(subject_id, domain)` |
| World Observation | `world_observations` | `world_observation_versions` | `source_id`, `observation_domain` |
| Meaning | `meanings` | `meaning_versions` | no mutable semantic duplicate |
| Goal | `goals` | `goal_versions` | no mutable semantic duplicate |
| Decision | `decisions` | `decision_versions` | no mutable semantic duplicate |
| Action | `actions` | `action_versions` | no mutable semantic duplicate |
| Outcome | `outcomes` | `outcome_versions` | `observation_window_key` optional |
| Feedback | `feedback_records` | `feedback_versions` | no mutable semantic duplicate |
| Experience | `experiences` | `experience_versions` | no mutable semantic duplicate |
| Memory | `memories` | `memory_versions` | `memory_type` |
| Model Update Proposal | `model_update_proposals` | `model_update_proposal_versions` | `target_entity_type`, `target_entity_id` |

表中 Head / Version 名称是逻辑类型化表；其 ID 必须与第 7.0 节 registry 存在 1:1 PK/FK 关系。下文使用的 `goal_status`、`action_status`、`memory_status` 等“实体状态”表述，物理上应映射到 `entity_version_registry.status` 的实体专属 Enum，不在 payload 扩展表复制第二状态列。

### 10.1 Kernel 生命周期状态约束

数据库 Contract 必须逐类型限制 `entity_version_registry.status`，不得使用一个允许任意字符串的全局状态列，也不得把 Application 状态写入 Kernel Entity：

| Entity Type | 允许的生命周期状态 |
| --- | --- |
| Self Model | active / under_review / superseded；uninitialized 由“不存在 Self Model Head”表达 |
| Belief Claim | declared / under_review / active / supported / contested / suspended / withdrawn / superseded |
| Life State | proposed / under_review / current / rejected / contested / superseded |
| World Observation | submitted / under_review / active / rejected / expired / superseded / revoked |
| Meaning | draft / active / withdrawn / superseded |
| Goal | draft / validated / active / completed / reviewed / cancelled |
| Decision | created / analyzed / pending_choice / chosen / executed / reviewed / withdrawn / expired |
| Action | created / committed / started / completed / failed / cancelled / reviewed |
| Outcome | submitted / under_review / observed / rejected / superseded / revoked |
| Feedback | proposed / under_review / accepted / rejected / superseded / revoked |
| Experience | candidate / under_review / accepted / rejected / consolidated / superseded / revoked |
| Memory | candidate / under_review / active / rejected / suspended / superseded / revoked |
| Model Update Proposal | draft / evidence_ready / under_review / accepted / rejected / deferred / withdrawn |

状态转换的合法边由 Kernel Command Contract 决定；数据库约束负责拒绝非法状态值、保护版本与当前指针一致性，但不在 Trigger 中复制整套业务状态机。

## 11. Self Model

`self_model_versions` 的 payload 不将 Meaning 价值排序或 Life State 复制进 Self。

`entity_version_registry.status` 对 Self Model 仅允许：active / under_review / superseded；uninitialized 由不存在 Self Model Head 表达。单个 Claim 的撤销不把整个 Self Model 置为 revoked。

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `summary` | Text | 可解释的当前 Self 摘要，不作为结构化 Claim 的替代 |
| `stability_class` | Text Enum | stable / evolving / under_review |

Self 内部受治理 Claim 使用 `self_claims` 与 `self_claim_versions`：

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| `self_claims.id` | Text | PK |
| `self_claims.self_model_id` | Text | FK `self_models.id` |
| `self_claims.claim_type` | Text Enum | identity / capability / personality_pattern / preference / value_tendency |
| `self_claims.current_version_id` | Text | FK current claim version |
| `self_claim_versions.claim_text` | Text | not null |
| `self_claim_versions.conditions_json` | Typed JSON | 适用情境；必须有 schema version |
| `self_claim_versions.stability_level` | Text Enum | temporary / repeated / stable |
| `self_claim_versions.status` | Text Enum | declared / under_review / active / contested / suspended / revoked / superseded |

每次最小 Claim 更新必须创建 Claim Version；若改变当前 Self 组成，同一 semantic commit 必须同时创建新 `self_model_version` 组成快照。

## 12. Belief Claim

`belief_claim_versions` 业务字段：

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `claim_text` | Text | 可验证主张 |
| `conditions_json` | Typed JSON | 情境、范围和失效条件 |
| `support_state` | Text Enum | declared / under_review / active / supported / contested / suspended / withdrawn / superseded |
| `causal_status` | Text Enum | none / hypothesis_only；禁止 causal_fact |

`belief_type` 是 Head 的稳定身份键，不在 Version 重复。Evidence 和 Counter Evidence 不内联为 JSON，统一经 `evidence_links` 指向具体 Belief Version。

## 13. Life State

`life_states.domain` 使用受 Contract 约束的领域 Enum：career / finance / health / relationship / learning / energy / emotion / resource / current_capability_performance。

`life_state_versions` 业务字段：

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `state_payload_json` | Typed JSON | 该领域当前最小状态范围 |
| `transition_type` | Text Enum | record / transition / contest / correct |
| `impact_level` | Text Enum | L0 / L1 / L2 / L3 |
| `life_state_status` | Text Enum | proposed / under_review / current / rejected / contested / superseded |

跨领域状态变化必须拆为多个 Life State Command 和多个 Version；数据库不提供“一行覆盖整个人生状态”的结构。

## 14. World Observation

`world_observation_versions` 业务字段：

其生命周期状态仅允许：submitted / under_review / active / rejected / expired / superseded / revoked。

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `observation_text` | Text | 外部世界观察，不含 AI 解释 |
| `valid_from` / `valid_to` | Timestamp | 来源适用窗口，与 Entity 双时间并存 |
| `source_status_at_recording` | Text Enum | 当时来源状态快照 |

`source_id` 与 `observation_domain` 是 World Observation Head 的稳定身份键，不在 Version 重复；若来源或领域改变，创建新的 Observation Head 并保留关系。World Model 不建立规范表；它只能作为 Projection 保存。

## 15. Meaning 与 Goal

`meaning_versions` 业务字段：

- `vision_text` Text；
- `principles_json` Typed JSON；
- `value_priorities_json` Typed JSON；
- `user_confirmation_id` Text，FK `audit_records.id` 或独立 confirmation record；
- `meaning_status` Enum：draft / active / withdrawn / superseded。

`goal_versions` 业务字段：

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `original_text` | Text | 用户原始目标表达 |
| `normalized_text` | Text | 结构化表达；不覆盖 original |
| `success_definition_json` | Typed JSON | 成功判断 |
| `priority` | Integer | 受业务 Contract 范围约束 |
| `target_time` | Timestamp | nullable |
| `goal_status` | Text Enum | draft / validated / active / completed / reviewed / cancelled |
| `meaning_version_id` | Text | snapshot FK `meaning_versions.id` |
| `completion_evidence_state` | Text Enum | none / incomplete / sufficient / user_confirmed |

Planning Roadmap、Stage、Quest、Milestone 和 Step 不嵌入 `goal_versions` payload，使用 Planning Application 表并引用 Goal ID / Version。

## 16. Decision

`decision_versions` 业务字段：

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `problem_text` | Text | 当时需要选择的问题 |
| `primary_goal_version_id` | Text | nullable snapshot FK |
| `context_snapshot_id` | Text | FK `context_snapshots.id`；不得引用可清理的 Projection Cache |
| `choice_option_id` | Text | nullable until final choice; FK `decision_options.id` |
| `decision_status` | Text Enum | created / analyzed / pending_choice / chosen / executed / reviewed / withdrawn / expired |
| `choice_confirmed_at` | Timestamp | nullable |
| `review_summary` | Text | nullable；后续质量复盘，不改写当时 Choice |

Decision Value Concepts 使用以下表，均以 `decision_version_id` 为外键：

- `decision_options`：option text、cost、benefit、risk、opportunity cost、order；
- `decision_assumptions`：assumption text、testability、status；
- `decision_predictions`：scenario、time window、expected range、confidence、invalidating conditions；
- `decision_tradeoffs`：from option、to option、dimension、explanation。

这些表是 Decision Version 的不可变组成，不是独立规范 Entity。

## 17. Action 与 Outcome

`action_versions` 业务字段：

- `intent_text` Text；
- `commitment_json` Typed JSON；
- `completion_criteria_json` Typed JSON；
- `action_status` Enum：created / committed / started / completed / failed / cancelled / reviewed；
- `committed_at`, `started_at`, `ended_at` Timestamp nullable；
- `execution_evidence_state` Enum：none / partial / sufficient / disputed；
- Goal / Decision 使用 `entity_version_references` snapshot 引用。

`outcome_versions` 业务字段：

- `observation_text` Text；
- `observation_window_start`, `observation_window_end` Timestamp；
- `measurement_json` Typed JSON；
- `uncertainty_text` Text；
- `outcome_status` Enum：submitted / under_review / observed / rejected / superseded / revoked；
- `source_id` Text FK；
- Action / Prediction / Goal 关系使用 snapshot reference。

Action 完成不自动创建 Outcome；两者必须分别经 Command 和 semantic commit。

## 18. Feedback 与 Experience

`feedback_versions` 业务字段：

- `discrepancy_direction` Enum：better_than_expected / aligned / worse_than_expected / unknown；
- `discrepancy_summary` Text；
- `evidence_sufficiency` Enum：insufficient / partial / sufficient / conflicting；
- `unknowns_json` Typed JSON；
- `hypotheses_json` Typed JSON；
- `feedback_status` Enum：proposed / under_review / accepted / rejected / superseded / revoked；
- Prediction、Action、Outcome、Goal 必须使用 snapshot reference。

`experience_versions` 业务字段：

- `situation_text` Text；
- `behavior_text` Text；
- `user_reflection_text` Text nullable；
- `lesson_candidate_text` Text nullable；
- `experience_status` Enum：candidate / under_review / accepted / rejected / consolidated / superseded / revoked；
- Decision / Action / Outcome / Feedback 必须使用 snapshot reference。

AI 不得把自由总结写入 `user_reflection_text`；AI 总结只能进入 Candidate / Generation Audit。

## 19. Memory

`memory_versions` 业务字段：

- `claim_text` Text；
- `conditions_json` Typed JSON；
- `future_guidance_text` Text；
- `memory_status` Enum：candidate / under_review / active / rejected / suspended / superseded / revoked；
- `counterexample_summary` Text；
- `independent_evidence_count` Integer；
- `time_window_count` Integer；
- `context_count` Integer。

`memory_type` 是 Head 的稳定身份键，Enum 为 pattern / strategy / preference / lesson / failure_condition / repeated_constraint，不在 Version 重复。Experience 证据使用 `evidence_links` 与 snapshot references 承载；不仅保存统计计数。计数是可重算校验值，不是证据本身。

## 20. Model Update Proposal

`model_update_proposals` Head 保存稳定 target identity，一个 Proposal 终生不得改指其他 Target。

`model_update_proposal_versions` 业务字段：

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `target_entity_type` | Text Enum | 目标类型；Projection 和非法目标在进入数据库前拒绝 |
| `target_entity_id` | Text | Target Head ID |
| `expected_target_version_id` | Text | 审查基线 snapshot |
| `target_scope` | Text | 最小 Claim / domain / field group 语义；受 Contract 约束 |
| `update_kind` | Text Enum | create / refine / correct / supersede / raise_confidence / lower_confidence / suspend / revoke |
| `candidate_payload_json` | Typed JSON | 候选改变；不是已接受 Target payload |
| `governance_status` | Text Enum | draft / evidence_ready / under_review / accepted / rejected / deferred / withdrawn |
| `required_authority_level` | Text Enum | L0 / L1 / L2 / L3 |
| `decision_reason` | Text | 治理处置理由 |

Accept 产生 Proposal 新 Version、`ProposalAcceptedEvent` 与 Target 新 Version / Target-specific Event；Reject / Defer / Withdraw 只产生 Proposal 新 Version 与 Governance Event。

`target_entity_type` 与 `target_entity_id` 的权威值保存在 Proposal Head 类型扩展中。Version 中若物化 target 快照以便审计，必须由约束保证与 Head 完全一致，禁止通过新 Version 改指。

### 20.1 核心关系基数与删除语义

| 关系 | 基数 / 引用 | 删除、取消或撤回 |
| --- | --- | --- |
| Human Agent → Self Model | 初始化前为 0，初始化后同一 Subject 恰有一个可识别 Self Head；历史多 Version | 账号删除不级联删除 Self；按 Privacy 流程处理 |
| Human Agent → Life State | 每个 domain 一个 Head；历史多 Version | 更正创建新双时间 Version，不删旧状态 |
| Meaning → Goal | Goal Version 必须 snapshot 引用当时有效 Meaning Version | Meaning 修订不取消 Goal；只创建一致性复核候选 |
| Goal → Decision | Decision 可关联 0..n Goal，必须有一个 primary Goal 或标记 non-goal decision | Goal 取消不撤销已发生 Decision |
| Decision → Choice | 一个 Decision Version 最多一个 final Choice | 改选创建后继 Decision Version，不覆盖旧 Choice |
| Goal / Decision → Action | Action 至少 snapshot 引用一个已确认 Goal 或 Decision；纯记录行为应为 Observation | 来源 Goal/Decision 取消后，未完成 Action 需用户独立处置 |
| Action ↔ Outcome | many-to-many snapshot references；每条关系只说明关联，不声称因果 | Action 取消不删已观察 Outcome |
| Prediction → Outcome | 0..n Outcome；无 Outcome 必须区分未到期/未观察/未发生 | Prediction 更正不改写旧 Feedback 的 snapshot |
| Feedback ↔ Experience | many-to-many snapshot references | Feedback 撤回使依赖 Experience 进入重评估，不自动撤销 |
| Experience → Memory | Memory 通常需多个独立 Experience Evidence；用户 L3 例外必须显式标记 | Evidence 失效后重算门槛，不满足则通过 Command 进 Suspended |
| Proposal → Target | 恰好一个 Entity 的一个最小 scope | Proposal 终结后不可改指；新 Target 必须新 Proposal |
| Evidence → Target Version | many-to-many；支持与反证分开链接 | Evidence 撤回只触发重评估，不自动接受反面结论 |

规范 Entity / Version 外键默认使用 restrict / no action，禁止 cascade delete。Projection 与 Index 可 cascade 删除自身的 source mapping，但不得触及规范源。

---

# 第四部分：共享治理主干

## 21. Semantic Commit

`semantic_commits` 为一次 CSE 语义决定提供共享关联键，但不替代数据库事务。

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| `id` | Text | PK |
| `command_id` | Text | unique FK `command_receipts.command_id` |
| `subject_id` | Text | FK `human_agents.id` |
| `primary_aggregate_type` | Text Enum | not null |
| `primary_aggregate_id` | Text | not null |
| `expected_aggregate_version` | Integer | not null |
| `resulting_aggregate_version` | Integer | nullable until commit; final record not null |
| `decision_type` | Text Enum | accepted / governance_disposition |
| `committed_at` | Timestamp | not null |
| `correlation_id` / `causation_id` | Text | not null / nullable |

一个 semantic commit 只能有一个 primary aggregate。一个业务意图如需改变多个聚合，必须拆成多个 commit，用 correlation / causation 和 Event 连接。

## 22. Command Receipt 与幂等

`command_receipts` 保存：

- `command_id` PK；
- `idempotency_key` unique within actor and command type；
- `actor_type`, `actor_id`, `subject_id`；
- `command_type`, `target_type`, `target_id`；
- `expected_version`；
- `request_fingerprint`；
- `received_at`, `completed_at`；
- `status`：received / validating / accepted / rejected / conflict / failed；
- `semantic_commit_id` nullable；
- `result_fingerprint` nullable；
- `rejection_code` nullable。

同一 actor + command type + idempotency key 与不同 request fingerprint 组合必须拒绝为幂等冲突，不得覆盖旧 Receipt。

## 23. Kernel Event Ledger

`kernel_events` 为 append-only 共享表：

| 字段 | 类型 | 约束 |
| --- | --- | --- |
| `id` | Text | PK |
| `semantic_commit_id` | Text | FK, not null |
| `event_type` | Text Enum | not null；必须对应 Detailed Design Traceability 中的实际 Event |
| `event_version` | Integer | not null |
| `event_class` | Text Enum | life_fact / evolution / governance |
| `aggregate_type` / `aggregate_id` | Text | not null |
| `before_version_id` | Text | nullable for create |
| `after_version_id` | Text | nullable only for governance event without target version change |
| `actor_type` / `actor_id` | Text | not null |
| `effective_at` / `recorded_at` | Timestamp | not null |
| `reason_code` | Text Enum | not null |
| `evidence_set_fingerprint` | Text | nullable |
| `correlation_id` / `causation_id` | Text | not null / nullable |
| `event_payload_json` | Typed JSON | 只保存 Event 必需快照，不复制完整 Entity payload |

约束：

- Event 不 update / delete；
- `before_version_id` 和 `after_version_id` 非空时必须属于该 Event 的同一 aggregate；
- 纯校验失败不写 Kernel Event，但可写受限技术审计；
- 已形成 Reject / Defer / Withdraw / Correction / Source Revocation 治理决定必须写 Governance Event；
- 禁止使用 `TargetSpecificEvent` 等占位名进入数据库。

## 24. Source 与 Evidence

### 24.1 Source Record

`source_records` 字段：

- `id` PK；
- `subject_id`；
- `source_type`：user_declaration / device_observation / authorized_external / system_behavior / imported_record / ai_analysis；
- `origin_label`；
- `origin_reference` nullable；
- `permission_snapshot_id` nullable；
- `collected_at`；
- `valid_from`, `valid_to` nullable；
- `status`：active / expired / revoked / unavailable；
- `revoked_at`, `revocation_reason` nullable；
- `sensitive_blob_id` nullable。

AI Analysis 可作为 Proposal 推理来源，不得作为人生事实的唯一 Evidence。

### 24.2 Evidence Record

`evidence_records` 字段：

- `id` PK；
- `subject_id`；
- `source_id` FK；
- `evidence_type`：declaration / behavior / outcome / observation / document / experience / external_measurement；
- `summary_text`；
- `effective_from`, `effective_to`, `recorded_at`；
- `independence_group_id`；
- `validity_status`：active / stale / expired / revoked / disputed；
- `sensitivity_class`：public_to_user / personal / sensitive / highly_sensitive；
- `blob_id` nullable；
- `content_fingerprint`。

`independence_group_id` 用于防止同一 Outcome 派生的 Feedback、Experience 和 AI Summary 被错算为三项独立 Evidence。

### 24.3 Evidence Link

`evidence_links` 字段：

- `id` PK；
- `evidence_id` FK；
- `target_entity_type`, `target_entity_id`, `target_version_id`；后两者分别 FK `entity_registry` / `entity_version_registry`；
- `target_scope`；
- `relation_type`：supports / contradicts / contextualizes / invalidates / derives_from；
- `weight_class`：direct / indirect / weak / disputed；
- `linked_at`, `linked_by_actor_type`, `semantic_commit_id`。

Evidence Link 指向明确 Version，不使用 Live Reference。新的当前 Version 需要显式继承或重评估 Evidence，不通过隐式查询“所有旧证据”认定继承。

## 25. Permission Snapshot 与 Audit

`permission_snapshots` 保存当时授权事实：

- purpose；
- subject；
- actor；
- allowed domains / data classes / operations；
- sensitivity ceiling；
- valid time window；
- policy version；
- decision：allowed / denied / partially_allowed；
- created_at / expires_at。

`audit_records` 保存：

- actor、subject、purpose、operation；
- target type / ID / version；
- permission snapshot；
- semantic commit / command / AI generation 关联；
- result；allowed / denied / accepted / rejected / failed；
- reason code；
- recorded_at；
- sensitive detail blob reference nullable。

Audit 记录不保存模型隐藏思维链，也不在普通日志中复制敏感 payload。

## 26. Outbox 与 Process Checkpoint

`outbox_messages` 字段：

- `id` PK；
- `semantic_commit_id`, `event_id`；
- `message_type`, `message_version`；
- `destination_class`：local_projection / application_process / future_sync；
- `payload_json`；
- `status`：pending / delivering / delivered / retry_wait / dead_letter / cancelled；
- `attempt_count`, `next_attempt_at`, `last_error_class`；
- `created_at`, `delivered_at`。

`process_checkpoints` 保存跨聚合 Coordinator 流程：

- `process_id`, `process_type`, `correlation_id`；
- `current_step`, `status`；
- `last_consumed_event_id`；
- `state_payload_json` with schema version；
- `retry_count`, `updated_at`。

Outbox 发送失败不回滚已提交人生事实；Consumer 必须用 message / event ID 幂等处理。

## 27. 依赖重评估

`dependency_reevaluations` 字段：

- `id` PK；
- `trigger_type`：correction / source_revocation / evidence_expiration / target_superseded；
- `trigger_event_id`；
- `source_entity_type`, `source_entity_id`, `source_version_id`；
- `status`：requested / scanning / awaiting_commands / completed / failed；
- `created_at`, `completed_at`。

`dependency_impacts` 字段：

- `reevaluation_id`；
- `dependent_entity_type`, `dependent_entity_id`, `dependent_version_id`；
- `dependency_type`：snapshot / evidence / source / governance；
- `impact_state`：unaffected / review_required / stale / evidence_insufficient / authority_lost；
- `recommended_command_type` nullable；
- `resolution_commit_id` nullable。

重评估只识别影响与记录治理进度。它不直接 update Feedback、Experience、Memory 或已接受 Model Update；每个依赖聚合必须经自己的 Command 形成新 Version 或明确 No Change。

---

# 第五部分：Application 数据域

## 28. Planning 表组

Planning 数据使用域前缀，避免与 Kernel Goal / Action 权威混淆：

| 表 | 主要字段 | 关键约束 |
| --- | --- | --- |
| `planning_roadmaps` | id, goal_id, current_version_id, aggregate_version, created_at | 每个可识别 Roadmap 只有一个 current pointer；不复制当前版本 payload |
| `planning_roadmap_versions` | id, roadmap_id, goal_version_id, parent_version_id, path_type, status, confidence, warnings_json, active_stage_id, created_source, confirmed_at | 已确认版本不覆盖；Goal 使用 snapshot reference |
| `planning_stages` | id, roadmap_version_id, title, summary, state_before_json, state_after_json, goal_contribution, entry_evidence_json, completion_evidence_json, status, order_index | 同一 active Roadmap 恰有一个 current Stage |
| `planning_quests` | id, goal_id, roadmap_version_id, stage_id, title, objective, why_now, estimated_effort, completion_criteria_json, status, generation_id | 一个 Goal 最多一个 generating / ready / active / blocked Quest |
| `planning_milestones` | id, quest_id, title, objective, completion_evidence_json, status, order_index, generation_id | 顺序与状态转换由 Planning Contract 约束 |
| `planning_steps` | id, milestone_id, title, instruction, completion_criterion, estimated_minutes, order_index, status, is_recommended, generation_id | 不创建未进入 Milestone 的详细 Steps |
| `positioning_sessions` | id, goal_id, roadmap_version_id, primary_selection_json, answers_json, current_question_index, stage_refs_json, confidence, follow_up_reason, status | 解析时与 Roadmap / Goal 合法转换在同一 Application transaction |
| `today_action_links` | id, step_id, external_action_authority_type, external_action_id, linked_at, unlinked_at | 不复制 M6 Action 内容；只存稳定权威引用 |
| `planning_events` | id, planning_aggregate_id, command_id, event_type, from_status, to_status, payload_json, resulting_version, recorded_at | Planning 业务 Event；不伪装为 Kernel Event |

Goal 规范 Head / Version 使用第三部分的 `goals` / `goal_versions`。Closed Beta 若尚未启用全局 Goal 表，Planning Repository 通过兼容 Adapter 承接现有 M1 Goal 权威，不同时维护两份可写 Goal。

## 29. AI Generation

`ai_generations` 是生成过程的审计事实，不是 Kernel 人生事实。

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `id` | Text | Generation ID |
| `subject_id` | Text | 数据主体 |
| `responsibility` | Text Enum | context / reasoning / prediction / planning / routing / reflection support |
| `request_fingerprint` | Text | 请求指纹 |
| `context_fingerprint` | Text | 上下文版本集指纹 |
| `permission_snapshot_id` | Text | 当时 AI 读取权限 |
| `provider_ref` / `model_ref` | Text | 供应商与模型标识；不冻结具体选型 |
| `prompt_id` / `prompt_version` | Text / Integer | 版本化 Prompt 引用；不在本表保存 Prompt 内容 |
| `route_policy_version` / `context_policy_version` | Integer | 能力路由与上下文策略 |
| `raw_request_blob_id` / `raw_response_blob_id` | Text | nullable FK encrypted blobs |
| `parsed_candidate_json` | Typed JSON | 验证前后候选结构；不直接写 Kernel |
| `validation_result_json` | Typed JSON | Schema、指纹、版本、权限、Evidence、业务规则结果 |
| `status` | Text Enum | queued / running / succeeded / invalid / retrying / failed / cancelled / stale |
| `attempt_count`, `latency_ms` | Integer | 观测性 |
| `started_at`, `completed_at` | Timestamp | 任务生命周期 |

相同 request fingerprint 不代表可以跳过 context / entity version freshness 校验复用结果。

## 30. Notification 与 Sync Metadata

Notification 数据只保存投递意图、计划、同意与投递结果，不保存 Goal / Action / State 第二副本。

Sync Metadata 在 Cloud Profile 前不创建可运行表；Closed Beta 只提供 disabled `PlanningSyncGateway` / Sync Port。未来 Sync 表只保存 device、cursor、transport envelope、conflict queue 和 resolution record，不自行决定领域冲突。

---

# 第六部分：Projection、索引与敏感载荷

## 31. Projection Record

`projection_records` 是可重建通用存储：

- `id` PK；
- `subject_id`；
- `projection_type`：life_context / world_model / resource_availability / goal_progress / decision_review / product_view_state；
- `purpose`, `scope_fingerprint`；
- `policy_version`, `permission_snapshot_id`；
- `payload_json` 或 `payload_blob_id`；
- `source_set_fingerprint`；
- `generated_at`, `expires_at`；
- `status`：fresh / stale / rebuilding / failed / deleted；
- `last_error_class` nullable。

`projection_source_versions` 物化生成时使用的源集：

- `projection_id`；
- `source_entity_type`, `source_entity_id`, `source_version_id`；
- `source_role`；fact / belief / constraint / memory / goal / context；
- `included_at`。

源 Pointer 变化、权限撤回、Evidence 失效或策略升级只把 Projection 标记为 stale / rebuild required；不反向修改规范源。

### 31.1 不可变 Context Snapshot

当 Life Context 成为 Decision、Action Commitment、Feedback 或其他历史解释的正式输入时，必须从可清理 Projection Cache 转为不可变 `context_snapshots`：

- `id` PK；
- `subject_id`, `purpose`, `scope_fingerprint`；
- `permission_snapshot_id`；
- `context_policy_version`；
- `payload_json` 或 `payload_blob_id`；
- `source_set_fingerprint`；
- `created_at`；
- `content_fingerprint`。

`context_snapshot_sources` 保存每个 source entity / version / role。Context Snapshot 是历史解释 Artifact，不是规范人生事实，也不能作为写入入口；但只要被规范 Version 的 Snapshot Reference 引用，就不得按普通 Projection Cache 清理。

若其敏感 payload 因隐私删除被擦除，保留 source version topology、fingerprint、permission snapshot 和删除 Tombstone，不伪造完整历史内容仍可读。

## 32. Search / Vector Index

Search 和 Vector 索引必须：

- 保存 source entity / version / permission scope；
- 排除 revoked / unauthorized / stale 源；
- 可从规范数据与授权 Blob 重建；
- 不接受 Model Update Command；
- 不作为 Evidence 原始来源；
- 索引删除不等于规范 Entity 删除。

Database Design v1.0 不冻结具体向量数据库产品或 embedding 模型。

## 33. Encrypted Blob

`encrypted_blobs` 只保存敏感对象元数据：

- `id` PK；
- `subject_id`；
- `storage_locator`；
- `content_type`, `byte_size`, `content_fingerprint`；
- `encryption_key_version`, `encryption_algorithm_ref`；
- `sensitivity_class`, `purpose`；
- `created_at`, `expires_at` nullable；
- `status`：active / deletion_pending / deleted / crypto_erased / unavailable；
- `deleted_at`, `deletion_receipt` nullable。

长文本、图片、附件、AI 原始请求/结果和外部原始数据存在加密对象存储或本地加密文件中，关系数据库不复制原始载荷。

Blob 删除失败时进入 `deletion_pending`，不返回“已完全删除”。物理删除或加密擦除后，可保留不含敏感 payload 的 Tombstone 与删除回执。

### 33.1 存储加密与密钥边界

- Closed Beta 本地数据库、备份和 Blob 目录必须启用平台级 at-rest protection；
- highly sensitive 内容即使是标量文本，也应使用加密列或 Encrypted Blob，而不以明文便利查询为理由降级；
- 主密钥和用户/数据域密钥不与数据库或备份同位保存，由平台安全存储与密钥版本管理承载；
- 密钥轮换不改变 Entity Version 语义；只更新加密包装与密钥版本元数据；
- Repository 只向已通过 Permission 检查的用例解密所需最小载荷，普通日志、错误和 Projection 不复制解密原文。

## 34. 保留、导出与删除

### 34.1 保留

- 规范 Version 与 Kernel Event 保留历史，但其敏感 Blob 可按策略擦除；
- Projection / Index 可随时删除重建；
- AI Generation 结构化审计与原始 Blob 采用独立保留策略；
- 具体保留天数留给版本化 Privacy / Compliance Policy，不在本文件写死。

### 34.2 导出

用户导出必须包含：

- 当前规范 Version 和历史 Version；
- 有效时间、记录时间、来源、证据、置信和撤回语义；
- 关键 Event 与更正链；
- 用户有权导出的附件或加密载荷；
- Schema / export format version。

不得只导出当前 UI 展示文本。

### 34.3 删除

账号删除不自动等于 Human Agent 历史语义删除。未来账号与 Kernel Subject 的删除/解绑必须由专项 Privacy Design 定义。

数据删除必须区分：

- 当前使用撤回：新 Version / Revoke Event；
- 敏感载荷擦除：Blob physical delete / crypto erase；
- 可重建数据清理：Projection / Index delete；
- 审计拓扑保留：无敏感内容 Tombstone。

---

# 第七部分：事务、索引与一致性

## 35. CSE 原子提交

一次接受规范变化的物理事务必须包含：

```text
Command Receipt finalization
+ Semantic Commit
+ New Typed Entity Version
+ Head.current_version_id / aggregate_version
+ Kernel Event(s)
+ Audit Record(s)
+ Outbox Message(s)
+ Required Process Checkpoint
```

任一部分写入失败，整个事务不可见。数据库 Adapter 不自行判断领域合法性，但必须强制唯一性、外键、版本、幂等和原子性约束。

Entity 创建时，Head current pointer、Version registry 和 Semantic Commit 存在循环引用。支持 deferred constraint 的数据库在 commit 时统一校验；不支持的 Adapter 必须在单一 Transaction Port 内按“预分配 ID → 写 registry / typed rows → 设 pointer → 事务结束前完整性验证”执行。中间空 pointer 不得对事务外可见。

## 36. 并发

- Command 必须提供 expected aggregate version；
- update Head 时使用 compare-and-swap；
- 版本不一致时不写 Version、Event 或部分 Audit；
- 返回 Conflict 后调用方重新 Query，不在 Repository 内自动合并；
- 未来 Sync 冲突不使用 last-write-wins 覆盖人生语义。

## 37. 主要索引原则

| 表类型 | 必要索引 |
| --- | --- |
| Head | PK `id`; `subject_id`; stable partition key；unique current pointer |
| Version | unique `(entity_id, entity_version)`; `(entity_id, recorded_at)`; effective-time range; `semantic_commit_id`; `content_fingerprint` |
| Reference | `from_version_id`; `(to_entity_type, to_entity_id)`; `to_version_id`; relation type |
| Event | `(aggregate_type, aggregate_id, recorded_at)`; `semantic_commit_id`; correlation / causation; event type |
| Evidence | source; independence group; validity; target version through link |
| Outbox | `(status, next_attempt_at)`; event ID unique per destination |
| AI Generation | request / context fingerprint; status; target / responsibility; created time |
| Projection | unique active cache key `(subject, type, purpose, scope fingerprint, policy version)`; stale / expiry |
| Migration | profile + migration key; legacy source key unique |

索引不可以 Projection 快照替代规范约束。具体索引实现需基于实际查询计划与性能基线验证，不在无数据时过度建索引。

## 38. Repository 边界

- Repository Port 由 Domain / Application Contract 定义；
- SwiftData、测试内存库、未来远端数据库都是 Adapter；
- Repository 返回领域 / Contract 类型，不返回持久化行；
- View、AI Provider、Connector 和 Engine 不直接访问 Repository；
- 跨 Repository 原子写入只能经 Transaction Port / CSE Commit Adapter；
- Application Service 不跨边界读写他方物理表。

---

# 第八部分：Schema Profiles

## 39. Profile 1：Closed Beta Local

当前唯一可交付方向是 Closed Beta Preparation。本 Profile 的物理目标子集：

- Planning：Roadmap Version、Stage、PositioningSession、Quest、Milestone、Step、TodayActionLink、PlanningEvent；
- AI Generation：基础请求/上下文指纹、Prompt/Model 引用、验证、状态和审计；
- 本地迁移：Schema Migration、Migration Run、Legacy Mapping 和恢复状态；
- Goal / Action：通过已冻结权威的 Repository / Adapter 承接，不创建可写第二副本；
- 数据交付：导出、本地备份和错误恢复基础。

本 Profile 不实现：

- 完整 Self / Belief / State / Meaning / Decision / Outcome / Feedback / Experience / Memory / Proposal 物理表组；
- `users` 账号表；
- 远端 Sync / Conflict 表；
- 物理 Event Bus 或微服务 Outbox 投递；
- 向量数据库；
- 任何 M7 或未开放 Kernel 实现。

重要现状：截至 2026-07-17，仓库中尚无 SwiftData `@Model` / `ModelContainer` 实现；现有本地持久化主要由 JSON 文件、内存 Store 和其他本地机制承载。本文档定义的 SwiftData 子集是未来目标，不是已完成事实。

## 40. Profile 2：Learning MVP Local

仅在 Dashboard 开放对应 Milestone，且每个模块按 MDS 冻结后，逐步启用：

- Local Human Agent Subject；
- Typed Head / Version tables；
- Evidence / Source / Reference；
- Kernel Event / Semantic Commit / Audit / Outbox；
- Feedback / Experience / Memory / Model Update Proposal 闭环；
- Deterministic Context Projection；
- M1 Goal 和 M6 Action 的兼容 Adapter 与单权威迁移。

启用顺序不能跳过上游 Knowledge Library / Contract / Engine / Test / Review / Freeze。

## 41. Profile 3：Cloud / Multi-device

仅在远端身份、加密传输、合并策略、隐私和合规方案独立冻结后启用：

- account / owner 与 Human Agent 的映射；
- device identity 与 sync cursor；
- encrypted transfer envelope；
- conflict queue 与 domain resolution record；
- remote object metadata / backup；
- server-side canonical store adapters。

Sync 传输 Version / Event / Snapshot 并发现冲突，不以 last-write-wins 自行裁决 Meaning、Goal、Decision、State 或 Memory。

---

# 第九部分：迁移与恢复

## 42. 迁移治理表

`schema_migrations`：

- `migration_key` PK；
- `target_profile`, `from_schema_version`, `to_schema_version`；
- `checksum`, `created_at`；
- `reversible_class`：reversible / forward_fix / data_copy_with_backup。

`migration_runs`：

- `id` PK；
- `migration_key`；
- `source_fingerprint`, `target_fingerprint`；
- `status`：discovered / validating / copying / verifying / switched / failed / rolled_back；
- `started_at`, `completed_at`；
- `read_switch_receipt`, `backup_locator`；
- `error_class`, `error_blob_id` nullable。

`legacy_record_mappings`：

- legacy store type / path / record ID；
- new entity type / ID / version ID；
- migration run ID；
- source fingerprint；
- mapping status。

唯一约束：同一 legacy store + legacy record ID + migration key 只能对应一个有效新记录，以保证重试幂等。

## 43. 无损迁移流程

```text
Discover Legacy
→ Decode + Validate
→ Copy to New Store
→ Verify Count + Fingerprint + Relationship Integrity
→ Atomic Read Switch
→ Keep Recoverable Legacy Backup
```

规则：

- 切换前旧 Store 仍是读取权威；
- 复制过程不长期双写；
- 验证失败时不切换、不删旧数据；
- 切换是可追踪的原子配置变化；
- 迁移重试使用相同 mapping 和 fingerprint，不创建重复 Entity；
- 迁移不改变 M1–M6 已冻结语义；
- 旧展示文案不作为新关联键。

Closed Beta Planning 首次迁移候选源与现有 Planning 子规范保持一致：已接受的 `GoalPathArchitecture`、`GoalReadinessProfile`、`StartingPointCurrentPosition` 以及 `ExpeditionBlueprintStore` 中的相关 Action Link。具体源识别、转换和 fixture 必须在未来迁移 Contract 中冻结，本文档不授权立即执行。

## 44. 失败恢复

| 失败 | 数据结果 | 恢复 |
| --- | --- | --- |
| CSE 事务中任一写入失败 | 全部不可见 | 返回结构化失败；安全重试需复用幂等键 |
| expected version 冲突 | 无 Version / Event | 重新 Query 当前 Version，由上层重评估 |
| Outbox 投递失败 | 规范事实已提交，message 保留 pending/retry | 幂等重试；超限进 dead letter，不回滚事实 |
| Projection 重建失败 | 规范源不变 | 标记 stale/failed，保留 source set，重试重建 |
| Migration copy / verify 失败 | 旧 Store 仍可读，新 Store 未切换 | 修复后幂等重试或放弃新副本 |
| Blob 删除失败 | metadata 为 deletion_pending | 重试清理；不返回完成回执 |
| Integrity 校验失败 | 受影响记录不进入当前读取 | 隔离、保留证据，从已验证备份/版本链恢复 |

---

# 第十部分：验证与验收

## 45. Schema 验证矩阵

| 类别 | 必须证明 |
| --- | --- |
| Head / Version | 每个 Head 只有一个 current pointer；Version 序号唯一连续；历史不 update |
| Bitemporal | effective-time、recorded-time 和组合查询返回正确历史视图 |
| CSE Atomicity | Version、Pointer、Event、Audit、Outbox 任一失败时无部分提交 |
| Idempotency | 同一 Command 重试最多产生一次领域变化；不同 payload 复用 key 被拒绝 |
| Concurrency | stale expected version 不产生 Version / Event；当前 Head 不被覆盖 |
| Proposal | Accept 四者闭环；Reject / Defer / Withdraw 目标不变 |
| Reference | Snapshot 固定历史 Version；Live 读当前 Pointer；两种模式不混用 |
| Evidence | 支持/反证并存；同来源派生证据不被计为独立 |
| Revocation | Source 撤回触发 impact record；依赖对象不被级联改写 |
| Projection | 从 source version set 重建一致；删除 Projection 不影响规范源 |
| Migration | 幂等、验证前不切换、失败旧数据可读、切换后 mapping 完整 |
| Privacy | 最小权限、加密 Blob、删除回执、无敏感 Tombstone、版本化导出 |
| Cross-runtime | TypeScript 与 Swift 对同一有效/无效 fixtures 做出相同解码与拒绝结果 |

## 46. Closed Beta 持久化验收

1. UI 和 ViewModel 不读写物理表或 SwiftData Model。
2. PlanningCoordinator 仍是规划链路唯一编排入口。
3. Goal / Roadmap / Stage / Quest / Milestone / Step 渐进生成规则不因 Schema 改变。
4. AI Schema、请求指纹、上下文指纹和目标版本校验结果可追溯。
5. 旧本地数据迁移可重试，失败后仍可读。
6. 不为 Closed Beta 预建未授权的 Learning Kernel / Cloud 物理表。
7. M1–M6 Frozen 回归和 Golden Dataset 不因未来持久化设计而被解冻或绕过。

## 47. 长期验收

1. 每个 Kernel 规范 Entity 有唯一 Head、当前 Version 和完整历史。
2. Action → Outcome → Feedback → Experience → Proposal → Target Update → Next Context 可逐 Version / Event 追溯。
3. Correction、Source Revocation、Reject、Defer、Conflict 和 Unauthorized 分支都不产生隐式部分写入。
4. Projection / Index 可删除重建，且不成为第二权威。
5. 本地与未来远端 Adapter 使用同一领域 Contract，不因存储产品更换而改变 Kernel 语义。
6. 数据可导出、可撤回、可擦除敏感载荷，同时保留必要的非敏感历史拓扑。
7. 新产品模块只能通过 Repository / Contract / Projection 接入，不建立自己的 Self、Goal、Decision、Action 或 Memory 副本。

## 48. 设计决策摘要

| Decision | 结论 |
| --- | --- |
| 总体模式 | Hybrid Temporal Relational Model |
| Entity 建模 | 类型化 Head / Version 表 |
| 当前状态 | Head 只存稳定身份与 current pointer；完整 payload 在 Version |
| 历史 | Immutable Versions + append-only Kernel Events |
| 提交 | CSE atomic commit：Version + Pointer + Event + Audit + Outbox |
| 证据 | Source / Evidence / Evidence Link 独立治理 |
| 引用 | Snapshot 与 Live 严格分离 |
| Projection | 非权威、可重建、保存 source set fingerprint |
| AI | Generation 是审计事实，Candidate 非人生事实，原始 payload 加密隔离 |
| Closed Beta | 只启用 Planning / AI Audit / Migration 必要子集；不假装 SwiftData 已实现 |
| 迁移 | copy → verify → atomic switch → recoverable backup；幂等且不长期双写 |
| Cloud | 延后；Sync 不拥有语义冲突裁决权 |

## 49. 进入 API Design 的 Gate

只有本文档经用户书面批准并冻结后，才能进入 API Design。API Design 必须以本文档的聚合、版本、引用、幂等、事务和错误恢复语义为上游，但不得向外暴露物理表结构或使 API 成为第二状态权威。

本文档未冻结前，不得撰写数据库实现计划、SwiftData Model、迁移脚本或 API 端点。
